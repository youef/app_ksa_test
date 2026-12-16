import Foundation
import Supabase

enum SaudiLocationDirectoryLoader {
    static func load(bundle: Bundle = .main) async throws -> SaudiLocationDirectory {
        var customLocations: [SaudiLocationDirectory.CustomLocationRecord] = []
        var overrides: [SaudiLocationDirectory.LocationOverrideRecord] = []

        if let client = SupabaseService.shared.client {
            do {
                customLocations = try await client
                    .from("saudi_custom_locations")
                    .select("id,region_name,city_name,district_name,latitude,longitude")
                    .execute()
                    .value
                overrides = try await client
                    .from("saudi_location_overrides")
                    .select("source_id,new_name,is_deleted")
                    .execute()
                    .value
            } catch {
                // Keep the bundled official directory available if the network is offline.
            }
        }

        return try SaudiLocationDirectory(
            bundle: bundle,
            customLocations: customLocations,
            overrides: overrides
        )
    }
}
