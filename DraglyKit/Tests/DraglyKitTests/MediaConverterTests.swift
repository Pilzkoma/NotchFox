import AVFoundation
import Foundation
import Testing
@testable import DraglyKit

struct MediaConverterTests {
    @Test func sameVideoConvertedTwiceAtOnceKeepsBothResults() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appending(path: "clip.mov")
        try await makeMovie(at: source, codec: .h264)

        async let first = MediaConverter().convert(source, to: .mp4, settings: ConversionSettings())
        async let second = MediaConverter().convert(source, to: .mp4, settings: ConversionSettings())
        let names = try await Set([first, second].map(\.lastPathComponent))

        #expect(names == ["clip.mp4", "clip 2.mp4"])
        for name in names {
            let tracks = try await AVURLAsset(url: folder.appending(path: name)).loadTracks(withMediaType: .video)
            #expect(tracks.count == 1)
        }
    }

    @Test func onlyWidelyPlayableCodecsAreCopied() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let h264 = folder.appending(path: "a.mov"), jpeg = folder.appending(path: "b.mov")
        try await makeMovie(at: h264, codec: .h264)
        try await makeMovie(at: jpeg, codec: .jpeg)
        #expect(await MediaConverter.canCopyStreams(of: AVURLAsset(url: h264)))
        #expect(await !MediaConverter.canCopyStreams(of: AVURLAsset(url: jpeg)))
    }

    @Test func readOnlyFolderFallsBackToTheShelf() async throws {
        let folder = try makeFolder()
        let source = folder.appending(path: "clip.mov")
        try await makeMovie(at: source, codec: .h264)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
            try? FileManager.default.removeItem(at: folder)
        }
        let result = await ShelfConversion.convert([source], to: .mp4, settings: ConversionSettings(), writableRoot: folder)
        defer { result.parked.forEach { try? FileManager.default.removeItem(at: $0.deletingLastPathComponent()) } }
        #expect(result.failures.isEmpty)
        #expect(result.saved.isEmpty)
        #expect(result.parked.map(\.lastPathComponent) == ["clip.mp4"])
    }

    private func makeFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func makeMovie(at url: URL, codec: AVVideoCodecType) async throws {
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: codec, AVVideoWidthKey: 64, AVVideoHeightKey: 64,
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: nil)
        writer.add(input)
        #expect(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        var buffer: CVPixelBuffer?
        CVPixelBufferCreate(nil, 64, 64, kCVPixelFormatType_32BGRA, nil, &buffer)
        let frame = try #require(buffer)
        for index in 0..<5 {
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
            adaptor.append(frame, withPresentationTime: CMTime(value: CMTimeValue(index), timescale: 10))
        }
        input.markAsFinished()
        await writer.finishWriting()
        #expect(writer.status == .completed)
    }
}
