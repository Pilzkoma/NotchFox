import AppKit
import Testing
import UniformTypeIdentifiers
@testable import DraglyKit

@MainActor
struct PromisedFilesTests {
    @Test func dropTypesIncludePromises() {
        let types = [NSPasteboard.PasteboardType].shelfDrop
        #expect(types.contains(.fileURL))
        #expect(types.count > 5)
    }

    @Test func ordinaryDropsAreUnchanged() {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.clearContents()
        pasteboard.setString("hello", forType: .string)
        #expect(pasteboard.dropItemProviders().count == 1)
        #expect(PromisedFiles.providers(from: pasteboard).isEmpty)
    }
}
