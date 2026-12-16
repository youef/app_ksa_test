import SwiftUI

struct LocationVerificationView: View {
    @Environment(AppState.self) private var appState
    @StateObject private var locationManager = LocationAuthorizationManager()

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "location.circle.fill")
                .font(.system(size: 76))
                .foregroundStyle(HaynaPalette.burgundy)
            Text("تأكيد موقعك الحالي")
                .font(.title.bold())
                .foregroundStyle(HaynaPalette.deepBurgundy)
            Text("نحتاج إلى مطابقة موقعك مع المنطقة والمدينة والحي داخل المملكة حتى نعرض لك مجتمعك المحلي.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .lineSpacing(5)

            if locationManager.isResolvingLocation {
                ProgressView("جارٍ التحقق من المنطقة والمدينة والحي…")
                    .tint(HaynaPalette.burgundy)
            } else if let location = locationManager.verifiedLocation {
                VStack(spacing: 8) {
                    Label("تم التحقق من موقعك", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                    Text("\(location.region) • \(location.city)")
                        .font(.headline)
                        .foregroundStyle(HaynaPalette.deepBurgundy)
                    Text(location.district)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Button("متابعة إلى حيّنا") {
                    appState.completeLocationVerification(location)
                }
                .buttonStyle(PrimaryHaynaButtonStyle())
            } else {
                Button("تحديد موقعي الحالي") {
                    locationManager.requestCurrentLocation()
                }
                .buttonStyle(PrimaryHaynaButtonStyle())
            }

            if let message = locationManager.errorMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
            Spacer()
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HaynaPalette.ivory.ignoresSafeArea())
    }
}

struct PrimaryHaynaButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(HaynaPalette.ivory)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(HaynaPalette.burgundy.opacity(configuration.isPressed ? 0.8 : 1),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
