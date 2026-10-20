import Foundation

public struct ConversionSettings: Equatable, Sendable {
    /// Lossy compression quality for JPG and HEIC, 0...1.
    public var imageQuality = 0.85
    /// Longest side in pixels; nil keeps the original size.
    public var maxPixelSize: Int?
    public var stripMetadata = true
    public var videoQuality = VideoQuality.best
    /// Render scale for PDF pages and SVG artwork; 1 equals 72 dpi.
    public var renderScale = 2.0
    /// Where results are written; nil places them beside the original.
    public var outputFolder: URL?

    public init(
        imageQuality: Double = 0.85,
        maxPixelSize: Int? = nil,
        stripMetadata: Bool = true,
        videoQuality: VideoQuality = .best,
        renderScale: Double = 2.0,
        outputFolder: URL? = nil
    ) {
        self.imageQuality = imageQuality
        self.maxPixelSize = maxPixelSize
        self.stripMetadata = stripMetadata
        self.videoQuality = videoQuality
        self.renderScale = renderScale
        self.outputFolder = outputFolder
    }
}

public enum VideoQuality: String, CaseIterable, Identifiable, Sendable {
    case best, fullHD, hd

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .best: "Best"
        case .fullHD: "Up to 1080p"
        case .hd: "Up to 720p"
        }
    }
}

public enum ConversionError: LocalizedError, Equatable {
    case unsupported(String)
    case unreadable(String)
    case encodeFailed(String)

    public var errorDescription: String? {
        switch self {
        case .unsupported(let name): "\(name) can't be converted to this format."
        case .unreadable(let name): "Couldn't read \(name)."
        case .encodeFailed(let format): "Couldn't write the \(format) file."
        }
    }
}
