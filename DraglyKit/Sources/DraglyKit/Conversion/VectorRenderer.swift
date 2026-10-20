import AppKit
import Foundation

/// Renders SVG artwork (decoded by AppKit) to raster formats, or to a vector PDF.
struct VectorRenderer {
    func render(_ source: URL, to format: OutputFormat, settings: ConversionSettings) throws -> URL {
        guard let artwork = NSImage(contentsOf: source), artwork.size.width > 0, artwork.size.height > 0 else {
            throw ConversionError.unreadable(source.lastPathComponent)
        }
        let destination = OutputNaming.destination(for: source, format: format, in: settings.outputFolder)
        if format == .pdf {
            try Self.writePDF(artwork, to: destination)
        } else {
            let scale = Self.scale(for: artwork.size, settings: settings)
            guard let image = Self.rasterize(artwork, scale: scale, opaque: format == .jpeg || format == .bmp) else {
                throw ConversionError.encodeFailed(format.displayName)
            }
            try ImageWriter.write(image, to: destination, format: format, quality: settings.imageQuality)
        }
        return destination
    }

    /// The render scale, reduced when it would exceed the maximum pixel size.
    static func scale(for size: CGSize, settings: ConversionSettings) -> Double {
        guard let limit = settings.maxPixelSize else { return settings.renderScale }
        return min(settings.renderScale, Double(limit) / max(size.width, size.height))
    }

    static func rasterize(_ artwork: NSImage, scale: Double, opaque: Bool) -> CGImage? {
        let width = Int((artwork.size.width * scale).rounded())
        let height = Int((artwork.size.height * scale).rounded())
        guard width > 0, height > 0,
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace,
                bitmapInfo: (opaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast).rawValue)
        else { return nil }

        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        if opaque {
            // Formats without alpha get white paper instead of black.
            context.setFillColor(CGColor(gray: 1, alpha: 1))
            context.fill(bounds)
        }
        draw(artwork, in: bounds, on: context)
        return context.makeImage()
    }

    private static func writePDF(_ artwork: NSImage, to url: URL) throws {
        var box = CGRect(origin: .zero, size: artwork.size)
        guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else {
            throw ConversionError.encodeFailed(OutputFormat.pdf.displayName)
        }
        context.beginPDFPage(nil)
        draw(artwork, in: box, on: context)
        context.endPDFPage()
        context.closePDF()
    }

    private static func draw(_ artwork: NSImage, in rect: CGRect, on context: CGContext) {
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        artwork.draw(in: rect)
        NSGraphicsContext.restoreGraphicsState()
    }
}
