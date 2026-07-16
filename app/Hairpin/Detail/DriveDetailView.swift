import SwiftUI
import MapKit
import SwiftData
import PhotosUI

struct DriveDetailView: View {
    @Bindable var drive: Drive
    var isFreshSave = false

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(ProStore.self) private var proStore

    @State private var showEdit = false
    @State private var showShare = false
    @State private var showReel = false
    @State private var showCamera = false
    @State private var showDeleteConfirm = false
    @State private var showPaywall = false
    @State private var pickedItems: [PhotosPickerItem] = []
    @State private var viewerPhoto: DrivePhoto?
    @State private var newAlbumFromDetail = false
    @State private var gpxURL: URL?
    @State private var showGPXShare = false

    @Query(sort: \Album.createdAt) private var albums: [Album]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                routeMap
                header
                statsGrid
                reelButton
                shareButton
                photosSection
                if !drive.notes.isEmpty {
                    notesSection
                }
            }
            .padding(16)
        }
        .background(Color.appBackground)
        .navigationTitle(isFreshSave ? "Drive Saved" : "Drive")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isFreshSave {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showEdit = true
                    } label: {
                        Label("Edit Title & Notes", systemImage: "pencil")
                    }
                    albumMenu
                    Button {
                        exportGPX()
                    } label: {
                        Label("Export GPX", systemImage: "arrow.down.doc")
                    }
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete Drive", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityIdentifier("driveMenu")
            }
        }
        .sheet(isPresented: $showEdit) { EditDriveSheet(drive: drive) }
        .sheet(isPresented: $showShare) { ShareStudioView(drive: drive) }
        .sheet(isPresented: $showReel) { ReelStudioView(drive: drive) }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in
                if let data = PhotoImporter.jpegData(from: image) {
                    addPhoto(data)
                }
            }
            .ignoresSafeArea()
        }
        .sheet(item: $viewerPhoto) { photo in PhotoViewer(photo: photo) }
        .sheet(isPresented: $showGPXShare) {
            if let gpxURL {
                ActivityView(items: [gpxURL])
                    .presentationDetents([.medium, .large])
            }
        }
        .confirmationDialog("Delete this drive?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                context.delete(drive)
                try? context.save()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
        .onChange(of: pickedItems) { _, items in
            guard !items.isEmpty else { return }
            Task {
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let jpeg = PhotoImporter.jpegData(from: data) {
                        addPhoto(jpeg)
                    }
                }
                pickedItems = []
            }
        }
    }

    private var routeMap: some View {
        let coords = drive.decodedRoute().map(\.coordinate)
        return Map(initialPosition: .region(Geo.region(fitting: coords))) {
            if coords.count > 1 {
                MapPolyline(coordinates: coords)
                    .stroke(
                        Color.hairpinOrange,
                        style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            }
            if let first = coords.first {
                Annotation("Start", coordinate: first) {
                    Circle().fill(Color.ink)
                        .stroke(.white, lineWidth: 2)
                        .frame(width: 12, height: 12)
                }
            }
            if let last = coords.last, coords.count > 1 {
                Annotation("End", coordinate: last) {
                    Circle().fill(Color.hairpinOrange)
                        .stroke(.white, lineWidth: 2)
                        .frame(width: 12, height: 12)
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
        .frame(height: 240)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(drive.title)
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.ink)
            if !drive.placesLine.isEmpty {
                Text(drive.placesLine)
                    .font(.subheadline)
                    .foregroundStyle(Color.inkMuted)
            }
            Text(Format.dateLine(drive.startDate))
                .font(.subheadline)
                .foregroundStyle(Color.inkMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var statsGrid: some View {
        let units = Units.current()
        let items: [(String, String)] = [
            ("DISTANCE", "\(units.distanceString(drive.distanceMeters)) \(units.distanceUnit)"),
            ("MOVING TIME", Format.duration(drive.movingSeconds)),
            ("ELAPSED", Format.duration(drive.elapsedSeconds)),
            ("AVG SPEED", "\(units.speedString(drive.avgSpeedMps)) \(units.speedUnit)"),
            ("MAX SPEED", "\(units.speedString(drive.maxSpeedMps)) \(units.speedUnit)"),
            ("PHOTOS", "\(drive.photos.count)"),
        ]
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
            ForEach(items, id: \.0) { item in
                VStack(spacing: 3) {
                    Text(item.0)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color.inkMuted)
                    Text(item.1)
                        .font(.callout.weight(.bold).monospacedDigit())
                        .foregroundStyle(Color.ink)
                }
            }
        }
        .padding(16)
        .cardStyle()
    }

    private var reelButton: some View {
        Button {
            showReel = true
        } label: {
            Label("Create Drive Reel", systemImage: "sparkles.tv.fill")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(LinearGradient.blaze, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .accessibilityIdentifier("createReelEntryButton")
    }

    private var shareButton: some View {
        Button {
            showShare = true
        } label: {
            Label("Share Card", systemImage: "square.and.arrow.up")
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
        .accessibilityIdentifier("shareCardButton")
    }

    private var photosSection: some View {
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
                PhotosPicker(selection: $pickedItems, maxSelectionCount: 12, matching: .images) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(Color.hairpinOrange)
                }
            }
            if drive.photos.isEmpty {
                Text("Add photos from the drive and they show up here and in albums.")
                    .font(.caption)
                    .foregroundStyle(Color.inkMuted)
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6), GridItem(.flexible())], spacing: 6) {
                    ForEach(drive.photos.sorted { $0.timestamp < $1.timestamp }) { photo in
                        PhotoThumb(photo: photo)
                            .onTapGesture { viewerPhoto = photo }
                            .accessibilityIdentifier("photoThumb")
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Notes")
                .font(.headline)
                .foregroundStyle(Color.ink)
            Text(drive.notes)
                .font(.subheadline)
                .foregroundStyle(Color.inkMuted)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var albumMenu: some View {
        Menu {
            ForEach(albums) { album in
                Button {
                    toggleMembership(album)
                } label: {
                    if album.drives.contains(where: { $0.id == drive.id }) {
                        Label(album.name, systemImage: "checkmark")
                    } else {
                        Text(album.name)
                    }
                }
            }
            Divider()
            Button {
                if proStore.isPro || albums.isEmpty {
                    newAlbumFromDetail = true
                } else {
                    showPaywall = true
                }
            } label: {
                Label("New Album", systemImage: "plus")
            }
        } label: {
            Label("Albums", systemImage: "square.stack")
        }
    }

    private func toggleMembership(_ album: Album) {
        if let index = album.drives.firstIndex(where: { $0.id == drive.id }) {
            album.drives.remove(at: index)
        } else {
            album.drives.append(drive)
        }
        try? context.save()
    }

    private func exportGPX() {
        guard proStore.isPro else {
            showPaywall = true
            return
        }
        if let url = GPX.temporaryFile(for: drive) {
            gpxURL = url
            showGPXShare = true
        }
    }

    private func addPhoto(_ data: Data) {
        let photo = DrivePhoto(imageData: data)
        photo.drive = drive
        context.insert(photo)
        try? context.save()
    }
}

struct PhotoThumb: View {
    let photo: DrivePhoto

    var body: some View {
        GeometryReader { geo in
            if let image = UIImage(data: photo.imageData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.width)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.hairline)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct PhotoViewer: View {
    let photo: DrivePhoto
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if let image = UIImage(data: photo.imageData) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Color.black
                }
            }
            .background(Color.black)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        context.delete(photo)
                        try? context.save()
                        dismiss()
                    } label: {
                        Image(systemName: "trash")
                    }
                    .accessibilityIdentifier("deletePhotoButton")
                }
            }
        }
    }
}
