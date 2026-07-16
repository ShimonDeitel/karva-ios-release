import SwiftUI

/// A single frame of an Album Reel — cycles through each drive's route, then
/// through the album's photos (whichever segments actually have content),
/// closing on an aggregate stat card.
struct AlbumReelFrame: View {
    static let canvasSize = CGSize(width: 1080, height: 1920)

    let progress: Double
    let album: AlbumReelData
    let timeline: AlbumReelTimeline
    let units: Units

    private var introOpacity: Double { timeline.introOpacity(progress) }
    private var driveSlot: (index: Int, drawProgress: Double, opacity: Double)? {
        timeline.driveSlot(progress, count: album.drives.count)
    }
    private var photoSlot: (index: Int, opacity: Double)? {
        timeline.photoSlot(progress, count: album.photos.count)
    }
    private var statOpacity: Double { timeline.statCardOpacity(progress) }

    var body: some View {
        ZStack {
            LinearGradient.blaze

            if let slot = photoSlot, album.photos.indices.contains(slot.index) {
                Image(uiImage: album.photos[slot.index])
                    .resizable()
                    .scaledToFill()
                    .frame(width: Self.canvasSize.width, height: Self.canvasSize.height)
                    .clipped()
                    .opacity(slot.opacity)
                scrim.opacity(slot.opacity)
            }

            VStack(spacing: 0) {
                HStack {
                    KarvaWordmark(color: .white, size: 34)
                    Spacer()
                }
                .padding(.top, 96)
                .padding(.horizontal, 64)

                Spacer(minLength: 0)

                VStack(spacing: 20) {
                    Text(album.name)
                        .font(.system(size: 44, weight: .heavy))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .opacity(introOpacity * (1 - statOpacity) * (photoSlot == nil ? 1 : 1 - (photoSlot?.opacity ?? 0) * 0.6))

                    if let slot = driveSlot, album.drives.indices.contains(slot.index) {
                        let info = album.drives[slot.index]
                        VStack(spacing: 12) {
                            RouteShape(points: info.route)
                                .trim(from: 0, to: slot.drawProgress)
                                .stroke(.white, style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
                                .shadow(color: .black.opacity(0.3), radius: 8)
                                .frame(width: 640, height: 640)
                            Text(info.title)
                                .font(.system(size: 26, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))
                                .lineLimit(1)
                        }
                        .opacity(slot.opacity)
                    }
                }

                Spacer(minLength: 0)
            }

            VStack {
                Spacer()
                statCard
                    .opacity(statOpacity)
                    .offset(y: (1 - statOpacity) * 60)
            }
            .padding(.bottom, 140)
        }
        .frame(width: Self.canvasSize.width, height: Self.canvasSize.height)
        .background(Color.black)
        .compositingGroup()
    }

    private var scrim: some View {
        LinearGradient(
            stops: [
                .init(color: .black.opacity(0.55), location: 0),
                .init(color: .black.opacity(0.05), location: 0.4),
                .init(color: .black.opacity(0.7), location: 1),
            ],
            startPoint: .top, endPoint: .bottom)
    }

    private var statCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(album.name)
                .font(.system(size: 52, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
            HStack(spacing: 50) {
                reelStat("DRIVES", "\(album.drives.count)")
                reelStat("DISTANCE", "\(units.distanceString(album.totalDistanceMeters)) \(units.distanceUnit)")
                reelStat("TIME", Format.duration(album.totalMovingSeconds))
            }
        }
        .padding(.horizontal, 64)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func reelStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 20, weight: .bold))
                .kerning(1.5)
                .foregroundStyle(.white.opacity(0.65))
            Text(value)
                .font(.system(size: 36, weight: .heavy).monospacedDigit())
                .foregroundStyle(.white)
        }
    }
}
