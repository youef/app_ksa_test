import Foundation

struct AppConfiguration {
    let supabaseURL: URL?
    let supabaseAnonKey: String?

    static func load(bundle: Bundle = .main) -> AppConfiguration {
        let urlString = bundle.object(forInfoDictionaryKey: "SUPABASE_URL") as? String
        let key = bundle.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String
        return AppConfiguration(supabaseURL: urlString.flatMap(URL.init(string:)), supabaseAnonKey: key)
    }

    var isSupabaseConfigured: Bool {
        supabaseURL != nil && !(supabaseAnonKey?.isEmpty ?? true)
    }
}
