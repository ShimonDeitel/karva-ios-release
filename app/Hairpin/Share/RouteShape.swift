import SwiftUI
import CoreLocation

/// Draws a drive's route as stylized line art, fit and centered in the frame.
/// Uses an equirectangular projection corrected for latitude so shapes keep
/// their real-world proportions.
struct RouteShape: Shape {
    let points: [RoutePoint]

    func path(in rect: CGRect) -> Path {
        guard points.count > 1 else { return Path() }

        let midLat = points.reduce(0) { $0 + $1.latitude } / Double(points.count)
        let latScale = cos(midLat * .pi / 180)
        let projected = points.map { p in
            CGPoint(x: p.longitude * latScale, y: -p.latitude)
        }

        var minX = projected[0].x, maxX = projected[0].x
        var minY = projected[0].y, maxY = projected[0].y
        for p in projected {
            minX = min(minX, p.x); maxX = max(maxX, p.x)
            minY = min(minY, p.y); maxY = max(maxY, p.y)
        }
        let width = max(maxX - minX, 1e-9)
        let height = max(maxY - minY, 1e-9)
        let scale = min(rect.width / width, rect.height / height)
        let offsetX = rect.midX - (minX + width / 2) * scale
        let offsetY = rect.midY - (minY + height / 2) * scale

        var path = Path()
        let mapped = projected.map { p in
            CGPoint(x: p.x * scale + offsetX, y: p.y * scale + offsetY)
        }
        path.move(to: mapped[0])
        for p in mapped.dropFirst() {
            path.addLine(to: p)
        }
        return path
    }
}

/// Start and end markers matching a RouteShape in the same frame.
struct RouteEndpoints: View {
    let points: [RoutePoint]
    var startColor: Color
    var endColor: Color
    var dotSize: CGFloat = 10

    var body: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)
            let positions = endpointPositions(in: rect)
            if let start = positions.first {
                Circle()
                    .fill(startColor)
                    .frame(width: dotSize, height: dotSize)
                    .position(start)
            }
            if let end = positions.last, positions.count > 1 {
                Circle()
                    .fill(endColor)
                    .frame(width: dotSize * 1.4, height: dotSize * 1.4)
                    .position(end)
            }
        }
    }

    private func endpointPositions(in rect: CGRect) -> [CGPoint] {
        guard points.count > 1 else { return [] }
        let midLat = points.reduce(0) { $0 + $1.latitude } / Double(points.count)
        let latScale = cos(midLat * .pi / 180)
        let projected = points.map { p in
            CGPoint(x: p.longitude * latScale, y: -p.latitude)
        }
        var minX = projected[0].x, maxX = projected[0].x
        var minY = projected[0].y, maxY = projected[0].y
        for p in projected {
            minX = min(minX, p.x); maxX = max(maxX, p.x)
            minY = min(minY, p.y); maxY = max(maxY, p.y)
        }
        let width = max(maxX - minX, 1e-9)
        let height = max(maxY - minY, 1e-9)
        let scale = min(rect.width / width, rect.height / height)
        let offsetX = rect.midX - (minX + width / 2) * scale
        let offsetY = rect.midY - (minY + height / 2) * scale
        let first = projected[0]
        let last = projected[projected.count - 1]
        return [
            CGPoint(x: first.x * scale + offsetX, y: first.y * scale + offsetY),
            CGPoint(x: last.x * scale + offsetX, y: last.y * scale + offsetY),
        ]
    }
}
