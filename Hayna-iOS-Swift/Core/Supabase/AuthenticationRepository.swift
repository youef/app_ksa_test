import Foundation
import Supabase

enum HaynaAuthenticationError: LocalizedError {
    case serviceUnavailable
    case invalidEmail
    case invalidPassword
    case invalidUsername
    case usernameUnavailable
    case sessionMissing

    var errorDescription: String? {
        switch self {
        case .serviceUnavailable: "تعذر الاتصال بخدمة الحسابات حالياً."
        case .invalidEmail: "البريد الإلكتروني المدخل غير صحيح."
        case .invalidPassword: "كلمة المرور يجب أن تتكون من 6 أحرف على الأقل."
        case .invalidUsername: "معرف المستخدم يجب أن يكون من 3 إلى 30 حرفاً إنجليزياً أو رقماً أو شرطة سفلية."
        case .usernameUnavailable: "هذا المعرف مستخدم مسبقاً، اختر معرفاً آخر."
        case .sessionMissing: "لم تكتمل جلسة الدخول. تحقق من بريدك الإلكتروني ثم حاول تسجيل الدخول."
        }
    }
}

enum HaynaSignUpResult {
    case authenticated
    case emailConfirmationRequired
}

final class AuthenticationRepository {
    private let client: SupabaseClient

    init(client: SupabaseClient? = SupabaseService.shared.client) throws {
        guard let client else { throw HaynaAuthenticationError.serviceUnavailable }
        self.client = client
    }

    func signIn(email: String, password: String) async throws {
        try Self.validate(email: email, password: password)
        let response = try await client.auth.signIn(email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                                                    password: password)
        guard response.session != nil else { throw HaynaAuthenticationError.sessionMissing }
    }

    func signUp(username: String, email: String, password: String) async throws -> HaynaSignUpResult {
        try Self.validate(email: email, password: password)
        guard Self.isValidUsername(username) else { throw HaynaAuthenticationError.invalidUsername }

        let normalizedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let available: Bool = try await client
            .rpc("is_username_available", params: ["candidate": normalizedUsername])
            .execute()
            .value
        guard available else { throw HaynaAuthenticationError.usernameUnavailable }

        let response = try await client.auth.signUp(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password,
            data: [
                "username": .string(normalizedUsername),
                "display_name": .string(normalizedUsername)
            ]
        )
        return response.session == nil ? .emailConfirmationRequired : .authenticated
    }

    func hasActiveSession() async -> Bool {
        do {
            _ = try await client.auth.session
            return true
        } catch {
            return false
        }
    }

    func fetchSavedLocation() async throws -> VerifiedHaynaLocation? {
        let session = try await client.auth.session
        let profile: ProfileLocation = try await client
            .from("profiles")
            .select("region,city,district")
            .eq("id", value: session.user.id)
            .single()
            .execute()
            .value

        guard let region = profile.region, !region.isEmpty,
              let city = profile.city, !city.isEmpty,
              let district = profile.district, !district.isEmpty,
              city != "كل المدن", city != "كل المملكة",
              district != "كل الأحياء", district != "كل أحياء المدينة" else {
            return nil
        }
        return VerifiedHaynaLocation(region: region, city: city, district: district,
                                     latitude: nil, longitude: nil)
    }

    func saveVerifiedLocation(_ location: VerifiedHaynaLocation) async throws {
        let session = try await client.auth.session
        let payload = ProfileLocationUpdate(
            region: location.region,
            city: location.city,
            district: location.district
        )
        try await client
            .from("profiles")
            .update(payload)
            .eq("id", value: session.user.id)
            .execute()
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }

    private static func validate(email: String, password: String) throws {
        let value = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern = #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#
        guard value.range(of: pattern, options: .regularExpression) != nil else {
            throw HaynaAuthenticationError.invalidEmail
        }
        guard password.count >= 6 else { throw HaynaAuthenticationError.invalidPassword }
    }

    private static func isValidUsername(_ username: String) -> Bool {
        username.range(of: "^[a-zA-Z0-9_]{3,30}$", options: .regularExpression) != nil
    }
}


private struct ProfileLocation: Decodable {
    let region: String?
    let city: String?
    let district: String?
}

private struct ProfileLocationUpdate: Encodable {
    let region: String
    let city: String
    let district: String
}
