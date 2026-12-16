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
    func testCustomLocationIsIncludedInDirectory() {
        let directory = SaudiLocationDirectory(
            cities: [],
            districts: [],
            customLocations: [
                .init(id: "custom-1", region_name: "منطقة تجريبية",
                      city_name: "مدينة تجريبية", district_name: "الجديد",
                      latitude: 25.0, longitude: 45.0)
            ]
        )
        let result = directory.resolve(
            regionName: "منطقة تجريبية",
            cityName: "مدينة تجريبية",
            districtName: "حي الجديد",
            latitude: 25.0,
            longitude: 45.0
        )
        XCTAssertEqual(result?.city, "مدينة تجريبية")
        XCTAssertEqual(result?.matchedDistrict, "حي الجديد")
    }

    func testAdminOverrideRenamesMunicipalityCityAndDistrict() {
        let directory = SaudiLocationDirectory(
            cities: [.init(city_id: 10, region_id: 1, name_ar: "الرياض")],
            districts: [.init(district_id: 20, city_id: 10, region_id: 1, name_ar: "الياسمين")],
            overrides: [
                .init(source_id: "location:municipality-city-10", new_name: "الرياض الجديدة", is_deleted: false),
                .init(source_id: "location:municipality-district-20", new_name: "الورود", is_deleted: false)
            ]
        )
        let result = directory.resolve(
            regionName: "منطقة الرياض",
            cityName: "الرياض الجديدة",
            districtName: "حي الورود",
            latitude: 24.7,
            longitude: 46.6
        )
        XCTAssertEqual(result?.city, "الرياض الجديدة")
        XCTAssertEqual(result?.matchedDistrict, "حي الورود")
    }

    func testCityWithoutDistrictRowsUsesAllNeighborhoodsFallback() {
        let directory = SaudiLocationDirectory(
            cities: [.init(city_id: 88, region_id: 9, name_ar: "عرعر")],
            districts: []
        )
        let result = directory.resolve(
            regionName: "منطقة الحدود الشمالية",
            cityName: "عرعر",
            districtName: "",
            latitude: 30.9,
            longitude: 41.1
        )
        XCTAssertEqual(result?.availableDistricts, ["كل الأحياء"])
    }

}
