import UIKit
import MapKit
import SwiftUI

/// Renders cached map snapshots with the route drawn on top.
@MainActor
final class MapThumbnailer {
    static let shared = MapThumbnailer()
    private let cache = NSCache<NSString, UIImage>()

    func image(for drive: Drive, size: CGSize, dark: Bool = false) async -> UIImage? {
        let key = "\(drive.id.uuidString)-\(Int(size.width))x\(Int(size.height))-\(dark)" as NSString
        if let cached = cache.object(forKey: key) { return cached }

        let coords = drive.decodedRoute().map(\.coordinate)
        guard coords.count >= 2 else { return nil }

        var rect = MKMapRect.null
        for c in coords {
            rect = rect.union(MKMapRect(origin: MKMapPoint(c), size: MKMapSize(width: 1, height: 1)))
        }
        let padX = max(rect.width * 0.22, 900)
        let padY = max(rect.height * 0.22, 900)
        let options = MKMapSnapshotter.Options()
        options.mapRect = rect.insetBy(dx: -padX, dy: -padY)
        options.size = size
        options.pointOfInterestFilter = .excludingAll
        options.showsBuildings = false

        guard let snapshot = try? await MKMapSnapshotter(options: options).start() else {
            return nil
        }

        let image = UIGraphicsImageRenderer(size: size).image { _ in
            snapshot.image.draw(at: .zero)

            let path = UIBezierPath()
            path.move(to: snapshot.point(for: coords[0]))
            for c in coords.dropFirst() {
                path.addLine(to: snapshot.point(for: c))
            }
            path.lineWidth = max(3, size.width / 90)
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            UIColor(Color.hairpinOrange).setStroke()
            path.stroke()

            let dotRadius = max(4, size.width / 70)
            for (coord, color) in [(coords[0], UIColor(Color.ink)), (coords[coords.count - 1], UIColor(Color.hairpinOrange))] {
                let p = snapshot.point(for: coord)
                let dot = UIBezierPath(ovalIn: CGRect(
                    x: p.x - dotRadius / 2, y: p.y - dotRadius / 2,
                    width: dotRadius, height: dotRadius))
                UIColor.white.setFill()
                UIBezierPath(ovalIn: dot.bounds.insetBy(dx: -2, dy: -2)).fill()
                color.setFill()
                dot.fill()
            }
        }

        cache.setObject(image, forKey: key)
        return image
    }
}
