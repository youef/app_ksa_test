import Foundation

struct AppConfiguration {
    let supabaseURL: URL?
    let supabasePublishableKey: String?

    init(bundle: Bundle = .main) {
        let values = bundle.infoDictionary ?? [:]
        if let rawURL = values["SUPABASE_URL"] as? String {
            supabaseURL = URL(string: rawURL)
        } else {
            supabaseURL = nil
        }
        let key = values["SUPABASE_PUBLISHABLE_KEY"] as? String
        supabasePublishableKey = (key?.isEmpty == false) ? key : nil
    }

    var isSupabaseConfigured: Bool {
        supabaseURL != nil && supabasePublishableKey != nil
    }
}
