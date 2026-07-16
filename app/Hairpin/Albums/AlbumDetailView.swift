import SwiftUI
import SwiftData
import PhotosUI

struct AlbumDetailView: View {
    @Bindable var album: Album

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var showAddDrives = false
    @State private var showRename = false
    @State private var showDeleteConfirm = false
    @State private var showCamera = false
    @State private var showReel = false
    @State private var pickedItems: [PhotosPickerItem] = []
    @State private var viewerPhoto: DrivePhoto?

    private let photoColumns = [
        GridItem(.flexible(), spacing: 4),
        GridItem(.flexible(), spacing: 4),
        GridItem(.flexible()),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                statsHeader
                reelButton
                photoMosaic
                drivesSection
            }
            .padding(16)
        }
        .background(Color.appBackground)
        .navigationTitle(album.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showAddDrives = true
                    } label: {
                        Label("Add Drives", systemImage: "plus")
                    }
                    Button {
                        showRename = true
                    } label: {
                        Label("Rename", systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete Album", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityIdentifier("albumMenu")
            }
        }
        .sheet(isPresented: $showAddDrives) { AddDrivesSheet(album: album) }
        .sheet(isPresented: $showRename) { RenameAlbumSheet(album: album) }
        .sheet(isPresented: $showReel) { AlbumReelStudioView(album: album) }
        .sheet(item: $viewerPhoto) { photo in PhotoViewer(photo: photo) }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in
                if let data = PhotoImporter.jpegData(from: image) {
                    addDirectPhoto(data)
                }
            }
            .ignoresSafeArea()
        }
        .confirmationDialog("Delete this album?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete Album", role: .destructive) {
                context.delete(album)
                try? context.save()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Drives and photos stay in your feed; only the album is removed.")
        }
        .onChange(of: pickedItems) { _, items in
            guard !items.isEmpty else { return }
            Task {
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let jpeg = PhotoImporter.jpegData(from: data) {
                        addDirectPhoto(jpeg)
                    }
                }
                pickedItems = []
            }
        }
    }

    private var reelButton: some View {
        Button {
            Haptics.medium()
            showReel = true
        } label: {
            Label("Create Album Reel", systemImage: "sparkles.tv.fill")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(LinearGradient.blaze, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier("createAlbumReelButton")
    }

    private func addDirectPhoto(_ data: Data) {
        let photo = DrivePhoto(imageData: data)
        photo.album = album
        context.insert(photo)
        try? context.save()
    }

    private var statsHeader: some View {
        let units = Units.current()
        let items: [(String, String)] = [
            ("DRIVES", "\(album.drives.count)"),
            ("DISTANCE", "\(units.distanceString(album.totalDistanceMeters)) \(units.distanceUnit)"),
            ("TIME", Format.duration(album.totalMovingSeconds)),
            ("PHOTOS", "\(album.allPhotos.count)"),
        ]
        return HStack {
            ForEach(items, id: \.0) { item in
                VStack(spacing: 3) {
                    Text(item.0)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color.inkMuted)
                    Text(item.1)
                        .font(.callout.weight(.bold).monospacedDigit())
                        .foregroundStyle(Color.ink)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(16)
        .cardStyle()
    }

    private var photoMosaic: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Photos")
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                Spacer()
                if CameraPicker.isAvailable {
                    Button {
                        showCamera = true
                    } label: {
                        Image(systemName: "camera.fill")
                            .foregroundStyle(Color.hairpinOrange)
                    }
                }
                PhotosPicker(selection: $pickedItems, maxSelectionCount: 20, matching: .images) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(Color.hairpinOrange)
                }
            }
            if album.allPhotos.isEmpty {
                Text("Add photos straight to this album, or add drives that already have photos.")
                    .font(.caption)
                    .foregroundStyle(Color.inkMuted)
            } else {
                LazyVGrid(columns: photoColumns, spacing: 4) {
                    ForEach(album.allPhotos) { photo in
                        PhotoThumb(photo: photo)
                            .onTapGesture { viewerPhoto = photo }
                            .accessibilityIdentifier("albumPhotoThumb")
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var drivesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Drives")
                    .font(.headline)
                    .foregroundStyle(Color.ink)
                Spacer()
                Button {
                    showAddDrives = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(Color.hairpinOrange)
                }
            }
            if album.drives.isEmpty {
                Text("No drives yet. Add some to build this album.")
                    .font(.caption)
                    .foregroundStyle(Color.inkMuted)
            } else {
                ForEach(album.sortedDrives) { drive in
                    NavigationLink {
                        DriveDetailView(drive: drive)
                    } label: {
                        DriveRow(drive: drive)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct AddDrivesSheet: View {
    @Bindable var album: Album
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Drive.startDate, order: .reverse) private var drives: [Drive]

    var body: some View {
        NavigationStack {
            List(drives) { drive in
                let isMember = album.drives.contains { $0.id == drive.id }
                Button {
                    toggle(drive)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(drive.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.ink)
                            Text(Format.dateLine(drive.startDate))
                                .font(.caption)
                                .foregroundStyle(Color.inkMuted)
                        }
                        Spacer()
                        Image(systemName: isMember ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isMember ? Color.hairpinOrange : Color.hairline)
                    }
                }
            }
            .navigationTitle("Add Drives")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
    }

    private func toggle(_ drive: Drive) {
        if let index = album.drives.firstIndex(where: { $0.id == drive.id }) {
            album.drives.remove(at: index)
        } else {
            album.drives.append(drive)
        }
    }
}

struct RenameAlbumSheet: View {
    @Bindable var album: Album
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            Form {
                Section("Album name") {
                    TextField("Name", text: $album.name)
                        .accessibilityIdentifier("renameAlbumField")
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("Rename Album")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
        .dismissKeyboardOnTap()
        .presentationDetents([.medium])
    }
}
