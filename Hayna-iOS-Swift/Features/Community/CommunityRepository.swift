import Foundation
import Supabase

struct CommunityRepository {
    private let client: SupabaseClient

    init(client: SupabaseClient? = SupabaseService.shared.client) throws {
        guard let client else { throw HomeRepositoryError.unavailable }
        self.client = client
    }

    func fetchQuestions(city: String, district: String) async throws -> [CommunityQuestion] {
        var query = client
            .from("questions")
            .select("id,title,body,city,district,category,is_emergency,created_at")
            .eq("city", value: city)
        if !district.isEmpty {
            query = query.eq("district", value: district)
        }
        return try await query
            .order("created_at", ascending: false)
            .limit(30)
            .execute()
            .value
    }
}
