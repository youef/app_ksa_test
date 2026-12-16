import Foundation
import Observation

enum AppRoute: Equatable { case welcome, authentication, locationVerification, home }

@MainActor
@Observable
final class AppState {
    var route: AppRoute = .welcome
    var isAuthenticated = false
    var hasVerifiedLocation = false

    func continueFromWelcome() { route = .authentication }

    func completeAuthentication() {
        // Temporary navigation stub. Replace with a successful Supabase Auth response.
        isAuthenticated = true
        route = .locationVerification
    }

    func completeLocationVerification() {
        guard isAuthenticated else { return }
        hasVerifiedLocation = true
        route = .home
    }

    func signOut() {
        isAuthenticated = false
        hasVerifiedLocation = false
        route = .authentication
    }

    func restoreFlow() {
        route = !isAuthenticated ? .welcome : (hasVerifiedLocation ? .home : .locationVerification)
    }
}
