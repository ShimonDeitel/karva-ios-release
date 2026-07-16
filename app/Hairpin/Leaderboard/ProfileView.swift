import SwiftUI

struct ProfileView: View {
    let userId: String
    var cachedDisplayName: String?

    @State private var profile: KarvaAPI.Profile?
    @State private var isLoading = true
    @State private var loadError = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                if let profile {
                    statsGrid(profile)
                } else if isLoading {
                    ProgressView().padding(.top, 40)
                } else if loadError {
                    Text("Couldn't load this profile.")
                        .font(.subheadline)
                        .foregroundStyle(Color.inkMuted)
                        .padding(.top, 40)
                }
            }
            .padding(16)
        }
        .background(Color.appBackground)
        .navigationTitle(profile?.displayName ?? cachedDisplayName ?? "Driver")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Circle()
                .fill(LinearGradient.blaze)
                .frame(width: 72, height: 72)
                .overlay {
                    Text(initials)
                        .font(.title2.weight(.heavy))
                        .foregroundStyle(.white)
                }
            Text(profile?.displayName ?? cachedDisplayName ?? "Driver")
                .font(.title3.weight(.bold))
                .foregroundStyle(Color.ink)
            if let profile {
                Text("Driving since \(Format.dateLine(Date(timeIntervalSince1970: profile.memberSince / 1000)))")
                    .font(.caption)
                    .foregroundStyle(Color.inkMuted)
            }
        }
        .padding(.top, 12)
    }

    private var initials: String {
        let name = profile?.displayName ?? cachedDisplayName ?? "?"
        let parts = name.split(separator: " ")
        let letters = parts.prefix(2).compactMap(\.first)
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }

    private func statsGrid(_ profile: KarvaAPI.Profile) -> some View {
        let units = Units.current()
        return HStack {
            statBlock("DISTANCE", "\(units.distanceString(profile.totalDistanceMeters)) \(units.distanceUnit)")
            statBlock("DRIVES", "\(profile.driveCount)")
        }
        .padding(16)
        .cardStyle()
    }

    private func statBlock(_ label: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(Color.inkMuted)
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(Color.ink)
        }
        .frame(maxWidth: .infinity)
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            profile = try await KarvaAPI.profile(userId: userId)
        } catch {
            loadError = true
        }
    }
}
