import Foundation

struct AppConfiguration {
    let supabaseURL: URL?
    let supabasePublishableKey: String?

    static func load(bundle: Bundle = .main) -> AppConfiguration {
        let urlString = bundle.object(forInfoDictionaryKey: "SUPABASE_URL") as? String
        let key = bundle.object(forInfoDictionaryKey: "SUPABASE_PUBLISHABLE_KEY") as? String
        return AppConfiguration(
            supabaseURL: urlString.flatMap(URL.init(string:)),
            supabasePublishableKey: key
        )
    }

    var isSupabaseConfigured: Bool {
        supabaseURL != nil && !(supabasePublishableKey?.isEmpty ?? true)
    }
}
