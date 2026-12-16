import Foundation

struct CommunityQuestion: Decodable, Identifiable {
    let id: UUID
    let title: String
    let body: String
    let city: String
    let district: String?
    let category: String?
    let isEmergency: Bool?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, title, body, city, district, category
        case isEmergency = "is_emergency"
        case createdAt = "created_at"
    }
}
