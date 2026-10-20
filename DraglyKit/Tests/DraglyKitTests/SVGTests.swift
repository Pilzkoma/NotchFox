import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import DraglyKit

struct SVGTests {
    @Test func svgFilesOfferRasterAndPdfTargets() {
        #expect(FormatCatalog.targets(for: [URL(filePath: "/tmp/logo.svg")]) == [.jpeg, .png, .heic, .tiff, .pdf])
    }

    @Test func imagesCanBeTracedToSvg() {
        #expect(FormatCatalog.targets(for: [URL(filePath: "/tmp/logo.png")]).contains(.svg))
    }

    @Test func pathDataUsesSvgCommands() {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 0))
        path.addLine(to: CGPoint(x: 10, y: 0))
        path.addCurve(to: CGPoint(x: 10, y: 10), control1: CGPoint(x: 12, y: 2), control2: CGPoint(x: 12, y: 8))
        path.closeSubpath()
        #expect(SVGTracer.pathData(path) == "M0 0L10 0C12 2 12 8 10 10Z")
    }

    @Test func svgIsRenderedAtTheRequestedScale() async throws {
        let folder = try makeTemporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appending(path: "logo.svg")
        try Data(##"<svg xmlns="http://www.w3.org/2000/svg" width="120" height="60"><rect width="120" height="60" fill="#e33"/></svg>"##.utf8)
            .write(to: source)

        var settings = ConversionSettings()
        settings.renderScale = 2
        let outputs = try await FileConverter().convert(source, to: .png, settings: settings)

        let image = try #require(CGImageSourceCreateWithURL(outputs[0] as CFURL, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(image, 0, nil) as? [CFString: Any])
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == 240)
    }

    @Test func darkShapesAreTracedIntoPaths() async throws {
        let folder = try makeTemporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appending(path: "mark.png")
        try ImageWriter.write(try makeSquareOnWhite(), to: source, format: .png, quality: 1)

        let outputs = try await FileConverter().convert(source, to: .svg, settings: ConversionSettings())

        let document = try XMLDocument(contentsOf: outputs[0])
        let paths = try document.nodes(forXPath: "//*[local-name()='path']/@d")
        #expect(outputs[0].lastPathComponent == "mark.svg")
        #expect(paths.contains { ($0.stringValue ?? "").hasPrefix("M") })
    }

    private func makeTemporaryFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func makeSquareOnWhite() throws -> CGImage {
        let context = try #require(CGContext(
            data: nil, width: 200, height: 200, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.fill(CGRect(x: 50, y: 50, width: 100, height: 100))
        return try #require(context.makeImage())
    }
}
