import XCTest
@testable import Hayna

@MainActor
final class AppStateTests: XCTestCase {
    func testWelcomeContinuesToAuthentication() {
        let state = AppState()
        state.continueFromWelcome()
        XCTAssertEqual(state.route, .authentication)
    }

    func testAuthenticationRequiresLocationBeforeHome() {
        let state = AppState()
        state.completeAuthentication()
        XCTAssertEqual(state.route, .locationVerification)
        XCTAssertFalse(state.hasVerifiedLocation)
    }

    func testLocationCompletionOpensHomeOnlyAfterAuthentication() {
        let state = AppState()
        state.completeLocationVerification()
        XCTAssertEqual(state.route, .welcome)

        state.completeAuthentication()
        state.completeLocationVerification()
        XCTAssertEqual(state.route, .home)
    }
}
