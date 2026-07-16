import SwiftUI
import AVKit

struct ReelStudioView: View {
    let drive: Drive

    @Environment(\.dismiss) private var dismiss
    @Environment(ProStore.self) private var proStore
    @AppStorage("hasUsedFreeReel") private var hasUsedFreeReel = false

    private enum Phase { case intro, rendering, ready }

    @State private var phase: Phase = .intro
    @State private var progress: Double = 0
    @State private var outputURL: URL?
    @State private var player: AVPlayer?
    @State private var showPaywall = false
    @State private var errorMessage: String?
    @State private var savedToast = false

    var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .intro: introContent
                case .rendering: renderingContent
                case .ready: readyContent
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.appBackground)
            .navigationTitle("Drive Reel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .alert("Couldn't create Reel", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var introContent: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "sparkles.tv.fill")
                .font(.system(size: 60))
                .foregroundStyle(Color.hairpinOrange)
            Text("Turn this drive into a Reel")
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.ink)
            Text("An animated video of your route, photos, and stats — ready for TikTok, Reels, or Stories.")
                .font(.subheadline)
                .foregroundStyle(Color.inkMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            Spacer()
            Button {
                start()
            } label: {
                Text(proStore.isPro || !hasUsedFreeReel ? "Create Drive Reel" : "Unlock Drive Reels")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(LinearGradient.blaze, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .accessibilityIdentifier("createReelButton")
            if !proStore.isPro {
                Text(hasUsedFreeReel
                     ? "You've used your free Drive Reel. Karva Pro unlocks unlimited Reels."
                     : "Your first Drive Reel is free.")
                    .font(.caption)
                    .foregroundStyle(Color.inkMuted)
            }
        }
    }

    private var renderingContent: some View {
        VStack(spacing: 16) {
            Spacer()
            ProgressView(value: progress)
                .tint(.hairpinOrange)
                .frame(width: 220)
            Text("Rendering your Reel\u{2026} \(Int(progress * 100))%")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(Color.inkMuted)
                .contentTransition(.numericText())
                .animation(.default, value: progress)
            Spacer()
        }
    }

    private var readyContent: some View {
        VStack(spacing: 16) {
            if let player {
                VideoPlayer(player: player)
                    .aspectRatio(9.0 / 16.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .onAppear { player.play() }
                    .accessibilityIdentifier("reelPlayer")
            }
            if let outputURL {
                HStack(spacing: 12) {
                    ShareLink(item: outputURL) {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(LinearGradient.blaze, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    Button {
                        saveToPhotos(outputURL)
                    } label: {
                        Label(savedToast ? "Saved" : "Save", systemImage: savedToast ? "checkmark" : "square.and.arrow.down")
                            .font(.headline)
                            .foregroundStyle(Color.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.cardBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Color.hairline)
                            }
                    }
                    .accessibilityIdentifier("saveReelButton")
                }
            }
        }
    }

    private func start() {
        if !proStore.isPro && hasUsedFreeReel {
            showPaywall = true
            return
        }
        phase = .rendering
        progress = 0
        let route = drive.decodedRoute()
        let photos = drive.photos
            .sorted { $0.timestamp < $1.timestamp }
            .compactMap { UIImage(data: $0.imageData) }
        let units = Units.current()

        Task {
            do {
                let url = try await DriveReelRenderer.render(
                    drive: drive, route: route, photos: photos, units: units
                ) { p in
                    Task { @MainActor in progress = p }
                }
                hasUsedFreeReel = true
                outputURL = url
                player = AVPlayer(url: url)
                phase = .ready
                Haptics.success()
            } catch {
                Haptics.warning()
                errorMessage = "Something went wrong rendering this Reel. Try again."
                phase = .intro
            }
        }
    }

    private func saveToPhotos(_ url: URL) {
        UISaveVideoAtPathToSavedPhotosAlbum(url.path, nil, nil, nil)
        Haptics.success()
        savedToast = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            savedToast = false
        }
    }
}
