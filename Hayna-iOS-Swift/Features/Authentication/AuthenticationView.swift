import SwiftUI

struct AuthenticationView: View {
    @Environment(AppState.self) private var appState
    @State private var isCreatingAccount = false
    @State private var email = ""
    @State private var password = ""
    @State private var username = ""
    @State private var showAuthNotConnected = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Text("حيّنا").font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(HaynaPalette.burgundy)
            Text(isCreatingAccount ? "أنشئ حسابك وكن جزءاً من حيّك" : "مرحباً بعودتك")
                .font(.title2.bold()).foregroundStyle(HaynaPalette.deepBurgundy)
            HStack(spacing: 0) {
                modeButton("تسجيل الدخول", selected: !isCreatingAccount) { isCreatingAccount = false }
                modeButton("إنشاء حساب", selected: isCreatingAccount) { isCreatingAccount = true }
            }
            .padding(5).background(HaynaPalette.dustyRose.opacity(0.15), in: Capsule())
            if isCreatingAccount {
                TextField("معرف المستخدم", text: $username)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
            }
            TextField("البريد الإلكتروني", text: $email)
                .textContentType(.emailAddress).keyboardType(.emailAddress)
                .textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder)
            SecureField("كلمة المرور", text: $password)
                .textContentType(isCreatingAccount ? .newPassword : .password).textFieldStyle(.roundedBorder)
            Button {
                // Never advance the app flow until Supabase confirms a real session.
                showAuthNotConnected = true
            } label: {
                Text(isCreatingAccount ? "إنشاء الحساب" : "دخول")
                    .font(.headline).foregroundStyle(HaynaPalette.ivory)
                    .frame(maxWidth: .infinity).padding()
                    .background(HaynaPalette.burgundy, in: RoundedRectangle(cornerRadius: 16))
            }
            .disabled(email.isEmpty || password.isEmpty || (isCreatingAccount && !isValidUsername))
            if !isCreatingAccount {
                Button("نسيت كلمة المرور؟") { }
                    .font(.subheadline.weight(.medium)).foregroundStyle(HaynaPalette.burgundy)
            }
            Spacer()
            Text("بالمتابعة، أنت توافق على شروط الاستخدام وسياسة الخصوصية.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .padding(26)
        .background(HaynaPalette.ivory.ignoresSafeArea())
        .alert("تسجيل الدخول غير مفعّل بعد", isPresented: $showAuthNotConnected) {
            Button("حسناً", role: .cancel) { }
        } message: {
            Text("هذه واجهة أولية. سيتم تفعيل الدخول والتسجيل بعد ربطها بخدمة Supabase والتحقق من الجلسة.")
        }
    }

    private var isValidUsername: Bool {
        username.range(of: "^[a-zA-Z0-9_]{3,30}$", options: .regularExpression) != nil
    }

    private func modeButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.subheadline.weight(.semibold))
                .foregroundStyle(selected ? HaynaPalette.ivory : HaynaPalette.deepBurgundy)
                .frame(maxWidth: .infinity).padding(.vertical, 12)
                .background { if selected { Capsule().fill(HaynaPalette.burgundy) } }
        }
    }
}
