import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import DraglyKit

struct ConverterTests {
    @Test func imageIsDownscaledAndReencoded() throws {
        let folder = try makeTemporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appending(path: "wide.png")
        try ImageWriter.write(try makeImage(width: 400, height: 200), to: source, format: .png, quality: 1)

        var settings = ConversionSettings()
        settings.maxPixelSize = 100
        let output = try ImageConverter().convert(source, to: .jpeg, settings: settings)

        let image = try #require(CGImageSourceCreateWithURL(output as CFURL, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(image, 0, nil) as? [CFString: Any])
        #expect(output.lastPathComponent == "wide.jpg")
        #expect(CGImageSourceGetType(image) as String? == UTType.jpeg.identifier)
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == 100)
    }

    @Test func everyPdfPageBecomesAnImage() throws {
        let folder = try makeTemporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appending(path: "doc.pdf")
        try makePDF(at: source, pages: 2, size: CGSize(width: 200, height: 100))

        var settings = ConversionSettings()
        settings.renderScale = 2
        let outputs = try PDFRasterizer().rasterize(source, to: .png, settings: settings)

        #expect(outputs.map(\.lastPathComponent) == ["doc page 1.png", "doc page 2.png"])
        let image = try #require(CGImageSourceCreateWithURL(outputs[0] as CFURL, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(image, 0, nil) as? [CFString: Any])
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == 400)
    }

    private func makeTemporaryFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func makeImage(width: Int, height: Int) throws -> CGImage {
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(CGColor(red: 0.2, green: 0.4, blue: 0.8, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return try #require(context.makeImage())
    }

    private func makePDF(at url: URL, pages: Int, size: CGSize) throws {
        var box = CGRect(origin: .zero, size: size)
        let context = try #require(CGContext(url as CFURL, mediaBox: &box, nil))
        for _ in 0..<pages {
            context.beginPDFPage(nil)
            context.fill(box.insetBy(dx: 20, dy: 20))
            context.endPDFPage()
        }
        context.closePDF()
    }
}
