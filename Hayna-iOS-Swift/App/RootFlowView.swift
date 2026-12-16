import SwiftUI

struct RootFlowView: View {
    @Environment(AppState.self) private var appState
    var body: some View {
        Group {
            switch appState.route {
            case .welcome: WelcomeView { appState.continueFromWelcome() }
            case .authentication: AuthenticationView()
            case .locationVerification: LocationVerificationView()
            case .home: MainTabView()
            }
        }
        .animation(.easeInOut(duration: 0.22), value: appState.route)
    }
}
