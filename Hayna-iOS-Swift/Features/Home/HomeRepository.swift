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

    func fetchNeighborhoodFeed(for location: VerifiedHaynaLocation, limit: Int = 20) async throws -> [HomeFeedCard] {
        let allDistricts = ["كل الأحياء", "كل أحياء المدينة", "جميع الأحياء", "الكل"]
            .contains(location.district.trimmingCharacters(in: .whitespacesAndNewlines))

        var questionsQuery = client
            .from("questions")
            .select()
            .eq("city", value: location.city)
        if !allDistricts {
            questionsQuery = questionsQuery.eq("district", value: location.district)
        }
        let questions: [HomeQuestionRecord] = try await questionsQuery
            .order("created_at", ascending: false)
            .limit(limit)
            .execute()
            .value

        var requestsQuery = client
            .from("requests")
            .select()
            .eq("city", value: location.city)
            .eq("status", value: "open")
        if !allDistricts {
            requestsQuery = requestsQuery.eq("district", value: location.district)
        }
        let requests: [HomeRequestRecord] = try await requestsQuery
            .order("created_at", ascending: false)
            .limit(limit)
            .execute()
            .value

        let questionCards = questions.map { question in
            HomeFeedCard(
                id: question.id,
                kind: .question,
                title: question.title,
                detail: question.body,
                category: question.isToolSharing == true ? "إعارة أغراض" : question.category,
                city: question.city,
                district: question.district,
                createdAt: question.createdAt,
                isUrgent: question.isEmergency ?? false,
                isResolved: ["resolved", "completed", "closed", "done"].contains((question.resolutionStatus ?? "").lowercased())
            )
        }

        let requestCards = requests.map { request in
            HomeFeedCard(
                id: request.id,
                kind: .request,
                title: request.title,
                detail: request.description,
                category: request.requestType,
                city: request.city,
                district: request.district,
                createdAt: request.createdAt,
                isUrgent: request.isUrgent,
                isResolved: ["resolved", "completed", "closed", "done"].contains(request.status.lowercased())
            )
        }

        return (questionCards + requestCards).sorted { $0.createdAt > $1.createdAt }
    }
}
