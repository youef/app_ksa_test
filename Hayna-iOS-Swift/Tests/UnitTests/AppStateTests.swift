import XCTest
@testable import Hayna

@MainActor
final class AppStateTests: XCTestCase {
    private let sampleLocation = VerifiedHaynaLocation(
        region: "منطقة حائل", city: "حائل", district: "حي النقرة",
        latitude: 27.5, longitude: 41.7
    )

    func testWelcomeContinuesToAuthentication() {
        let state = AppState()
        state.continueFromWelcome()
        XCTAssertEqual(state.route, .authentication)
    }

    func testAuthenticationMovesToLocationVerification() {
        let state = AppState()
        state.didAuthenticateSuccessfully()
        XCTAssertEqual(state.route, .locationVerification)
        XCTAssertFalse(state.hasVerifiedLocation)
    }

    func testHomeIsBlockedUntilAuthenticatedAndLocationIsVerified() {
        let state = AppState()
        state.completeLocationVerification(sampleLocation)
        XCTAssertEqual(state.route, .welcome)

        state.didAuthenticateSuccessfully()
        state.completeLocationVerification(sampleLocation)
        XCTAssertEqual(state.route, .home)
        XCTAssertTrue(state.hasVerifiedLocation)
    }
}
