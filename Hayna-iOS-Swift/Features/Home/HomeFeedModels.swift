import Foundation

struct HomeFeedCard: Identifiable {
    enum Kind: Equatable {
        case question
        case request
    }

    let id: UUID
    let kind: Kind
    let title: String
    let detail: String
    let category: String?
    let city: String
    let district: String?
    let createdAt: Date
    let isUrgent: Bool
    let isResolved: Bool
}

struct HomeQuestionRecord: Decodable {
    let id: UUID
    let title: String
    let body: String
    let city: String
    let district: String?
    let category: String?
    let isEmergency: Bool?
    let isToolSharing: Bool?
    let createdAt: Date
    let resolutionStatus: String?

    enum CodingKeys: String, CodingKey {
        case id, title, body, city, district, category
        case isEmergency = "is_emergency"
        case isToolSharing = "is_tool_sharing"
        case createdAt = "created_at"
        case resolutionStatus = "resolution_status"
    }
}

struct HomeRequestRecord: Decodable {
    let id: UUID
    let title: String
    let description: String
    let requestType: String
    let city: String
    let district: String?
    let status: String
    let isUrgent: Bool
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, title, description, city, district, status
        case requestType = "request_type"
        case isUrgent = "is_urgent"
        case createdAt = "created_at"
    }
}
