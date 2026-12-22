import AppKit
import OSLog
import UniformTypeIdentifiers

public extension Array where Element == NSPasteboard.PasteboardType {
    /// Everything the shelf and the share card take: files, links, text, images, and files an app only promises
    /// to write once they are dropped (Mail attachments, Photos).
    static var shelfDrop: [NSPasteboard.PasteboardType] {
        [.fileURL, .URL, .string, .png, .tiff]
            + NSFilePromiseReceiver.readableDraggedTypes.map { NSPasteboard.PasteboardType($0) }
    }
}

/// Receives promised files into a temporary folder each and hands them out as item providers.
enum PromisedFiles {
    private static let logger = Logger(subsystem: "com.lasse.notchfox", category: "PromisedFiles")
    private static let queue: OperationQueue = {
        let queue = OperationQueue()
        queue.qualityOfService = .userInitiated
        return queue
    }()

    /// Must be called while the drop is being handled; the providers deliver once the source app has written.
    static func providers(from pasteboard: NSPasteboard) -> [NSItemProvider] {
        let receivers = pasteboard.readObjects(forClasses: [NSFilePromiseReceiver.self]) as? [NSFilePromiseReceiver] ?? []
        return receivers.flatMap(providers(from:))
    }

    private static func providers(from receiver: NSFilePromiseReceiver) -> [NSItemProvider] {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            logger.error("No folder for promised files: \(error.localizedDescription, privacy: .public)")
            return []
        }
        // Usually one file per receiver; older apps promise several through one.
        let files = (0..<max(1, receiver.fileTypes.count)).map { _ in PromisedFile() }
        let next = OSAllocatedUnfairLock(initialState: 0)
        receiver.receivePromisedFiles(atDestination: folder, options: [:], operationQueue: queue) { url, error in
            let index = next.withLock { index in
                defer { index += 1 }
                return index
            }
            if let error { logger.error("Promised file failed: \(error.localizedDescription, privacy: .public)") }
            guard files.indices.contains(index) else { return }
            files[index].finish(error.map { .failure($0) } ?? .success(url))
        }
        return files.map { file in
            let provider = NSItemProvider()
            provider.registerItem(forTypeIdentifier: UTType.fileURL.identifier) { completion, _, _ in
                file.whenFinished { result in
                    switch result {
                    case .success(let url): completion?(url as NSURL, nil)
                    case .failure(let error): completion?(nil, error)
                    }
                }
            }
            return provider
        }
    }
}

/// One promised file: its result may arrive before or after someone asks for it.
private final class PromisedFile: Sendable {
    typealias Outcome = Result<URL, any Error>
    private struct State {
        var outcome: Outcome?
        var waiting: [(Outcome) -> Void] = []
    }
    private let state = OSAllocatedUnfairLock(uncheckedState: State())

    func finish(_ outcome: Outcome) {
        let waiting = state.withLockUnchecked { state in
            defer { state = State(outcome: outcome) }
            return state.waiting
        }
        waiting.forEach { $0(outcome) }
    }

    func whenFinished(_ handler: @escaping (Outcome) -> Void) {
        let outcome = state.withLockUnchecked { state in
            if state.outcome == nil { state.waiting.append(handler) }
            return state.outcome
        }
        if let outcome { handler(outcome) }
    }
}
