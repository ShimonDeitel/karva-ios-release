import Foundation
import UIKit

/// Immutable snapshot of an Album's content, safe to hand to a background
/// render loop without touching SwiftData models off the main thread.
struct AlbumReelDriveInfo {
    let title: String
    let route: [RoutePoint]
}

struct AlbumReelData {
    let name: String
    let drives: [AlbumReelDriveInfo]
    let photos: [UIImage]
    let totalDistanceMeters: Double
    let totalMovingSeconds: Double

    @MainActor
    init(album: Album) {
        name = album.name
        drives = album.sortedDrives.map { AlbumReelDriveInfo(title: $0.title, route: $0.decodedRoute()) }
        photos = album.allPhotos.compactMap { UIImage(data: $0.imageData) }
        totalDistanceMeters = album.totalDistanceMeters
        totalMovingSeconds = album.totalMovingSeconds
    }

    /// Total reel duration scales gently with how much content there is.
    var suggestedDuration: Double {
        let driveContribution = Double(min(drives.count, 6)) * 1.5
        let photoContribution = photos.isEmpty ? 0.0 : 3.0
        return min(20, max(10, 9 + driveContribution + photoContribution))
    }
}
