@testable import Verdant
import AVFoundation
import WebKit
import XCTest

extension XCTestCase {
    /// Fails the test if `object` is still alive after the test finishes. WebKit releases web
    /// views on a later run-loop turn, so this waits up to `grace` seconds before failing.
    func assertReleasedAfterTest(_ object: AnyObject, grace: TimeInterval = 2, file: StaticString = #filePath, line: UInt = #line) {
        addTeardownBlock { @MainActor [weak object] in
            let deadline = Date().addingTimeInterval(grace)
            while object != nil, Date() < deadline {
                try? await Task.sleep(nanoseconds: 20_000_000)
            }
            XCTAssertNil(object, "Leaked: still alive \(grace)s after the test", file: file, line: line)
        }
    }
}

/// Every long-lived object is created, used, torn down, and must then be released.
@MainActor
final class LeakTests: XCTestCase {
    private var cleanups: [() -> Void] = []

    override func tearDown() async throws {
        cleanups.forEach { $0() }
        cleanups.removeAll()
    }

    func testWebViewStoreAndWebViewAreReleased() throws {
        try autoreleasepool {
            let store = try makeStore()
            store.load(try XCTUnwrap(URL(string: "about:blank")))
            let webView = try XCTUnwrap(store.webView)
            assertReleasedAfterTest(store)
            assertReleasedAfterTest(webView)
            store.teardown()
        }
    }

    func testStoreWithoutPageIsReleased() throws {
        try autoreleasepool {
            let store = try makeStore()
            store.showStartPage()
            assertReleasedAfterTest(store)
        }
    }

    func testNavigationAndUIHandlersAreReleased() throws {
        try autoreleasepool {
            let navigation = NavigationHandler()
            let ui = UIHandler()
            let webView = WKWebView(frame: .zero)
            webView.navigationDelegate = navigation
            webView.uiDelegate = ui
            webView.load(URLRequest(url: try XCTUnwrap(URL(string: "about:blank"))))
            assertReleasedAfterTest(navigation)
            assertReleasedAfterTest(ui)
            assertReleasedAfterTest(webView)
        }
    }

    /// WebKit keeps a content controller (and the handlers registered on it) alive until each
    /// handler is removed, so `WebViewStore.teardown()` removes it. This follows that lifecycle.
    func testScriptMessageProxyIsReleasedAfterRemoval() {
        autoreleasepool {
            let proxy = WeakScriptMessageHandler()
            let controller = WKUserContentController()
            controller.add(proxy, contentWorld: .defaultClient, name: "leak")
            controller.removeScriptMessageHandler(forName: "leak", contentWorld: .defaultClient)
            assertReleasedAfterTest(proxy)
            assertReleasedAfterTest(controller)
        }
    }

    func testViewModelsAreReleased() throws {
        try autoreleasepool {
            let (defaults, directory) = try scratch()
            let settings = SettingsViewModel(defaults: defaults)
            settings.theme = .light
            let library = LibraryStore(directory: directory, legacyDefaults: defaults)
            library.recordVisit(url: try XCTUnwrap(URL(string: "https://example.com")), title: "Example")
            let network = NetworkMonitor()
            assertReleasedAfterTest(settings)
            assertReleasedAfterTest(library)
            assertReleasedAfterTest(network)
        }
    }

    func testPlayerModelIsReleasedAfterRelease() throws {
        try autoreleasepool {
            let model = PlayerModel(url: try XCTUnwrap(URL(string: "https://example.com/clip.mp4")))
            model.start()
            model.release()
            XCTAssertNil(model.player.currentItem)
            assertReleasedAfterTest(model)
            assertReleasedAfterTest(model.player)
        }
    }

    // MARK: Helpers

    private func scratch() throws -> (UserDefaults, URL) {
        let suiteName = "verdant.leaks.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("verdant-leaks-\(UUID().uuidString)")
        cleanups.append {
            defaults.removePersistentDomain(forName: suiteName)
            try? FileManager.default.removeItem(at: directory)
        }
        return (defaults, directory)
    }

    private func makeStore() throws -> WebViewStore {
        let (defaults, directory) = try scratch()
        return WebViewStore(
            settings: SettingsViewModel(defaults: defaults),
            library: LibraryStore(directory: directory, legacyDefaults: defaults)
        )
    }
}
