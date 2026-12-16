# Supabase integration boundary

The native app will connect to the existing Hayna Supabase project only after the Swift SDK is added and the existing auth/data contracts are mapped.

Configuration is read from Info.plist build substitutions:
- SUPABASE_URL
- SUPABASE_PUBLISHABLE_KEY

Use a local, untracked xcconfig file for development values. The publishable/anon key is intended for client use but must always be protected by RLS. Never include a service-role key in an iOS app.

Before implementation:
1. Confirm the project URL and publishable key against the existing deployment configuration.
2. Match the current auth methods and RPC contracts.
3. Preserve persisted sessions using Keychain-backed storage.
4. Verify RLS for every table and RPC used by the client.
5. Do not run migrations, reset the database, or change policies as part of client setup.
