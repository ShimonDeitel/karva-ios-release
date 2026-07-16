import Foundation
import CoreLocation
import MapKit

enum Geo {
    /// Best-effort human name for a coordinate, e.g. a neighborhood or city.
    static func placeName(latitude: Double, longitude: Double) async -> String? {
        let location = CLLocation(latitude: latitude, longitude: longitude)
        let geocoder = CLGeocoder()
        guard let placemark = try? await geocoder.reverseGeocodeLocation(location).first else {
            return nil
        }
        return placemark.subLocality ?? placemark.locality ?? placemark.name
    }

    /// A region that frames all coordinates with breathing room.
    static func region(
        fitting coordinates: [CLLocationCoordinate2D],
        paddingFactor: Double = 1.4
    ) -> MKCoordinateRegion {
        guard let first = coordinates.first else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 37.33, longitude: -122.01),
                span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1))
        }
        var minLat = first.latitude, maxLat = first.latitude
        var minLon = first.longitude, maxLon = first.longitude
        for c in coordinates {
            minLat = min(minLat, c.latitude); maxLat = max(maxLat, c.latitude)
            minLon = min(minLon, c.longitude); maxLon = max(maxLon, c.longitude)
        }
        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2,
            longitude: (minLon + maxLon) / 2)
        let span = MKCoordinateSpan(
            latitudeDelta: max((maxLat - minLat) * paddingFactor, 0.005),
            longitudeDelta: max((maxLon - minLon) * paddingFactor, 0.005))
        return MKCoordinateRegion(center: center, span: span)
    }
}
