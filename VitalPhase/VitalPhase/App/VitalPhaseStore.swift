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
    private var syncTask: Task<Void, Never>?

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
            cacheCurrentUserID(session?.userID)
            statusMessage = "Du bist angemeldet."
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
            statusMessage = "Wir haben dir einen Anmeldelink geschickt. Oeffne die E-Mail auf diesem iPhone, um dich anzumelden."
        }
    }

    func handleIncomingURL(_ url: URL) async {
        await runTask {
            guard let incomingSession = try await authService.handleOpenURL(url) else { return }
            session = incomingSession
            cacheCurrentUserID(incomingSession.userID)
            statusMessage = "Du bist angemeldet."
            await refreshAfterAuthentication()
        }
    }

    func signOut() async {
        syncTask?.cancel()
        syncTask = nil
        await authService.signOut()
        cacheCurrentUserID(nil)
        session = nil
        snapshot = nil
        entitlement = nil
        cloudStatusMessage = nil
        statusMessage = "Du bist abgemeldet."
    }

    func deleteAccount() async {
        await runTask {
            guard let session else {
                throw VitalPhaseError.authFailed
            }

            if configuration.hasAccountDeletionConfiguration {
                do {
                    try await requestRemoteAccountDeletion(userID: session.userID, accessToken: session.accessToken)
                } catch {
                    cloudStatusMessage = "Die Loeschung auf dem Server hat nicht geklappt: \(error.localizedDescription)"
                }
            }

            syncTask?.cancel()
            syncTask = nil
            try repository.deleteAccountData(for: session.userID)
            await authService.signOut()
            cacheCurrentUserID(nil)
            self.session = nil
            snapshot = nil
            entitlement = nil
            profilePhase = .periEarly
            cloudStatusMessage = nil
            statusMessage = "Dein Konto und deine lokalen Daten wurden geloescht."
        }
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
                errorMessage = "Die Online-Suche ist gerade nicht verfuegbar."
            }
        } else {
            localFoodResults = await foodRepository.searchLocalFoods(query: searchText)
        }
    }

    func addFood(_ item: FoodSeedItem, servings: Double, mealType: MealType) async {
        do {
            try repository.saveMealEntry(item, servings: servings, mealType: mealType, localDate: currentDate)
            await reloadSnapshot()
            scheduleSyncIfAuthenticated()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteMealEntry(_ entry: MealEntryEntity) async {
        do {
            try repository.deleteMealEntry(id: entry.id)
            await reloadSnapshot()
            scheduleSyncIfAuthenticated()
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
            scheduleSyncIfAuthenticated()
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
            scheduleSyncIfAuthenticated()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func toggleSupplement(_ key: String) async {
        let currentlyTaken = snapshot?.supplements.first(where: { $0.supplementKey == key })?.taken ?? false
        do {
            try repository.saveSupplementEntry(key: key, taken: !currentlyTaken, localDate: currentDate)
            await reloadSnapshot()
            scheduleSyncIfAuthenticated()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateMenopausePhase(_ phase: MenopausePhase) async {
        do {
            try repository.updateMenopausePhase(phase)
            profilePhase = phase
            await reloadSnapshot()
            scheduleSyncIfAuthenticated()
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
                statusMessage = "Deine Erinnerung ist aktiv."
            } else {
                await reminderService.cancelReminder()
                statusMessage = "Deine Erinnerung ist aus."
            }
            await reloadSnapshot()
            scheduleSyncIfAuthenticated()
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
            statusMessage = "Premium ist jetzt freigeschaltet."
            scheduleSyncIfAuthenticated()
        }
    }

    func restorePurchases() async {
        await runTask {
            guard let session else { throw VitalPhaseError.authFailed }
            if let restored = try await subscriptionService.restorePurchases(for: session.userID) {
                try repository.saveEntitlement(restored)
                entitlement = restored
                statusMessage = "Dein Kauf wurde wiederhergestellt."
                scheduleSyncIfAuthenticated()
            } else {
                statusMessage = "Es gibt gerade nichts wiederherzustellen."
            }
        }
    }

    func refreshEntitlement() async {
        guard let session else { return }
        if let current = await subscriptionService.currentEntitlement(for: session.userID) {
            entitlement = current
        } else if let local = try? repository.entitlement(for: session.userID), configuration.productIDs.isEmpty {
            entitlement = local
        } else {
            entitlement = nil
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
        cacheCurrentUserID(session?.userID)
        await reloadSnapshot()
        await refreshEntitlement()
        await syncNowIfAuthenticated()
    }

    private func syncNowIfAuthenticated() async {
        guard let session else { return }
        cloudStatusMessage = await syncService.syncAllIfPossible(userID: session.userID)
    }

    private func scheduleSyncIfAuthenticated(delayNanoseconds: UInt64 = 1_500_000_000) {
        guard let session else { return }
        syncTask?.cancel()
        syncTask = Task { [weak self, userID = session.userID] in
            try? await Task.sleep(nanoseconds: delayNanoseconds)
            guard !Task.isCancelled else { return }
            await self?.performScheduledSync(userID: userID)
        }
    }

    private func performScheduledSync(userID: String) async {
        guard session?.userID == userID else { return }
        cloudStatusMessage = await syncService.syncAllIfPossible(userID: userID)
    }

    private func cacheCurrentUserID(_ userID: String?) {
        let defaults = UserDefaults.standard
        if let userID {
            defaults.set(userID, forKey: "vitalphase.currentUserID")
        } else {
            defaults.removeObject(forKey: "vitalphase.currentUserID")
        }
    }

    private func requestRemoteAccountDeletion(userID: String, accessToken: String) async throws {
        guard let deletionURL = configuration.accountDeletionURL else { return }

        var request = URLRequest(url: deletionURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(AccountDeletionPayload(userID: userID))

        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw VitalPhaseError.authFailed
        }
    }
}

private struct AccountDeletionPayload: Codable {
    let userID: String

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
    }
}
