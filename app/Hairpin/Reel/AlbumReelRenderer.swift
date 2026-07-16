import AVFoundation
import SwiftUI
import CoreVideo

@MainActor
enum AlbumReelRenderer {
    static let width = Int(AlbumReelFrame.canvasSize.width)
    static let height = Int(AlbumReelFrame.canvasSize.height)
    static let fps: Int32 = 30

    static func render(
        album: AlbumReelData,
        units: Units,
        onProgress: @escaping (Double) -> Void
    ) async throws -> URL {
        let timeline = AlbumReelTimeline(hasDrives: !album.drives.isEmpty, hasPhotos: !album.photos.isEmpty)
        let duration = album.suggestedDuration

        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mp4")
        try? FileManager.default.removeItem(at: outputURL)

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
        let settings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 6_000_000],
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        input.expectsMediaDataInRealTime = false

        let bufferAttrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
        ]
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input, sourcePixelBufferAttributes: bufferAttrs)

        guard writer.canAdd(input) else { throw DriveReelRenderer.ReelError.writerSetupFailed }
        writer.add(input)
        guard writer.startWriting() else { throw DriveReelRenderer.ReelError.writerSetupFailed }
        writer.startSession(atSourceTime: .zero)

        let frameCount = Int(duration * Double(fps))
        guard frameCount > 1 else { throw DriveReelRenderer.ReelError.noFrames }

        for frameIndex in 0..<frameCount {
            let t = Double(frameIndex) / Double(frameCount - 1)
            let frameView = AlbumReelFrame(progress: t, album: album, timeline: timeline, units: units)
            guard let cgImage = renderCGImage(frameView) else { continue }

            while !input.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 2_000_000)
            }

            guard let pool = adaptor.pixelBufferPool else { throw DriveReelRenderer.ReelError.writerSetupFailed }
            var pixelBufferOut: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixelBufferOut)
            guard let pixelBuffer = pixelBufferOut else { continue }
            draw(cgImage, into: pixelBuffer)

            let time = CMTime(value: CMTimeValue(frameIndex), timescale: fps)
            adaptor.append(pixelBuffer, withPresentationTime: time)
            onProgress(t)
        }

        input.markAsFinished()
        await writer.finishWriting()
        guard writer.status == .completed else {
            throw writer.error ?? DriveReelRenderer.ReelError.writerSetupFailed
        }
        return outputURL
    }

    private static func renderCGImage(_ view: AlbumReelFrame) -> CGImage? {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        renderer.isOpaque = true
        return renderer.cgImage
    }

    private static func draw(_ cgImage: CGImage, into pixelBuffer: CVPixelBuffer) {
        CVPixelBufferLockBaseAddress(pixelBuffer, [])
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, []) }
        let context = CGContext(
            data: CVPixelBufferGetBaseAddress(pixelBuffer),
            width: CVPixelBufferGetWidth(pixelBuffer),
            height: CVPixelBufferGetHeight(pixelBuffer),
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(pixelBuffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue)
        context?.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
    }
}
