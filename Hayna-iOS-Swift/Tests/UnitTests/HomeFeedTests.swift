import XCTest
@testable import Hayna

final class HomeFeedTests: XCTestCase {
    func testDistrictSearchPatternRemovesArabicNeighborhoodPrefix() {
        XCTAssertEqual(HomeRepository.districtSearchPattern(for: "حي الياسمين"), "%الياسمين%")
        XCTAssertEqual(HomeRepository.districtSearchPattern(for: "الياسمين"), "%الياسمين%")
    }

    func testDistrictSearchPatternTrimsOnlyLeadingNeighborhoodPrefix() {
        XCTAssertEqual(HomeRepository.districtSearchPattern(for: "حي النرجس شمال"), "%النرجس شمال%")
    }
}
