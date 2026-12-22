import Foundation
import OSLog
import os

/// Runs a helper that prints one message per line, for as long as this object lives and is not stopped.
/// When the helper exits on its own it is started again, waiting longer after each quick failure.
public final class LineProcess: Sendable {
    private struct State {
        var process: Process?
        var task: Task<Void, Never>?
        var isStopped = false
    }

    private static let logger = Logger(subsystem: "com.lasse.notchfox", category: "LineProcess")
    /// A run at least this long counts as healthy and resets the waiting time.
    private static let healthyRun: Duration = .seconds(30)

    private let executable: URL
    private let arguments: [String]
    private let firstDelay: Duration
    private let state = OSAllocatedUnfairLock(uncheckedState: State())

    public init(executable: URL, arguments: [String], firstDelay: Duration = .seconds(1)) {
        self.executable = executable
        self.arguments = arguments
        self.firstDelay = firstDelay
    }

    deinit { stop() }

    /// Lines arrive one after another: the next one waits until `onLine` returns.
    public func start(onLine: @escaping @Sendable (Data) async -> Void) {
        // The task must not keep this object alive, otherwise dropping it would never end the helper.
        let task = Task { [weak self, firstDelay] in
            var failures = 0
            while !Task.isCancelled {
                let started = ContinuousClock.now
                guard let chunks = self?.launch() else { return }
                var buffer = LineBuffer()
                for await chunk in chunks {
                    for line in buffer.append(chunk) { await onLine(line) }
                }
                guard !Task.isCancelled else { return }
                self?.terminate()
                failures = ContinuousClock.now - started >= Self.healthyRun ? 0 : failures + 1
                let delay = min(firstDelay * (1 << min(failures, 6)), .seconds(60))
                Self.logger.notice("Helper ended, restarting in \(String(describing: delay), privacy: .public)")
                try? await Task.sleep(for: delay)
            }
        }
        state.withLockUnchecked { state in
            state.task?.cancel()
            state.task = task
        }
    }

    /// Ends the helper for good.
    public func stop() {
        state.withLockUnchecked { state in
            state.isStopped = true
            state.task?.cancel()
            state.task = nil
        }
        terminate()
    }

    private func terminate() {
        let process = state.withLockUnchecked { state in
            defer { state.process = nil }
            return state.process
        }
        if let process, process.isRunning { process.terminate() }
    }

    /// Starts the helper and returns its output, or an empty stream when it can't be launched (which counts as a
    /// failed run). Nil once stopped.
    private func launch() -> AsyncStream<Data>? {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = executable
        process.arguments = arguments
        process.standardOutput = pipe
        let (chunks, continuation) = AsyncStream.makeStream(of: Data.self)
        let output = pipe.fileHandleForReading
        continuation.onTermination = { _ in output.readabilityHandler = nil }

        return state.withLockUnchecked { state in
            guard !state.isStopped else { return nil }
            do {
                try process.run()
                state.process = process
                output.readabilityHandler = { handle in
                    let data = handle.availableData
                    if data.isEmpty { continuation.finish() } else { continuation.yield(data) }
                }
            } catch {
                Self.logger.error("Launching the helper failed: \(error.localizedDescription, privacy: .public)")
                continuation.finish()
            }
            return chunks
        }
    }
}
