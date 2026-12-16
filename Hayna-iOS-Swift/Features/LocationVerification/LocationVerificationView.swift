import SwiftUI

struct LocationVerificationView: View {
    @Environment(AppState.self) private var appState
    @StateObject private var locationManager = LocationAuthorizationManager()
    @State private var selectedDistrict = ""
    @State private var isSavingLocation = false
    @State private var saveErrorMessage: String?

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "location.circle.fill")
                .font(.system(size: 76))
                .foregroundStyle(HaynaPalette.burgundy)
            Text("تأكيد موقعك الحالي")
                .font(.title.bold())
                .foregroundStyle(HaynaPalette.deepBurgundy)
            Text("نحدد موقعك الحالي ثم نطابق مدينتك وحيّك مع دليل المواقع السعودي المستخدم في حيّنا.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .lineSpacing(5)

            if locationManager.isLoadingDirectory || locationManager.isResolvingLocation {
                ProgressView("جارٍ تحديد موقعك…").tint(HaynaPalette.burgundy)
            } else if let location = locationManager.resolvedLocation {
                VStack(spacing: 12) {
                    Label("تمت مطابقة المدينة", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                    Text("\(location.region) • \(location.city)")
                        .font(.headline).foregroundStyle(HaynaPalette.deepBurgundy)
                    if location.availableDistricts.isEmpty {
                        Text("لا توجد أحياء مسجلة لهذه المدينة في دليل حيّنا.")
                            .font(.footnote).foregroundStyle(.red)
                    } else {
                        VStack(alignment: .trailing, spacing: 8) {
                            Text("اختر الحي").font(.subheadline.weight(.semibold))
                                .foregroundStyle(HaynaPalette.deepBurgundy)
                            Picker("الحي", selection: $selectedDistrict) {
                                Text("اختر الحي").tag("")
                                ForEach(location.availableDistricts, id: \.self) { district in
                                    Text(district).tag(district)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(HaynaPalette.burgundy)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(12)
                            .background(.white, in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
                HaynaPrimaryButton(
                    title: isSavingLocation ? "جارٍ حفظ موقعك…" : "تأكيد الموقع والمتابعة",
                    systemImage: "checkmark",
                    isDisabled: selectedDistrict.isEmpty || isSavingLocation
                ) {
                    Task {
                        isSavingLocation = true
                        defer { isSavingLocation = false }
                        let verified = VerifiedHaynaLocation(
                            region: location.region,
                            city: location.city,
                            district: selectedDistrict,
                            latitude: location.latitude,
                            longitude: location.longitude
                        )
                        do {
                            let repository = try AuthenticationRepository()
                            try await repository.saveVerifiedLocation(verified)
                            appState.completeLocationVerification(verified)
                        } catch {
                            saveErrorMessage = error.localizedDescription
                        }
                    }
                }
                if !selectedDistrict.isEmpty {
                    Text("سيتم اعتماد \(selectedDistrict) كموقعك المحلي.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            } else {
                HaynaPrimaryButton(title: "تحديد موقعي الحالي", systemImage: "location.fill") {
                    locationManager.requestCurrentLocation()
                }
            }

            if let message = locationManager.errorMessage {
                Text(message).font(.footnote).foregroundStyle(.red).multilineTextAlignment(.center)
            }
            if let saveErrorMessage {
                Text("تعذر حفظ موقعك في حسابك: \(saveErrorMessage)")
                    .font(.footnote).foregroundStyle(.red).multilineTextAlignment(.center)
            }
            Spacer()
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HaynaPalette.ivory.ignoresSafeArea())
        .onChange(of: locationManager.resolvedLocation) { _, location in
            selectedDistrict = location?.matchedDistrict ?? ""
        }
    }
}
