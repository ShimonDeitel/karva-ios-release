import SwiftUI
import SwiftData
import Charts

struct YouView: View {
    @Query(sort: \Drive.startDate, order: .reverse) private var drives: [Drive]
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    totalsCard
                    weeklyChart
                    recordsCard
                }
                .padding(16)
            }
            .background(Color.appBackground)
            .navigationTitle("You")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundStyle(Color.inkMuted)
                    }
                    .accessibilityIdentifier("youSettingsButton")
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
        }
    }

    private var totalsCard: some View {
        let units = Units.current()
        let meters = drives.reduce(0) { $0 + $1.distanceMeters }
        let seconds = drives.reduce(0) { $0 + $1.movingSeconds }
        let photos = drives.reduce(0) { $0 + $1.photos.count }

        return VStack(alignment: .leading, spacing: 12) {
            Text("ALL TIME")
                .font(.caption.weight(.bold))
                .kerning(1)
                .foregroundStyle(Color.inkMuted)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(units.distanceString(meters))
                    .font(.system(size: 44, weight: .heavy).monospacedDigit())
                    .foregroundStyle(Color.ink)
                Text(units.distanceUnit)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.inkMuted)
            }
            HStack {
                statBlock("DRIVES", "\(drives.count)")
                statBlock("TIME", Format.duration(seconds))
                statBlock("PHOTOS", "\(photos)")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func statBlock(_ label: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(Color.inkMuted)
            Text(value)
                .font(.callout.weight(.bold).monospacedDigit())
                .foregroundStyle(Color.ink)
        }
        .frame(maxWidth: .infinity)
    }

    private struct WeekBucket: Identifiable {
        let id: Date
        let label: String
        let distance: Double
    }

    private var weekBuckets: [WeekBucket] {
        let calendar = Calendar.current
        let units = Units.current()
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: Date())?.start else {
            return []
        }
        return (0..<8).reversed().compactMap { offset in
            guard let weekStart = calendar.date(byAdding: .weekOfYear, value: -offset, to: thisWeek),
                  let weekEnd = calendar.date(byAdding: .weekOfYear, value: 1, to: weekStart) else {
                return nil
            }
            let meters = drives
                .filter { $0.startDate >= weekStart && $0.startDate < weekEnd }
                .reduce(0) { $0 + $1.distanceMeters }
            let label = weekStart.formatted(.dateTime.month(.abbreviated).day())
            return WeekBucket(id: weekStart, label: label, distance: units.distanceValue(meters))
        }
    }

    private var weeklyChart: some View {
        let units = Units.current()
        return VStack(alignment: .leading, spacing: 12) {
            Text("LAST 8 WEEKS (\(units.distanceUnit.uppercased()))")
                .font(.caption.weight(.bold))
                .kerning(1)
                .foregroundStyle(Color.inkMuted)
            Chart(weekBuckets) { bucket in
                BarMark(
                    x: .value("Week", bucket.label),
                    y: .value("Distance", bucket.distance))
                .foregroundStyle(LinearGradient.blaze)
                .cornerRadius(4)
            }
            .frame(height: 160)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var recordsCard: some View {
        let units = Units.current()
        let longest = drives.max { $0.distanceMeters < $1.distanceMeters }
        let fastest = drives.max { $0.maxSpeedMps < $1.maxSpeedMps }
        let mostPhotos = drives.max { $0.photos.count < $1.photos.count }

        return VStack(alignment: .leading, spacing: 14) {
            Text("RECORDS")
                .font(.caption.weight(.bold))
                .kerning(1)
                .foregroundStyle(Color.inkMuted)
            if drives.isEmpty {
                Text("Record a drive to start setting records.")
                    .font(.subheadline)
                    .foregroundStyle(Color.inkMuted)
            } else {
                if let longest {
                    recordRow(
                        icon: "road.lanes",
                        label: "Longest drive",
                        value: "\(units.distanceString(longest.distanceMeters)) \(units.distanceUnit)",
                        detail: longest.title)
                }
                if let fastest, fastest.maxSpeedMps > 0 {
                    recordRow(
                        icon: "gauge.with.dots.needle.67percent",
                        label: "Top speed",
                        value: "\(units.speedString(fastest.maxSpeedMps)) \(units.speedUnit)",
                        detail: fastest.title)
                }
                if let mostPhotos, !mostPhotos.photos.isEmpty {
                    recordRow(
                        icon: "photo.stack",
                        label: "Most photos",
                        value: "\(mostPhotos.photos.count)",
                        detail: mostPhotos.title)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func recordRow(icon: String, label: String, value: String, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.hairpinOrange)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Color.inkMuted)
                    .lineLimit(1)
            }
            Spacer()
            Text(value)
                .font(.callout.weight(.bold).monospacedDigit())
                .foregroundStyle(Color.ink)
        }
    }
}
