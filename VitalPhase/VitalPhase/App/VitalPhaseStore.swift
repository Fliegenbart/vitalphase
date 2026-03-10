import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class VitalPhaseStore {
    let configuration: AppConfiguration
    let authService: AuthService
    let foodRepository: FoodRepository
    let reminderService: ReminderService
    let subscriptionService: SubscriptionService
    let syncService: SyncService

    var selectedTab: AppTab = .today
    var selectedMeal: MealType = .breakfast
    var currentDate = LocalDate.todayString()
    var searchText = ""
    var searchUsesAPI = false
    var authEmail = ""

    var session: AppSession?
    var snapshot: DailyLogSnapshot?
    var profilePhase: MenopausePhase = .periEarly
    var localFoodResults: [FoodSeedItem] = []
    var remoteFoodResults: [FoodSeedItem] = []
    var quickAddFoods: [FoodSeedItem] = []
    var premiumProducts: [PremiumProduct] = []
    var entitlement: SubscriptionEntitlementEntity?

    var isBusy = false
    var isSearching = false
    var paywallPresented = false
    var statusMessage: String?
    var errorMessage: String?
    var cloudStatusMessage: String?

    private let repository: SwiftDataDailyLogRepository

    init(modelContext: ModelContext) {
        let configuration = AppConfiguration.current
        let syncService = SupabaseSyncService(configuration: configuration, context: modelContext)
        self.configuration = configuration
        self.authService = SupabaseAuthService(configuration: configuration)
        self.foodRepository = FoodCatalogRepository()
        self.reminderService = LocalReminderService()
        self.subscriptionService = StoreKitSubscriptionService(configuration: configuration)
        self.syncService = syncService
        self.repository = SwiftDataDailyLogRepository(context: modelContext) { nil }
        self.repository.setSessionProvider { [weak self] in
            self?.session
        }
        syncService.setSessionProvider { [weak self] in
            self?.session
        }
    }

    var activeFoods: [FoodSeedItem] {
        searchUsesAPI ? remoteFoodResults : localFoodResults
    }

    var totals: DailyTotals {
        snapshot?.totals ?? DailyTotals()
    }

    var targets: NutrientTargets {
        NutrientTargets.forPhase(profilePhase)
    }

    var mealsByType: [MealType: [MealEntryEntity]] {
        snapshot?.meals ?? Dictionary(uniqueKeysWithValues: MealType.allCases.map { ($0, []) })
    }

    var symptomValues: [SymptomType: Double] {
        var values: [SymptomType: Double] = [:]
        for entry in snapshot?.symptoms ?? [] {
            values[entry.type] = entry.value
        }
        return values
    }

    var todayHotFlashes: [SymptomEntryEntity] {
        (snapshot?.symptoms ?? []).filter { $0.type == .hotFlash }
    }

    var reminderPreference: ReminderPreferenceEntity? {
        snapshot?.reminder
    }

    var isPremium: Bool {
        entitlement?.status == .active
    }

    func bootstrap() async {
        isBusy = true
        defer { isBusy = false }

        quickAddFoods = await foodRepository.localQuickAdd(limit: 6)
        localFoodResults = await foodRepository.searchLocalFoods(query: "")
        premiumProducts = (try? await subscriptionService.fetchProducts()) ?? PremiumProduct.placeholderProducts
        session = await authService.restoreSession()

        if session != nil {
            await refreshAfterAuthentication()
        }
    }

    func signInWithApple() async {
        await runTask {
            session = try await authService.signInWithApple()
            statusMessage = "Apple-Anmeldung erfolgreich."
            await refreshAfterAuthentication()
        }
    }

    func sendMagicLink() async {
        guard !authEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Bitte eine E-Mail-Adresse eingeben."
            return
        }

        await runTask {
            try await authService.sendMagicLink(email: authEmail)
            statusMessage = "Magic Link gesendet. Bitte die E-Mail auf deinem iPhone oeffnen."
        }
    }

    func handleIncomingURL(_ url: URL) async {
        await runTask {
            guard let incomingSession = try await authService.handleOpenURL(url) else { return }
            session = incomingSession
            statusMessage = "Anmeldung abgeschlossen."
            await refreshAfterAuthentication()
        }
    }

    func signOut() async {
        await authService.signOut()
        session = nil
        snapshot = nil
        entitlement = nil
        cloudStatusMessage = nil
        statusMessage = "Abgemeldet."
    }

    func reloadSnapshot() async {
        guard session != nil else { return }

        do {
            let loaded = try repository.loadLog(for: currentDate)
            snapshot = loaded
            profilePhase = try repository.profile().menopausePhase
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshSearch() async {
        if searchUsesAPI {
            isSearching = true
            defer { isSearching = false }
            do {
                remoteFoodResults = try await foodRepository.searchOpenFoodFacts(query: searchText)
            } catch {
                remoteFoodResults = []
                errorMessage = "OpenFoodFacts konnte gerade nicht geladen werden."
            }
        } else {
            localFoodResults = await foodRepository.searchLocalFoods(query: searchText)
        }
    }

    func addFood(_ item: FoodSeedItem, servings: Double, mealType: MealType) async {
        do {
            try repository.saveMealEntry(item, servings: servings, mealType: mealType, localDate: currentDate)
            await reloadSnapshot()
            await syncIfAuthenticated()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteMealEntry(_ entry: MealEntryEntity) async {
        do {
            try repository.deleteMealEntry(id: entry.id)
            await reloadSnapshot()
            await syncIfAuthenticated()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func logHotFlash(severity: Double) async {
        do {
            try repository.saveSymptomEntry(
                type: .hotFlash,
                severity: severity,
                value: severity,
                localDate: currentDate,
                timestamp: .now
            )
            await reloadSnapshot()
            await syncIfAuthenticated()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateMetric(_ type: SymptomType, value: Double) async {
        let normalizedSeverity = type == .sleepQuality || type == .mood ? max(0, min(10, value)) : value
        do {
            try repository.saveSymptomEntry(
                type: type,
                severity: normalizedSeverity,
                value: value,
                localDate: currentDate,
                timestamp: .now
            )
            await reloadSnapshot()
            await syncIfAuthenticated()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func toggleSupplement(_ key: String) async {
        let currentlyTaken = snapshot?.supplements.first(where: { $0.supplementKey == key })?.taken ?? false
        do {
            try repository.saveSupplementEntry(key: key, taken: !currentlyTaken, localDate: currentDate)
            await reloadSnapshot()
            await syncIfAuthenticated()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateMenopausePhase(_ phase: MenopausePhase) async {
        do {
            try repository.updateMenopausePhase(phase)
            profilePhase = phase
            await reloadSnapshot()
            await syncIfAuthenticated()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateReminder(enabled: Bool, date: Date) async {
        let components = Calendar.vitalPhase.dateComponents([.hour, .minute], from: date)
        let hour = components.hour ?? 20
        let minute = components.minute ?? 0

        do {
            try repository.saveReminderPreference(enabled: enabled, hour: hour, minute: minute)
            if enabled {
                try await reminderService.scheduleDailyReminder(hour: hour, minute: minute)
                statusMessage = "Taegliche Erinnerung aktiviert."
            } else {
                await reminderService.cancelReminder()
                statusMessage = "Erinnerung deaktiviert."
            }
            await reloadSnapshot()
            await syncIfAuthenticated()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func buyPremium(_ productID: String) async {
        await runTask {
            guard let session else { throw VitalPhaseError.authFailed }
            let entitlement = try await subscriptionService.purchase(productID: productID)
            try repository.saveEntitlement(entitlement)
            self.entitlement = try repository.entitlement(for: session.userID)
            paywallPresented = false
            statusMessage = "Premium ist jetzt aktiv."
            await syncIfAuthenticated()
        }
    }

    func restorePurchases() async {
        await runTask {
            guard let session else { throw VitalPhaseError.authFailed }
            if let restored = try await subscriptionService.restorePurchases(for: session.userID) {
                try repository.saveEntitlement(restored)
                entitlement = restored
                statusMessage = "Kaeufe wiederhergestellt."
                await syncIfAuthenticated()
            } else {
                statusMessage = "Keine aktiven Kaeufe gefunden."
            }
        }
    }

    func refreshEntitlement() async {
        guard let session else { return }
        if let local = try? repository.entitlement(for: session.userID) {
            entitlement = local
        } else {
            entitlement = await subscriptionService.currentEntitlement(for: session.userID)
        }
        if let entitlement {
            try? repository.saveEntitlement(entitlement)
        }
    }

    func dismissMessages() {
        errorMessage = nil
        statusMessage = nil
    }

    private func runTask(_ work: () async throws -> Void) async {
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }

        do {
            try await work()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func refreshAfterAuthentication() async {
        await syncIfAuthenticated()
        await reloadSnapshot()
        await refreshEntitlement()
        await syncIfAuthenticated()
    }

    private func syncIfAuthenticated() async {
        guard let session else { return }
        cloudStatusMessage = await syncService.syncAllIfPossible(userID: session.userID)
    }
}
