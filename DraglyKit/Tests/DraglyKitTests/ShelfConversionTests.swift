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

    @Test func savesBesideOriginalsInsideTheWritableFolder() async throws {
        let folder = try makeFolderWithSVG()
        defer { try? FileManager.default.removeItem(at: folder) }

        let result = await ShelfConversion.convert(
            [folder.appending(path: "logo.svg")], to: .png, settings: ConversionSettings(), writableRoot: folder)

        #expect(result.saved.map(\.path) == [folder.appending(path: "logo.png").path])
        #expect(result.parked.isEmpty)
    }

    @Test func parksOutputsWithoutWritableAccessAndReportsFailures() async throws {
        let folder = try makeFolderWithSVG()
        defer { try? FileManager.default.removeItem(at: folder) }

        let result = await ShelfConversion.convert(
            [folder.appending(path: "logo.svg"), folder.appending(path: "gone.png")],
            to: .png, settings: ConversionSettings(), writableRoot: nil)
        defer { result.parked.forEach { try? FileManager.default.removeItem(at: $0.deletingLastPathComponent()) } }

        #expect(result.parked.map(\.lastPathComponent) == ["logo.png"])
        #expect(result.parked.allSatisfy { $0.deletingLastPathComponent() != folder })
        #expect(result.saved.isEmpty)
        #expect(result.failures.count == 1)
    }

    @Test func folderContainmentMatchesWholePathComponents() {
        let root = URL(filePath: "/Users/me", directoryHint: .isDirectory)
        #expect(FolderAccess.folder(root, contains: URL(filePath: "/Users/me/Desktop/a.png")))
        #expect(!FolderAccess.folder(root, contains: URL(filePath: "/Users/meg/a.png")))
    }

    private func makeFolderWithSVG() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(#"<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><rect width="10" height="10"/></svg>"#.utf8)
            .write(to: folder.appending(path: "logo.svg"))
        return folder
    }
}
