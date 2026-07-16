import Foundation
import CoreLocation
import SwiftData
import SwiftUI
import UIKit

/// Seeds a few good-looking drives when launched with -demoData
/// (used by UI tests and marketing screenshots; never runs in production).
enum DemoData {
    @MainActor
    static func seedIfNeeded(_ context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<Drive>())) ?? []
        guard !existing.contains(where: { $0.title == "Coastal Loop" }) else { return }

        let now = Date()
        let specs: [(title: String, start: String, end: String, baseLat: Double, baseLon: Double, hoursAgo: Double, wiggle: Double, scale: Double)] = [
            ("Coastal Loop", "Carmel Highlands", "Big Sur", 36.43, -121.92, 30, 1.6, 0.045),
            ("Canyon Run", "Studio City", "Hollywood Hills", 34.14, -118.39, 78, 2.4, 0.02),
            ("Evening Drive", "Mission District", "Twin Peaks", 37.76, -122.42, 6, 2.0, 0.012),
        ]

        for spec in specs {
            let points = syntheticRoute(
                baseLat: spec.baseLat, baseLon: spec.baseLon,
                wiggle: spec.wiggle, scale: spec.scale, pointCount: 340)
            let stats = stats(for: points)
            let start = now.addingTimeInterval(-spec.hoursAgo * 3600)
            let drive = Drive(
                title: spec.title,
                startDate: start,
                endDate: start.addingTimeInterval(points.last?.timeOffset ?? 1800),
                distanceMeters: stats.distance,
                movingSeconds: stats.moving,
                maxSpeedMps: stats.maxSpeed,
                startPlace: spec.start,
                endPlace: spec.end,
                routeData: RouteCodec.encode(points))
            context.insert(drive)

            if spec.title == "Coastal Loop" {
                for color in [UIColor(Color.hairpinOrange), UIColor.systemTeal] {
                    let photo = DrivePhoto(imageData: placeholderPhotoData(color: color))
                    photo.drive = drive
                    context.insert(photo)
                }
            }
        }
        try? context.save()

        let allDrives = (try? context.fetch(FetchDescriptor<Drive>())) ?? []
        let album = Album(name: "Pacific Coast Album")
        context.insert(album)
        album.drives = allDrives
        let directPhoto = DrivePhoto(imageData: placeholderPhotoData(color: .systemPurple))
        directPhoto.album = album
        context.insert(directPhoto)
        try? context.save()
    }

    /// A generated placeholder image (no bundled/downloaded assets needed) so
    /// photo-dependent flows (Photo share theme, Drive Reel with photos) are
    /// exercised in demo/test data without a real photo library.
    static func placeholderPhotoData(color: UIColor) -> Data {
        let size = CGSize(width: 1200, height: 1200)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [color.cgColor, color.withAlphaComponent(0.6).cgColor] as CFArray,
                locations: [0, 1])!
            context.cgContext.drawLinearGradient(
                gradient,
                start: .zero,
                end: CGPoint(x: size.width, y: size.height),
                options: [])
        }
        return image.jpegData(compressionQuality: 0.85) ?? Data()
    }

    /// A plausible winding drive: a gently drifting path with sinusoidal switchbacks.
    static func syntheticRoute(
        baseLat: Double, baseLon: Double,
        wiggle: Double, scale: Double, pointCount: Int
    ) -> [RoutePoint] {
        precondition(pointCount >= 2)
        var points: [RoutePoint] = []
        var time: Double = 0
        var previous: CLLocation?
        for i in 0..<pointCount {
            let t = Double(i) / Double(pointCount - 1)
            let lat = baseLat - t * scale * 1.6 + 0.10 * scale * sin(t * 9 * wiggle)
            let lon = baseLon + t * scale * 0.9 + 0.24 * scale * sin(t * 5.2 * wiggle + 1.2)
            let speed = 9 + 15 * abs(sin(t * 7.3 + 0.4)) + 4 * sin(t * 23)
            let location = CLLocation(latitude: lat, longitude: lon)
            if let prev = previous {
                let d = location.distance(from: prev)
                time += d / max(speed, 3)
            }
            points.append(RoutePoint(
                latitude: lat, longitude: lon,
                speedMps: max(speed, 0), timeOffset: time))
            previous = location
        }
        return points
    }

    static func stats(for points: [RoutePoint]) -> (distance: Double, moving: Double, maxSpeed: Double) {
        var distance: Double = 0
        var maxSpeed: Double = 0
        var previous: CLLocation?
        for p in points {
            let location = CLLocation(latitude: p.latitude, longitude: p.longitude)
            if let prev = previous { distance += location.distance(from: prev) }
            maxSpeed = max(maxSpeed, p.speedMps)
            previous = location
        }
        let moving = points.last.map { $0.timeOffset * 0.92 } ?? 0
        return (distance, moving, maxSpeed)
    }
}
