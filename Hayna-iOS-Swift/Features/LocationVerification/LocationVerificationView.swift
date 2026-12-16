import SwiftUI
import CoreLocation

struct LocationVerificationView: View {
    @Environment(AppState.self) private var appState
    @StateObject private var locationManager = LocationAuthorizationManager()

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "location.circle.fill").font(.system(size: 76)).foregroundStyle(HaynaPalette.burgundy)
            Text("تأكيد موقعك الحالي").font(.title.bold()).foregroundStyle(HaynaPalette.deepBurgundy)
            Text("نستخدم موقعك لعرض محتوى وخدمات الحي القريب منك. لن نعرض موقعك الدقيق للآخرين.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary).lineSpacing(5)
            if let location = locationManager.currentLocation {
                Label("تم تحديد موقعك بنجاح", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                Text(String(format: "%.4f, %.4f", location.coordinate.latitude, location.coordinate.longitude))
                    .font(.caption.monospaced()).foregroundStyle(.secondary)
                Button("متابعة إلى حيّنا") { appState.completeLocationVerification() }
                    .buttonStyle(PrimaryHaynaButtonStyle())
            } else {
                Button("تحديد موقعي الحالي") { locationManager.requestCurrentLocation() }
                    .buttonStyle(PrimaryHaynaButtonStyle())
            }
            if let message = locationManager.errorMessage {
                Text(message).font(.footnote).foregroundStyle(.red).multilineTextAlignment(.center)
            }
            Spacer()
        }
        .padding(28).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HaynaPalette.ivory.ignoresSafeArea())
    }
}

struct PrimaryHaynaButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(HaynaPalette.ivory)
            .frame(maxWidth: .infinity).padding(.vertical, 17)
            .background(HaynaPalette.burgundy.opacity(configuration.isPressed ? 0.8 : 1),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
