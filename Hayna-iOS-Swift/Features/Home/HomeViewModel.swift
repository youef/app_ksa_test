import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    private(set) var announcements: [HomeAnnouncement] = []
    private(set) var feedItems: [HomeFeedCard] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    func load(location: VerifiedHaynaLocation?) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let repository = try HomeRepository()
            do {
                announcements = try await repository.fetchActiveAnnouncements()
            } catch {
                errorMessage = error.localizedDescription
            }

            if let location {
                do {
                    feedItems = try await repository.fetchNeighborhoodFeed(for: location)
                } catch {
                    errorMessage = error.localizedDescription
                }
            } else {
                feedItems = []
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
