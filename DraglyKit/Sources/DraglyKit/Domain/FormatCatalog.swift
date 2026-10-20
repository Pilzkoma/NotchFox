import Foundation

/// Which output formats are offered for a set of files.
public enum FormatCatalog {
    public static func targets(for kind: FileKind) -> [OutputFormat] {
        switch kind {
        case .image: [.jpeg, .png, .heic, .tiff, .gif, .bmp, .pdf, .svg]
        case .vector: [.jpeg, .png, .heic, .tiff, .pdf]
        case .video: [.mp4, .mov, .m4a]
        case .audio: [.m4a, .wav, .aiff]
        case .pdf: [.png, .jpeg]
        }
    }

    /// Formats every supported source can become, minus a format all sources already have.
    public static func targets(for sources: [URL]) -> [OutputFormat] {
        let kinds = Set(sources.compactMap(FileKind.init(url:)))
        guard !kinds.isEmpty else { return [] }
        let sourceFormats = sources.map(OutputFormat.init(matching:))
        return OutputFormat.allCases.filter { format in
            kinds.allSatisfy { targets(for: $0).contains(format) }
                && !sourceFormats.allSatisfy { $0 == format }
        }
    }
}
