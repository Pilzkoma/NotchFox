import Foundation
import Testing
@testable import DraglyKit

struct LineProcessTests {
    @Test func linesSurviveChunksThatSplitACharacter() {
        let bytes = Data("Grün\n\n音楽\nrest".utf8)
        for size in 1...5 {
            var buffer = LineBuffer()
            var lines: [Data] = []
            for start in stride(from: 0, to: bytes.count, by: size) {
                lines += buffer.append(bytes[start..<min(start + size, bytes.count)])
            }
            #expect(lines.map { String(decoding: $0, as: UTF8.self) } == ["Grün", "音楽"])
        }
    }

    @Test(.timeLimit(.minutes(1))) func restartsAHelperThatExits() async {
        let (lines, continuation) = AsyncStream.makeStream(of: Data.self)
        let process = LineProcess(executable: URL(filePath: "/bin/echo"), arguments: ["hi"], firstDelay: .milliseconds(5))
        process.start { continuation.yield($0) }
        var seen = 0
        for await line in lines {
            #expect(line == Data("hi".utf8))
            seen += 1
            if seen == 3 { break }
        }
        process.stop()
    }

    @Test(.timeLimit(.minutes(1))) func droppingItEndsTheHelper() async throws {
        let (lines, continuation) = AsyncStream.makeStream(of: Data.self)
        var process: LineProcess? = LineProcess(
            executable: URL(filePath: "/bin/sh"), arguments: ["-c", "echo $$; exec sleep 60"])
        process?.start { continuation.yield($0) }
        var iterator = lines.makeAsyncIterator()
        let line = try #require(await iterator.next())
        let pid = try #require(pid_t(String(decoding: line, as: UTF8.self)))
        #expect(kill(pid, 0) == 0)
        process = nil
        while kill(pid, 0) == 0 { try await Task.sleep(for: .milliseconds(20)) }
    }

    @Test func onlyAdditionalVolumesCountAsRemovable() {
        #expect(OfflineVolume.volumeRoot(of: "/Volumes/Stick/a/b.txt") == "/Volumes/Stick")
        #expect(OfflineVolume.volumeRoot(of: "/Users/me/b.txt") == nil)
    }

    @Test func bookmarkKeepsTheNameOfADeletedFile() throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).txt")
        try Data("x".utf8).write(to: file)
        let bookmark = try file.bookmarkData()
        try FileManager.default.removeItem(at: file)
        #expect(OfflineVolume.fileName(ofBookmark: bookmark) == file.lastPathComponent)
        #expect(!OfflineVolume.contains(bookmark: bookmark))
    }
}
