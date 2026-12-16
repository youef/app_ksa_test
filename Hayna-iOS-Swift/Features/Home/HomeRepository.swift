import Foundation
import Supabase

enum HomeRepositoryError: LocalizedError {
    case unavailable
    var errorDescription: String? { "تعذر الاتصال بالخدمات حالياً." }
}

struct HomeRepository {
    private let client: SupabaseClient

    init(client: SupabaseClient? = SupabaseService.shared.client) throws {
        guard let client else { throw HomeRepositoryError.unavailable }
        self.client = client
    }

    func fetchActiveAnnouncements() async throws -> [HomeAnnouncement] {
        let formatter = ISO8601DateFormatter()
        let now = formatter.string(from: Date())
        return try await client
            .from("home_announcements")
            .select("id,title,message,created_at,expires_at,image_url,action_type,action_target")
            .gt("expires_at", value: now)
            .order("created_at", ascending: false)
            .limit(5)
            .execute()
            .value
    }
}
