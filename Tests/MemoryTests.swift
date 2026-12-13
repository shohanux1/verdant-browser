@testable import Verdant
import UIKit
import WebKit
import XCTest

@MainActor
final class MemoryTests: XCTestCase {
    // MARK: Image cache and downsampling

    func testSharedImageCacheIsBounded() {
        XCTAssertEqual(ImageCache.shared.totalCostLimit, 5 * 1024 * 1024)
        XCTAssertEqual(ImageCache.shared.countLimit, ImageCache.defaultCountLimit)
        XCTAssertGreaterThan(ImageCache.shared.countLimit, 0)
    }

    func testCacheCostIsDecodedByteSize() {
        let image = makeImage(width: 40, height: 20)
        let cgImage = try? XCTUnwrap(image.cgImage)
        XCTAssertEqual(ImageCache.cost(of: image), (cgImage?.bytesPerRow ?? 0) * 20)
        XCTAssertGreaterThanOrEqual(ImageCache.cost(of: image), 40 * 20 * 4)
    }

    func testCacheStoresAndPurges() {
        let cache = ImageCache(countLimit: 3, totalCostLimit: 1_000_000)
        XCTAssertEqual(cache.countLimit, 3)
        XCTAssertEqual(cache.totalCostLimit, 1_000_000)
        cache.insert(makeImage(width: 8, height: 8), forKey: "a")
        XCTAssertNotNil(cache.image(forKey: "a"))
        cache.removeAll()
        XCTAssertNil(cache.image(forKey: "a"))
    }

    func testDownsamplerNeverExceedsRequestedPixelSize() throws {
        let large = try XCTUnwrap(makeImage(width: 1200, height: 800).pngData())
        let small = try XCTUnwrap(ImageDownsampler.downsample(large, maxPixelSize: 64))
        let cgImage = try XCTUnwrap(small.cgImage)
        XCTAssertLessThanOrEqual(max(cgImage.width, cgImage.height), 64)
        XCTAssertLessThan(ImageCache.cost(of: small), 64 * 64 * 4 + 1024)
        XCTAssertNil(ImageDownsampler.downsample(Data("not an image".utf8), maxPixelSize: 64))
    }

    // MARK: Retain cycles

    func testWeakScriptMessageProxyDoesNotRetainHandler() {
        let controller = WKUserContentController()
        let proxy = WeakScriptMessageHandler()
        weak var weakHandler: SpyHandler?
        autoreleasepool {
            let handler = SpyHandler()
            weakHandler = handler
            proxy.delegate = handler
            controller.add(proxy, name: "spy")
        }
        XCTAssertNil(weakHandler, "The controller retains the proxy, not the real handler")
        XCTAssertNil(proxy.delegate)
        controller.removeScriptMessageHandler(forName: "spy")
    }

    func testStoreDoesNotCreateWebViewUntilFirstNavigation() throws {
        let (store, cleanup) = try makeStore()
        defer { cleanup() }
        XCTAssertNil(store.webView)
        store.showStartPage()
        XCTAssertNil(store.webView, "The start page alone never starts WebKit")
        store.load(try XCTUnwrap(URL(string: "about:blank")))
        XCTAssertNotNil(store.webView)
    }

    // MARK: Helpers

    private func makeStore() throws -> (WebViewStore, () -> Void) {
        let suiteName = "verdant.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("verdant-tests-\(UUID().uuidString)")
        let store = WebViewStore(
            settings: SettingsViewModel(defaults: defaults),
            library: LibraryStore(directory: directory, legacyDefaults: defaults)
        )
        return (store, {
            defaults.removePersistentDomain(forName: suiteName)
            try? FileManager.default.removeItem(at: directory)
        })
    }

    private func makeImage(width: Int, height: Int) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            UIColor.systemGreen.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }
}

private final class SpyHandler: NSObject, WKScriptMessageHandler {
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {}
}
