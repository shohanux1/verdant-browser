import ImageIO
import UIKit

/// Bounded in-memory image cache. NSCache is thread-safe and evicts on its own under
/// memory pressure; the count and cost limits keep it small regardless.
final class ImageCache: @unchecked Sendable {
    static let defaultCountLimit = 120
    static let defaultTotalCostLimit = 5 * 1024 * 1024

    static let shared = ImageCache()

    private let cache = NSCache<NSString, UIImage>()

    init(countLimit: Int = ImageCache.defaultCountLimit, totalCostLimit: Int = ImageCache.defaultTotalCostLimit) {
        cache.countLimit = countLimit
        cache.totalCostLimit = totalCostLimit
        cache.name = "com.yourname.verdant.image-cache"
    }

    var countLimit: Int { cache.countLimit }
    var totalCostLimit: Int { cache.totalCostLimit }

    func image(forKey key: String) -> UIImage? {
        cache.object(forKey: key as NSString)
    }

    func insert(_ image: UIImage, forKey key: String) {
        cache.setObject(image, forKey: key as NSString, cost: Self.cost(of: image))
    }

    func removeAll() {
        cache.removeAllObjects()
    }

    /// Decoded size in bytes, which is what the image actually occupies in memory.
    static func cost(of image: UIImage) -> Int {
        guard let cgImage = image.cgImage else { return 1 }
        return max(cgImage.bytesPerRow * cgImage.height, 1)
    }
}

/// Decodes images straight to display size with ImageIO, so full-size bitmaps are never
/// created in memory.
enum ImageDownsampler {
    static func downsample(_ data: Data, maxPixelSize: Int) -> UIImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard maxPixelSize > 0, let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else { return nil }
        let thumbnailOptions = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ] as CFDictionary
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, largestImageIndex(in: source), thumbnailOptions) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }

    /// .ico files hold several sizes; start from the largest for the sharpest result.
    private static func largestImageIndex(in source: CGImageSource) -> Int {
        let count = CGImageSourceGetCount(source)
        guard count > 1 else { return 0 }
        var best = (index: 0, width: 0)
        for index in 0..<count {
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
            let width = properties?[kCGImagePropertyPixelWidth] as? Int ?? 0
            if width > best.width { best = (index, width) }
        }
        return best.index
    }
}
