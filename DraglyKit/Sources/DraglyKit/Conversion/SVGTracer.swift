import CoreGraphics
import Foundation
import ImageIO
import Vision

/// Traces dark shapes on a light background into a single-colour SVG, using Vision contour detection.
/// Works well for logos, icons and line art; photos produce large, posterised paths.
struct SVGTracer {
    /// Larger inputs are downscaled first; contour detection gains little beyond this.
    private static let tracingLimit = 2048

    func trace(_ source: URL, settings: ConversionSettings) throws -> URL {
        let limit = min(settings.maxPixelSize ?? Self.tracingLimit, Self.tracingLimit)
        guard let imageSource = CGImageSourceCreateWithURL(source as CFURL, nil),
              let image = ImageConverter.uprightImage(from: imageSource, maxPixelSize: limit)
        else { throw ConversionError.unreadable(source.lastPathComponent) }

        let request = VNDetectContoursRequest()
        request.detectsDarkOnLight = true
        request.maximumImageDimension = max(image.width, image.height)
        try VNImageRequestHandler(cgImage: image).perform([request])
        guard let contours = request.results?.first else {
            throw ConversionError.encodeFailed(OutputFormat.svg.displayName)
        }

        let destination = OutputNaming.destination(for: source, format: .svg, in: settings.outputFolder)
        let document = Self.document(for: contours.normalizedPath, width: image.width, height: image.height)
        try Data(document.utf8).write(to: destination, options: .withoutOverwriting)
        return destination
    }

    /// Wraps a path in normalised, bottom-left-origin coordinates into an SVG sized in pixels.
    static func document(for normalizedPath: CGPath, width: Int, height: Int) -> String {
        var toPixels = CGAffineTransform(translationX: 0, y: CGFloat(height))
            .scaledBy(x: CGFloat(width), y: -CGFloat(height))
        let path = normalizedPath.copy(using: &toPixels) ?? normalizedPath
        return """
            <svg xmlns="http://www.w3.org/2000/svg" width="\(width)" height="\(height)" viewBox="0 0 \(width) \(height)">
            <path fill-rule="evenodd" d="\(pathData(path))"/>
            </svg>

            """
    }

    static func pathData(_ path: CGPath) -> String {
        var commands = ""
        path.applyWithBlock { pointer in
            let element = pointer.pointee
            let points = { (count: Int) in
                (0..<count).map { "\(number(element.points[$0].x)) \(number(element.points[$0].y))" }
                    .joined(separator: " ")
            }
            switch element.type {
            case .moveToPoint: commands += "M" + points(1)
            case .addLineToPoint: commands += "L" + points(1)
            case .addQuadCurveToPoint: commands += "Q" + points(2)
            case .addCurveToPoint: commands += "C" + points(3)
            case .closeSubpath: commands += "Z"
            @unknown default: break
            }
        }
        return commands
    }

    /// One decimal place, without a trailing ".0", always with a period separator.
    private static func number(_ value: CGFloat) -> String {
        let rounded = (Double(value) * 10).rounded() / 10
        return rounded == rounded.rounded() ? String(Int(rounded)) : String(rounded)
    }
}
