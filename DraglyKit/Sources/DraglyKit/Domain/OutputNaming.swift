import Foundation

/// Picks where a converted file goes: beside the original unless a folder is given, never overwriting anything.
public enum OutputNaming {
    public static func destination(
        for source: URL,
        format: OutputFormat,
        suffix: String? = nil,
        in outputFolder: URL? = nil,
        exists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path) }
    ) -> URL {
        let folder = outputFolder ?? source.deletingLastPathComponent()
        let base = [source.deletingPathExtension().lastPathComponent, suffix]
            .compactMap { $0 }
            .joined(separator: " ")
        var candidate = folder.appending(path: "\(base).\(format.fileExtension)")
        var counter = 2
        while exists(candidate) {
            candidate = folder.appending(path: "\(base) \(counter).\(format.fileExtension)")
            counter += 1
        }
        return candidate
    }
}
