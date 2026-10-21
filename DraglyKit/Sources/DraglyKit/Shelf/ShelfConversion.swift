import AppKit
import Foundation
import OSLog

/// Conversion entry points for the sandboxed notch app.
public enum ShelfConversion {
    public struct Result: Sendable {
        /// Written beside their originals.
        public var saved: [URL] = []
        /// Written to temporary folders, to be parked on the shelf.
        public var parked: [URL] = []
        /// One readable message per source that failed.
        public var failures: [String] = []
    }

    private static let logger = Logger(subsystem: "com.lasse.notchbox", category: "ShelfConversion")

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

    /// Converts each source beside its original when it lies inside `writableRoot`; otherwise into its own
    /// new temporary folder, the layout the shelf's temporary-file cleanup expects.
    /// The caller must already hold security-scoped access to the sources and the root.
    public static func convert(
        _ sources: [URL], to format: OutputFormat, settings: ConversionSettings, writableRoot: URL?
    ) async -> Result {
        var result = Result()
        let converter = FileConverter()
        for source in sources {
            let besideOriginal = writableRoot.map { FolderAccess.folder($0, contains: source) } ?? false
            let folder = besideOriginal ? nil : FileManager.default.temporaryDirectory
                .appending(path: UUID().uuidString, directoryHint: .isDirectory)
            var perSource = settings
            perSource.outputFolder = folder
            do {
                if let folder {
                    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                }
                let outputs = try await converter.convert(source, to: format, settings: perSource)
                if besideOriginal { result.saved += outputs } else { result.parked += outputs }
            } catch {
                if let folder { try? FileManager.default.removeItem(at: folder) }
                logger.error("Converting \(source.lastPathComponent, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
                result.failures.append("\(source.lastPathComponent): \(error.localizedDescription)")
            }
        }
        return result
    }
}
