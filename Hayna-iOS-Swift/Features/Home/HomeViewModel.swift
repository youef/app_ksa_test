import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    private(set) var announcements: [HomeAnnouncement] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            announcements = try await HomeRepository().fetchActiveAnnouncements()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
