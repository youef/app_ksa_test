import SwiftUI

struct LocationVerificationView: View {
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
            Text("نحتاج إلى تحديد موقعك ثم مطابقته مع دليل المدن والأحياء المعتمد في حيّنا.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .lineSpacing(5)

            if locationManager.isResolvingLocation {
                ProgressView("جارٍ تحديد موقعك…").tint(HaynaPalette.burgundy)
            } else if let location = locationManager.resolvedLocation {
                VStack(spacing: 8) {
                    Label("تم تحديد الموقع من الجهاز", systemImage: "location.fill")
                        .foregroundStyle(HaynaPalette.burgundy)
                    Text("\(location.region) • \(location.city)")
                        .font(.headline).foregroundStyle(HaynaPalette.deepBurgundy)
                    Text(location.district).font(.subheadline).foregroundStyle(.secondary)
                    Text("الخطوة التالية هي مطابقة هذه البيانات مع دليل أحياء حيّنا قبل فتح الرئيسية.")
                        .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
                }
                HaynaPrimaryButton(title: "إعادة تحديد الموقع", systemImage: "location") {
                    locationManager.requestCurrentLocation()
                }
            } else {
                HaynaPrimaryButton(title: "تحديد موقعي الحالي", systemImage: "location.fill") {
                    locationManager.requestCurrentLocation()
                }
            }

            if let message = locationManager.errorMessage {
                Text(message).font(.footnote).foregroundStyle(.red).multilineTextAlignment(.center)
            }
            Spacer()
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HaynaPalette.ivory.ignoresSafeArea())
    }
}
