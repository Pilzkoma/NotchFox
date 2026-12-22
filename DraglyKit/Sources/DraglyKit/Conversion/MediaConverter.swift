import AVFoundation
import Foundation

/// Converts video and audio with AVFoundation.
struct MediaConverter {
    /// Works in a private temporary file and moves it into place at the end, so conversions of the same file that run
    /// at once can't take each other's name or delete each other's result.
    func convert(_ source: URL, to format: OutputFormat, settings: ConversionSettings) async throws -> URL {
        let working = FileManager.default.temporaryDirectory
            .appending(path: "convert-\(UUID().uuidString).\(format.fileExtension)")
        defer { try? FileManager.default.removeItem(at: working) }
        switch format {
        case .mp4, .mov, .m4a:
            try await Self.export(source, to: working, format: format, quality: settings.videoQuality)
        case .wav, .aiff:
            try Self.writePCM(from: source, to: working, bigEndian: format == .aiff)
        default:
            throw ConversionError.unsupported(source.lastPathComponent)
        }
        return try Self.moveIntoPlace(working, source: source, format: format, folder: settings.outputFolder)
    }

    /// One at a time: `moveItem` checks for an existing file and renames in two steps, so two moves could still collide.
    private static let moving = NSLock()

    private static func moveIntoPlace(_ file: URL, source: URL, format: OutputFormat, folder: URL?) throws -> URL {
        try moving.withLock {
            let destination = OutputNaming.destination(for: source, format: format, in: folder)
            try FileManager.default.moveItem(at: file, to: destination)
            return destination
        }
    }

    private static func export(
        _ source: URL, to destination: URL, format: OutputFormat, quality: VideoQuality
    ) async throws {
        let asset = AVURLAsset(url: source)
        let preset = if format == .m4a {
            AVAssetExportPresetAppleM4A
        } else if quality == .best, await canCopyStreams(of: asset) {
            AVAssetExportPresetPassthrough
        } else {
            quality.exportPreset
        }
        guard let session = AVAssetExportSession(asset: asset, presetName: preset) else {
            throw ConversionError.encodeFailed(format.displayName)
        }
        let fileType: AVFileType = switch format {
        case .mp4: .mp4
        case .mov: .mov
        default: .m4a
        }
        try await session.export(to: destination, as: fileType)
    }

    /// H.264 with AAC plays everywhere in both containers, so it is copied losslessly instead of encoded again.
    /// Other codecs (HEVC, ProRes) are still re-encoded: people convert those to get a widely playable file.
    static func canCopyStreams(of asset: AVURLAsset) async -> Bool {
        guard let tracks = try? await asset.load(.tracks) else { return false }
        var hasVideo = false
        for track in tracks {
            guard let descriptions = try? await track.load(.formatDescriptions) else { return false }
            let codecs = descriptions.map { CMFormatDescriptionGetMediaSubType($0) }
            switch track.mediaType {
            case .video:
                hasVideo = true
                guard codecs.allSatisfy({ $0 == kCMVideoCodecType_H264 }) else { return false }
            case .audio:
                guard codecs.allSatisfy({ $0 == kAudioFormatMPEG4AAC }) else { return false }
            default:
                return false
            }
        }
        return hasVideo
    }

    /// Decodes any Core Audio–readable file and writes 16-bit PCM (WAV, or big-endian AIFF).
    private static func writePCM(from source: URL, to destination: URL, bigEndian: Bool) throws {
        let input = try AVAudioFile(forReading: source)
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: input.fileFormat.sampleRate,
            AVNumberOfChannelsKey: input.fileFormat.channelCount,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: bigEndian,
            AVLinearPCMIsNonInterleaved: false,
        ]
        let output = try AVAudioFile(
            forWriting: destination, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: input.processingFormat, frameCapacity: 1 << 15) else {
            throw ConversionError.encodeFailed(destination.pathExtension.uppercased())
        }
        while input.framePosition < input.length {
            try input.read(into: buffer)
            guard buffer.frameLength > 0 else { break }
            try output.write(from: buffer)
        }
    }
}

private extension VideoQuality {
    var exportPreset: String {
        switch self {
        case .best: AVAssetExportPresetHighestQuality
        case .fullHD: AVAssetExportPreset1920x1080
        case .hd: AVAssetExportPreset1280x720
        }
    }
}
