import XCTest

/// Long-running stress phases; memory is recorded after each one (3 s settle).
/// Needs the fixture server: scripts/serve-fixtures.sh
@MainActor
final class StressTests: XCTestCase {
    private var browser: Browser!
    private var recorder: BenchRecorder!

    override func setUp() async throws {
        continueAfterFailure = false
        browser = Browser()
        recorder = BenchRecorder(suite: "stress")
        browser.launch()
        recorder.checkpoint("launch", browser: browser)
    }

    override func tearDown() async throws {
        recorder.attach(to: self)
        browser.app.terminate()
    }

    func testStressPhases() {
        // 1. Every fixture page in sequence, three times (30 loads).
        for _ in 0..<3 {
            for page in Fixtures.pages { browser.open(page) }
        }
        recorder.checkpoint("loads", browser: browser)

        // 2. Back/forward 50 times.
        for index in 0..<50 {
            browser.tapToolbar(index < 25 ? "toolbar-back" : "toolbar-forward")
            browser.waitUntilLoaded(timeout: 10)
        }
        recorder.checkpoint("back-forward", browser: browser)

        // 3. Background/foreground 20 times.
        for _ in 0..<20 {
            XCUIDevice.shared.press(.home)
            Thread.sleep(forTimeInterval: 0.5)
            browser.app.activate()
            _ = browser.addressPill.waitForExistence(timeout: 5)
        }
        recorder.checkpoint("background-foreground", browser: browser)

        // 4. Settings and every sheet, 20 times.
        for _ in 0..<20 { cycleSheets() }
        recorder.checkpoint("sheets", browser: browser)

        // 5. Video fullscreen and exit, 10 times (the page exits fullscreen after 2 s).
        browser.open("/video.html")
        for _ in 0..<10 {
            let button = browser.app.webViews.buttons["Play fullscreen"]
            if button.waitForExistence(timeout: 5) { button.tap() }
            Thread.sleep(forTimeInterval: 3)
        }
        recorder.checkpoint("video", browser: browser)

        // 6. Type 30 URLs; suggestions show for each, then dismiss.
        for index in 0..<30 {
            let field = browser.beginEditing()
            field.typeText("localhost:8765/\(Fixtures.pages[index % Fixtures.pages.count].dropFirst())")
            _ = browser.app.descendants(matching: .any)["address-suggestions"].waitForExistence(timeout: 2)
            browser.app.buttons["address-cancel"].tap()
        }
        recorder.checkpoint("typing", browser: browser)

        // 7. Clear website data 5 times.
        for _ in 0..<5 { clearWebsiteData() }
        recorder.checkpoint("clear-data", browser: browser)

        browser.goHome()
        recorder.checkpoint("end", browser: browser)
    }

    private func cycleSheets() {
        browser.openSettings()
        let app = browser.app

        app.buttons["settings-quick-homepage"].tap()
        if app.buttons["homepage-cancel"].waitForExistence(timeout: 5) { app.buttons["homepage-cancel"].tap() }

        app.buttons["settings-quick-clear-data"].tap()
        if app.buttons["sheet-close"].waitForExistence(timeout: 5) { app.buttons["sheet-close"].tap() }

        let theme = app.buttons["settings-theme"]
        if theme.waitForExistence(timeout: 5) {
            theme.tap()
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
        let about = app.buttons["settings-about"]
        if about.waitForExistence(timeout: 5) {
            about.tap()
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
        browser.closeSettings()

        // HTTP auth sheet, cancelled.
        browser.open("/auth", waitForLoad: false)
        if app.buttons["sheet-close"].waitForExistence(timeout: 8) { app.buttons["sheet-close"].tap() }
        browser.waitUntilLoaded(timeout: 5)

        // Favorite editor from the start page.
        browser.goHome()
        let add = app.buttons["home-add-favorite"]
        if add.waitForExistence(timeout: 5) {
            add.tap()
            if app.buttons["favorite-cancel"].waitForExistence(timeout: 5) { app.buttons["favorite-cancel"].tap() }
        }
        browser.tapToolbar("toolbar-back")
    }

    private func clearWebsiteData() {
        browser.openSettings()
        let app = browser.app
        app.buttons["settings-quick-clear-data"].tap()
        let clear = app.buttons["clear-data-clear"]
        XCTAssertTrue(clear.waitForExistence(timeout: 5))
        clear.tap()
        let confirm = app.buttons["Clear Data"].firstMatch
        if confirm.waitForExistence(timeout: 5) { confirm.tap() }
        _ = app.buttons["settings-done"].waitForExistence(timeout: 10)
        Thread.sleep(forTimeInterval: 1)
        browser.closeSettings()
    }
}
