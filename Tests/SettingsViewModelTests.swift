@testable import Verdant
import XCTest

@MainActor
final class SettingsViewModelTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() async throws {
        suiteName = "verdant.tests.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testDefaults() {
        let settings = SettingsViewModel(defaults: defaults)
        XCTAssertEqual(settings.homepage, "")
        XCTAssertNil(settings.homepageURL)
        XCTAssertEqual(settings.homepageDisplay, "Start Page")
        XCTAssertEqual(settings.searchEngine, .duckDuckGo)
        XCTAssertEqual(settings.launchBehavior, .reopenLastPage)
        XCTAssertEqual(settings.theme, .dark)
        XCTAssertTrue(settings.javaScriptEnabled)
        XCTAssertFalse(settings.autoplayEnabled)
        XCTAssertFalse(settings.desktopMode)
        XCTAssertEqual(settings.orientation, .auto)
        XCTAssertTrue(settings.hideToolbarOnScroll)
        XCTAssertFalse(settings.alwaysImmersive)
        XCTAssertFalse(settings.blockTrackers)
        XCTAssertNil(settings.lastVisitedURL)
    }

    func testValuesPersistAcrossInstances() {
        let first = SettingsViewModel(defaults: defaults)
        first.homepage = "https://example.com"
        first.searchEngine = .bing
        first.launchBehavior = .startOnHomepage
        first.theme = .system
        first.javaScriptEnabled = false
        first.autoplayEnabled = true
        first.desktopMode = true
        first.orientation = .landscape
        first.hideToolbarOnScroll = false
        first.alwaysImmersive = true
        first.blockTrackers = true
        first.lastVisitedURL = URL(string: "https://swift.org")

        let second = SettingsViewModel(defaults: defaults)
        XCTAssertEqual(second.homepageURL, URL(string: "https://example.com"))
        XCTAssertEqual(second.homepageDisplay, "example.com")
        XCTAssertEqual(second.searchEngine, .bing)
        XCTAssertEqual(second.launchBehavior, .startOnHomepage)
        XCTAssertEqual(second.theme, .system)
        XCTAssertFalse(second.javaScriptEnabled)
        XCTAssertTrue(second.autoplayEnabled)
        XCTAssertTrue(second.desktopMode)
        XCTAssertEqual(second.orientation, .landscape)
        XCTAssertFalse(second.hideToolbarOnScroll)
        XCTAssertTrue(second.alwaysImmersive)
        XCTAssertTrue(second.blockTrackers)
        XCTAssertEqual(second.lastVisitedURL, URL(string: "https://swift.org"))
    }

    func testCorruptStoredValuesFallBackToDefaults() {
        defaults.set("nonsense", forKey: SettingsViewModel.Keys.searchEngine)
        defaults.set("sideways", forKey: SettingsViewModel.Keys.orientation)
        let settings = SettingsViewModel(defaults: defaults)
        XCTAssertEqual(settings.searchEngine, .duckDuckGo)
        XCTAssertEqual(settings.orientation, .auto)
    }
}
