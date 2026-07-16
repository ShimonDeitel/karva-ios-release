import XCTest
@testable import Hairpin

final class ReelTimelineTests: XCTestCase {
    func testRouteDrawProgress() {
        XCTAssertEqual(ReelTimeline.routeDrawProgress(0), 0)
        XCTAssertEqual(ReelTimeline.routeDrawProgress(0.19), 0.5, accuracy: 0.001)
        XCTAssertEqual(ReelTimeline.routeDrawProgress(ReelTimeline.routeEnd), 1, accuracy: 0.001)
        XCTAssertEqual(ReelTimeline.routeDrawProgress(0.9), 1)
    }

    func testPhotoSlotNoPhotos() {
        XCTAssertNil(ReelTimeline.photoSlot(0.5, count: 0))
    }

    func testPhotoSlotOutsideSegment() {
        XCTAssertNil(ReelTimeline.photoSlot(0.1, count: 3))
        XCTAssertNil(ReelTimeline.photoSlot(0.9, count: 3))
    }

    func testPhotoSlotDistributesAcrossSegment() {
        let span = (ReelTimeline.photosEnd - ReelTimeline.routeEnd) / 3
        let midOfFirst = ReelTimeline.routeEnd + span * 0.5
        let midOfSecond = ReelTimeline.routeEnd + span * 1.5
        let midOfThird = ReelTimeline.routeEnd + span * 2.5

        XCTAssertEqual(ReelTimeline.photoSlot(midOfFirst, count: 3)?.index, 0)
        XCTAssertEqual(ReelTimeline.photoSlot(midOfSecond, count: 3)?.index, 1)
        XCTAssertEqual(ReelTimeline.photoSlot(midOfThird, count: 3)?.index, 2)
    }

    func testPhotoSlotCapsAtFivePhotos() {
        let span = (ReelTimeline.photosEnd - ReelTimeline.routeEnd) / 5
        let midOfLast = ReelTimeline.routeEnd + span * 4.5
        XCTAssertEqual(ReelTimeline.photoSlot(midOfLast, count: 20)?.index, 4)
    }

    func testPhotoSlotOpacityFadesAtEdges() {
        let span = (ReelTimeline.photosEnd - ReelTimeline.routeEnd) / 2
        let slotStart = ReelTimeline.routeEnd
        let justAfterStart = slotStart + span * 0.01
        let middle = slotStart + span * 0.5
        let justBeforeEnd = slotStart + span * 0.99

        XCTAssertLessThan(ReelTimeline.photoSlot(justAfterStart, count: 2)?.opacity ?? 1, 0.2)
        XCTAssertEqual(ReelTimeline.photoSlot(middle, count: 2)?.opacity ?? 0, 1, accuracy: 0.01)
        XCTAssertLessThan(ReelTimeline.photoSlot(justBeforeEnd, count: 2)?.opacity ?? 1, 0.2)
    }

    func testStatCardOpacityTiming() {
        XCTAssertEqual(ReelTimeline.statCardOpacity(0), 0)
        XCTAssertEqual(ReelTimeline.statCardOpacity(ReelTimeline.statsStart), 0)
        XCTAssertEqual(ReelTimeline.statCardOpacity(1.0), 1)
        XCTAssertGreaterThan(ReelTimeline.statCardOpacity(0.95), 0.5)
    }

    func testRouteDimTracksStatOpacity() {
        XCTAssertEqual(ReelTimeline.routeDimOpacity(1.0), ReelTimeline.statCardOpacity(1.0) * 0.5)
        XCTAssertEqual(ReelTimeline.routeDimOpacity(0), 0)
    }
}
