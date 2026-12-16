import Foundation
import Observation

enum AppRoute: Equatable { case welcome, authentication, locationVerification, home }

@MainActor
@Observable
final class AppState {
    var route: AppRoute = .welcome
    var isAuthenticated = false
    var verifiedLocation: VerifiedHaynaLocation?

    var hasVerifiedLocation: Bool { verifiedLocation != nil }

    func continueFromWelcome() { route = .authentication }

    // Call only after Supabase confirms a real authenticated session.
    func didAuthenticateSuccessfully() {
        isAuthenticated = true
        route = .locationVerification
    }

    // The Home route is gated by a complete, verified Saudi location.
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
        route = .authentication
    }

    func restoreFlow() {
        route = !isAuthenticated ? .welcome : (hasVerifiedLocation ? .home : .locationVerification)
    }
}
