# Supabase integration boundary

The native iOS client is configured for the existing Hayna Supabase project.

## Current implementation
- Supabase Swift SDK is pinned to stable version 2.55.8 in project.yml.
- The app reads the existing project URL and public publishable key from Info.plist.
- AuthenticationRepository uses the existing email/password Auth flow.
- Sign-up checks the existing is_username_available(candidate) RPC and sends username/display_name metadata expected by the current profile trigger.
- The authenticated user's region/city/district are read from and saved to their existing profiles row.
- SaudiLocationDirectoryLoader reads the bundled Saudi city/district datasets and merges the current saudi_custom_locations and saudi_location_overrides records when available.
- HomeRepository reads active home announcements and neighborhood questions/requests.

## Security boundary
- The publishable/anon key is intended for client use; every data operation remains subject to RLS.
- Never include a service-role key, database password, or other privileged credential in an iOS app.
- Never bypass RLS or move privileged writes into the client.
- No database migration, reset, schema change, data deletion, or policy change was performed for this integration.

## Remaining integration checks
1. Confirm the existing Auth email-confirmation and redirect settings before adding native deep links.
2. Add password recovery and session callback handling.
3. Review RLS and exact column contracts before each additional table or RPC is added.
4. Run XcodeGen, build, and tests on macOS before treating the client as build-verified.
