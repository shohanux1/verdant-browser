import XCTest

/// XCTest metrics for launch, browsing and sheets. Needs scripts/serve-fixtures.sh.
@MainActor
final class PerformanceTests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testLaunch() {
        let app = XCUIApplication()
        app.launchArguments = ["-VerdantResetState"]
        measure(metrics: [XCTApplicationLaunchMetric(waitUntilResponsive: true)]) {
            app.launch()
            app.terminate()
        }
    }

    func testBrowseFixtures() {
        let browser = Browser()
        browser.launch()
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        measure(metrics: [XCTMemoryMetric(application: browser.app), XCTCPUMetric(application: browser.app), XCTClockMetric()],
                options: options) {
            for page in ["/article.html", "/gallery.html", "/heavy-js.html", "/infinite.html", "/video.html"] {
                browser.open(page)
            }
            browser.goHome()
        }
        browser.app.terminate()
    }

    func testSettingsSheets() {
        let browser = Browser()
        browser.launch()
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        measure(metrics: [XCTMemoryMetric(application: browser.app), XCTCPUMetric(application: browser.app), XCTClockMetric()],
                options: options) {
            browser.openSettings()
            browser.app.buttons["settings-quick-clear-data"].tap()
            if browser.app.buttons["sheet-close"].waitForExistence(timeout: 5) { browser.app.buttons["sheet-close"].tap() }
            browser.closeSettings()
        }
        browser.app.terminate()
    }
}
