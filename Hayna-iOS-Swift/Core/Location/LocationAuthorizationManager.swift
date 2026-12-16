import Foundation
import CoreLocation
import Combine

struct VerifiedHaynaLocation: Equatable {
    let region: String
    let city: String
    let district: String
    let latitude: Double
    let longitude: Double
}

@MainActor
final class LocationAuthorizationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var authorizationStatus: CLAuthorizationStatus
    @Published private(set) var verifiedLocation: VerifiedHaynaLocation?
    @Published private(set) var isResolvingLocation = false
    @Published private(set) var errorMessage: String?

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()

    private let minLatitude = 16.0
    private let maxLatitude = 32.5
    private let minLongitude = 34.5
    private let maxLongitude = 56.0

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestCurrentLocation() {
        errorMessage = nil
        verifiedLocation = nil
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
        guard (minLatitude...maxLatitude).contains(coordinate.latitude),
              (minLongitude...maxLongitude).contains(coordinate.longitude) else {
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
                    self.errorMessage = "تعذر قراءة المنطقة والمدينة والحي من موقعك. حاول مرة أخرى."
                    return
                }
                guard let place = placemarks?.first else {
                    self.errorMessage = "لم نعثر على تفاصيل كافية لموقعك."
                    return
                }
                guard place.isoCountryCode?.uppercased() == "SA" else {
                    self.errorMessage = "الموقع المحدد ليس داخل المملكة العربية السعودية."
                    return
                }

                let region = place.administrativeArea?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let city = (place.locality ?? place.subAdministrativeArea ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let district = (place.subLocality ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

                guard !region.isEmpty, !city.isEmpty, !district.isEmpty else {
                    self.errorMessage = "تم تحديد موقعك، لكن لم نستطع مطابقة المنطقة والمدينة والحي بدقة. حاول من داخل الحي أو اختر موقعك يدوياً."
                    return
                }

                self.verifiedLocation = VerifiedHaynaLocation(
                    region: region,
                    city: city,
                    district: district,
                    latitude: coordinate.latitude,
                    longitude: coordinate.longitude
                )
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        isResolvingLocation = false
        errorMessage = "لم نتمكن من تحديد موقعك. تحقق من إعدادات الموقع وحاول مرة أخرى."
    }
}
