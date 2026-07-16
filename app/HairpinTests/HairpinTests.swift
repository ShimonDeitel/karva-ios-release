import XCTest
@testable import Hairpin

final class RouteCodecTests: XCTestCase {
    func testRoundTrip() {
        let points = [
            RoutePoint(latitude: 36.27, longitude: -121.80, speedMps: 21.4, timeOffset: 0),
            RoutePoint(latitude: 36.28, longitude: -121.81, speedMps: 24.9, timeOffset: 12.5),
            RoutePoint(latitude: -33.86, longitude: 151.21, speedMps: 0, timeOffset: 60),
        ]
        let decoded = RouteCodec.decode(RouteCodec.encode(points))
        XCTAssertEqual(decoded, points)
    }

    func testEmpty() {
        XCTAssertEqual(RouteCodec.encode([]).count, 0)
        XCTAssertEqual(RouteCodec.decode(Data()), [])
    }

    func testGarbageDataIsSafe() {
        let garbage = Data((0..<100).map { UInt8($0) })
        // 100 bytes = 3 complete records + 4 trailing bytes; must not crash.
        let decoded = RouteCodec.decode(garbage)
        XCTAssertLessThanOrEqual(decoded.count, 3)
    }

    func testInvalidCoordinatesDropped() {
        var data = RouteCodec.encode([RoutePoint(latitude: 12, longitude: 34, speedMps: 1, timeOffset: 0)])
        data.append(RouteCodec.encode([RoutePoint(latitude: 999, longitude: 34, speedMps: 1, timeOffset: 1)]))
        XCTAssertEqual(RouteCodec.decode(data).count, 1)
    }
}

final class UnitsTests: XCTestCase {
    func testMiles() {
        let units = Units(usesMiles: true)
        XCTAssertEqual(units.distanceString(1609.344), "1.0")
        XCTAssertEqual(units.distanceUnit, "mi")
        XCTAssertEqual(units.speedString(26.8224), "60")
        XCTAssertEqual(units.speedUnit, "mph")
    }

    func testKilometers() {
        let units = Units(usesMiles: false)
        XCTAssertEqual(units.distanceString(5000), "5.0")
        XCTAssertEqual(units.distanceUnit, "km")
        XCTAssertEqual(units.speedString(27.7778), "100")
        XCTAssertEqual(units.speedUnit, "km/h")
    }

    func testLongDistanceDropsDecimal() {
        let units = Units(usesMiles: false)
        XCTAssertEqual(units.distanceString(250_000), "250")
    }
}

final class FormatTests: XCTestCase {
    func testDurationUnderHour() {
        XCTAssertEqual(Format.duration(65), "1:05")
        XCTAssertEqual(Format.duration(0), "0:00")
    }

    func testDurationOverHour() {
        XCTAssertEqual(Format.duration(3600 + 23 * 60 + 45), "1:23:45")
    }

    func testDefaultTitles() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!

        func date(hour: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 7, day: 15, hour: hour))!
        }
        XCTAssertEqual(Format.defaultTitle(for: date(hour: 8), calendar: calendar), "Morning Drive")
        XCTAssertEqual(Format.defaultTitle(for: date(hour: 12), calendar: calendar), "Midday Drive")
        XCTAssertEqual(Format.defaultTitle(for: date(hour: 15), calendar: calendar), "Afternoon Drive")
        XCTAssertEqual(Format.defaultTitle(for: date(hour: 20), calendar: calendar), "Evening Drive")
        XCTAssertEqual(Format.defaultTitle(for: date(hour: 2), calendar: calendar), "Night Drive")
    }
}

final class DemoDataTests: XCTestCase {
    func testSyntheticRouteIsPlausible() {
        let points = DemoData.syntheticRoute(
            baseLat: 36.43, baseLon: -121.92, wiggle: 1.6, scale: 0.045, pointCount: 340)
        XCTAssertEqual(points.count, 340)
        let stats = DemoData.stats(for: points)
        XCTAssertGreaterThan(stats.distance, 1000)
        XCTAssertGreaterThan(stats.maxSpeed, 5)
        XCTAssertGreaterThan(points.last!.timeOffset, 60)
        // Monotonic time.
        for (a, b) in zip(points, points.dropFirst()) {
            XCTAssertLessThanOrEqual(a.timeOffset, b.timeOffset)
        }
    }
}

final class GPXTests: XCTestCase {
    @MainActor
    func testDocumentStructureAndEscaping() {
        let points = [
            RoutePoint(latitude: 36.27, longitude: -121.80, speedMps: 20, timeOffset: 0),
            RoutePoint(latitude: 36.28, longitude: -121.81, speedMps: 22, timeOffset: 10),
        ]
        let drive = Drive(
            title: "Coast & Canyon <Run>",
            startDate: Date(timeIntervalSince1970: 1_700_000_000),
            endDate: Date(timeIntervalSince1970: 1_700_003_600),
            distanceMeters: 5000,
            movingSeconds: 3400,
            maxSpeedMps: 30,
            routeData: RouteCodec.encode(points))
        let doc = GPX.document(for: drive)
        XCTAssertTrue(doc.contains("<gpx"))
        XCTAssertTrue(doc.contains("Coast &amp; Canyon &lt;Run&gt;"))
        XCTAssertEqual(doc.components(separatedBy: "<trkpt").count - 1, 2)
    }
}
