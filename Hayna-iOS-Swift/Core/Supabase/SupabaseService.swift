import Foundation
import Supabase

final class SupabaseService {
    static let shared = SupabaseService()

    let client: SupabaseClient?

    private init(configuration: AppConfiguration = .load()) {
        guard let url = configuration.supabaseURL,
              let key = configuration.supabasePublishableKey,
              !key.isEmpty else {
            client = nil
            return
        }
        client = SupabaseClient(supabaseURL: url, supabaseKey: key)
    }
}
