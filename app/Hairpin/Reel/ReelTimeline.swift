import Foundation

/// Pure timing math for a Drive Reel, kept free of SwiftUI/AVFoundation so it's
/// directly unit-testable. `t` is playback progress in 0...1.
enum ReelTimeline {
    static let routeEnd = 0.38
    static let photosEnd = 0.74
    static let statsStart = 0.70

    /// How much of the route line should be drawn in (trim upper bound).
    static func routeDrawProgress(_ t: Double) -> Double {
        guard t > 0 else { return 0 }
        return min(1, t / routeEnd)
    }

    /// Which photo is showing and at what opacity (crossfade in/out at slot edges).
    /// Returns nil when there are no photos or `t` falls outside the photo segment.
    static func photoSlot(_ t: Double, count: Int) -> (index: Int, opacity: Double)? {
        guard count > 0, t > routeEnd, t < photosEnd else { return nil }
        let usable = min(count, 5)
        let span = (photosEnd - routeEnd) / Double(usable)
        guard span > 0 else { return nil }
        let local = t - routeEnd
        let rawIndex = Int(local / span)
        let index = min(max(rawIndex, 0), usable - 1)
        let slotStart = Double(index) * span
        let slotT = (local - slotStart) / span
        let fadeFrac = 0.25
        let opacity: Double
        if slotT < fadeFrac {
            opacity = slotT / fadeFrac
        } else if slotT > 1 - fadeFrac {
            opacity = (1 - slotT) / fadeFrac
        } else {
            opacity = 1
        }
        return (index, min(max(opacity, 0), 1))
    }

    /// Fade-in for the closing stat card; reaches full opacity partway through
    /// the closing segment, then holds.
    static func statCardOpacity(_ t: Double) -> Double {
        guard t > statsStart else { return 0 }
        let span = (1.0 - statsStart) * 0.3
        guard span > 0 else { return 1 }
        return min(1, (t - statsStart) / span)
    }

    /// The route inset dims as the stat card takes over the frame.
    static func routeDimOpacity(_ t: Double) -> Double {
        statCardOpacity(t) * 0.5
    }
}
