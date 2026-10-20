import AppKit
import Foundation
import Observation

/// Runs notch conversions: resolves where results may be saved, holds security scopes, and publishes
/// progress so the drop tiles can show it after the drag has ended.
@MainActor @Observable
public final class ConversionCoordinator {
    public static let shared = ConversionCoordinator()

    public struct Activity: Equatable {
        public enum Phase: Equatable { case running, succeeded, failed }
        public let formats: [OutputFormat]
        public let format: OutputFormat
        public var phase: Phase
    }

    public private(set) var activity: Activity?
    @ObservationIgnored private var clearTask: Task<Void, Never>?

    public func convert(_ sources: [URL], to format: OutputFormat) async -> ShelfConversion.Result {
        clearTask?.cancel()
        activity = Activity(formats: FormatCatalog.targets(for: sources), format: format, phase: .running)

        let root = FolderAccess.shared.grantedFolderAskingOnce()
        let scoped = (root.map { [$0] } ?? []) + sources
        let started = scoped.map { $0.startAccessingSecurityScopedResource() }
        defer { zip(scoped, started).filter(\.1).forEach { $0.0.stopAccessingSecurityScopedResource() } }

        let result = await ShelfConversion.convert(
            sources, to: format, settings: ConversionSettings(), writableRoot: root)
        finish(succeeded: result.failures.isEmpty)
        return result
    }

    private func finish(succeeded: Bool) {
        activity?.phase = succeeded ? .succeeded : .failed
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        NSSound(named: succeeded ? "Glass" : "Basso")?.play()
        clearTask = Task {
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            activity = nil
        }
    }
}

/// Reads file URLs from drops and from the system drag pasteboard.
public enum DroppedFiles {
    /// Files currently being dragged anywhere on screen, readable before they are dropped.
    @MainActor
    public static func inCurrentDrag() -> [URL] {
        NSPasteboard(name: .drag).readObjects(
            forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
    }

    @MainActor
    public static func urls(from providers: [NSItemProvider]) async -> [URL] {
        var urls: [URL] = []
        for provider in providers where provider.canLoadObject(ofClass: URL.self) {
            let url: URL? = await withCheckedContinuation { continuation in
                _ = provider.loadObject(ofClass: URL.self) { url, _ in continuation.resume(returning: url) }
            }
            if let url, url.isFileURL { urls.append(url) }
        }
        return urls
    }
}
