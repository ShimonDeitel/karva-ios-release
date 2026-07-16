import AVFoundation
import SwiftUI
import CoreVideo

@MainActor
enum DriveReelRenderer {
    static let width = Int(DriveReelFrame.canvasSize.width)
    static let height = Int(DriveReelFrame.canvasSize.height)
    static let fps: Int32 = 30
    static let duration: Double = 12.0

    enum ReelError: Error {
        case writerSetupFailed
        case noFrames
    }

    static func render(
        drive: Drive,
        route: [RoutePoint],
        photos: [UIImage],
        units: Units,
        onProgress: @escaping (Double) -> Void
    ) async throws -> URL {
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

        guard writer.canAdd(input) else { throw ReelError.writerSetupFailed }
        writer.add(input)
        guard writer.startWriting() else { throw ReelError.writerSetupFailed }
        writer.startSession(atSourceTime: .zero)

        let frameCount = Int(duration * Double(fps))
        guard frameCount > 1 else { throw ReelError.noFrames }

        for frameIndex in 0..<frameCount {
            let t = Double(frameIndex) / Double(frameCount - 1)
            let frameView = DriveReelFrame(
                progress: t, drive: drive, route: route, photos: photos, units: units)
            guard let cgImage = renderCGImage(frameView) else { continue }

            while !input.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 2_000_000)
            }

            guard let pool = adaptor.pixelBufferPool else { throw ReelError.writerSetupFailed }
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
            throw writer.error ?? ReelError.writerSetupFailed
        }
        return outputURL
    }

    private static func renderCGImage(_ view: DriveReelFrame) -> CGImage? {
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
