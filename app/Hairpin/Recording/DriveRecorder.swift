import Foundation
import CoreLocation
import Observation

@MainActor
@Observable
final class DriveRecorder: NSObject {
    enum Phase: Equatable {
        case idle
        case recording
        case autoPaused
    }

    private(set) var phase: Phase = .idle
    private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private(set) var coordinates: [CLLocationCoordinate2D] = []
    private(set) var distanceMeters: Double = 0
    private(set) var movingSeconds: Double = 0
    private(set) var maxSpeedMps: Double = 0
    private(set) var currentSpeedMps: Double = 0
    private(set) var startDate: Date?
    private(set) var horizontalAccuracy: Double = -1

    var isRecording: Bool { phase != .idle }

    private var points: [RoutePoint] = []
    private let manager = CLLocationManager()
    private var lastLocation: CLLocation?
    private var stillSince: Date?

    /// Below this speed the driver is considered stopped (m/s).
    private let stillSpeed: Double = 0.8
    /// Standstill longer than this triggers auto-pause (s).
    private let autoPauseAfter: Double = 12
    /// Moving faster than this resumes from auto-pause (m/s).
    private let resumeSpeed: Double = 1.6

    override init() {
        super.init()
        manager.delegate = self
        authorization = manager.authorizationStatus
    }

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    func start() {
        guard phase == .idle else { return }
        points = []
        coordinates = []
        distanceMeters = 0
        movingSeconds = 0
        maxSpeedMps = 0
        currentSpeedMps = 0
        lastLocation = nil
        stillSince = nil
        startDate = Date()

        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
        manager.activityType = .automotiveNavigation
        manager.pausesLocationUpdatesAutomatically = false
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
        phase = .recording
    }

    /// Stops recording and returns the captured drive.
    /// The caller decides whether the draft is worth saving.
    func finish() -> DriveDraft? {
        guard phase != .idle, let start = startDate else { return nil }
        stopUpdates()
        let draft = DriveDraft(
            startDate: start,
            endDate: Date(),
            distanceMeters: distanceMeters,
            movingSeconds: movingSeconds,
            maxSpeedMps: maxSpeedMps,
            points: points)
        reset()
        return draft
    }

    func discard() {
        stopUpdates()
        reset()
    }

    private func stopUpdates() {
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
    }

    private func reset() {
        phase = .idle
        startDate = nil
        lastLocation = nil
        stillSince = nil
        currentSpeedMps = 0
    }

    private var autoPauseEnabled: Bool {
        UserDefaults.standard.object(forKey: "autoPauseEnabled") as? Bool ?? true
    }

    fileprivate func ingest(_ locations: [CLLocation]) {
        for location in locations {
            horizontalAccuracy = location.horizontalAccuracy
            guard location.horizontalAccuracy >= 0, location.horizontalAccuracy <= 50 else { continue }
            var speed = max(0, location.speed)
            currentSpeedMps = speed
            guard phase != .idle, let start = startDate else { continue }

            if let last = lastLocation {
                let dt = location.timestamp.timeIntervalSince(last.timestamp)
                guard dt > 0 else { continue }
                let d = location.distance(from: last)
                // Ignore teleport glitches (over 324 km/h between fixes).
                guard d / dt < 90 else { continue }

                // Some fixes carry no speed (simulator, tunnels); derive it from movement.
                if location.speed < 0 {
                    speed = d / dt
                    currentSpeedMps = speed
                }

                if speed < stillSpeed {
                    if stillSince == nil { stillSince = location.timestamp }
                    if autoPauseEnabled, phase == .recording,
                       let still = stillSince,
                       location.timestamp.timeIntervalSince(still) >= autoPauseAfter {
                        phase = .autoPaused
                    }
                } else {
                    stillSince = nil
                    if phase == .autoPaused, speed >= resumeSpeed {
                        phase = .recording
                    }
                }

                if phase == .recording {
                    if d >= 1 { distanceMeters += d }
                    if speed > 0.5 { movingSeconds += min(dt, 10) }
                    maxSpeedMps = max(maxSpeedMps, speed)
                }
            }

            lastLocation = location
            if phase == .recording {
                points.append(RoutePoint(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    speedMps: speed,
                    timeOffset: location.timestamp.timeIntervalSince(start)))
                coordinates.append(location.coordinate)
            }
        }
    }

    fileprivate func updateAuthorization(_ status: CLAuthorizationStatus) {
        authorization = status
    }
}

extension DriveRecorder: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in self.updateAuthorization(status) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in self.ingest(locations) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Transient location errors are expected (tunnels, cold GPS); keep recording.
    }
}
