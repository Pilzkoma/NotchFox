import AppKit
import Foundation
import OSLog

/// Conversion entry points for the notch shelf, which is sandboxed and keeps results as temporary shelf items.
public enum ShelfConversion {
    public struct Result: Sendable {
        public let outputs: [URL]
        /// One readable message per source that failed.
        public let failures: [String]
    }

    private static let logger = Logger(subsystem: "com.lasse.dragly", category: "ShelfConversion")

    /// A "Convert To" item whose submenu items carry their `OutputFormat` as `representedObject`.
    /// Returns nil when no format applies to every source.
    @MainActor
    public static func menuItem(for sources: [URL]) -> NSMenuItem? {
        let targets = FormatCatalog.targets(for: sources)
        guard !targets.isEmpty else { return nil }
        let submenu = NSMenu()
        for format in targets {
            let item = NSMenuItem(title: format.displayName, action: nil, keyEquivalent: "")
            item.image = NSImage(systemSymbolName: format.symbolName, accessibilityDescription: nil)
            item.representedObject = format
            submenu.addItem(item)
        }
        let parent = NSMenuItem(title: "Convert To", action: nil, keyEquivalent: "")
        parent.image = NSImage(systemSymbolName: "arrow.triangle.2.circlepath", accessibilityDescription: nil)
        parent.submenu = submenu
        return parent
    }

    /// Converts each source into its own new folder in the temporary directory, the layout the shelf's
    /// temporary-file cleanup expects. The caller must already hold security-scoped access to the sources.
    public static func convertToTemporaryFolders(
        _ sources: [URL], to format: OutputFormat, settings: ConversionSettings
    ) async -> Result {
        var outputs: [URL] = []
        var failures: [String] = []
        let converter = FileConverter()
        for source in sources {
            let folder = FileManager.default.temporaryDirectory
                .appending(path: UUID().uuidString, directoryHint: .isDirectory)
            var perSource = settings
            perSource.outputFolder = folder
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                outputs += try await converter.convert(source, to: format, settings: perSource)
            } catch {
                try? FileManager.default.removeItem(at: folder)
                logger.error("Converting \(source.lastPathComponent, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
                failures.append("\(source.lastPathComponent): \(error.localizedDescription)")
            }
        }
        return Result(outputs: outputs, failures: failures)
    }
}
