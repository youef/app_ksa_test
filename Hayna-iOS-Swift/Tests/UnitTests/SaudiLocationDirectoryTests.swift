import XCTest
@testable import Hayna

final class SaudiLocationDirectoryTests: XCTestCase {
    func testArabicNormalizationRemovesPrefixesAndDiacritics() {
        XCTAssertEqual(SaudiLocationDirectory.normalize("حي الياسمين"), SaudiLocationDirectory.normalize("الياسمين"))
        XCTAssertEqual(SaudiLocationDirectory.normalize("مدينة الرياض"), SaudiLocationDirectory.normalize("الرياض"))
    }

    func testResolvesCityAndDistrictFromOriginalDirectoryRecords() {
        let directory = SaudiLocationDirectory(
            cities: [.init(city_id: 10, region_id: 1, name_ar: "الرياض")],
            districts: [.init(district_id: 20, city_id: 10, region_id: 1, name_ar: "الياسمين")]
        )
        let result = directory.resolve(
            regionName: "منطقة الرياض",
            cityName: "مدينة الرياض",
            districtName: "حي الياسمين",
            latitude: 24.7,
            longitude: 46.6
        )
        XCTAssertEqual(result?.city, "الرياض")
        XCTAssertEqual(result?.matchedDistrict, "حي الياسمين")
        XCTAssertEqual(result?.latitude, 24.7)
    }

    func testUnmatchedDistrictStillReturnsKnownCityAndDistrictChoices() {
        let directory = SaudiLocationDirectory(
            cities: [.init(city_id: 10, region_id: 1, name_ar: "الرياض")],
            districts: [.init(district_id: 20, city_id: 10, region_id: 1, name_ar: "الياسمين")]
        )
        let result = directory.resolve(
            regionName: "منطقة الرياض",
            cityName: "الرياض",
            districtName: "اسم غير معروف",
            latitude: 24.7,
            longitude: 46.6
        )
        XCTAssertNil(result?.matchedDistrict)
        XCTAssertEqual(result?.availableDistricts, ["حي الياسمين"])
    }
}
