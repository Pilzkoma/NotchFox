import CoreGraphics
import Foundation
import ImageIO

/// Converts still images with ImageIO: applies orientation, optional downscaling and the metadata policy.
struct ImageConverter {
    func convert(_ source: URL, to format: OutputFormat, settings: ConversionSettings) throws -> URL {
        guard let imageSource = CGImageSourceCreateWithURL(source as CFURL, nil),
              let image = Self.uprightImage(from: imageSource, maxPixelSize: settings.maxPixelSize)
        else { throw ConversionError.unreadable(source.lastPathComponent) }

        let destination = OutputNaming.destination(for: source, format: format, in: settings.outputFolder)
        if format == .pdf {
            try PDFWriter.write(image, to: destination)
        } else {
            let metadata = settings.stripMetadata ? nil : Self.portableMetadata(from: imageSource)
            try ImageWriter.write(
                image, to: destination, format: format, quality: settings.imageQuality, metadata: metadata)
        }
        return destination
    }

    /// The first frame with EXIF orientation baked in, no larger than `maxPixelSize` on its longest side.
    static func uprightImage(from source: CGImageSource, maxPixelSize: Int?) -> CGImage? {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let width = properties?[kCGImagePropertyPixelWidth] as? Int ?? 0
        let height = properties?[kCGImagePropertyPixelHeight] as? Int ?? 0
        let longestSide = max(width, height)
        let limit = maxPixelSize.map { min($0, longestSide) } ?? longestSide
        guard limit > 0 else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: limit,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// Source metadata with orientation reset, since the pixels are already upright.
    static func portableMetadata(from source: CGImageSource) -> [CFString: Any]? {
        guard var properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            return nil
        }
        properties[kCGImagePropertyOrientation] = 1
        if var tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
            tiff[kCGImagePropertyTIFFOrientation] = 1
            properties[kCGImagePropertyTIFFDictionary] = tiff
        }
        return properties
    }
}
