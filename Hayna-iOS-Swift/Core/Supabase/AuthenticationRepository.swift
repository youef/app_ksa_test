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
