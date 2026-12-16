import Foundation

struct ResolvedHaynaLocation: Equatable {
    let region: String
    let city: String
    let matchedDistrict: String?
    let availableDistricts: [String]
    let latitude: Double
    let longitude: Double
}

struct SaudiLocationDirectory {
    struct CityRecord: Decodable {
        let city_id: Int
        let region_id: Int
        let name_ar: String
    }
    struct DistrictRecord: Decodable {
        let district_id: Int
        let city_id: Int
        let region_id: Int
        let name_ar: String
    }

    private let cities: [CityRecord]
    private let districts: [DistrictRecord]

    private static let regions: [Int: String] = [
        1: "منطقة الرياض", 2: "منطقة مكة المكرمة", 3: "منطقة المدينة المنورة",
        4: "منطقة القصيم", 5: "المنطقة الشرقية", 6: "منطقة عسير",
        7: "منطقة تبوك", 8: "منطقة حائل", 9: "منطقة الحدود الشمالية",
        10: "منطقة جازان", 11: "منطقة نجران", 12: "منطقة الباحة", 13: "منطقة الجوف"
    ]

    init(bundle: Bundle = .main) throws {
        guard
            let citiesURL = bundle.url(forResource: "cities", withExtension: "json"),
            let districtsURL = bundle.url(forResource: "districts", withExtension: "json")
        else { throw HaynaAPIError.invalidConfiguration }
        cities = try JSONDecoder().decode([CityRecord].self, from: Data(contentsOf: citiesURL))
        districts = try JSONDecoder().decode([DistrictRecord].self, from: Data(contentsOf: districtsURL))
    }

    init(cities: [CityRecord], districts: [DistrictRecord]) {
        self.cities = cities
        self.districts = districts
    }

    static func normalize(_ value: String) -> String {
        var normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "^(مدينة|حي|منطقة)\\s+", with: "", options: .regularExpression)
        let diacritics = CharacterSet(charactersIn: "ًٌٍَُِّْٕٖٜٟٓٔٗ٘ٙٚٛٝٞـ")
        normalized = String(normalized.unicodeScalars.filter { !diacritics.contains($0) })
        return normalized
            .replacingOccurrences(of: "[أإآٱ]", with: "ا", options: .regularExpression)
            .replacingOccurrences(of: "ة", with: "ه")
            .replacingOccurrences(of: "ى", with: "ي")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .lowercased()
    }

    func resolve(regionName: String, cityName: String, districtName: String, latitude: Double, longitude: Double) -> ResolvedHaynaLocation? {
        let cityKey = Self.normalize(cityName)
        guard !cityKey.isEmpty else { return nil }

        let regionKey = Self.normalize(regionName)
        let regionCandidates = cities.filter { record in
            guard let name = Self.regions[record.region_id] else { return false }
            return regionKey.isEmpty || Self.normalize(name) == regionKey ||
                Self.normalize(name).contains(regionKey) || regionKey.contains(Self.normalize(name))
        }
        let candidates = regionCandidates.isEmpty ? cities : regionCandidates
        let city = candidates.first { Self.normalize($0.name_ar) == cityKey }
            ?? candidates.first {
                let key = Self.normalize($0.name_ar)
                return key.contains(cityKey) || cityKey.contains(key)
            }
        guard let city, let canonicalRegion = Self.regions[city.region_id] else { return nil }

        let cityDistricts = districts.filter { $0.city_id == city.city_id }
        let requestedDistrict = Self.normalize(districtName)
        let district = requestedDistrict.isEmpty ? nil :
            cityDistricts.first { Self.normalize($0.name_ar) == requestedDistrict }
            ?? cityDistricts.first {
                let key = Self.normalize($0.name_ar)
                return key.contains(requestedDistrict) || requestedDistrict.contains(key)
            }
        let names = cityDistricts.map { record in
            record.name_ar.hasPrefix("حي ") ? record.name_ar : "حي " + record.name_ar
        }.sorted { $0.localizedCompare($1) == .orderedAscending }

        return ResolvedHaynaLocation(
            region: canonicalRegion,
            city: city.name_ar,
            matchedDistrict: district.map { $0.name_ar.hasPrefix("حي ") ? $0.name_ar : "حي " + $0.name_ar },
            availableDistricts: names,
            latitude: latitude,
            longitude: longitude
        )
    }
}
