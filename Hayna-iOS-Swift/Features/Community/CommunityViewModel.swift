import Foundation
import Observation

@MainActor
@Observable
final class CommunityViewModel {
    private(set) var questions: [CommunityQuestion] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    func load(city: String, district: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            questions = try await CommunityRepository().fetchQuestions(city: city, district: district)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
