import XCTest

/// Pages served by scripts/serve-fixtures.sh.
enum Fixtures {
    static let base = ProcessInfo.processInfo.environment["VERDANT_FIXTURE_BASE"] ?? "http://localhost:8765"
    static let pages = [
        "/index.html", "/article.html", "/gallery.html", "/infinite.html", "/heavy-js.html",
        "/storage.html", "/video.html", "/redirect/3", "/form.html", "/dialogs.html",
    ]
}

/// Drives Verdant through its accessibility identifiers.
@MainActor
final class Browser {
    let app = XCUIApplication()

    init() {
        app.launchArguments = ["-VerdantResetState", "-VerdantMemoryProbe"]
    }

    func launch() {
        app.launch()
        XCTAssertTrue(addressPill.waitForExistence(timeout: 15), "Browser chrome did not appear")
    }

    var addressPill: XCUIElement { app.buttons["address-pill"] }

    func revealChrome() {
        let collapsed = app.buttons["chrome-collapsed"]
        if collapsed.exists { collapsed.tap() }
        _ = addressPill.waitForExistence(timeout: 3)
    }

    func beginEditing() -> XCUIElement {
        revealChrome()
        addressPill.tap()
        let field = app.textFields["address-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Address field did not appear")
        let clear = app.buttons["Clear text"]
        if clear.exists { clear.tap() }
        return field
    }

    func open(_ path: String, waitForLoad: Bool = true) {
        let field = beginEditing()
        field.typeText(Fixtures.base + path + "\n")
        if waitForLoad { waitUntilLoaded() }
    }

    /// The reload/stop button reads "Stop" while loading and "Reload" when done.
    func waitUntilLoaded(timeout: TimeInterval = 25) {
        Thread.sleep(forTimeInterval: 0.6)
        let button = app.buttons["reload-stop"]
        let done = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == 'Reload'"), object: button)
        _ = XCTWaiter.wait(for: [done], timeout: timeout)
    }

    func tapToolbar(_ identifier: String) {
        revealChrome()
        let button = app.buttons[identifier]
        if button.waitForExistence(timeout: 3), button.isEnabled { button.tap() }
    }

    func openSettings() {
        tapToolbar("toolbar-menu")
        let item = app.buttons["menu-settings"]
        XCTAssertTrue(item.waitForExistence(timeout: 5), "Settings menu item missing")
        item.tap()
        XCTAssertTrue(app.buttons["settings-done"].waitForExistence(timeout: 5), "Settings did not open")
    }

    func closeSettings() {
        app.buttons["settings-done"].tap()
        _ = addressPill.waitForExistence(timeout: 5)
    }

    func goHome() {
        tapToolbar("toolbar-home")
    }

    /// The app's physical footprint as reported by the DEBUG memory probe.
    func appFootprint() -> UInt64 {
        let probe = app.descendants(matching: .any)["memory-probe"]
        guard probe.waitForExistence(timeout: 3), let value = probe.value as? String else { return 0 }
        return UInt64(value) ?? 0
    }
}

/// Records memory at checkpoints. When bench.sh is running it also measures the app and the
/// simulator's WebKit processes from the host (VERDANT_BENCH_DIR request/response files).
@MainActor
final class BenchRecorder {
    static let settleSeconds: TimeInterval = 3
    static let flagThreshold = 1.15

    private let suite: String
    private let benchDirectory: URL?
    private var baseline: UInt64?
    private var records: [[String: Any]] = []

    init(suite: String) {
        self.suite = suite
        benchDirectory = ProcessInfo.processInfo.environment["VERDANT_BENCH_DIR"].map { URL(fileURLWithPath: $0) }
    }

    func checkpoint(_ phase: String, browser: Browser) {
        Thread.sleep(forTimeInterval: Self.settleSeconds)
        let app = browser.appFootprint()
        var record: [String: Any] = ["suite": suite, "phase": phase, "app_probe_bytes": app]
        if let host = hostMeasurement(for: phase) {
            record["host"] = host
        }
        records.append(record)
        print("BENCH|\(suite)|\(phase)|app_probe_bytes=\(app)")

        if baseline == nil {
            baseline = app
        } else if let baseline, baseline > 0, Double(app) > Double(baseline) * Self.flagThreshold {
            let message = "FLAG: \(phase) settled at \(app / 1_048_576) MB, more than 15% above the post-launch \(baseline / 1_048_576) MB"
            print("BENCH-FLAG|\(suite)|\(phase)|\(message)")
            XCTContext.runActivity(named: message) { _ in }
        }
    }

    func attach(to testCase: XCTestCase) {
        guard let data = try? JSONSerialization.data(withJSONObject: records, options: [.prettyPrinted, .sortedKeys]) else { return }
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.json")
        attachment.name = "\(suite)-checkpoints.json"
        attachment.lifetime = .keepAlways
        testCase.add(attachment)
    }

    /// Asks bench.sh to measure from the host and waits for its answer.
    private func hostMeasurement(for phase: String) -> [String: Any]? {
        guard let benchDirectory else { return nil }
        let name = "\(suite)-\(phase)"
        let request = benchDirectory.appendingPathComponent("\(name).request")
        let response = benchDirectory.appendingPathComponent("\(name).json")
        try? FileManager.default.removeItem(at: response)
        guard FileManager.default.createFile(atPath: request.path, contents: Data()) else {
            print("BENCH-WARN|cannot write \(request.path)")
            return nil
        }
        let deadline = Date().addingTimeInterval(30)
        while Date() < deadline {
            if let data = try? Data(contentsOf: response),
               let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                return object
            }
            Thread.sleep(forTimeInterval: 0.25)
        }
        print("BENCH-WARN|no host measurement for \(name)")
        return nil
    }
}
