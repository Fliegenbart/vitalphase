import AuthenticationServices
import CryptoKit
import Foundation
import Security
import StoreKit
import SwiftData
import UIKit
import UserNotifications

enum VitalPhaseError: LocalizedError {
    case configurationMissing(String)
    case notificationDenied
    case purchaseUnavailable
    case authFailed
    case authCancelled
    case authMessage(String)

    var errorDescription: String? {
        switch self {
        case .configurationMissing(let detail): detail
        case .notificationDenied: "Bitte erlaube Benachrichtigungen in den iPhone-Einstellungen."
        case .purchaseUnavailable: "Der Kauf ist gerade nicht verfuegbar."
        case .authFailed: "Die Anmeldung konnte nicht abgeschlossen werden."
        case .authCancelled: "Die Anmeldung wurde abgebrochen."
        case .authMessage(let message): message
        }
    }
}

@MainActor
protocol AuthService {
    func signInWithApple() async throws -> AppSession
    func sendMagicLink(email: String) async throws
    func restoreSession() async -> AppSession?
    func handleOpenURL(_ url: URL) async throws -> AppSession?
    func signOut() async
}

@MainActor
protocol SubscriptionService {
    func fetchProducts() async throws -> [PremiumProduct]
    func purchase(productID: String) async throws -> SubscriptionEntitlementEntity
    func restorePurchases(for userID: String) async throws -> SubscriptionEntitlementEntity?
    func currentEntitlement(for userID: String) async -> SubscriptionEntitlementEntity?
}

@MainActor
protocol ReminderService {
    func requestPermission() async throws -> Bool
    func scheduleDailyReminder(hour: Int, minute: Int) async throws
    func cancelReminder() async
}

@MainActor
protocol SyncService {
    func syncAllIfPossible(userID: String) async -> String
}

struct PremiumProduct: Identifiable, Hashable {
    let id: String
    let title: String
    let price: String
    let detail: String

    static let placeholderProducts: [PremiumProduct] = [
        PremiumProduct(id: "vitalphase.premium.monthly", title: "Monatlich", price: "4,99 EUR", detail: "Jederzeit kuendbar"),
        PremiumProduct(id: "vitalphase.premium.yearly", title: "Jaehrlich", price: "59,99 EUR", detail: "Guenstiger pro Monat")
    ]
}

@MainActor
final class SupabaseAuthService: NSObject, AuthService {
    private let configuration: AppConfiguration
    private let urlSession: URLSession
    private let sessionStore = KeychainSessionStore()
    private let magicLinkStateStore = KeychainValueStore(service: "com.vitalphase.auth", account: "magic-link-state")
    private let decoder = JSONDecoder()
    private var appleContinuation: CheckedContinuation<AppleAuthorizationResult, Error>?
    private var activeAppleNonce: String?

    init(configuration: AppConfiguration, urlSession: URLSession = .shared) {
        self.configuration = configuration
        self.urlSession = urlSession
        super.init()
        decoder.keyDecodingStrategy = .useDefaultKeys
    }

    func signInWithApple() async throws -> AppSession {
        try validateAuthConfiguration()
        let authorization = try await performAppleAuthorization()
        let session = try await exchangeAppleIdentityToken(
            idToken: authorization.idToken,
            nonce: authorization.rawNonce,
            fallbackDisplayName: authorization.displayName,
            fallbackEmail: authorization.email
        )
        try sessionStore.save(session)
        return session
    }

    func sendMagicLink(email: String) async throws {
        let state = NonceGenerator.random(length: 24)
        try magicLinkStateStore.save(state)
        let requestURL = try authEndpoint(path: "otp")
        let redirectURL = try redirectURL(withState: state)
        let request = try makeJSONRequest(
            url: requestURL,
            method: "POST",
            bearerToken: configuration.supabaseAnonKey,
            body: MagicLinkRequest(
                email: email,
                createUser: true,
                emailRedirectTo: redirectURL.absoluteString
            )
        )
        _ = try await perform(request)
    }

    func restoreSession() async -> AppSession? {
        guard let stored = try? sessionStore.load() else { return nil }

        if stored.needsRefresh {
            do {
                let refreshed = try await refreshSession(refreshToken: stored.refreshToken)
                try sessionStore.save(refreshed)
                return refreshed
            } catch {
                sessionStore.clear()
                return nil
            }
        }

        return stored
    }

    func handleOpenURL(_ url: URL) async throws -> AppSession? {
        guard matchesRedirect(url) else { return nil }

        let parameters = callbackParameters(from: url)
        if let message = parameters["error_description"] ?? parameters["error"] {
            throw VitalPhaseError.authMessage(message.removingPercentEncoding ?? message)
        }

        guard let expectedState = try? magicLinkStateStore.load(),
              let receivedState = parameters["state"],
              expectedState == receivedState else {
            throw VitalPhaseError.authMessage("Der Anmeldelink konnte nicht geprueft werden.")
        }

        guard let accessToken = parameters["access_token"],
              let refreshToken = parameters["refresh_token"] else {
            throw VitalPhaseError.authMessage("Der Anmeldelink enthaelt keine gueltige Anmeldung.")
        }

        let expiresAt = parameters["expires_at"].flatMap(Int.init)
        let expiresIn = parameters["expires_in"].flatMap(Int.init)
        let session = try await finalizeSession(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresIn: expiresIn,
            expiresAtEpoch: expiresAt
        )
        try sessionStore.save(session)
        magicLinkStateStore.clear()
        return session
    }

    func signOut() async {
        if let session = try? sessionStore.load() {
            do {
                let request = try makeJSONRequest(
                    url: try authEndpoint(path: "logout"),
                    method: "POST",
                    bearerToken: session.accessToken,
                    body: EmptyRequest()
                )
                _ = try await perform(request)
            } catch {
            }
        }
        sessionStore.clear()
        magicLinkStateStore.clear()
    }

    private func performAppleAuthorization() async throws -> AppleAuthorizationResult {
        if appleContinuation != nil {
            throw VitalPhaseError.authFailed
        }

        let request = ASAuthorizationAppleIDProvider().createRequest()
        let rawNonce = NonceGenerator.random()
        request.requestedScopes = [.fullName, .email]
        request.nonce = NonceGenerator.sha256(rawNonce)

        return try await withCheckedThrowingContinuation { continuation in
            activeAppleNonce = rawNonce
            appleContinuation = continuation

            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            controller.performRequests()
        }
    }

    private func exchangeAppleIdentityToken(
        idToken: String,
        nonce: String,
        fallbackDisplayName: String?,
        fallbackEmail: String?
    ) async throws -> AppSession {
        let request = try makeJSONRequest(
            url: try authEndpoint(path: "token", queryItems: [URLQueryItem(name: "grant_type", value: "id_token")]),
            method: "POST",
            bearerToken: configuration.supabaseAnonKey,
            body: AppleTokenExchangeRequest(provider: "apple", idToken: idToken, nonce: nonce)
        )
        let response: SupabaseSessionResponse = try await decode(SupabaseSessionResponse.self, from: request)
        return try await makeSession(from: response, fallbackDisplayName: fallbackDisplayName, fallbackEmail: fallbackEmail)
    }

    private func refreshSession(refreshToken: String) async throws -> AppSession {
        try validateAuthConfiguration()
        let request = try makeJSONRequest(
            url: try authEndpoint(path: "token", queryItems: [URLQueryItem(name: "grant_type", value: "refresh_token")]),
            method: "POST",
            bearerToken: configuration.supabaseAnonKey,
            body: RefreshTokenRequest(refreshToken: refreshToken)
        )
        let response: SupabaseSessionResponse = try await decode(SupabaseSessionResponse.self, from: request)
        return try await makeSession(from: response, fallbackDisplayName: nil, fallbackEmail: nil)
    }

    private func finalizeSession(
        accessToken: String,
        refreshToken: String,
        expiresIn: Int?,
        expiresAtEpoch: Int?
    ) async throws -> AppSession {
        let user = try await fetchCurrentUser(accessToken: accessToken)
        let resolvedExpiresAt: Date
        if let expiresAtEpoch {
            resolvedExpiresAt = Date(timeIntervalSince1970: TimeInterval(expiresAtEpoch))
        } else if let expiresIn {
            resolvedExpiresAt = Date().addingTimeInterval(TimeInterval(expiresIn))
        } else {
            resolvedExpiresAt = Date().addingTimeInterval(3600)
        }

        return AppSession(
            userID: user.id,
            email: user.email,
            displayName: resolvedDisplayName(for: user, fallbackDisplayName: nil, fallbackEmail: user.email),
            authProviders: resolvedProviders(for: user),
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresAt: resolvedExpiresAt
        )
    }

    private func makeSession(
        from response: SupabaseSessionResponse,
        fallbackDisplayName: String?,
        fallbackEmail: String?
    ) async throws -> AppSession {
        let user = try await resolveUser(from: response, accessToken: response.accessToken)
        return AppSession(
            userID: user.id,
            email: user.email ?? fallbackEmail,
            displayName: resolvedDisplayName(for: user, fallbackDisplayName: fallbackDisplayName, fallbackEmail: fallbackEmail ?? user.email),
            authProviders: resolvedProviders(for: user),
            accessToken: response.accessToken,
            refreshToken: response.refreshToken,
            expiresAt: Date().addingTimeInterval(TimeInterval(response.expiresIn))
        )
    }

    private func resolveUser(from response: SupabaseSessionResponse, accessToken: String) async throws -> SupabaseUserResponse {
        if let user = response.user {
            return user
        }
        return try await fetchCurrentUser(accessToken: accessToken)
    }

    private func fetchCurrentUser(accessToken: String) async throws -> SupabaseUserResponse {
        let request = try makeRequest(
            url: try authEndpoint(path: "user"),
            method: "GET",
            bearerToken: accessToken
        )
        return try await decode(SupabaseUserResponse.self, from: request)
    }

    private func resolvedDisplayName(
        for user: SupabaseUserResponse,
        fallbackDisplayName: String?,
        fallbackEmail: String?
    ) -> String {
        let metadata = user.userMetadata
        let candidates: [String?] = [
            fallbackDisplayName,
            metadata?.fullName,
            metadata?.name,
            metadata?.displayName,
            metadata?.preferredUsername,
            fallbackEmail?.split(separator: "@").first.map(String.init)?.capitalized
        ]
        for candidate in candidates {
            guard let trimmed = candidate?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
                continue
            }
            return trimmed
        }
        return "VitalPhase Nutzerin"
    }

    private func resolvedProviders(for user: SupabaseUserResponse) -> [String] {
        let providers = user.appMetadata?.providers?.filter { !$0.isEmpty } ?? []
        if !providers.isEmpty {
            return providers
        }
        if let provider = user.appMetadata?.provider, !provider.isEmpty {
            return [provider]
        }
        return ["supabase"]
    }

    private func validateAuthConfiguration() throws {
        guard configuration.hasSupabaseAuthConfiguration else {
            throw VitalPhaseError.configurationMissing(
                "Die Anmeldung ist noch nicht eingerichtet."
            )
        }
    }

    private func authEndpoint(path: String, queryItems: [URLQueryItem] = []) throws -> URL {
        guard let baseURL = configuration.supabaseURL else {
            throw VitalPhaseError.configurationMissing("Die Verbindungsdaten fehlen.")
        }

        var components = URLComponents(url: baseURL.appending(path: "auth/v1/\(path)"), resolvingAgainstBaseURL: false)
        if !queryItems.isEmpty {
            components?.queryItems = queryItems
        }

        guard let url = components?.url else {
            throw VitalPhaseError.configurationMissing("Die Anmeldung ist gerade nicht verfuegbar.")
        }
        return url
    }

    private func redirectURL(withState state: String? = nil) throws -> URL {
        guard let redirectURL = configuration.supabaseRedirectURL else {
            throw VitalPhaseError.configurationMissing("Der Anmeldelink ist noch nicht eingerichtet.")
        }

        guard let state, var components = URLComponents(url: redirectURL, resolvingAgainstBaseURL: false) else {
            return redirectURL
        }

        var items = components.queryItems ?? []
        items.append(URLQueryItem(name: "state", value: state))
        components.queryItems = items
        return components.url ?? redirectURL
    }

    private func matchesRedirect(_ url: URL) -> Bool {
        guard let redirectURL = configuration.supabaseRedirectURL else { return false }
        guard redirectURL.scheme?.caseInsensitiveCompare(url.scheme ?? "") == .orderedSame else { return false }

        let redirectHost = redirectURL.host ?? ""
        let incomingHost = url.host ?? ""
        if !redirectHost.isEmpty && redirectHost.caseInsensitiveCompare(incomingHost) != .orderedSame {
            return false
        }

        let redirectPath = redirectURL.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let incomingPath = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if !redirectPath.isEmpty && redirectPath != incomingPath {
            return false
        }

        return true
    }

    private func callbackParameters(from url: URL) -> [String: String] {
        var parameters: [String: String] = [:]

        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            components.queryItems?.forEach { item in
                parameters[item.name] = item.value
            }

            if let fragment = components.fragment,
               let fragmentComponents = URLComponents(string: "vitalphase://callback?\(fragment)") {
                fragmentComponents.queryItems?.forEach { item in
                    parameters[item.name] = item.value
                }
            }
        }

        return parameters
    }

    private func makeRequest(url: URL, method: String, bearerToken: String) throws -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(configuration.supabaseAnonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(bearerToken)", forHTTPHeaderField: "Authorization")
        return request
    }

    private func makeJSONRequest<Body: Encodable>(
        url: URL,
        method: String,
        bearerToken: String,
        body: Body
    ) throws -> URLRequest {
        var request = try makeRequest(url: url, method: method, bearerToken: bearerToken)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        return request
    }

    private func perform(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw VitalPhaseError.authFailed
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            if let apiError = try? decoder.decode(SupabaseErrorResponse.self, from: data) {
                let message = apiError.errorDescription ?? apiError.message ?? apiError.msg ?? apiError.error
                throw VitalPhaseError.authMessage(message ?? "Der Anmeldedienst hat die Anfrage abgelehnt.")
            }
            throw VitalPhaseError.authMessage("Der Anmeldedienst antwortete mit Status \(httpResponse.statusCode).")
        }

        return data
    }

    private func decode<Response: Decodable>(_ responseType: Response.Type, from request: URLRequest) async throws -> Response {
        let data = try await perform(request)
        return try decoder.decode(responseType, from: data)
    }
}

extension SupabaseAuthService: ASAuthorizationControllerDelegate {
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let continuation = appleContinuation else { return }
        appleContinuation = nil

        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let identityTokenData = credential.identityToken,
              let identityToken = String(data: identityTokenData, encoding: .utf8),
              let rawNonce = activeAppleNonce else {
            activeAppleNonce = nil
            continuation.resume(throwing: VitalPhaseError.authFailed)
            return
        }

        let displayNameParts = [credential.fullName?.givenName, credential.fullName?.familyName]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        activeAppleNonce = nil
        continuation.resume(
            returning: AppleAuthorizationResult(
                idToken: identityToken,
                rawNonce: rawNonce,
                displayName: displayNameParts.isEmpty ? nil : displayNameParts.joined(separator: " "),
                email: credential.email
            )
        )
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        guard let continuation = appleContinuation else { return }
        appleContinuation = nil
        activeAppleNonce = nil

        if let authorizationError = error as? ASAuthorizationError, authorizationError.code == .canceled {
            continuation.resume(throwing: VitalPhaseError.authCancelled)
            return
        }

        continuation.resume(throwing: error)
    }
}

extension SupabaseAuthService: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) ?? ASPresentationAnchor()
    }
}

@MainActor
final class StoreKitSubscriptionService: SubscriptionService {
    private let configuration: AppConfiguration
    private let defaults = UserDefaults.standard

    init(configuration: AppConfiguration) {
        self.configuration = configuration
    }

    func fetchProducts() async throws -> [PremiumProduct] {
        guard !configuration.productIDs.isEmpty else {
            return PremiumProduct.placeholderProducts
        }

        let products = try await Product.products(for: configuration.productIDs)
        if products.isEmpty {
            return PremiumProduct.placeholderProducts
        }

        return products.map { product in
            PremiumProduct(
                id: product.id,
                title: product.displayName,
                price: product.displayPrice,
                detail: product.description
            )
        }
    }

    func purchase(productID: String) async throws -> SubscriptionEntitlementEntity {
        let userID = defaults.string(forKey: "vitalphase.currentUserID") ?? "local-preview-user"

        if configuration.productIDs.isEmpty {
            let entitlement = SubscriptionEntitlementEntity(
                userID: userID,
                productID: productID,
                status: .active,
                expiresAt: Calendar.vitalPhase.date(byAdding: .month, value: 1, to: .now)
            )
            savePreviewEntitlement(entitlement)
            return entitlement
        }

        let products = try await Product.products(for: configuration.productIDs)
        guard let product = products.first(where: { $0.id == productID }) else {
            throw VitalPhaseError.purchaseUnavailable
        }

        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await transaction.finish()
            let entitlement = SubscriptionEntitlementEntity(
                userID: userID,
                productID: transaction.productID,
                status: .active,
                expiresAt: transaction.expirationDate
            )
            return entitlement
        case .userCancelled, .pending:
            throw VitalPhaseError.purchaseUnavailable
        @unknown default:
            throw VitalPhaseError.purchaseUnavailable
        }
    }

    func restorePurchases(for userID: String) async throws -> SubscriptionEntitlementEntity? {
        if configuration.productIDs.isEmpty {
            return loadPreviewEntitlement(for: userID)
        }

        try await AppStore.sync()
        for await result in Transaction.currentEntitlements {
            let transaction = try checkVerified(result)
            guard configuration.productIDs.contains(transaction.productID) else { continue }
            let entitlement = SubscriptionEntitlementEntity(
                userID: userID,
                productID: transaction.productID,
                status: .active,
                expiresAt: transaction.expirationDate
            )
            return entitlement
        }
        return nil
    }

    func currentEntitlement(for userID: String) async -> SubscriptionEntitlementEntity? {
        if configuration.productIDs.isEmpty {
            return loadPreviewEntitlement(for: userID)
        }

        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result),
                  configuration.productIDs.contains(transaction.productID) else {
                continue
            }

            return SubscriptionEntitlementEntity(
                userID: userID,
                productID: transaction.productID,
                status: transaction.revocationDate == nil ? .active : .expired,
                expiresAt: transaction.expirationDate
            )
        }

        return nil
    }

    private func savePreviewEntitlement(_ entitlement: SubscriptionEntitlementEntity) {
        defaults.set(entitlement.productID, forKey: "vitalphase.entitlement.productID")
        defaults.set(entitlement.status.rawValue, forKey: "vitalphase.entitlement.status")
        defaults.set(entitlement.expiresAt, forKey: "vitalphase.entitlement.expiresAt")
        defaults.set(entitlement.userID, forKey: "vitalphase.currentUserID")
    }

    private func loadPreviewEntitlement(for userID: String) -> SubscriptionEntitlementEntity? {
        guard defaults.string(forKey: "vitalphase.currentUserID") == userID,
              let productID = defaults.string(forKey: "vitalphase.entitlement.productID"),
              let statusRaw = defaults.string(forKey: "vitalphase.entitlement.status"),
              let status = SubscriptionStatus(rawValue: statusRaw) else {
            return nil
        }
        return SubscriptionEntitlementEntity(
            userID: userID,
            productID: productID,
            status: status,
            expiresAt: defaults.object(forKey: "vitalphase.entitlement.expiresAt") as? Date
        )
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw VitalPhaseError.purchaseUnavailable
        case .verified(let transaction):
            return transaction
        }
    }
}

@MainActor
struct LocalReminderService: ReminderService {
    func requestPermission() async throws -> Bool {
        try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
    }

    func scheduleDailyReminder(hour: Int, minute: Int) async throws {
        let granted = try await requestPermission()
        guard granted else { throw VitalPhaseError.notificationDenied }

        let content = UNMutableNotificationContent()
        content.title = "Dein Check-in"
        content.body = "Zeit fuer deinen kurzen Check-in. Ein paar Sekunden reichen."
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "vitalphase.dailyReminder", content: content, trigger: trigger)
        try await UNUserNotificationCenter.current().add(request)
    }

    func cancelReminder() async {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["vitalphase.dailyReminder"])
    }
}

@MainActor
final class SupabaseSyncService: SyncService {
    let configuration: AppConfiguration
    private let context: ModelContext
    private let urlSession: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder
    private var sessionProvider: () -> AppSession? = { nil }

    init(configuration: AppConfiguration, context: ModelContext, urlSession: URLSession = .shared) {
        self.configuration = configuration
        self.context = context
        self.urlSession = urlSession

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom(SupabaseDateCoder.decode)
        self.decoder = decoder

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom(SupabaseDateCoder.encode)
        self.encoder = encoder
    }

    func setSessionProvider(_ provider: @escaping () -> AppSession?) {
        sessionProvider = provider
    }

    func syncAllIfPossible(userID: String) async -> String {
        guard configuration.hasSupabaseCredentials else {
            return "Der Datenabgleich ist noch nicht eingerichtet."
        }

        guard let session = sessionProvider(), session.userID == userID else {
            return "Melde dich an, damit deine Daten auf allen Geraeten aktuell bleiben."
        }

        do {
            try await sync(session: session)
            return "Deine Daten wurden abgeglichen."
        } catch {
            return "Deine Daten konnten gerade nicht abgeglichen werden: \(error.localizedDescription)"
        }
    }

    private func sync(session: AppSession) async throws {
        let userID = session.userID
        var local = try loadLocalState(userID: userID)
        let remote = try await fetchRemoteState(userID: userID, accessToken: session.accessToken)
        var upload = PendingSyncUpload()

        apply(remoteTombstones: remote.tombstones, to: &local)

        reconcileUserProfile(local: &local, remote: remote.userProfile, upload: &upload)
        reconcileDailyLogs(local: &local, remote: remote.dailyLogs, upload: &upload)
        reconcileMealEntries(local: &local, remote: remote.mealEntries, tombstones: local.tombstones, upload: &upload)
        reconcileSymptomEntries(local: &local, remote: remote.symptomEntries, upload: &upload)
        reconcileSupplementEntries(local: &local, remote: remote.supplementEntries, upload: &upload)
        reconcileReminderPreferences(local: &local, remote: remote.reminderPreferences, upload: &upload)
        reconcileEntitlement(local: &local, remote: remote.entitlement, upload: &upload)

        upload.tombstones = local.tombstones.values.map(SyncTombstoneRecord.init)

        if context.hasChanges {
            try context.save()
        }

        try await push(upload: upload, accessToken: session.accessToken, userID: userID)
    }

    private func loadLocalState(userID: String) throws -> LocalSyncState {
        let profile = try context.fetch(FetchDescriptor<UserProfileEntity>(
            predicate: #Predicate { $0.id == userID }
        )).first

        let dailyLogs = try context.fetch(FetchDescriptor<DailyLogEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))

        let mealEntries = try context.fetch(FetchDescriptor<MealEntryEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))

        let symptomEntries = try context.fetch(FetchDescriptor<SymptomEntryEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))

        let supplementEntries = try context.fetch(FetchDescriptor<SupplementEntryEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))

        let reminderPreferences = try context.fetch(FetchDescriptor<ReminderPreferenceEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))

        let entitlement = try context.fetch(FetchDescriptor<SubscriptionEntitlementEntity>(
            predicate: #Predicate { $0.userID == userID }
        )).first

        let tombstones = try context.fetch(FetchDescriptor<SyncTombstoneEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))

        return LocalSyncState(
            userProfile: profile,
            dailyLogs: Dictionary(uniqueKeysWithValues: dailyLogs.map { ($0.id, $0) }),
            mealEntries: Dictionary(uniqueKeysWithValues: mealEntries.map { ($0.id, $0) }),
            symptomEntries: Dictionary(uniqueKeysWithValues: symptomEntries.map { ($0.id, $0) }),
            supplementEntries: Dictionary(uniqueKeysWithValues: supplementEntries.map { ($0.id, $0) }),
            reminderPreferences: Dictionary(uniqueKeysWithValues: reminderPreferences.map { ($0.id, $0) }),
            entitlement: entitlement,
            tombstones: Dictionary(uniqueKeysWithValues: tombstones.map { ($0.id, $0) })
        )
    }

    private func fetchRemoteState(userID: String, accessToken: String) async throws -> RemoteSyncState {
        async let profiles: [SyncUserProfileRecord] = fetchRecords(
            table: "user_profiles",
            queryItems: [URLQueryItem(name: "id", value: "eq.\(userID)"), URLQueryItem(name: "select", value: "*")],
            accessToken: accessToken
        )
        async let dailyLogs: [SyncDailyLogRecord] = fetchRecords(
            table: "daily_logs",
            queryItems: [URLQueryItem(name: "user_id", value: "eq.\(userID)"), URLQueryItem(name: "select", value: "*")],
            accessToken: accessToken
        )
        async let mealEntries: [SyncMealEntryRecord] = fetchRecords(
            table: "meal_entries",
            queryItems: [URLQueryItem(name: "user_id", value: "eq.\(userID)"), URLQueryItem(name: "select", value: "*")],
            accessToken: accessToken
        )
        async let symptomEntries: [SyncSymptomEntryRecord] = fetchRecords(
            table: "symptom_entries",
            queryItems: [URLQueryItem(name: "user_id", value: "eq.\(userID)"), URLQueryItem(name: "select", value: "*")],
            accessToken: accessToken
        )
        async let supplementEntries: [SyncSupplementEntryRecord] = fetchRecords(
            table: "supplement_entries",
            queryItems: [URLQueryItem(name: "user_id", value: "eq.\(userID)"), URLQueryItem(name: "select", value: "*")],
            accessToken: accessToken
        )
        async let reminderPreferences: [SyncReminderPreferenceRecord] = fetchRecords(
            table: "reminder_preferences",
            queryItems: [URLQueryItem(name: "user_id", value: "eq.\(userID)"), URLQueryItem(name: "select", value: "*")],
            accessToken: accessToken
        )
        async let entitlements: [SyncSubscriptionEntitlementRecord] = fetchRecords(
            table: "subscription_entitlements",
            queryItems: [URLQueryItem(name: "user_id", value: "eq.\(userID)"), URLQueryItem(name: "select", value: "*")],
            accessToken: accessToken
        )
        async let tombstones: [SyncTombstoneRecord] = fetchRecords(
            table: "sync_tombstones",
            queryItems: [URLQueryItem(name: "user_id", value: "eq.\(userID)"), URLQueryItem(name: "select", value: "*")],
            accessToken: accessToken
        )

        return try await RemoteSyncState(
            userProfile: profiles.first,
            dailyLogs: Dictionary(uniqueKeysWithValues: dailyLogs.map { ($0.id, $0) }),
            mealEntries: Dictionary(uniqueKeysWithValues: mealEntries.map { ($0.id, $0) }),
            symptomEntries: Dictionary(uniqueKeysWithValues: symptomEntries.map { ($0.id, $0) }),
            supplementEntries: Dictionary(uniqueKeysWithValues: supplementEntries.map { ($0.id, $0) }),
            reminderPreferences: Dictionary(uniqueKeysWithValues: reminderPreferences.map { ($0.id, $0) }),
            entitlement: entitlements.first,
            tombstones: Dictionary(uniqueKeysWithValues: tombstones.map { ($0.id, $0) })
        )
    }

    private func apply(remoteTombstones: [String: SyncTombstoneRecord], to local: inout LocalSyncState) {
        for tombstone in remoteTombstones.values {
            if let localTombstone = local.tombstones[tombstone.id] {
                if tombstone.deletedAt > localTombstone.deletedAt {
                    localTombstone.deletedAt = tombstone.deletedAt
                }
            } else {
                let created = SyncTombstoneEntity(
                    id: tombstone.id,
                    tableName: tombstone.tableName,
                    recordID: tombstone.recordID,
                    userID: tombstone.userID,
                    deletedAt: tombstone.deletedAt
                )
                context.insert(created)
                local.tombstones[tombstone.id] = created
            }

            guard tombstone.tableName == "meal_entries",
                  let localMeal = local.mealEntries[tombstone.recordID],
                  tombstone.deletedAt >= localMeal.updatedAt else {
                continue
            }

            context.delete(localMeal)
            local.mealEntries.removeValue(forKey: tombstone.recordID)
        }
    }

    private func reconcileUserProfile(local: inout LocalSyncState, remote: SyncUserProfileRecord?, upload: inout PendingSyncUpload) {
        switch (local.userProfile, remote) {
        case (let localProfile?, let remoteProfile?):
            if remoteProfile.updatedAt > localProfile.updatedAt {
                apply(remoteProfile, to: localProfile)
            } else if localProfile.updatedAt > remoteProfile.updatedAt {
                upload.userProfile = SyncUserProfileRecord(localProfile)
            }
        case (let localProfile?, nil):
            upload.userProfile = SyncUserProfileRecord(localProfile)
        case (nil, let remoteProfile?):
            let created = UserProfileEntity(
                id: remoteProfile.id,
                displayName: remoteProfile.displayName,
                email: remoteProfile.email,
                authProviders: remoteProfile.authProviders,
                menopausePhase: MenopausePhase(rawValue: remoteProfile.menopausePhaseRaw) ?? .periEarly,
                createdAt: remoteProfile.createdAt,
                updatedAt: remoteProfile.updatedAt
            )
            context.insert(created)
            local.userProfile = created
        case (nil, nil):
            break
        }
    }

    private func reconcileDailyLogs(local: inout LocalSyncState, remote: [String: SyncDailyLogRecord], upload: inout PendingSyncUpload) {
        for record in remote.values {
            if let localLog = local.dailyLogs[record.id] {
                if record.updatedAt > localLog.updatedAt {
                    apply(record, to: localLog)
                } else if localLog.updatedAt > record.updatedAt {
                    upload.dailyLogs.append(SyncDailyLogRecord(localLog))
                }
            } else {
                let created = DailyLogEntity(
                    id: record.id,
                    userID: record.userID,
                    localDate: record.localDate,
                    calorieTarget: record.calorieTarget,
                    notes: record.notes,
                    updatedAt: record.updatedAt
                )
                context.insert(created)
                local.dailyLogs[record.id] = created
            }
        }

        for log in local.dailyLogs.values where remote[log.id] == nil {
            upload.dailyLogs.append(SyncDailyLogRecord(log))
        }
    }

    private func reconcileMealEntries(
        local: inout LocalSyncState,
        remote: [String: SyncMealEntryRecord],
        tombstones: [String: SyncTombstoneEntity],
        upload: inout PendingSyncUpload
    ) {
        for record in remote.values {
            let tombstoneID = "meal_entries:\(record.id)"
            if let tombstone = tombstones[tombstoneID], tombstone.deletedAt >= record.updatedAt {
                continue
            }

            if let localMeal = local.mealEntries[record.id] {
                if record.updatedAt > localMeal.updatedAt {
                    apply(record, to: localMeal)
                } else if localMeal.updatedAt > record.updatedAt {
                    upload.mealEntries.append(SyncMealEntryRecord(localMeal))
                }
            } else {
                let created = MealEntryEntity(
                    id: record.id,
                    userID: record.userID,
                    dailyLogID: record.dailyLogID,
                    localDate: record.localDate,
                    mealType: MealType(rawValue: record.mealTypeRaw) ?? .snacks,
                    foodSource: FoodSource(rawValue: record.foodSourceRaw) ?? .seed,
                    foodName: record.foodName,
                    servings: record.servings,
                    calories: record.calories,
                    protein: record.protein,
                    carbs: record.carbs,
                    fat: record.fat,
                    fiber: record.fiber,
                    calcium: record.calcium,
                    vitaminD: record.vitaminD,
                    isPhyto: record.isPhyto,
                    symbol: record.symbol,
                    tags: record.tags,
                    benefit: record.benefit,
                    createdAt: record.createdAt,
                    updatedAt: record.updatedAt
                )
                context.insert(created)
                local.mealEntries[record.id] = created
            }
        }

        for meal in local.mealEntries.values {
            let tombstoneID = "meal_entries:\(meal.id)"
            guard tombstones[tombstoneID] == nil, remote[meal.id] == nil else { continue }
            upload.mealEntries.append(SyncMealEntryRecord(meal))
        }
    }

    private func reconcileSymptomEntries(local: inout LocalSyncState, remote: [String: SyncSymptomEntryRecord], upload: inout PendingSyncUpload) {
        for record in remote.values {
            if let localEntry = local.symptomEntries[record.id] {
                if record.updatedAt > localEntry.updatedAt {
                    apply(record, to: localEntry)
                } else if localEntry.updatedAt > record.updatedAt {
                    upload.symptomEntries.append(SyncSymptomEntryRecord(localEntry))
                }
            } else {
                let created = SymptomEntryEntity(
                    id: record.id,
                    userID: record.userID,
                    dailyLogID: record.dailyLogID,
                    localDate: record.localDate,
                    type: SymptomType(rawValue: record.typeRaw) ?? .mood,
                    severity: record.severity,
                    value: record.value,
                    timestamp: record.timestamp,
                    updatedAt: record.updatedAt
                )
                context.insert(created)
                local.symptomEntries[record.id] = created
            }
        }

        for entry in local.symptomEntries.values where remote[entry.id] == nil {
            upload.symptomEntries.append(SyncSymptomEntryRecord(entry))
        }
    }

    private func reconcileSupplementEntries(local: inout LocalSyncState, remote: [String: SyncSupplementEntryRecord], upload: inout PendingSyncUpload) {
        for record in remote.values {
            if let localEntry = local.supplementEntries[record.id] {
                if record.updatedAt > localEntry.updatedAt {
                    apply(record, to: localEntry)
                } else if localEntry.updatedAt > record.updatedAt {
                    upload.supplementEntries.append(SyncSupplementEntryRecord(localEntry))
                }
            } else {
                let created = SupplementEntryEntity(
                    id: record.id,
                    userID: record.userID,
                    dailyLogID: record.dailyLogID,
                    localDate: record.localDate,
                    supplementKey: record.supplementKey,
                    taken: record.taken,
                    timestamp: record.timestamp,
                    updatedAt: record.updatedAt
                )
                context.insert(created)
                local.supplementEntries[record.id] = created
            }
        }

        for entry in local.supplementEntries.values where remote[entry.id] == nil {
            upload.supplementEntries.append(SyncSupplementEntryRecord(entry))
        }
    }

    private func reconcileReminderPreferences(local: inout LocalSyncState, remote: [String: SyncReminderPreferenceRecord], upload: inout PendingSyncUpload) {
        for record in remote.values {
            if let localReminder = local.reminderPreferences[record.id] {
                if record.updatedAt > localReminder.updatedAt {
                    apply(record, to: localReminder)
                } else if localReminder.updatedAt > record.updatedAt {
                    upload.reminderPreferences.append(SyncReminderPreferenceRecord(localReminder))
                }
            } else {
                let created = ReminderPreferenceEntity(
                    id: record.id,
                    userID: record.userID,
                    enabled: record.enabled,
                    localHour: record.localHour,
                    localMinute: record.localMinute,
                    updatedAt: record.updatedAt
                )
                context.insert(created)
                local.reminderPreferences[record.id] = created
            }
        }

        for reminder in local.reminderPreferences.values where remote[reminder.id] == nil {
            upload.reminderPreferences.append(SyncReminderPreferenceRecord(reminder))
        }
    }

    private func reconcileEntitlement(local: inout LocalSyncState, remote: SyncSubscriptionEntitlementRecord?, upload: inout PendingSyncUpload) {
        switch (local.entitlement, remote) {
        case (let localEntitlement?, let remoteEntitlement?):
            if remoteEntitlement.updatedAt > localEntitlement.updatedAt {
                apply(remoteEntitlement, to: localEntitlement)
            } else if localEntitlement.updatedAt > remoteEntitlement.updatedAt {
                upload.entitlement = SyncSubscriptionEntitlementRecord(localEntitlement)
            }
        case (let localEntitlement?, nil):
            upload.entitlement = SyncSubscriptionEntitlementRecord(localEntitlement)
        case (nil, let remoteEntitlement?):
            let created = SubscriptionEntitlementEntity(
                userID: remoteEntitlement.userID,
                productID: remoteEntitlement.productID,
                status: SubscriptionStatus(rawValue: remoteEntitlement.statusRaw) ?? .inactive,
                expiresAt: remoteEntitlement.expiresAt,
                updatedAt: remoteEntitlement.updatedAt
            )
            context.insert(created)
            local.entitlement = created
        case (nil, nil):
            break
        }
    }

    private func push(upload: PendingSyncUpload, accessToken: String, userID: String) async throws {
        try await upsertRecords(
            table: "sync_tombstones",
            records: upload.tombstones,
            accessToken: accessToken,
            onConflict: ["id"]
        )

        for tombstone in upload.tombstones where tombstone.tableName == "meal_entries" {
            try await deleteRecord(
                table: "meal_entries",
                filters: [
                    URLQueryItem(name: "id", value: "eq.\(tombstone.recordID)"),
                    URLQueryItem(name: "user_id", value: "eq.\(userID)")
                ],
                accessToken: accessToken
            )
        }

        if let userProfile = upload.userProfile {
            try await upsertRecords(
                table: "user_profiles",
                records: [userProfile],
                accessToken: accessToken,
                onConflict: ["id"]
            )
        }

        try await upsertRecords(table: "daily_logs", records: upload.dailyLogs, accessToken: accessToken, onConflict: ["id"])
        try await upsertRecords(table: "meal_entries", records: upload.mealEntries, accessToken: accessToken, onConflict: ["id"])
        try await upsertRecords(table: "symptom_entries", records: upload.symptomEntries, accessToken: accessToken, onConflict: ["id"])
        try await upsertRecords(table: "supplement_entries", records: upload.supplementEntries, accessToken: accessToken, onConflict: ["id"])
        try await upsertRecords(table: "reminder_preferences", records: upload.reminderPreferences, accessToken: accessToken, onConflict: ["id"])

        if let entitlement = upload.entitlement {
            try await upsertRecords(
                table: "subscription_entitlements",
                records: [entitlement],
                accessToken: accessToken,
                onConflict: ["user_id"]
            )
        }
    }

    private func fetchRecords<Response: Decodable>(
        table: String,
        queryItems: [URLQueryItem],
        accessToken: String
    ) async throws -> [Response] {
        let request = try makeRESTRequest(
            url: restEndpoint(table: table, queryItems: queryItems),
            method: "GET",
            accessToken: accessToken
        )
        let data = try await perform(request)
        return try decoder.decode([Response].self, from: data)
    }

    private func upsertRecords<Record: Encodable>(
        table: String,
        records: [Record],
        accessToken: String,
        onConflict: [String]
    ) async throws {
        guard !records.isEmpty else { return }
        let request = try makeRESTRequest(
            url: restEndpoint(
                table: table,
                queryItems: [URLQueryItem(name: "on_conflict", value: onConflict.joined(separator: ","))]
            ),
            method: "POST",
            accessToken: accessToken,
            prefer: ["resolution=merge-duplicates", "return=minimal"],
            body: try encoder.encode(records)
        )
        _ = try await perform(request)
    }

    private func deleteRecord(
        table: String,
        filters: [URLQueryItem],
        accessToken: String
    ) async throws {
        let request = try makeRESTRequest(
            url: restEndpoint(table: table, queryItems: filters),
            method: "DELETE",
            accessToken: accessToken,
            prefer: ["return=minimal"]
        )
        _ = try await perform(request)
    }

    private func restEndpoint(table: String, queryItems: [URLQueryItem] = []) throws -> URL {
        guard let baseURL = configuration.supabaseURL else {
            throw VitalPhaseError.configurationMissing("Die Datenverbindung fehlt.")
        }

        var components = URLComponents(url: baseURL.appending(path: "rest/v1/\(table)"), resolvingAgainstBaseURL: false)
        components?.queryItems = queryItems

        guard let url = components?.url else {
            throw VitalPhaseError.configurationMissing("Die Datenverbindung konnte nicht aufgebaut werden.")
        }
        return url
    }

    private func makeRESTRequest(
        url: URL,
        method: String,
        accessToken: String,
        prefer: [String] = [],
        body: Data? = nil
    ) throws -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(configuration.supabaseAnonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if !prefer.isEmpty {
            request.setValue(prefer.joined(separator: ","), forHTTPHeaderField: "Prefer")
        }
        request.httpBody = body
        return request
    }

    private func perform(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw VitalPhaseError.authFailed
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            if let apiError = try? decoder.decode(SupabaseErrorResponse.self, from: data) {
                let message = apiError.errorDescription ?? apiError.message ?? apiError.msg ?? apiError.error
                throw VitalPhaseError.authMessage(message ?? "Der Anmeldedienst hat die Anfrage abgelehnt.")
            }
            throw VitalPhaseError.authMessage("Der Anmeldedienst antwortete mit Status \(httpResponse.statusCode).")
        }

        return data
    }

    private func apply(_ record: SyncUserProfileRecord, to entity: UserProfileEntity) {
        entity.displayName = record.displayName
        entity.email = record.email
        entity.authProviders = record.authProviders
        entity.menopausePhase = MenopausePhase(rawValue: record.menopausePhaseRaw) ?? .periEarly
        entity.createdAt = record.createdAt
        entity.updatedAt = record.updatedAt
    }

    private func apply(_ record: SyncDailyLogRecord, to entity: DailyLogEntity) {
        entity.userID = record.userID
        entity.localDate = record.localDate
        entity.calorieTarget = record.calorieTarget
        entity.notes = record.notes
        entity.updatedAt = record.updatedAt
    }

    private func apply(_ record: SyncMealEntryRecord, to entity: MealEntryEntity) {
        entity.userID = record.userID
        entity.dailyLogID = record.dailyLogID
        entity.localDate = record.localDate
        entity.mealTypeRaw = record.mealTypeRaw
        entity.foodSourceRaw = record.foodSourceRaw
        entity.foodName = record.foodName
        entity.servings = record.servings
        entity.calories = record.calories
        entity.protein = record.protein
        entity.carbs = record.carbs
        entity.fat = record.fat
        entity.fiber = record.fiber
        entity.calcium = record.calcium
        entity.vitaminD = record.vitaminD
        entity.isPhyto = record.isPhyto
        entity.symbol = record.symbol
        entity.tags = record.tags
        entity.benefit = record.benefit
        entity.createdAt = record.createdAt
        entity.updatedAt = record.updatedAt
    }

    private func apply(_ record: SyncSymptomEntryRecord, to entity: SymptomEntryEntity) {
        entity.userID = record.userID
        entity.dailyLogID = record.dailyLogID
        entity.localDate = record.localDate
        entity.typeRaw = record.typeRaw
        entity.severity = record.severity
        entity.value = record.value
        entity.timestamp = record.timestamp
        entity.updatedAt = record.updatedAt
    }

    private func apply(_ record: SyncSupplementEntryRecord, to entity: SupplementEntryEntity) {
        entity.userID = record.userID
        entity.dailyLogID = record.dailyLogID
        entity.localDate = record.localDate
        entity.supplementKey = record.supplementKey
        entity.taken = record.taken
        entity.timestamp = record.timestamp
        entity.updatedAt = record.updatedAt
    }

    private func apply(_ record: SyncReminderPreferenceRecord, to entity: ReminderPreferenceEntity) {
        entity.userID = record.userID
        entity.enabled = record.enabled
        entity.localHour = record.localHour
        entity.localMinute = record.localMinute
        entity.updatedAt = record.updatedAt
    }

    private func apply(_ record: SyncSubscriptionEntitlementRecord, to entity: SubscriptionEntitlementEntity) {
        entity.productID = record.productID
        entity.statusRaw = record.statusRaw
        entity.expiresAt = record.expiresAt
        entity.updatedAt = record.updatedAt
    }
}

private struct LocalSyncState {
    var userProfile: UserProfileEntity?
    var dailyLogs: [String: DailyLogEntity]
    var mealEntries: [String: MealEntryEntity]
    var symptomEntries: [String: SymptomEntryEntity]
    var supplementEntries: [String: SupplementEntryEntity]
    var reminderPreferences: [String: ReminderPreferenceEntity]
    var entitlement: SubscriptionEntitlementEntity?
    var tombstones: [String: SyncTombstoneEntity]
}

private struct RemoteSyncState {
    let userProfile: SyncUserProfileRecord?
    let dailyLogs: [String: SyncDailyLogRecord]
    let mealEntries: [String: SyncMealEntryRecord]
    let symptomEntries: [String: SyncSymptomEntryRecord]
    let supplementEntries: [String: SyncSupplementEntryRecord]
    let reminderPreferences: [String: SyncReminderPreferenceRecord]
    let entitlement: SyncSubscriptionEntitlementRecord?
    let tombstones: [String: SyncTombstoneRecord]
}

private struct PendingSyncUpload {
    var userProfile: SyncUserProfileRecord?
    var dailyLogs: [SyncDailyLogRecord] = []
    var mealEntries: [SyncMealEntryRecord] = []
    var symptomEntries: [SyncSymptomEntryRecord] = []
    var supplementEntries: [SyncSupplementEntryRecord] = []
    var reminderPreferences: [SyncReminderPreferenceRecord] = []
    var entitlement: SyncSubscriptionEntitlementRecord?
    var tombstones: [SyncTombstoneRecord] = []
}

private struct SyncUserProfileRecord: Codable, Identifiable {
    let id: String
    let displayName: String
    let email: String?
    let authProviders: [String]
    let menopausePhaseRaw: String
    let createdAt: Date
    let updatedAt: Date

    init(
        id: String,
        displayName: String,
        email: String?,
        authProviders: [String],
        menopausePhaseRaw: String,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.displayName = displayName
        self.email = email
        self.authProviders = authProviders
        self.menopausePhaseRaw = menopausePhaseRaw
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    init(_ entity: UserProfileEntity) {
        self.init(
            id: entity.id,
            displayName: entity.displayName,
            email: entity.email,
            authProviders: entity.authProviders,
            menopausePhaseRaw: entity.menopausePhaseRaw,
            createdAt: entity.createdAt,
            updatedAt: entity.updatedAt
        )
    }

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case email
        case authProviders = "auth_providers"
        case menopausePhaseRaw = "menopause_phase"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

private struct SyncDailyLogRecord: Codable, Identifiable {
    let id: String
    let userID: String
    let localDate: String
    let calorieTarget: Double
    let notes: String
    let updatedAt: Date

    init(
        id: String,
        userID: String,
        localDate: String,
        calorieTarget: Double,
        notes: String,
        updatedAt: Date
    ) {
        self.id = id
        self.userID = userID
        self.localDate = localDate
        self.calorieTarget = calorieTarget
        self.notes = notes
        self.updatedAt = updatedAt
    }

    init(_ entity: DailyLogEntity) {
        self.init(
            id: entity.id,
            userID: entity.userID,
            localDate: entity.localDate,
            calorieTarget: entity.calorieTarget,
            notes: entity.notes,
            updatedAt: entity.updatedAt
        )
    }

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case localDate = "local_date"
        case calorieTarget = "calorie_target"
        case notes
        case updatedAt = "updated_at"
    }
}

private struct SyncMealEntryRecord: Codable, Identifiable {
    let id: String
    let userID: String
    let dailyLogID: String
    let localDate: String
    let mealTypeRaw: String
    let foodSourceRaw: String
    let foodName: String
    let servings: Double
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    let fiber: Double
    let calcium: Double
    let vitaminD: Double
    let isPhyto: Bool
    let symbol: String
    let tags: [String]
    let benefit: String
    let createdAt: Date
    let updatedAt: Date

    init(
        id: String,
        userID: String,
        dailyLogID: String,
        localDate: String,
        mealTypeRaw: String,
        foodSourceRaw: String,
        foodName: String,
        servings: Double,
        calories: Double,
        protein: Double,
        carbs: Double,
        fat: Double,
        fiber: Double,
        calcium: Double,
        vitaminD: Double,
        isPhyto: Bool,
        symbol: String,
        tags: [String],
        benefit: String,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.userID = userID
        self.dailyLogID = dailyLogID
        self.localDate = localDate
        self.mealTypeRaw = mealTypeRaw
        self.foodSourceRaw = foodSourceRaw
        self.foodName = foodName
        self.servings = servings
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.fiber = fiber
        self.calcium = calcium
        self.vitaminD = vitaminD
        self.isPhyto = isPhyto
        self.symbol = symbol
        self.tags = tags
        self.benefit = benefit
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    init(_ entity: MealEntryEntity) {
        self.init(
            id: entity.id,
            userID: entity.userID,
            dailyLogID: entity.dailyLogID,
            localDate: entity.localDate,
            mealTypeRaw: entity.mealTypeRaw,
            foodSourceRaw: entity.foodSourceRaw,
            foodName: entity.foodName,
            servings: entity.servings,
            calories: entity.calories,
            protein: entity.protein,
            carbs: entity.carbs,
            fat: entity.fat,
            fiber: entity.fiber,
            calcium: entity.calcium,
            vitaminD: entity.vitaminD,
            isPhyto: entity.isPhyto,
            symbol: entity.symbol,
            tags: entity.tags,
            benefit: entity.benefit,
            createdAt: entity.createdAt,
            updatedAt: entity.updatedAt
        )
    }

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case dailyLogID = "daily_log_id"
        case localDate = "local_date"
        case mealTypeRaw = "meal_type"
        case foodSourceRaw = "food_source"
        case foodName = "food_name"
        case servings
        case calories
        case protein
        case carbs
        case fat
        case fiber
        case calcium
        case vitaminD = "vitamin_d"
        case isPhyto = "is_phyto"
        case symbol
        case tags
        case benefit
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

private struct SyncSymptomEntryRecord: Codable, Identifiable {
    let id: String
    let userID: String
    let dailyLogID: String
    let localDate: String
    let typeRaw: String
    let severity: Double
    let value: Double
    let timestamp: Date
    let updatedAt: Date

    init(
        id: String,
        userID: String,
        dailyLogID: String,
        localDate: String,
        typeRaw: String,
        severity: Double,
        value: Double,
        timestamp: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.userID = userID
        self.dailyLogID = dailyLogID
        self.localDate = localDate
        self.typeRaw = typeRaw
        self.severity = severity
        self.value = value
        self.timestamp = timestamp
        self.updatedAt = updatedAt
    }

    init(_ entity: SymptomEntryEntity) {
        self.init(
            id: entity.id,
            userID: entity.userID,
            dailyLogID: entity.dailyLogID,
            localDate: entity.localDate,
            typeRaw: entity.typeRaw,
            severity: entity.severity,
            value: entity.value,
            timestamp: entity.timestamp,
            updatedAt: entity.updatedAt
        )
    }

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case dailyLogID = "daily_log_id"
        case localDate = "local_date"
        case typeRaw = "type"
        case severity
        case value
        case timestamp
        case updatedAt = "updated_at"
    }
}

private struct SyncSupplementEntryRecord: Codable, Identifiable {
    let id: String
    let userID: String
    let dailyLogID: String
    let localDate: String
    let supplementKey: String
    let taken: Bool
    let timestamp: Date
    let updatedAt: Date

    init(
        id: String,
        userID: String,
        dailyLogID: String,
        localDate: String,
        supplementKey: String,
        taken: Bool,
        timestamp: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.userID = userID
        self.dailyLogID = dailyLogID
        self.localDate = localDate
        self.supplementKey = supplementKey
        self.taken = taken
        self.timestamp = timestamp
        self.updatedAt = updatedAt
    }

    init(_ entity: SupplementEntryEntity) {
        self.init(
            id: entity.id,
            userID: entity.userID,
            dailyLogID: entity.dailyLogID,
            localDate: entity.localDate,
            supplementKey: entity.supplementKey,
            taken: entity.taken,
            timestamp: entity.timestamp,
            updatedAt: entity.updatedAt
        )
    }

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case dailyLogID = "daily_log_id"
        case localDate = "local_date"
        case supplementKey = "supplement_key"
        case taken
        case timestamp
        case updatedAt = "updated_at"
    }
}

private struct SyncReminderPreferenceRecord: Codable, Identifiable {
    let id: String
    let userID: String
    let enabled: Bool
    let localHour: Int
    let localMinute: Int
    let updatedAt: Date

    init(
        id: String,
        userID: String,
        enabled: Bool,
        localHour: Int,
        localMinute: Int,
        updatedAt: Date
    ) {
        self.id = id
        self.userID = userID
        self.enabled = enabled
        self.localHour = localHour
        self.localMinute = localMinute
        self.updatedAt = updatedAt
    }

    init(_ entity: ReminderPreferenceEntity) {
        self.init(
            id: entity.id,
            userID: entity.userID,
            enabled: entity.enabled,
            localHour: entity.localHour,
            localMinute: entity.localMinute,
            updatedAt: entity.updatedAt
        )
    }

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case enabled
        case localHour = "local_hour"
        case localMinute = "local_minute"
        case updatedAt = "updated_at"
    }
}

private struct SyncSubscriptionEntitlementRecord: Codable {
    let userID: String
    let productID: String
    let statusRaw: String
    let expiresAt: Date?
    let updatedAt: Date

    init(
        userID: String,
        productID: String,
        statusRaw: String,
        expiresAt: Date?,
        updatedAt: Date
    ) {
        self.userID = userID
        self.productID = productID
        self.statusRaw = statusRaw
        self.expiresAt = expiresAt
        self.updatedAt = updatedAt
    }

    init(_ entity: SubscriptionEntitlementEntity) {
        self.init(
            userID: entity.userID,
            productID: entity.productID,
            statusRaw: entity.statusRaw,
            expiresAt: entity.expiresAt,
            updatedAt: entity.updatedAt
        )
    }

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case productID = "product_id"
        case statusRaw = "status"
        case expiresAt = "expires_at"
        case updatedAt = "updated_at"
    }
}

private struct SyncTombstoneRecord: Codable, Identifiable {
    let id: String
    let tableName: String
    let recordID: String
    let userID: String
    let deletedAt: Date

    init(
        id: String,
        tableName: String,
        recordID: String,
        userID: String,
        deletedAt: Date
    ) {
        self.id = id
        self.tableName = tableName
        self.recordID = recordID
        self.userID = userID
        self.deletedAt = deletedAt
    }

    init(_ entity: SyncTombstoneEntity) {
        self.init(
            id: entity.id,
            tableName: entity.tableName,
            recordID: entity.recordID,
            userID: entity.userID,
            deletedAt: entity.deletedAt
        )
    }

    enum CodingKeys: String, CodingKey {
        case id
        case tableName = "table_name"
        case recordID = "record_id"
        case userID = "user_id"
        case deletedAt = "deleted_at"
    }
}

private struct AppleAuthorizationResult {
    let idToken: String
    let rawNonce: String
    let displayName: String?
    let email: String?
}

private struct MagicLinkRequest: Encodable {
    let email: String
    let createUser: Bool
    let emailRedirectTo: String

    enum CodingKeys: String, CodingKey {
        case email
        case createUser = "create_user"
        case emailRedirectTo = "email_redirect_to"
    }
}

private struct RefreshTokenRequest: Encodable {
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case refreshToken = "refresh_token"
    }
}

private struct AppleTokenExchangeRequest: Encodable {
    let provider: String
    let idToken: String
    let nonce: String

    enum CodingKeys: String, CodingKey {
        case provider
        case idToken = "id_token"
        case nonce
    }
}

private struct EmptyRequest: Encodable {}

private struct SupabaseSessionResponse: Decodable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Int
    let user: SupabaseUserResponse?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case user
    }
}

private struct SupabaseUserResponse: Decodable {
    let id: String
    let email: String?
    let userMetadata: SupabaseUserMetadata?
    let appMetadata: SupabaseAppMetadata?

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case userMetadata = "user_metadata"
        case appMetadata = "app_metadata"
    }
}

private struct SupabaseUserMetadata: Decodable {
    let fullName: String?
    let name: String?
    let displayName: String?
    let preferredUsername: String?

    enum CodingKeys: String, CodingKey {
        case fullName = "full_name"
        case name
        case displayName = "display_name"
        case preferredUsername = "preferred_username"
    }
}

private struct SupabaseAppMetadata: Decodable {
    let provider: String?
    let providers: [String]?
}

private struct SupabaseErrorResponse: Decodable {
    let error: String?
    let errorDescription: String?
    let message: String?
    let msg: String?

    enum CodingKeys: String, CodingKey {
        case error
        case errorDescription = "error_description"
        case message
        case msg
    }
}

private enum SupabaseDateCoder {
    static func decode(_ decoder: Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(String.self)
        if let parsed = formatter(fractionalSeconds: true).date(from: value) ?? formatter(fractionalSeconds: false).date(from: value) {
            return parsed
        }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Ungueltiges Datum.")
    }

    static func encode(_ date: Date, to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(formatter(fractionalSeconds: true).string(from: date))
    }

    private static func formatter(fractionalSeconds: Bool) -> ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = fractionalSeconds ? [.withInternetDateTime, .withFractionalSeconds] : [.withInternetDateTime]
        return formatter
    }
}

private struct KeychainSessionStore {
    private let service = "com.vitalphase.auth"
    private let account = "session"

    func save(_ session: AppSession) throws {
        let data = try JSONEncoder().encode(session)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let update: [String: Any] = [
            kSecValueData as String: data
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw VitalPhaseError.authFailed
            }
            return
        }

        guard updateStatus == errSecSuccess else {
            throw VitalPhaseError.authFailed
        }
    }

    func load() throws -> AppSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess, let data = item as? Data else {
            throw VitalPhaseError.authFailed
        }

        return try JSONDecoder().decode(AppSession.self, from: data)
    }

    func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

private struct KeychainValueStore {
    private let service: String
    private let account: String

    init(service: String, account: String) {
        self.service = service
        self.account = account
    }

    func save(_ value: String) throws {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let update: [String: Any] = [kSecValueData as String: data]
        let updateStatus = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw VitalPhaseError.authFailed
            }
            return
        }

        guard updateStatus == errSecSuccess else {
            throw VitalPhaseError.authFailed
        }
    }

    func load() throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess, let data = item as? Data, let value = String(data: data, encoding: .utf8) else {
            throw VitalPhaseError.authFailed
        }

        return value
    }

    func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

private enum NonceGenerator {
    static func random(length: Int = 32) -> String {
        let characters = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        return String((0..<length).compactMap { _ in
            var randomByte: UInt8 = 0
            let status = SecRandomCopyBytes(kSecRandomDefault, 1, &randomByte)
            guard status == errSecSuccess else { return characters.randomElement() }
            return characters[Int(randomByte) % characters.count]
        })
    }

    static func sha256(_ value: String) -> String {
        let inputData = Data(value.utf8)
        let hashedData = SHA256.hash(data: inputData)
        return hashedData.map { String(format: "%02x", $0) }.joined()
    }
}
