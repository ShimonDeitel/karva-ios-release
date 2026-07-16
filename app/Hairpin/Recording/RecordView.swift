import SwiftUI
import MapKit
import SwiftData

struct RecordView: View {
    @Environment(DriveRecorder.self) private var recorder
    @Environment(AuthManager.self) private var auth
    @Environment(\.modelContext) private var context

    @State private var camera: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var showFinishDialog = false
    @State private var showTooShortAlert = false
    @State private var showDeniedAlert = false
    @State private var savedDrive: Drive?
    @State private var recPulse = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $camera) {
                UserAnnotation()
                if recorder.coordinates.count > 1 {
                    MapPolyline(coordinates: recorder.coordinates)
                        .stroke(
                            Color.hairpinOrange,
                            style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                }
            }
            .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
            .mapControls {
                MapUserLocationButton()
                MapCompass()
            }

            VStack(spacing: 12) {
                if recorder.phase == .autoPaused {
                    Label("Auto-paused", systemImage: "pause.circle.fill")
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                controlPanel
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: recorder.phase)
        }
        .confirmationDialog("Finish drive?", isPresented: $showFinishDialog, titleVisibility: .visible) {
            Button("Save Drive") { saveDrive() }
            Button("Discard Drive", role: .destructive) { recorder.discard() }
            Button("Keep Recording", role: .cancel) {}
        }
        .alert("Not enough movement", isPresented: $showTooShortAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("That drive was too short to save. Drive at least a couple hundred meters and try again.")
        }
        .alert("Location access needed", isPresented: $showDeniedAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Karva needs location access to record your drives. Enable it in Settings.")
        }
        .sheet(item: $savedDrive) { drive in
            NavigationStack {
                DriveDetailView(drive: drive, isFreshSave: true)
            }
        }
    }

    private var controlPanel: some View {
        VStack(spacing: 14) {
            if recorder.isRecording, let start = recorder.startDate {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.hairpinOrange)
                        .frame(width: 8, height: 8)
                        .opacity(recPulse ? 1 : 0.25)
                    Text("RECORDING")
                        .font(.caption2.weight(.bold))
                        .kerning(1)
                        .foregroundStyle(Color.inkMuted)
                }
                .onAppear {
                    withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                        recPulse = true
                    }
                }

                TimelineView(.periodic(from: .now, by: 1)) { timeline in
                    let elapsed = timeline.date.timeIntervalSince(start)
                    liveStats(elapsed: elapsed)
                }
            }

            HStack {
                if recorder.isRecording {
                    Spacer()
                    Button {
                        Haptics.medium()
                        showFinishDialog = true
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color.ink)
                                .frame(width: 72, height: 72)
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.hairpinOrange)
                                .frame(width: 26, height: 26)
                        }
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel("Stop recording")
                    Spacer()
                } else {
                    Spacer()
                    Button {
                        Haptics.medium()
                        startTapped()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(LinearGradient.blaze)
                                .frame(width: 84, height: 84)
                                .shadow(color: Color.hairpinOrange.opacity(0.45), radius: 12, y: 4)
                            Text("GO")
                                .font(.system(size: 24, weight: .heavy))
                                .foregroundStyle(.white)
                        }
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel("Start recording")
                    Spacer()
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .cardStyle()
    }

    private func liveStats(elapsed: TimeInterval) -> some View {
        let units = Units.current()
        return VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(units.speedString(recorder.currentSpeedMps))
                    .font(.system(size: 56, weight: .heavy).monospacedDigit())
                    .foregroundStyle(Color.ink)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: recorder.currentSpeedMps)
                Text(units.speedUnit)
                    .font(.headline)
                    .foregroundStyle(Color.inkMuted)
            }
            HStack {
                miniStat(label: "TIME", value: Format.duration(elapsed))
                Divider().frame(height: 28)
                miniStat(label: "DISTANCE", value: "\(units.distanceString(recorder.distanceMeters)) \(units.distanceUnit)")
                Divider().frame(height: 28)
                miniStat(label: "MAX", value: "\(units.speedString(recorder.maxSpeedMps)) \(units.speedUnit)")
            }
        }
    }

    private func miniStat(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(Color.inkMuted)
            Text(value)
                .font(.callout.weight(.bold).monospacedDigit())
                .foregroundStyle(Color.ink)
        }
        .frame(maxWidth: .infinity)
    }

    private func startTapped() {
        switch recorder.authorization {
        case .notDetermined:
            recorder.requestPermission()
        case .denied, .restricted:
            showDeniedAlert = true
        default:
            recorder.start()
        }
    }

    private func saveDrive() {
        guard let draft = recorder.finish() else { return }
        guard draft.points.count >= 2, draft.distanceMeters >= 150 else {
            Haptics.warning()
            showTooShortAlert = true
            return
        }
        Haptics.success()
        let drive = Drive(
            title: Format.defaultTitle(for: draft.startDate),
            startDate: draft.startDate,
            endDate: draft.endDate,
            distanceMeters: draft.distanceMeters,
            movingSeconds: draft.movingSeconds,
            maxSpeedMps: draft.maxSpeedMps,
            routeData: RouteCodec.encode(draft.points))
        context.insert(drive)
        try? context.save()
        savedDrive = drive
        auth.syncDrive(driveId: drive.id.uuidString, distanceMeters: drive.distanceMeters, drivenAt: drive.startDate, title: drive.title)

        // Best-effort place names; fills in whenever geocoding responds.
        let first = draft.points.first
        let last = draft.points.last
        Task {
            if let f = first,
               let name = await Geo.placeName(latitude: f.latitude, longitude: f.longitude) {
                drive.startPlace = name
            }
            if let l = last,
               let name = await Geo.placeName(latitude: l.latitude, longitude: l.longitude) {
                drive.endPlace = name
            }
            try? context.save()
        }
    }
}
