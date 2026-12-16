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

    struct CustomLocationRecord: Decodable {
        let id: String
        let region_name: String
        let city_name: String?
        let district_name: String?
        let latitude: Double?
        let longitude: Double?
    }

    struct LocationOverrideRecord: Decodable {
        let source_id: String
        let new_name: String?
        let is_deleted: Bool
    }

    private struct CityEntry {
        var region: String
        var city: String
        var districts: [String]
    }

    private let cities: [CityRecord]
    private let districts: [DistrictRecord]
    private let customLocations: [CustomLocationRecord]
    private let overrides: [String: LocationOverrideRecord]

    private static let regionByMunicipalityID: [Int: (id: String, name: String)] = [
        1: ("riyadh", "منطقة الرياض"),
        2: ("makkah", "منطقة مكة المكرمة"),
        3: ("madinah", "منطقة المدينة المنورة"),
        4: ("qassim", "منطقة القصيم"),
        5: ("eastern", "المنطقة الشرقية"),
        6: ("asir", "منطقة عسير"),
        7: ("tabuk", "منطقة تبوك"),
        8: ("hail", "منطقة حائل"),
        9: ("northern_borders", "منطقة الحدود الشمالية"),
        10: ("jazan", "منطقة جازان"),
        11: ("najran", "منطقة نجران"),
        12: ("baha", "منطقة الباحة"),
        13: ("jouf", "منطقة الجوف")
    ]

    init(
        bundle: Bundle = .main,
        customLocations: [CustomLocationRecord] = [],
        overrides: [LocationOverrideRecord] = []
    ) throws {
        guard
            let citiesURL = bundle.url(forResource: "cities", withExtension: "json"),
            let districtsURL = bundle.url(forResource: "districts", withExtension: "json")
        else { throw HaynaAPIError.invalidConfiguration }
        cities = try JSONDecoder().decode([CityRecord].self, from: Data(contentsOf: citiesURL))
        districts = try JSONDecoder().decode([DistrictRecord].self, from: Data(contentsOf: districtsURL))
        self.customLocations = customLocations
        self.overrides = Dictionary(overrides.map { ($0.source_id, $0) }, uniquingKeysWith: { _, latest in latest })
    }

    init(
        cities: [CityRecord],
        districts: [DistrictRecord],
        customLocations: [CustomLocationRecord] = [],
        overrides: [LocationOverrideRecord] = []
    ) {
        self.cities = cities
        self.districts = districts
        self.customLocations = customLocations
        self.overrides = Dictionary(overrides.map { ($0.source_id, $0) }, uniquingKeysWith: { _, latest in latest })
    }

    static func normalize(_ value: String) -> String {
        var normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "^(مدينة|حي|منطقة|المنطقة)\\s+", with: "", options: .regularExpression)
        let diacritics = CharacterSet(charactersIn: "ًٌٍَُِّْٕٖٜٟٓٔٗ٘ٙٚٛٝٞـ")
        normalized = String(normalized.unicodeScalars.filter { !diacritics.contains($0) })
        return normalized
            .replacingOccurrences(of: "[أإآٱ]", with: "ا", options: .regularExpression)
            .replacingOccurrences(of: "ة", with: "ه")
            .replacingOccurrences(of: "ى", with: "ي")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .lowercased()
    }

    func resolve(
        regionName: String,
        cityName: String,
        districtName: String,
        latitude: Double,
        longitude: Double
    ) -> ResolvedHaynaLocation? {
        let cityKey = Self.normalize(cityName)
        guard !cityKey.isEmpty else { return nil }

        let entries = buildCityEntries()
        let regionKey = Self.normalize(regionName)
        let regionCandidates = entries.filter {
            regionKey.isEmpty || Self.normalize($0.region) == regionKey ||
                Self.normalize($0.region).contains(regionKey) || regionKey.contains(Self.normalize($0.region))
        }
        let candidates = regionCandidates.isEmpty ? entries : regionCandidates
        let city = candidates.first { Self.normalize($0.city) == cityKey }
            ?? candidates.first {
                let key = Self.normalize($0.city)
                return key.contains(cityKey) || cityKey.contains(key)
            }
        guard let city else { return nil }

        let requestedDistrict = Self.normalize(districtName)
        let district = requestedDistrict.isEmpty ? nil :
            city.districts.first { Self.normalize($0) == requestedDistrict }
            ?? city.districts.first {
                let key = Self.normalize($0)
                return key.contains(requestedDistrict) || requestedDistrict.contains(key)
            }

        return ResolvedHaynaLocation(
            region: city.region,
            city: city.city,
            matchedDistrict: district,
            availableDistricts: city.districts,
            latitude: latitude,
            longitude: longitude
        )
    }

    private func buildCityEntries() -> [CityEntry] {
        var entries: [String: CityEntry] = [:]
        var municipalityKeyByID: [Int: String] = [:]

        for cityRecord in cities {
            guard let regionInfo = Self.regionByMunicipalityID[cityRecord.region_id] else { continue }
            let regionOverride = overrides["location:\\(regionInfo.id)"]
            if regionOverride?.is_deleted == true { continue }
            let regionName = regionOverride?.new_name ?? regionInfo.name

            let sourceID = "municipality-city-\\(cityRecord.city_id)"
            let cityOverride = overrides["location:\\(sourceID)"]
            if cityOverride?.is_deleted == true { continue }
            let cityName = cityOverride?.new_name ?? cityRecord.name_ar
            let key = Self.normalize(regionName) + "|" + Self.normalize(cityName)
            if entries[key] == nil {
                entries[key] = CityEntry(region: regionName, city: cityName, districts: [])
            }
            municipalityKeyByID[cityRecord.city_id] = key
        }

        for districtRecord in districts {
            guard let key = municipalityKeyByID[districtRecord.city_id],
                  var entry = entries[key] else { continue }
            let sourceID = "municipality-district-\\(districtRecord.district_id)"
            let override = overrides["location:\\(sourceID)"]
            if override?.is_deleted == true { continue }
            let name = override?.new_name ?? districtRecord.name_ar
            let displayName = Self.districtDisplayName(name)
            if !entry.districts.contains(where: { Self.normalize($0) == Self.normalize(displayName) }) {
                entry.districts.append(displayName)
            }
            entries[key] = entry
        }

        for location in customLocations {
            let regionKey = Self.normalize(location.region_name)
            let existingRegion = entries.values.first { Self.normalize($0.region) == regionKey }?.region
            let regionSourceID = "custom-region-\\(location.id)"
            let regionOverride = existingRegion == nil ? overrides["location:\\(regionSourceID)"] : nil
            if regionOverride?.is_deleted == true { continue }
            let regionName = existingRegion ?? regionOverride?.new_name ??
                location.region_name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let rawCityName = location.city_name, !rawCityName.isEmpty else { continue }

            let cityKey = Self.normalize(regionName) + "|" + Self.normalize(rawCityName)
            let existingCity = entries[cityKey] != nil
            let citySourceID = "custom-city-\\(location.id)"
            let cityOverride = existingCity ? nil : overrides["location:\\(citySourceID)"]
            if cityOverride?.is_deleted == true { continue }
            let cityName = cityOverride?.new_name ?? rawCityName
            let finalCityKey = Self.normalize(regionName) + "|" + Self.normalize(cityName)
            if entries[finalCityKey] == nil {
                entries[finalCityKey] = CityEntry(region: regionName, city: cityName, districts: [])
            }

            guard let rawDistrictName = location.district_name, !rawDistrictName.isEmpty,
                  var entry = entries[finalCityKey] else { continue }
            let displayName = Self.districtDisplayName(rawDistrictName)
            let alreadyExists = entry.districts.contains { Self.normalize($0) == Self.normalize(displayName) }
            if !alreadyExists {
                let districtSourceID = "custom-district-\\(location.id)"
                let districtOverride = overrides["location:\\(districtSourceID)"]
                if districtOverride?.is_deleted == true { continue }
                entry.districts.append(Self.districtDisplayName(districtOverride?.new_name ?? rawDistrictName))
                entries[finalCityKey] = entry
            }
        }

        return entries.values.map { entry in
            CityEntry(
                region: entry.region,
                city: entry.city,
                districts: entry.districts.isEmpty ? ["كل الأحياء"] : entry.districts.sorted { $0.localizedCompare($1) == .orderedAscending }
            )
        }
    }

    private static func districtDisplayName(_ name: String) -> String {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleanName.hasPrefix("حي ") ? cleanName : "حي " + cleanName
    }
}
