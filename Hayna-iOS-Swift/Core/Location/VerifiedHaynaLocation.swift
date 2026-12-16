import Foundation

/// A neighborhood identity confirmed against Hayna's existing location directory.
struct VerifiedHaynaLocation: Equatable {
    let region: String
    let city: String
    let district: String
    let latitude: Double?
    let longitude: Double?
}
