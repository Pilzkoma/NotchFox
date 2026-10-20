import CoreGraphics
import Foundation
import ImageIO

enum ImageWriter {
    static func write(
        _ image: CGImage,
        to url: URL,
        format: OutputFormat,
        quality: Double,
        metadata: [CFString: Any]? = nil
    ) throws {
        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL, format.utType.identifier as CFString, 1, nil)
        else { throw ConversionError.encodeFailed(format.displayName) }

        var properties = metadata ?? [:]
        properties[kCGImageDestinationLossyCompressionQuality] = quality
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            try? FileManager.default.removeItem(at: url)
            throw ConversionError.encodeFailed(format.displayName)
        }
    }
}

enum PDFWriter {
    /// Writes a single-page PDF sized to the image's pixel dimensions.
    static func write(_ image: CGImage, to url: URL) throws {
        var box = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else {
            throw ConversionError.encodeFailed(OutputFormat.pdf.displayName)
        }
        context.beginPDFPage(nil)
        context.draw(image, in: box)
        context.endPDFPage()
        context.closePDF()
    }
}
