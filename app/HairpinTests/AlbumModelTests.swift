import XCTest
import SwiftData
@testable import Hairpin

final class AlbumModelTests: XCTestCase {
    @MainActor
    private func makeContext() throws -> ModelContext {
        let schema = Schema([Drive.self, DrivePhoto.self, Album.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        return ModelContext(container)
    }

    @MainActor
    func testAllPhotosMergesDirectAndDrivePhotos() throws {
        let context = try makeContext()
        let album = Album(name: "Test Album")
        context.insert(album)

        let drive = Drive(
            title: "Test Drive", startDate: Date(), endDate: Date(),
            distanceMeters: 1000, movingSeconds: 60, maxSpeedMps: 10)
        context.insert(drive)
        album.drives.append(drive)

        let drivePhoto = DrivePhoto(timestamp: Date(timeIntervalSince1970: 100), imageData: Data([1]))
        drivePhoto.drive = drive
        context.insert(drivePhoto)

        let directPhoto = DrivePhoto(timestamp: Date(timeIntervalSince1970: 50), imageData: Data([2]))
        directPhoto.album = album
        context.insert(directPhoto)

        try context.save()

        XCTAssertEqual(album.allPhotos.count, 2)
        // Sorted by timestamp ascending: directPhoto (50) before drivePhoto (100).
        XCTAssertEqual(album.allPhotos.first?.imageData, Data([2]))
        XCTAssertEqual(album.allPhotos.last?.imageData, Data([1]))
    }

    @MainActor
    func testDirectPhotoDeletedWithAlbum() throws {
        let context = try makeContext()
        let album = Album(name: "Deletable")
        context.insert(album)
        let photo = DrivePhoto(imageData: Data([9]))
        photo.album = album
        context.insert(photo)
        try context.save()

        context.delete(album)
        try context.save()

        let remaining = try context.fetch(FetchDescriptor<DrivePhoto>())
        XCTAssertTrue(remaining.isEmpty, "Direct photos should cascade-delete with their album")
    }

    @MainActor
    func testAllPhotosEmptyWhenAlbumHasNoContent() throws {
        let context = try makeContext()
        let album = Album(name: "Empty")
        context.insert(album)
        try context.save()

        XCTAssertTrue(album.allPhotos.isEmpty)
        XCTAssertEqual(album.totalDistanceMeters, 0)
    }
}
