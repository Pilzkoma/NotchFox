import Foundation

/// Routes a source file to the converter for its kind, off the main actor.
public struct FileConverter: Sendable {
    public init() {}

    @concurrent
    public func convert(_ source: URL, to format: OutputFormat, settings: ConversionSettings) async throws -> [URL] {
        guard let kind = FileKind(url: source), FormatCatalog.targets(for: kind).contains(format) else {
            throw ConversionError.unsupported(source.lastPathComponent)
        }
        switch kind {
        case .image where format == .svg:
            return [try SVGTracer().trace(source, settings: settings)]
        case .image:
            return [try ImageConverter().convert(source, to: format, settings: settings)]
        case .vector:
            return [try VectorRenderer().render(source, to: format, settings: settings)]
        case .pdf:
            return try PDFRasterizer().rasterize(source, to: format, settings: settings)
        case .video, .audio:
            return [try await MediaConverter().convert(source, to: format, settings: settings)]
        }
    }
}
