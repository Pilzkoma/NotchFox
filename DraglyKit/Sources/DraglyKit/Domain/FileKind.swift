import Foundation
import ImageIO
import UniformTypeIdentifiers

/// The broad category of a source file, which decides the converter and its possible targets.
public enum FileKind: Hashable, Sendable {
    case image, vector, video, audio, pdf

    public init?(url: URL) {
        guard let type = UTType(filenameExtension: url.pathExtension) else { return nil }
        if type.conforms(to: .pdf) {
            self = .pdf
        } else if type.conforms(to: .svg) {
            self = .vector
        } else if type.conforms(to: .image), Self.readableImageTypes.contains(type.identifier) {
            self = .image
        } else if type.conforms(to: .audio) {
            self = .audio
        } else if type.conforms(to: .movie) {
            self = .video
        } else {
            return nil
        }
    }

    private static let readableImageTypes = Set(CGImageSourceCopyTypeIdentifiers() as? [String] ?? [])
}
