import Foundation

/// Pure timing math for an Album Reel. Unlike ReelTimeline (fixed proportions for
/// a single drive), phase widths here adapt to what content actually exists —
/// an album with no photos gives all its time to route cycling, and vice versa,
/// so there's never a dead stretch with nothing to show.
struct AlbumReelTimeline {
    let hasDrives: Bool
    let hasPhotos: Bool

    private let introEnd = 0.08
    private let statsSpan = 0.22

    private var contentEnd: Double { 1.0 - statsSpan + 0.06 }
    private var segmentCount: Int { (hasDrives ? 1 : 0) + (hasPhotos ? 1 : 0) }
    private var segmentShare: Double {
        segmentCount > 0 ? max(contentEnd - introEnd, 0) / Double(segmentCount) : 0
    }

    var drivesEnd: Double { hasDrives ? introEnd + segmentShare : introEnd }
    var photosEnd: Double { hasPhotos ? drivesEnd + segmentShare : drivesEnd }
    var statsStart: Double { max(photosEnd - 0.05, introEnd) }

    func introOpacity(_ t: Double) -> Double {
        min(1, t / max(introEnd, 0.001))
    }

    /// Which drive's route is showing, its own draw-in progress, and its slot opacity.
    func driveSlot(_ t: Double, count: Int) -> (index: Int, drawProgress: Double, opacity: Double)? {
        guard hasDrives, count > 0, t >= introEnd, t < drivesEnd else { return nil }
        let usable = min(count, 6)
        let span = (drivesEnd - introEnd) / Double(usable)
        guard span > 0 else { return nil }
        let local = t - introEnd
        let rawIndex = Int(local / span)
        let index = min(max(rawIndex, 0), usable - 1)
        let slotStart = Double(index) * span
        let slotT = (local - slotStart) / span
        let drawEnd = 0.55
        let drawProgress = min(1, slotT / drawEnd)
        let fadeFrac = 0.15
        let opacity: Double
        if slotT < fadeFrac { opacity = slotT / fadeFrac }
        else if slotT > 1 - fadeFrac { opacity = (1 - slotT) / fadeFrac }
        else { opacity = 1 }
        return (index, drawProgress, min(max(opacity, 0), 1))
    }

    func photoSlot(_ t: Double, count: Int) -> (index: Int, opacity: Double)? {
        guard hasPhotos, count > 0, t >= drivesEnd, t < photosEnd else { return nil }
        let usable = min(count, 6)
        let span = (photosEnd - drivesEnd) / Double(usable)
        guard span > 0 else { return nil }
        let local = t - drivesEnd
        let rawIndex = Int(local / span)
        let index = min(max(rawIndex, 0), usable - 1)
        let slotStart = Double(index) * span
        let slotT = (local - slotStart) / span
        let fadeFrac = 0.2
        let opacity: Double
        if slotT < fadeFrac { opacity = slotT / fadeFrac }
        else if slotT > 1 - fadeFrac { opacity = (1 - slotT) / fadeFrac }
        else { opacity = 1 }
        return (index, min(max(opacity, 0), 1))
    }

    func statCardOpacity(_ t: Double) -> Double {
        guard t > statsStart else { return 0 }
        let span = max((1.0 - statsStart) * 0.3, 0.001)
        return min(1, (t - statsStart) / span)
    }
}
