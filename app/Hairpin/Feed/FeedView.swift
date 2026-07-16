import SwiftUI
import SwiftData

struct FeedView: View {
    @Query(sort: \Drive.startDate, order: .reverse) private var drives: [Drive]
    @Environment(\.modelContext) private var context
    @Environment(AuthManager.self) private var auth

    @State private var communityItems: [KarvaAPI.FeedItem] = []

    var body: some View {
        NavigationStack {
            Group {
                if drives.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            weekSummary
                                .scrollTransition { content, phase in
                                    content
                                        .opacity(phase.isIdentity ? 1 : 0.4)
                                        .scaleEffect(phase.isIdentity ? 1 : 0.92)
                                }
                            if auth.isSignedIn && !communityItems.isEmpty {
                                communitySection
                            }
                            ForEach(drives) { drive in
                                NavigationLink {
                                    DriveDetailView(drive: drive)
                                } label: {
                                    DriveRow(drive: drive)
                                }
                                .buttonStyle(.plain)
                                .scrollTransition { content, phase in
                                    content
                                        .opacity(phase.isIdentity ? 1 : 0.5)
                                        .scaleEffect(phase.isIdentity ? 1 : 0.94)
                                        .offset(y: phase.isIdentity ? 0 : 12)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                    }
                }
            }
            .background(Color.appBackground)
            .navigationTitle("Karva")
            .task { await loadCommunity() }
            .refreshable { await loadCommunity() }
        }
    }

    private var communitySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("COMMUNITY")
                .font(.caption.weight(.bold))
                .kerning(1)
                .foregroundStyle(Color.inkMuted)
            VStack(spacing: 8) {
                ForEach(communityItems) { item in
                    NavigationLink {
                        ProfileView(userId: item.userId, cachedDisplayName: item.displayName)
                    } label: {
                        CommunityRow(item: item)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private func loadCommunity() async {
        guard auth.isSignedIn else { return }
        guard let items = try? await KarvaAPI.feed(limit: 15) else { return }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            communityItems = items
        }
    }

    private var weekSummary: some View {
        let calendar = Calendar.current
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        let weekDrives = drives.filter { $0.startDate >= weekStart }
        let meters = weekDrives.reduce(0) { $0 + $1.distanceMeters }
        let seconds = weekDrives.reduce(0) { $0 + $1.movingSeconds }
        let units = Units.current()

        return VStack(alignment: .leading, spacing: 10) {
            Text("THIS WEEK")
                .font(.caption.weight(.bold))
                .kerning(1)
                .foregroundStyle(Color.inkMuted)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(units.distanceString(meters))
                    .font(.system(size: 40, weight: .heavy).monospacedDigit())
                    .foregroundStyle(Color.ink)
                Text(units.distanceUnit)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.inkMuted)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(weekDrives.count) drive\(weekDrives.count == 1 ? "" : "s")")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.ink)
                    Text(Format.duration(seconds))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Color.inkMuted)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    @State private var emptyGlyphAppeared = false

    private var emptyState: some View {
        VStack(spacing: 18) {
            KarvaGlyph()
                .stroke(
                    Color.hairpinOrange,
                    style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round))
                .frame(width: 84, height: 84)
                .scaleEffect(emptyGlyphAppeared ? 1 : 0.6)
                .opacity(emptyGlyphAppeared ? 1 : 0)
                .onAppear {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.65)) {
                        emptyGlyphAppeared = true
                    }
                }
            Text("Every drive tells a story")
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.ink)
            Text("Hit GO on the Record tab and Karva turns your next drive into a route, stats, and a share-ready card.")
                .font(.subheadline)
                .foregroundStyle(Color.inkMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct DriveRow: View {
    let drive: Drive

    @State private var thumbnail: UIImage?

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .scaledToFill()
                } else {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.hairline)
                        .overlay {
                            Image(systemName: "map")
                                .foregroundStyle(Color.inkMuted)
                        }
                }
            }
            .frame(width: 92, height: 92)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(drive.title)
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                if !drive.placesLine.isEmpty {
                    Text(drive.placesLine)
                        .font(.caption)
                        .foregroundStyle(Color.inkMuted)
                        .lineLimit(1)
                }
                Text(Format.dateLine(drive.startDate))
                    .font(.caption)
                    .foregroundStyle(Color.inkMuted)
                statLine
            }
            Spacer(minLength: 0)
            if !drive.photos.isEmpty {
                Image(systemName: "photo.fill")
                    .font(.caption)
                    .foregroundStyle(Color.inkMuted)
            }
        }
        .padding(10)
        .cardStyle()
        .task(id: drive.id) {
            thumbnail = await MapThumbnailer.shared.image(
                for: drive, size: CGSize(width: 92, height: 92))
        }
    }

    private var statLine: some View {
        let units = Units.current()
        return HStack(spacing: 8) {
            Text("\(units.distanceString(drive.distanceMeters)) \(units.distanceUnit)")
            Text("·").foregroundStyle(Color.hairline)
            Text(Format.duration(drive.movingSeconds))
            Text("·").foregroundStyle(Color.hairline)
            Text("\(units.speedString(drive.avgSpeedMps)) \(units.speedUnit) avg")
        }
        .font(.caption.weight(.semibold).monospacedDigit())
        .foregroundStyle(Color.ink)
    }
}

struct CommunityRow: View {
    let item: KarvaAPI.FeedItem

    var body: some View {
        let units = Units.current()
        return HStack(spacing: 12) {
            Circle()
                .fill(Color.hairline)
                .frame(width: 36, height: 36)
                .overlay {
                    Text(item.displayName.prefix(1).uppercased())
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color.inkMuted)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text("\(item.displayName) drove \(item.title ?? "a route")")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                Text(Format.dateLine(Date(timeIntervalSince1970: item.drivenAt / 1000)))
                    .font(.caption)
                    .foregroundStyle(Color.inkMuted)
            }
            Spacer(minLength: 0)
            Text("\(units.distanceString(item.distanceMeters)) \(units.distanceUnit)")
                .font(.callout.weight(.bold).monospacedDigit())
                .foregroundStyle(Color.ink)
        }
        .padding(10)
        .cardStyle()
    }
}
