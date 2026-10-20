import Foundation
import UniformTypeIdentifiers

/// A format Dragly can write. Case order is the order shown in the format picker.
public enum OutputFormat: String, CaseIterable, Identifiable, Sendable {
    case jpeg, png, heic, tiff, gif, bmp, pdf, svg
    case mp4, mov
    case m4a, wav, aiff

    public var id: String { rawValue }

    /// The format a file already has, if Dragly can also write it.
    public init?(matching url: URL) {
        let type = UTType(filenameExtension: url.pathExtension)
        guard let match = Self.allCases.first(where: { $0.utType == type }) else { return nil }
        self = match
    }

    public var displayName: String {
        switch self {
        case .jpeg: "JPG"
        default: rawValue.uppercased()
        }
    }

    public var fileExtension: String {
        switch self {
        case .jpeg: "jpg"
        default: rawValue
        }
    }

    public var utType: UTType {
        switch self {
        case .jpeg: .jpeg
        case .png: .png
        case .heic: .heic
        case .tiff: .tiff
        case .gif: .gif
        case .bmp: .bmp
        case .pdf: .pdf
        case .svg: .svg
        case .mp4: .mpeg4Movie
        case .mov: .quickTimeMovie
        case .m4a: .mpeg4Audio
        case .wav: .wav
        case .aiff: .aiff
        }
    }

    public var symbolName: String {
        switch self {
        case .jpeg, .png, .heic, .tiff, .gif, .bmp: "photo"
        case .pdf: "doc.richtext"
        case .svg: "scribble.variable"
        case .mp4, .mov: "film"
        case .m4a, .wav, .aiff: "waveform"
        }
    }
}
