import Foundation
import SwiftData
import CoreLocation

// MARK: - Route storage

struct RoutePoint: Equatable {
    var latitude: Double
    var longitude: Double
    var speedMps: Double
    var timeOffset: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// Packs route points as little-endian Float64 quadruples so a long drive
/// stays a single compact external-storage blob.
enum RouteCodec {
    static func encode(_ points: [RoutePoint]) -> Data {
        var data = Data(capacity: points.count * 32)
        for p in points {
            for value in [p.latitude, p.longitude, p.speedMps, p.timeOffset] {
                withUnsafeBytes(of: value.bitPattern.littleEndian) { data.append(contentsOf: $0) }
            }
        }
        return data
    }

    static func decode(_ data: Data) -> [RoutePoint] {
        let stride = 32
        guard data.count >= stride else { return [] }
        var points: [RoutePoint] = []
        points.reserveCapacity(data.count / stride)
        var offset = 0
        while offset + stride <= data.count {
            var values = [Double](repeating: 0, count: 4)
            for i in 0..<4 {
                let start = offset + i * 8
                let bits = data.subdata(in: start..<(start + 8)).withUnsafeBytes {
                    $0.load(as: UInt64.self)
                }
                values[i] = Double(bitPattern: UInt64(littleEndian: bits))
            }
            let point = RoutePoint(
                latitude: values[0], longitude: values[1],
                speedMps: values[2], timeOffset: values[3])
            if point.latitude.isFinite, point.longitude.isFinite,
               abs(point.latitude) <= 90, abs(point.longitude) <= 180 {
                points.append(point)
            }
            offset += stride
        }
        return points
    }
}

// MARK: - SwiftData models

@Model
final class Drive {
    @Attribute(.unique) var id: UUID
    var title: String
    var startDate: Date
    var endDate: Date
    var distanceMeters: Double
    var movingSeconds: Double
    var maxSpeedMps: Double
    var startPlace: String
    var endPlace: String
    var notes: String
    @Attribute(.externalStorage) var routeData: Data
    @Relationship(deleteRule: .cascade, inverse: \DrivePhoto.drive) var photos: [DrivePhoto]
    var albums: [Album]

    init(
        id: UUID = UUID(),
        title: String,
        startDate: Date,
        endDate: Date,
        distanceMeters: Double,
        movingSeconds: Double,
        maxSpeedMps: Double,
        startPlace: String = "",
        endPlace: String = "",
        notes: String = "",
        routeData: Data = Data()
    ) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.distanceMeters = distanceMeters
        self.movingSeconds = movingSeconds
        self.maxSpeedMps = maxSpeedMps
        self.startPlace = startPlace
        self.endPlace = endPlace
        self.notes = notes
        self.routeData = routeData
        self.photos = []
        self.albums = []
    }

    var elapsedSeconds: Double { endDate.timeIntervalSince(startDate) }
    var avgSpeedMps: Double { movingSeconds > 0 ? distanceMeters / movingSeconds : 0 }

    func decodedRoute() -> [RoutePoint] { RouteCodec.decode(routeData) }

    var placesLine: String {
        switch (startPlace.isEmpty, endPlace.isEmpty) {
        case (false, false):
            return startPlace == endPlace ? startPlace : "\(startPlace) to \(endPlace)"
        case (false, true): return startPlace
        case (true, false): return endPlace
        default: return ""
        }
    }
}

@Model
final class DrivePhoto {
    @Attribute(.unique) var id: UUID
    var timestamp: Date
    @Attribute(.externalStorage) var imageData: Data
    var drive: Drive?
    var album: Album?

    init(id: UUID = UUID(), timestamp: Date = Date(), imageData: Data) {
        self.id = id
        self.timestamp = timestamp
        self.imageData = imageData
    }
}

@Model
final class Album {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date
    @Relationship(inverse: \Drive.albums) var drives: [Drive]
    @Relationship(deleteRule: .cascade, inverse: \DrivePhoto.album) var directPhotos: [DrivePhoto]

    init(id: UUID = UUID(), name: String, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.drives = []
        self.directPhotos = []
    }

    var totalDistanceMeters: Double { drives.reduce(0) { $0 + $1.distanceMeters } }
    var totalMovingSeconds: Double { drives.reduce(0) { $0 + $1.movingSeconds } }
    /// Photos added directly to the album plus photos from every drive in it.
    var allPhotos: [DrivePhoto] {
        (directPhotos + drives.flatMap(\.photos)).sorted { $0.timestamp < $1.timestamp }
    }
    var sortedDrives: [Drive] {
        drives.sorted { $0.startDate > $1.startDate }
    }
}

// MARK: - Recording draft

struct DriveDraft {
    var startDate: Date
    var endDate: Date
    var distanceMeters: Double
    var movingSeconds: Double
    var maxSpeedMps: Double
    var points: [RoutePoint]
}
