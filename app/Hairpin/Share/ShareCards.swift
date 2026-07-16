import SwiftUI
import UIKit

enum CardTheme: String, CaseIterable, Identifiable {
    case blaze
    case paper
    case asphalt
    case snapshot
    case photo

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .blaze: return "Blaze"
        case .paper: return "Paper"
        case .asphalt: return "Asphalt"
        case .snapshot: return "Map"
        case .photo: return "Photo"
        }
    }

    var isPro: Bool {
        switch self {
        case .blaze, .paper: return false
        case .asphalt, .snapshot, .photo: return true
        }
    }
}

enum CardFormat: String, CaseIterable, Identifiable {
    case square
    case portrait
    case story

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .square: return "1:1"
        case .portrait: return "4:5"
        case .story: return "9:16"
        }
    }

    /// Point size; rendered at 3x for 1080px-wide output.
    var size: CGSize {
        switch self {
        case .square: return CGSize(width: 360, height: 360)
        case .portrait: return CGSize(width: 360, height: 450)
        case .story: return CGSize(width: 360, height: 640)
        }
    }
}

struct ShareCardView: View {
    let drive: Drive
    let route: [RoutePoint]
    let theme: CardTheme
    let format: CardFormat
    let units: Units
    let showMaxSpeed: Bool
    var mapImage: UIImage?
    var photoImage: UIImage?

    var body: some View {
        ZStack {
            background
            content
        }
        .frame(width: format.size.width, height: format.size.height)
        .clipped()
    }

    // MARK: Theme styling

    private var textPrimary: Color {
        switch theme {
        case .blaze, .asphalt, .snapshot, .photo: return .white
        case .paper: return Color(red: 0.126, green: 0.114, blue: 0.102)
        }
    }

    private var textSecondary: Color {
        switch theme {
        case .blaze: return .white.opacity(0.75)
        case .paper: return Color(red: 0.431, green: 0.412, blue: 0.388)
        case .asphalt, .snapshot, .photo: return .white.opacity(0.7)
        }
    }

    private var routeColor: Color {
        switch theme {
        case .blaze: return .white
        case .paper, .asphalt: return .hairpinOrange
        case .snapshot, .photo: return .white
        }
    }

    @ViewBuilder
    private var background: some View {
        switch theme {
        case .blaze:
            LinearGradient.blaze
        case .paper:
            Color(red: 0.976, green: 0.973, blue: 0.965)
        case .asphalt:
            Color(red: 0.075, green: 0.078, blue: 0.094)
        case .snapshot:
            if let mapImage {
                Image(uiImage: mapImage)
                    .resizable()
                    .scaledToFill()
                scrim
            } else {
                Color(red: 0.075, green: 0.078, blue: 0.094)
            }
        case .photo:
            if let photoImage {
                Image(uiImage: photoImage)
                    .resizable()
                    .scaledToFill()
                scrim
            } else {
                LinearGradient.blaze
            }
        }
    }

    private var scrim: some View {
        LinearGradient(
            stops: [
                .init(color: .black.opacity(0.38), location: 0),
                .init(color: .black.opacity(0.05), location: 0.35),
                .init(color: .black.opacity(0.62), location: 1),
            ],
            startPoint: .top, endPoint: .bottom)
    }

    private var drawsRouteLine: Bool {
        theme != .snapshot
    }

    // MARK: Layout

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                KarvaWordmark(color: theme == .paper ? .hairpinOrange : textPrimary, size: 13)
                Spacer()
                Text(drive.startDate.formatted(date: .abbreviated, time: .omitted).uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .kerning(1.2)
                    .foregroundStyle(textSecondary)
            }

            Spacer(minLength: 8)

            if drawsRouteLine {
                ZStack {
                    RouteShape(points: route)
                        .stroke(
                            routeColor,
                            style: StrokeStyle(
                                lineWidth: theme == .asphalt ? 4.5 : 4,
                                lineCap: .round, lineJoin: .round))
                        .shadow(
                            color: theme == .asphalt ? Color.hairpinOrange.opacity(0.75) : .black.opacity(theme == .photo ? 0.4 : 0),
                            radius: theme == .asphalt ? 10 : 3)
                    RouteEndpoints(
                        points: route,
                        startColor: theme == .paper ? Color(red: 0.126, green: 0.114, blue: 0.102) : .white.opacity(0.9),
                        endColor: theme == .paper || theme == .asphalt ? .hairpinOrange : .white)
                }
                .padding(.horizontal, format == .story ? 34 : 26)
                .frame(maxHeight: .infinity)
            } else {
                Spacer()
            }

            Spacer(minLength: 8)

            VStack(alignment: .leading, spacing: format == .story ? 14 : 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(drive.title)
                        .font(.system(size: format == .story ? 26 : 21, weight: .heavy))
                        .foregroundStyle(textPrimary)
                        .lineLimit(1)
                    if !drive.placesLine.isEmpty {
                        Text(drive.placesLine)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(textSecondary)
                            .lineLimit(1)
                    }
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text("DISTANCE")
                        .font(.system(size: 9, weight: .bold))
                        .kerning(1)
                        .foregroundStyle(textSecondary)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(units.distanceString(drive.distanceMeters))
                            .font(.system(size: format == .story ? 44 : 34, weight: .heavy).monospacedDigit())
                            .foregroundStyle(textPrimary)
                            .lineLimit(1)
                            .fixedSize()
                        Text(units.distanceUnit)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(textSecondary)
                    }
                }

                HStack(alignment: .top, spacing: 0) {
                    statColumn("TIME", Format.duration(drive.movingSeconds))
                    Spacer(minLength: 12)
                    statColumn("AVG", "\(units.speedString(drive.avgSpeedMps)) \(units.speedUnit)")
                    if showMaxSpeed {
                        Spacer(minLength: 12)
                        statColumn("MAX", "\(units.speedString(drive.maxSpeedMps)) \(units.speedUnit)")
                    }
                }
            }
        }
        .padding(format == .story ? 28 : 22)
    }

    private func statColumn(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .kerning(1)
                .foregroundStyle(textSecondary)
            Text(value)
                .font(.system(size: 15, weight: .heavy).monospacedDigit())
                .foregroundStyle(textPrimary)
        }
    }
}

@MainActor
enum CardRenderer {
    static func render(
        drive: Drive,
        route: [RoutePoint],
        theme: CardTheme,
        format: CardFormat,
        units: Units,
        showMaxSpeed: Bool,
        mapImage: UIImage?,
        photoImage: UIImage?
    ) -> UIImage? {
        let card = ShareCardView(
            drive: drive, route: route, theme: theme, format: format,
            units: units, showMaxSpeed: showMaxSpeed,
            mapImage: mapImage, photoImage: photoImage)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage
    }
}
