import Foundation

struct HomeAnnouncement: Decodable, Identifiable {
    let id: UUID
    let title: String?
    let message: String?
    let createdAt: Date
    let expiresAt: Date
    let imageURL: URL?
    let actionType: String
    let actionTarget: String?

    enum CodingKeys: String, CodingKey {
        case id, title, message
        case createdAt = "created_at"
        case expiresAt = "expires_at"
        case imageURL = "image_url"
        case actionType = "action_type"
        case actionTarget = "action_target"
    }
}
