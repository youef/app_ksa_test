import SwiftUI

@main
struct HaynaApp: App {
    @State private var appState = AppState()
    var body: some Scene {
        WindowGroup {
            RootFlowView()
                .environment(appState)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(.light)
        }
    }
}
