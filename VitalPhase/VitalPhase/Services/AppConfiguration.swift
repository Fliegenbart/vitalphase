import Foundation

struct AppConfiguration {
    let supabaseURL: URL?
    let supabaseAnonKey: String
    let supabaseRedirectURL: URL?
    let accountDeletionURL: URL?
    let monthlyProductID: String
    let yearlyProductID: String

    static let current = AppConfiguration(
        supabaseURL: Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL").flatMap { value in
            guard let string = value as? String, !string.isEmpty else { return nil }
            return URL(string: string)
        },
        supabaseAnonKey: Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String ?? "",
        supabaseRedirectURL: Bundle.main.object(forInfoDictionaryKey: "SUPABASE_REDIRECT_URL").flatMap { value in
            guard let string = value as? String, !string.isEmpty else { return nil }
            return URL(string: string)
        },
        accountDeletionURL: Bundle.main.object(forInfoDictionaryKey: "ACCOUNT_DELETION_URL").flatMap { value in
            guard let string = value as? String, !string.isEmpty else { return nil }
            return URL(string: string)
        },
        monthlyProductID: Bundle.main.object(forInfoDictionaryKey: "MONTHLY_PRODUCT_ID") as? String ?? "",
        yearlyProductID: Bundle.main.object(forInfoDictionaryKey: "YEARLY_PRODUCT_ID") as? String ?? ""
    )

    var productIDs: [String] {
        [monthlyProductID, yearlyProductID].filter { !$0.isEmpty }
    }

    var hasSupabaseCredentials: Bool {
        supabaseURL != nil && !supabaseAnonKey.isEmpty
    }

    var hasSupabaseAuthConfiguration: Bool {
        hasSupabaseCredentials && supabaseRedirectURL != nil
    }

    var hasAccountDeletionConfiguration: Bool {
        accountDeletionURL != nil
    }
}
