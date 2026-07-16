import SwiftUI
import SwiftData

struct ShareStudioView: View {
    let drive: Drive

    @Environment(\.dismiss) private var dismiss
    @Environment(ProStore.self) private var proStore

    @State private var theme: CardTheme = .blaze
    @State private var format: CardFormat = .square
    @State private var showMaxSpeed = true
    @State private var route: [RoutePoint] = []
    @State private var mapImage: UIImage?
    @State private var photoImage: UIImage?
    @State private var rendered: UIImage?
    @State private var showPaywall = false
    @State private var savedToast = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                preview
                controls
                actions
            }
            .padding(16)
            .background(Color.appBackground)
            .navigationTitle("Share Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .task {
            route = drive.decodedRoute()
            if let first = drive.photos.sorted(by: { $0.timestamp < $1.timestamp }).first {
                photoImage = UIImage(data: first.imageData)
            }
            await refreshMapImage()
            render()
        }
        .onChange(of: theme) { _, _ in Task { await refreshMapImage(); render() } }
        .onChange(of: format) { _, _ in Task { await refreshMapImage(); render() } }
        .onChange(of: showMaxSpeed) { _, _ in render() }
    }

    private var preview: some View {
        Group {
            if let rendered {
                Image(uiImage: rendered)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
            } else {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.hairline)
                    .overlay { ProgressView() }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var controls: some View {
        VStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(CardTheme.allCases) { candidate in
                        themeChip(candidate)
                    }
                }
                .padding(.horizontal, 2)
            }

            HStack {
                Picker("Format", selection: $format) {
                    ForEach(CardFormat.allCases) { f in
                        Text(f.displayName).tag(f)
                    }
                }
                .pickerStyle(.segmented)

                Toggle(isOn: $showMaxSpeed) {
                    Text("Max")
                        .font(.caption.weight(.semibold))
                }
                .toggleStyle(.button)
                .tint(.hairpinOrange)
            }
        }
    }

    private func themeChip(_ candidate: CardTheme) -> some View {
        let locked = candidate.isPro && !proStore.isPro
        let unavailable = candidate == .photo && photoImage == nil
        return Button {
            if unavailable { return }
            if locked {
                Haptics.warning()
                showPaywall = true
            } else {
                Haptics.selection()
                theme = candidate
            }
        } label: {
            VStack(spacing: 5) {
                ZStack {
                    swatch(candidate)
                        .frame(width: 44, height: 44)
                        .clipShape(Circle())
                        .overlay {
                            Circle().strokeBorder(
                                theme == candidate ? Color.hairpinOrange : Color.hairline,
                                lineWidth: theme == candidate ? 3 : 1)
                        }
                    if locked {
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.white)
                            .shadow(radius: 2)
                    }
                }
                Text(candidate.displayName)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(theme == candidate ? Color.ink : Color.inkMuted)
            }
            .opacity(unavailable ? 0.35 : 1)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func swatch(_ candidate: CardTheme) -> some View {
        switch candidate {
        case .blaze: LinearGradient.blaze
        case .paper: Color(red: 0.976, green: 0.973, blue: 0.965)
        case .asphalt: Color(red: 0.075, green: 0.078, blue: 0.094)
        case .snapshot:
            if let mapImage {
                Image(uiImage: mapImage).resizable().scaledToFill()
            } else {
                Color.gray
            }
        case .photo:
            if let photoImage {
                Image(uiImage: photoImage).resizable().scaledToFill()
            } else {
                Color.gray.opacity(0.4)
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if InstagramStories.isAvailable, let rendered {
                Button {
                    Haptics.medium()
                    InstagramStories.shareImage(rendered)
                } label: {
                    Label("Share to Instagram Stories", systemImage: "camera.badge.ellipsis")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [Color(red: 0.51, green: 0.16, blue: 0.68), Color(red: 0.93, green: 0.35, blue: 0.13)],
                                startPoint: .leading, endPoint: .trailing),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.pressable)
            }

            HStack(spacing: 12) {
                if let rendered {
                    ShareLink(
                        item: Image(uiImage: rendered),
                        preview: SharePreview(drive.title, image: Image(uiImage: rendered))
                    ) {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(LinearGradient.blaze, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    Button {
                        ImageSaver.shared.save(rendered) { ok in
                            if ok {
                                Haptics.success()
                                savedToast = true
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                                    savedToast = false
                                }
                            }
                        }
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
                }
            }
            .buttonStyle(.pressable)
        }
    }

    private func refreshMapImage() async {
        guard theme == .snapshot || mapImage == nil else { return }
        mapImage = await MapThumbnailer.shared.image(for: drive, size: format.size)
    }

    private func render() {
        rendered = CardRenderer.render(
            drive: drive, route: route, theme: theme, format: format,
            units: Units.current(), showMaxSpeed: showMaxSpeed,
            mapImage: mapImage, photoImage: photoImage)
    }
}
