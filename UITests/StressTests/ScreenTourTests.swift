import XCTest

/// Captures the main screens for design review. Writes PNGs to VERDANT_SCREENSHOT_DIR when
/// set (bench.sh skips this test). Needs the fixture server for the error and page shots.
@MainActor
final class ScreenTourTests: XCTestCase {
    func testScreenTour() throws {
        let directory = ProcessInfo.processInfo.environment["VERDANT_SCREENSHOT_DIR"].map { URL(fileURLWithPath: $0) }
        let browser = Browser()
        browser.launch()
        let app = browser.app

        func shot(_ name: String) {
            Thread.sleep(forTimeInterval: 1)
            let screenshot = XCUIScreen.main.screenshot()
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
            if let directory {
                try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try? screenshot.pngRepresentation.write(to: directory.appendingPathComponent("\(name).png"))
            }
        }

        shot("01-home")
        browser.tapToolbar("toolbar-menu")
        shot("02-menu")
        app.buttons["menu-settings"].tap()
        _ = app.buttons["settings-done"].waitForExistence(timeout: 5)
        shot("03-settings")
        app.swipeUp()
        shot("04-settings-scrolled")
        app.swipeDown()
        app.buttons["settings-quick-clear-data"].tap()
        shot("05-clear-data")
        app.buttons["sheet-close"].firstMatch.tap()
        app.buttons["settings-theme"].tap()
        shot("06-theme")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["settings-done"].tap()

        browser.open("/article.html")
        shot("07-page")
        _ = browser.beginEditing().typeText("wiki")
        shot("08-address")
        app.buttons["address-cancel"].tap()
        browser.open("/auth", waitForLoad: false)
        _ = app.buttons["sheet-close"].waitForExistence(timeout: 8)
        shot("09-auth")
        app.buttons["sheet-close"].tap()

        let field = browser.beginEditing()
        field.typeText("http://localhost:1/unreachable\n")
        browser.waitUntilLoaded(timeout: 10)
        shot("10-error")
    }
}
