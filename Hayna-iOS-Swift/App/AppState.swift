import Foundation
import Observation

enum AppRoute: Equatable { case welcome, authentication, locationVerification, home }

@MainActor
@Observable
final class AppState {
    var route: AppRoute = .welcome
    var isAuthenticated = false
    var isRestoringSession = false
    var verifiedLocation: VerifiedHaynaLocation?

    var hasVerifiedLocation: Bool { verifiedLocation != nil }

    func continueFromWelcome() { route = .authentication }

    // Call only after Supabase confirms a real authenticated session.
    func didAuthenticateSuccessfully() {
        isAuthenticated = true
        verifiedLocation = nil
        route = .locationVerification
    }

    func restoreSession(using repository: AuthenticationRepository) async {
        isRestoringSession = true
        defer { isRestoringSession = false }
        if await repository.hasActiveSession() {
            isAuthenticated = true
            do {
                if let savedLocation = try await repository.fetchSavedLocation() {
                    verifiedLocation = savedLocation
                    route = .home
                } else {
                    verifiedLocation = nil
                    route = .locationVerification
                }
            } catch {
                verifiedLocation = nil
                route = .locationVerification
            }
        } else {
            isAuthenticated = false
            verifiedLocation = nil
            route = .welcome
        }
    }

    // The Home route is gated by a complete Saudi region/city/district selection.
    func completeLocationVerification(_ location: VerifiedHaynaLocation) {
        guard isAuthenticated,
              !location.region.isEmpty,
              !location.city.isEmpty,
              !location.district.isEmpty else { return }
        verifiedLocation = location
        route = .home
    }

    func signOut() {
        isAuthenticated = false
        verifiedLocation = nil
        route = .welcome
    }
}
