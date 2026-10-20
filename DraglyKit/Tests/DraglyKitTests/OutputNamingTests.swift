import Foundation
import Testing
@testable import DraglyKit

struct OutputNamingTests {
    @Test func placesOutputBesideOriginal() {
        let url = OutputNaming.destination(
            for: URL(filePath: "/Users/me/Pictures/cat.heic"), format: .jpeg, exists: { _ in false })
        #expect(url.path == "/Users/me/Pictures/cat.jpg")
    }

    @Test func neverOverwritesExistingFiles() {
        let taken: Set<String> = ["/p/cat.jpg", "/p/cat 2.jpg"]
        let url = OutputNaming.destination(
            for: URL(filePath: "/p/cat.heic"), format: .jpeg, exists: { taken.contains($0.path) })
        #expect(url.lastPathComponent == "cat 3.jpg")
    }

    @Test func usesOutputFolderWhenGiven() {
        let url = OutputNaming.destination(
            for: URL(filePath: "/p/cat.heic"), format: .png, in: URL(filePath: "/tmp/out"), exists: { _ in false })
        #expect(url.path == "/tmp/out/cat.png")
    }

    @Test func appendsSuffixBeforeExtension() {
        let url = OutputNaming.destination(
            for: URL(filePath: "/p/report.pdf"), format: .png, suffix: "page 2", exists: { _ in false })
        #expect(url.lastPathComponent == "report page 2.png")
    }
}
