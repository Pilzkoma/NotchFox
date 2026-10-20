import AppKit
import Foundation
import Testing
@testable import DraglyKit

struct ShelfConversionTests {
    @Test @MainActor func menuListsSharedTargetsAsFormats() throws {
        let item = try #require(ShelfConversion.menuItem(for: [URL(filePath: "/tmp/a.mov")]))
        let formats = item.submenu?.items.compactMap { $0.representedObject as? OutputFormat }
        #expect(item.title == "Convert To")
        #expect(formats == [.mp4, .m4a])
    }

    @Test @MainActor func noMenuForUnsupportedFiles() {
        #expect(ShelfConversion.menuItem(for: [URL(filePath: "/tmp/notes.xyz")]) == nil)
    }

    @Test func convertsIntoTemporaryFoldersAndReportsFailures() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let svg = folder.appending(path: "logo.svg")
        try Data(#"<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><rect width="10" height="10"/></svg>"#.utf8)
            .write(to: svg)
        let missing = folder.appending(path: "gone.png")

        let result = await ShelfConversion.convertToTemporaryFolders([svg, missing], to: .png, settings: ConversionSettings())
        defer { result.outputs.forEach { try? FileManager.default.removeItem(at: $0.deletingLastPathComponent()) } }

        #expect(result.outputs.map(\.lastPathComponent) == ["logo.png"])
        #expect(result.outputs.allSatisfy { $0.deletingLastPathComponent() != folder })
        #expect(result.outputs.allSatisfy { $0.path.hasPrefix(FileManager.default.temporaryDirectory.path) })
        #expect(result.failures.count == 1)
    }
}
