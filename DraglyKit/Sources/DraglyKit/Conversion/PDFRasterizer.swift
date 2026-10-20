import CoreGraphics
import Foundation

/// Renders each PDF page to an image file beside the original.
struct PDFRasterizer {
    func rasterize(_ source: URL, to format: OutputFormat, settings: ConversionSettings) throws -> [URL] {
        guard let document = CGPDFDocument(source as CFURL),
              document.isUnlocked || document.unlockWithPassword(""),
              document.numberOfPages > 0
        else { throw ConversionError.unreadable(source.lastPathComponent) }

        let pageCount = document.numberOfPages
        return try (1...pageCount).map { number in
            guard let page = document.page(at: number),
                  let image = Self.render(page, scale: settings.renderScale)
            else { throw ConversionError.encodeFailed(format.displayName) }
            let suffix = pageCount > 1 ? "page \(number)" : nil
            let destination = OutputNaming.destination(for: source, format: format, suffix: suffix, in: settings.outputFolder)
            try ImageWriter.write(image, to: destination, format: format, quality: settings.imageQuality)
            return destination
        }
    }

    static func render(_ page: CGPDFPage, scale: Double) -> CGImage? {
        let box = page.getBoxRect(.mediaBox)
        let isSideways = page.rotationAngle % 180 != 0
        let size = isSideways ? CGSize(width: box.height, height: box.width) : box.size
        let width = Int((size.width * scale).rounded())
        let height = Int((size.height * scale).rounded())
        guard width > 0, height > 0,
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: colorSpace, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { return nil }

        // PDF pages assume opaque white paper beneath their content.
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.scaleBy(x: scale, y: scale)
        context.concatenate(page.getDrawingTransform(
            .mediaBox, rect: CGRect(origin: .zero, size: size), rotate: 0, preserveAspectRatio: true))
        context.drawPDFPage(page)
        return context.makeImage()
    }
}
