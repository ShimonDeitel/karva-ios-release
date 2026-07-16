import SwiftUI

/// A single frame of a Drive Reel, parameterized by playback progress.
/// Rendered offscreen by DriveReelRenderer at 1080x1920 (9:16), once per frame.
struct DriveReelFrame: View {
    static let canvasSize = CGSize(width: 1080, height: 1920)

    let progress: Double
    let drive: Drive
    let route: [RoutePoint]
    let photos: [UIImage]
    let units: Units

    private var routeProgress: Double { ReelTimeline.routeDrawProgress(progress) }
    private var photoSlot: (index: Int, opacity: Double)? {
        ReelTimeline.photoSlot(progress, count: photos.count)
    }
    private var statOpacity: Double { ReelTimeline.statCardOpacity(progress) }

    var body: some View {
        ZStack {
            LinearGradient.blaze

            if let slot = photoSlot, photos.indices.contains(slot.index) {
                Image(uiImage: photos[slot.index])
                    .resizable()
                    .scaledToFill()
                    .frame(width: Self.canvasSize.width, height: Self.canvasSize.height)
                    .clipped()
                    .opacity(slot.opacity)
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.55), location: 0),
                        .init(color: .black.opacity(0.05), location: 0.4),
                        .init(color: .black.opacity(0.7), location: 1),
                    ],
                    startPoint: .top, endPoint: .bottom)
                .opacity(slot.opacity)
            }

            VStack(spacing: 0) {
                HStack {
                    KarvaWordmark(color: .white, size: 34)
                    Spacer()
                }
                .padding(.top, 96)
                .padding(.horizontal, 64)

                Spacer(minLength: 0)

                ZStack {
                    RouteShape(points: route)
                        .trim(from: 0, to: routeProgress)
                        .stroke(.white, style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round))
                        .shadow(color: .black.opacity(0.3), radius: 8)
                    RouteEndpoints(points: route, startColor: .white.opacity(0.9), endColor: .white, dotSize: 22)
                        .opacity(routeProgress >= 0.99 ? 1 : 0)
                }
                .frame(width: 760, height: 760)
                .opacity(1 - ReelTimeline.routeDimOpacity(progress))
                .padding(.bottom, statOpacity > 0.05 ? 60 : 300)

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

    private var statCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text(drive.title)
                    .font(.system(size: 58, weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if !drive.placesLine.isEmpty {
                    Text(drive.placesLine)
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.75))
                        .lineLimit(1)
                }
            }
            HStack(spacing: 56) {
                reelStat("DISTANCE", "\(units.distanceString(drive.distanceMeters)) \(units.distanceUnit)")
                reelStat("TIME", Format.duration(drive.movingSeconds))
                reelStat("AVG", "\(units.speedString(drive.avgSpeedMps)) \(units.speedUnit)")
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
                .font(.system(size: 40, weight: .heavy).monospacedDigit())
                .foregroundStyle(.white)
        }
    }
}
