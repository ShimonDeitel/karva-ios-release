import SwiftUI
import SwiftData

struct AlbumsView: View {
    @Query(sort: \Album.createdAt, order: .reverse) private var albums: [Album]
    @Environment(\.modelContext) private var context
    @Environment(ProStore.self) private var proStore

    @State private var showNewAlbum = false
    @State private var showPaywall = false

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]

    var body: some View {
        NavigationStack {
            Group {
                if albums.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(albums) { album in
                                NavigationLink {
                                    AlbumDetailView(album: album)
                                } label: {
                                    AlbumCard(album: album)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .background(Color.appBackground)
            .navigationTitle("Albums")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        newAlbumTapped()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityIdentifier("newAlbumButton")
                }
            }
            .sheet(isPresented: $showNewAlbum) { NewAlbumSheet() }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private func newAlbumTapped() {
        if proStore.isPro || albums.isEmpty {
            showNewAlbum = true
        } else {
            showPaywall = true
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "square.stack")
                .font(.system(size: 44, weight: .medium))
                .foregroundStyle(Color.hairpinOrange)
            Text("Organize your drives")
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.ink)
            Text("Group drives and their photos into albums like Summer Road Trip or Canyon Runs.")
                .font(.subheadline)
                .foregroundStyle(Color.inkMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Button {
                newAlbumTapped()
            } label: {
                Text("New Album")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
                    .background(LinearGradient.blaze, in: Capsule())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct AlbumCard: View {
    let album: Album

    @State private var thumbnail: UIImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            cover
                .frame(height: 130)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(album.name)
                .font(.headline)
                .foregroundStyle(Color.ink)
                .lineLimit(1)
            Text(summaryLine)
                .font(.caption)
                .foregroundStyle(Color.inkMuted)
        }
        .padding(10)
        .cardStyle()
        .task(id: album.id) {
            if album.allPhotos.isEmpty, let drive = album.sortedDrives.first {
                thumbnail = await MapThumbnailer.shared.image(
                    for: drive, size: CGSize(width: 200, height: 130))
            }
        }
    }

    @ViewBuilder
    private var cover: some View {
        if let photo = album.allPhotos.first, let image = UIImage(data: photo.imageData) {
            Image(uiImage: image).resizable().scaledToFill()
        } else if let thumbnail {
            Image(uiImage: thumbnail).resizable().scaledToFill()
        } else {
            ZStack {
                LinearGradient.blaze.opacity(0.14)
                Image(systemName: "square.stack")
                    .font(.title2)
                    .foregroundStyle(Color.hairpinOrange)
            }
        }
    }

    private var summaryLine: String {
        let units = Units.current()
        let count = album.drives.count
        return "\(count) drive\(count == 1 ? "" : "s") · \(units.distanceString(album.totalDistanceMeters)) \(units.distanceUnit)"
    }
}

struct NewAlbumSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var name = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Text("New Album")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.ink)
                    .accessibilityIdentifier("newAlbumTitle")

                TextField("Album name", text: $name)
                    .textFieldStyle(.plain)
                    .font(.title3)
                    .padding(14)
                    .background(Color.cardBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.hairline)
                    }
                    .accessibilityIdentifier("albumNameField")

                Button {
                    create()
                } label: {
                    Text("Create Album")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient.blaze.opacity(trimmedName.isEmpty ? 0.4 : 1),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .disabled(trimmedName.isEmpty)
                .accessibilityIdentifier("createAlbumButton")

                Spacer()
            }
            .padding(20)
            .background(Color.appBackground)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .dismissKeyboardOnTap()
        .presentationDetents([.medium])
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func create() {
        guard !trimmedName.isEmpty else { return }
        context.insert(Album(name: trimmedName))
        try? context.save()
        Haptics.success()
        dismiss()
    }
}
