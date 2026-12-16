import Foundation

/// Implement this against the existing Hayna location tables/RPC after reviewing
/// their current schema and RLS policies. Do not infer verification from reverse geocoding.
protocol LocationDirectoryRepository {
    func verify(_ resolvedLocation: ResolvedHaynaLocation) async throws -> VerifiedHaynaLocation
}
