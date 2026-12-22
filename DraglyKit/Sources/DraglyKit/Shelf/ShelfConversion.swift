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

    private static let logger = Logger(subsystem: "com.lasse.notchfox", category: "ShelfConversion")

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
    /// new temporary folder, the layout the shelf's temporary-file cleanup expects. A source whose own folder
    /// turns out not to be writable goes to a temporary folder as well.
    /// The caller must already hold security-scoped access to the sources and the root.
    public static func convert(
        _ sources: [URL], to format: OutputFormat, settings: ConversionSettings, writableRoot: URL?
    ) async -> Result {
        var result = Result()
        let converter = FileConverter()
        for source in sources {
            let besideOriginal = writableRoot.map { FolderAccess.folder($0, contains: source) } ?? false
            do {
                if besideOriginal, let outputs = try await convertInPlace(source, to: format, settings, converter) {
                    result.saved += outputs
                } else {
                    result.parked += try await convertToTemporaryFolder(source, to: format, settings, converter)
                }
            } catch {
                logger.error("Converting \(source.lastPathComponent, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
                result.failures.append("\(source.lastPathComponent): \(error.localizedDescription)")
            }
        }
        return result
    }

    /// Nil when the result couldn't be written there; errors about the source itself are thrown.
    private static func convertInPlace(
        _ source: URL, to format: OutputFormat, _ settings: ConversionSettings, _ converter: FileConverter
    ) async throws -> [URL]? {
        guard FileManager.default.isWritableFile(atPath: source.deletingLastPathComponent().path) else { return nil }
        var settings = settings
        settings.outputFolder = nil
        do {
            return try await converter.convert(source, to: format, settings: settings)
        } catch let error as ConversionError {
            if case .encodeFailed = error { return nil }
            throw error
        } catch {
            logger.notice("Saving beside the original failed, using a temporary folder: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private static func convertToTemporaryFolder(
        _ source: URL, to format: OutputFormat, _ settings: ConversionSettings, _ converter: FileConverter
    ) async throws -> [URL] {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var settings = settings
        settings.outputFolder = folder
        do {
            return try await converter.convert(source, to: format, settings: settings)
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
    }
}
