import Foundation

/// Splits a byte stream into lines. Works on bytes, so a chunk may end in the middle of a multi-byte character.
struct LineBuffer {
    private var pending = Data()

    /// Adds a chunk and returns the lines it completed, without their newline; empty lines are dropped.
    mutating func append(_ chunk: Data) -> [Data] {
        var lines: [Data] = []
        var rest = chunk[...]
        while let newline = rest.firstIndex(of: 0x0A) {
            pending.append(rest[..<newline])
            if !pending.isEmpty { lines.append(pending) }
            pending = Data()
            rest = rest[rest.index(after: newline)...]
        }
        pending.append(rest)
        return lines
    }
}
