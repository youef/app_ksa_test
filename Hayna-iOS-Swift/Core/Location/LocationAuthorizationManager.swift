import Foundation
import CoreLocation
import Combine

@MainActor
final class LocationAuthorizationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var authorizationStatus: CLAuthorizationStatus
    @Published private(set) var resolvedLocation: ResolvedHaynaLocation?
    @Published private(set) var isLoadingDirectory = false
    @Published private(set) var isResolvingLocation = false
    @Published private(set) var errorMessage: String?

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var directory: SaudiLocationDirectory?

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestCurrentLocation() {
        errorMessage = nil
        resolvedLocation = nil
        Task {
            if directory == nil {
                isLoadingDirectory = true
                defer { isLoadingDirectory = false }
                do {
                    directory = try await SaudiLocationDirectoryLoader.load()
                } catch {
                    errorMessage = "تعذر تحميل دليل المدن والأحياء. حاول مرة أخرى."
                    return
                }
            }
            requestLocationPermissionOrCoordinates()
        }
    }

    private func requestLocationPermissionOrCoordinates() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .denied, .restricted:
            errorMessage = "فعّل إذن الموقع من إعدادات iPhone للمتابعة."
        @unknown default:
            errorMessage = "تعذر التحقق من صلاحية الموقع."
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if manager.authorizationStatus == .authorizedAlways || manager.authorizationStatus == .authorizedWhenInUse {
            manager.requestLocation()
        } else if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
            errorMessage = "إذن الموقع غير متاح. يمكنك تفعيله من إعدادات iPhone."
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            errorMessage = "لم نستلم موقعاً من الجهاز. حاول مرة أخرى."
            return
        }
        let coordinate = location.coordinate
        guard (16.0...32.5).contains(coordinate.latitude),
              (34.5...56.0).contains(coordinate.longitude) else {
            errorMessage = "يبدو أن موقعك خارج المملكة العربية السعودية. حيّنا مخصص لمدن وأحياء المملكة."
            return
        }

        isResolvingLocation = true
        errorMessage = nil
        geocoder.reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "ar")) { [weak self] placemarks, error in
            Task { @MainActor in
                guard let self else { return }
                self.isResolvingLocation = false
                if error != nil {
                    self.errorMessage = "تعذر قراءة تفاصيل موقعك. حاول مرة أخرى."
                    return
                }
                guard let place = placemarks?.first else {
                    self.errorMessage = "تعذر قراءة تفاصيل موقعك. حاول مرة أخرى."
                    return
                }
                if let countryCode = place.isoCountryCode?.uppercased(), countryCode != "SA" {
                    self.errorMessage = "الموقع المحدد ليس داخل المملكة العربية السعودية."
                    return
                }
                guard let directory = self.directory else {
                    self.errorMessage = "دليل المدن والأحياء غير متاح حالياً."
                    return
                }
                let region = place.administrativeArea ?? ""
                let city = place.locality ?? place.subAdministrativeArea ?? ""
                let district = place.subLocality ?? ""
                guard let match = directory.resolve(
                    regionName: region,
                    cityName: city,
                    districtName: district,
                    latitude: coordinate.latitude,
                    longitude: coordinate.longitude
                ) else {
                    self.errorMessage = "لم نتمكن من مطابقة مدينتك مع دليل المدن السعودية المعتمد في حيّنا. يمكنك إعادة المحاولة."
                    return
                }
                self.resolvedLocation = match
                if match.matchedDistrict == nil {
                    self.errorMessage = "تم التعرف على المدينة. اختر الحي من القائمة لإكمال التحقق."
                }
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        isResolvingLocation = false
        errorMessage = "لم نتمكن من تحديد موقعك. تحقق من إعدادات الموقع وحاول مرة أخرى."
    }
}
