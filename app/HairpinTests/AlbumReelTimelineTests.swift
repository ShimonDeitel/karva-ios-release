import XCTest
@testable import Hairpin

final class AlbumReelTimelineTests: XCTestCase {
    func testNoDrivesNoPhotosCollapsesToIntroAndStats() {
        let timeline = AlbumReelTimeline(hasDrives: false, hasPhotos: false)
        XCTAssertNil(timeline.driveSlot(0.5, count: 0))
        XCTAssertNil(timeline.photoSlot(0.5, count: 0))
        XCTAssertGreaterThan(timeline.statCardOpacity(0.9), 0)
    }

    func testDrivesOnlyGetsFullMiddleWindow() {
        let timeline = AlbumReelTimeline(hasDrives: true, hasPhotos: false)
        XCTAssertNotNil(timeline.driveSlot(0.4, count: 3))
        XCTAssertNil(timeline.photoSlot(0.4, count: 3), "No photos means the photo phase should never activate")
        XCTAssertEqual(timeline.photosEnd, timeline.drivesEnd, accuracy: 0.0001)
    }

    func testPhotosOnlyGetsFullMiddleWindow() {
        let timeline = AlbumReelTimeline(hasDrives: false, hasPhotos: true)
        XCTAssertNil(timeline.driveSlot(0.4, count: 3))
        XCTAssertNotNil(timeline.photoSlot(0.4, count: 3))
    }

    func testBothShareTheMiddleWindowRoughlyEvenly() {
        // hasDrives: false collapses drivesEnd down to exactly introEnd, giving
        // a reference point to measure the drive segment's own span from.
        let introEnd = AlbumReelTimeline(hasDrives: false, hasPhotos: false).drivesEnd

        let timeline = AlbumReelTimeline(hasDrives: true, hasPhotos: true)
        let driveSpan = timeline.drivesEnd - introEnd
        let photoSpan = timeline.photosEnd - timeline.drivesEnd
        XCTAssertEqual(driveSpan, photoSpan, accuracy: 0.01)
    }

    func testDriveSlotCyclesThroughMultipleDrives() {
        let timeline = AlbumReelTimeline(hasDrives: true, hasPhotos: false)
        let span = timeline.drivesEnd
        let firstMid = span * 0.25
        let secondMid = span * 0.75
        XCTAssertEqual(timeline.driveSlot(firstMid, count: 2)?.index, 0)
        XCTAssertEqual(timeline.driveSlot(secondMid, count: 2)?.index, 1)
    }

    func testDriveSlotCapsAtSixDrives() {
        let timeline = AlbumReelTimeline(hasDrives: true, hasPhotos: false)
        let span = timeline.drivesEnd / 6
        let lastSlotMid = span * 5.5
        XCTAssertEqual(timeline.driveSlot(lastSlotMid, count: 20)?.index, 5)
    }
}
