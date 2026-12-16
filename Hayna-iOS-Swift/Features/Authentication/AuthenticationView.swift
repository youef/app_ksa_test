import SwiftUI

struct AuthenticationView: View {
    @Environment(AppState.self) private var appState
    @State private var isCreatingAccount = false
    @State private var email = ""
    @State private var password = ""
    @State private var username = ""
    @State private var showPassword = false
    @State private var isLoading = false
    @State private var alertMessage = ""
    @State private var showAlert = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 12)
            Text("حيّنا")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(HaynaPalette.burgundy)
            Text(isCreatingAccount ? "أنشئ حسابك وكن جزءاً من حيّك" : "مرحباً بعودتك")
                .font(.title2.bold())
                .foregroundStyle(HaynaPalette.deepBurgundy)

            HStack(spacing: 0) {
                modeButton("تسجيل الدخول", selected: !isCreatingAccount) { isCreatingAccount = false }
                modeButton("إنشاء حساب", selected: isCreatingAccount) { isCreatingAccount = true }
            }
            .padding(5)
            .background(HaynaPalette.dustyRose.opacity(0.15), in: Capsule())

            VStack(spacing: 13) {
                if isCreatingAccount {
                    HaynaTextField(title: "معرف المستخدم", text: $username,
                                   systemImage: "at", capitalization: .never)
                }
                HaynaTextField(title: "البريد الإلكتروني", text: $email,
                               systemImage: "envelope", keyboard: .emailAddress,
                               capitalization: .never)
                HStack(spacing: 10) {
                    Group {
                        if showPassword {
                            TextField("كلمة المرور", text: $password)
                        } else {
                            SecureField("كلمة المرور", text: $password)
                        }
                    }
                    .textContentType(isCreatingAccount ? .newPassword : .password)
                    Button {
                        showPassword.toggle()
                    } label: {
                        Image(systemName: showPassword ? "eye.slash" : "eye")
                            .foregroundStyle(HaynaPalette.dustyRose)
                    }
                    .buttonStyle(.plain)
                }
                .padding(15)
                .background(.white, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(HaynaPalette.dustyRose.opacity(0.25)))
            }

            HaynaPrimaryButton(
                title: isLoading ? "جارٍ التنفيذ…" : (isCreatingAccount ? "إنشاء الحساب" : "تسجيل الدخول"),
                systemImage: isCreatingAccount ? "person.badge.plus" : "arrow.right",
                isDisabled: isLoading || email.isEmpty || password.isEmpty ||
                    (isCreatingAccount && username.isEmpty)
            ) {
                submit()
            }

            if !isCreatingAccount {
                Text("تأكد من استخدام البريد الإلكتروني المسجل في حسابك.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
            Text("بالمتابعة، أنت توافق على شروط الاستخدام وسياسة الخصوصية.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(26)
        .background(HaynaPalette.ivory.ignoresSafeArea())
        .alert("حيّنا", isPresented: $showAlert) {
            Button("حسناً", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }

    private func submit() {
        Task {
            isLoading = true
            defer { isLoading = false }
            do {
                let repository = try AuthenticationRepository()
                if isCreatingAccount {
                    let result = try await repository.signUp(
                        username: username.trimmingCharacters(in: .whitespacesAndNewlines),
                        email: email,
                        password: password
                    )
                    switch result {
                    case .authenticated:
                        appState.didAuthenticateSuccessfully()
                    case .emailConfirmationRequired:
                        isCreatingAccount = false
                        alertMessage = "تم إنشاء الحساب. راجع بريدك الإلكتروني لتأكيد الحساب، ثم سجّل الدخول للمتابعة."
                        showAlert = true
                    }
                } else {
                    try await repository.signIn(email: email, password: password)
                    appState.didAuthenticateSuccessfully()
                }
            } catch {
                alertMessage = localizedError(error)
                showAlert = true
            }
        }
    }

    private func localizedError(_ error: Error) -> String {
        if let authError = error as? HaynaAuthenticationError {
            return authError.localizedDescription
        }
        let message = error.localizedDescription
        if message.localizedCaseInsensitiveContains("invalid login credentials") {
            return "البريد الإلكتروني أو كلمة المرور غير صحيحة."
        }
        if message.localizedCaseInsensitiveContains("email not confirmed") {
            return "يرجى تأكيد بريدك الإلكتروني أولاً."
        }
        if message.localizedCaseInsensitiveContains("user already registered") {
            return "هذا البريد الإلكتروني مسجل مسبقاً."
        }
        return message
    }

    private func modeButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(selected ? HaynaPalette.ivory : HaynaPalette.deepBurgundy)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background { if selected { Capsule().fill(HaynaPalette.burgundy) } }
        }
        .buttonStyle(.plain)
    }
}
