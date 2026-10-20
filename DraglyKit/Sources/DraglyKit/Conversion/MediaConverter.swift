import AVFoundation
import Foundation

/// Converts video and audio with AVFoundation.
struct MediaConverter {
    func convert(_ source: URL, to format: OutputFormat, settings: ConversionSettings) async throws -> URL {
        let destination = OutputNaming.destination(for: source, format: format, in: settings.outputFolder)
        do {
            switch format {
            case .mp4, .mov, .m4a:
                try await Self.export(source, to: destination, format: format, quality: settings.videoQuality)
            case .wav, .aiff:
                try Self.writePCM(from: source, to: destination, bigEndian: format == .aiff)
            default:
                throw ConversionError.unsupported(source.lastPathComponent)
            }
        } catch {
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
        return destination
    }

    private static func export(
        _ source: URL, to destination: URL, format: OutputFormat, quality: VideoQuality
    ) async throws {
        let preset = format == .m4a ? AVAssetExportPresetAppleM4A : quality.exportPreset
        guard let session = AVAssetExportSession(asset: AVURLAsset(url: source), presetName: preset) else {
            throw ConversionError.encodeFailed(format.displayName)
        }
        let fileType: AVFileType = switch format {
        case .mp4: .mp4
        case .mov: .mov
        default: .m4a
        }
        if #available(macOS 15, *) {
            try await session.export(to: destination, as: fileType)
        } else {
            session.outputURL = destination
            session.outputFileType = fileType
            await session.export()
            if let error = session.error { throw error }
        }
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
