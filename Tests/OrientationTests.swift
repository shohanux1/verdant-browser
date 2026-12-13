@testable import Verdant
import UIKit
import XCTest

final class OrientationTests: XCTestCase {
    func testPreferenceMasks() {
        XCTAssertEqual(OrientationPreference.auto.mask, .allButUpsideDown)
        XCTAssertEqual(OrientationPreference.portrait.mask, .portrait)
        XCTAssertEqual(OrientationPreference.landscape.mask, .landscape)
    }

    func testFullscreenMediaUnlocksAllOrientations() {
        for preference in OrientationPreference.allCases {
            XCTAssertEqual(OrientationManager.supportedOrientations(preference: preference, mediaFullscreen: true), .allButUpsideDown)
            XCTAssertEqual(OrientationManager.supportedOrientations(preference: preference, mediaFullscreen: false), preference.mask)
        }
    }

    func testRestoreReturnsToPreviousOrientationWhenAllowed() {
        XCTAssertEqual(OrientationManager.restoreTarget(previous: .landscapeLeft, allowed: .allButUpsideDown), .landscapeLeft)
        XCTAssertEqual(OrientationManager.restoreTarget(previous: .portrait, allowed: .portrait), .portrait)
    }

    func testRestoreFallsBackToPreferenceWhenPreviousIsNotAllowed() {
        XCTAssertEqual(OrientationManager.restoreTarget(previous: .landscapeRight, allowed: .portrait), .portrait)
        XCTAssertEqual(OrientationManager.restoreTarget(previous: nil, allowed: .landscape), .landscape)
        XCTAssertEqual(OrientationManager.restoreTarget(previous: .unknown, allowed: .landscape), .landscape)
    }
}
