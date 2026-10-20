import Foundation
import Testing
@testable import DraglyKit

struct FormatCatalogTests {
    @Test func imageTargetsExcludeTheSharedSourceFormat() {
        let targets = FormatCatalog.targets(for: [URL(filePath: "/tmp/a.png"), URL(filePath: "/tmp/b.png")])
        #expect(!targets.contains(.png))
        #expect(targets.contains(.jpeg))
        #expect(targets.contains(.pdf))
    }

    @Test func mixedSourcesOnlyOfferSharedTargets() {
        let targets = FormatCatalog.targets(for: [URL(filePath: "/tmp/a.heic"), URL(filePath: "/tmp/b.pdf")])
        #expect(targets == [.jpeg, .png])
    }

    @Test func videoCanBecomeAudio() {
        #expect(FormatCatalog.targets(for: [URL(filePath: "/tmp/clip.mov")]) == [.mp4, .m4a])
    }

    @Test func unsupportedFilesOfferNothing() {
        #expect(FormatCatalog.targets(for: [URL(filePath: "/tmp/notes.xyz")]).isEmpty)
    }
}
