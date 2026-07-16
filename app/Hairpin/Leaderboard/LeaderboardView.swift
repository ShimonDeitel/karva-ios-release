import SwiftUI
import AuthenticationServices

struct LeaderboardView: View {
    @Environment(AuthManager.self) private var auth
    @State private var entries: [KarvaAPI.LeaderboardEntry] = []
    @State private var isLoading = false
    @State private var loadError: String?

    var body: some View {
        NavigationStack {
            Group {
                if !auth.isSignedIn {
                    joinPrompt
                } else if isLoading && entries.isEmpty {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let loadError, entries.isEmpty {
                    errorState(loadError)
                } else if entries.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .background(Color.appBackground)
            .navigationTitle("Leaderboard")
            .task { await refresh() }
            .refreshable { await refresh() }
        }
    }

    private var joinPrompt: some View {
        VStack(spacing: 18) {
            Spacer()
            KarvaGlyph()
                .stroke(Color.hairpinOrange, style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round))
                .frame(width: 72, height: 72)
            Text("Who drives the most?")
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.ink)
            Text("Sign in to join the leaderboard and Community feed. Only your name, total mileage, and each drive's title and date are shared — your routes and photos stay on this device.")
                .font(.subheadline)
                .foregroundStyle(Color.inkMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)

            if auth.isSigningIn {
                ProgressView()
            } else {
                SignInWithAppleButton(.signIn, onRequest: { request in
                    request.requestedScopes = [.fullName]
                }, onCompletion: { result in
                    Task {
                        await auth.handleAuthorization(result)
                        if auth.isSignedIn { await refresh() }
                    }
                })
                .signInWithAppleButtonStyle(.black)
                .frame(width: 260, height: 50)
            }
            if let error = auth.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var list: some View {
        List {
            ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                NavigationLink {
                    ProfileView(userId: entry.userId, cachedDisplayName: entry.displayName)
                } label: {
                    row(rank: index + 1, entry: entry)
                }
                .transition(.opacity.combined(with: .move(edge: .leading)))
            }
        }
        .listStyle(.plain)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: entries.map(\.id))
    }

    private func row(rank: Int, entry: KarvaAPI.LeaderboardEntry) -> some View {
        let units = Units.current()
        let isMe = entry.userId == auth.userId
        return HStack(spacing: 14) {
            Text("\(rank)")
                .font(.callout.weight(.bold).monospacedDigit())
                .foregroundStyle(rank <= 3 ? Color.hairpinOrange : Color.inkMuted)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayName + (isMe ? " (You)" : ""))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Text("\(entry.driveCount) drive\(entry.driveCount == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(Color.inkMuted)
            }
            Spacer()
            Text("\(units.distanceString(entry.totalDistanceMeters)) \(units.distanceUnit)")
                .font(.callout.weight(.bold).monospacedDigit())
                .foregroundStyle(Color.ink)
        }
        .padding(.vertical, 4)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Text("No drives on the board yet")
                .font(.headline)
                .foregroundStyle(Color.ink)
            Text("Record a drive and be the first.")
                .font(.subheadline)
                .foregroundStyle(Color.inkMuted)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorState(_ message: String) -> some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "wifi.slash")
                .font(.title)
                .foregroundStyle(Color.inkMuted)
            Text("Couldn't load the leaderboard")
                .font(.headline)
                .foregroundStyle(Color.ink)
            Button("Try Again") { Task { await refresh() } }
                .font(.subheadline.weight(.semibold))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func refresh() async {
        guard auth.isSignedIn else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            entries = try await KarvaAPI.leaderboard()
            loadError = nil
        } catch {
            loadError = "Something went wrong."
        }
    }
}
