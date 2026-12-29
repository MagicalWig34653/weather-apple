import XCTest

/// Screenshots of the screens named by the HIG review (card 536B7008: F1 to F4), light and dark, plus the structural
/// check for F1: at the largest text size the notices must not cover each other or the status bar.
final class HIGEvidenceUITests: XCTestCase {
    private static let axxxl = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    private static let stubs = ["-UITestForecast", "current", "-UITestRadar", "fixture", "-UITestWarnings", "fixture", "-UITestLayers", "d2"]

    /// Without a radar fixture the layer images come from the backend: an unreachable one makes the image really missing.
    private static let noImages = ["-UITestForecast", "current", "-UITestLayers", "d2", "-radar-backend-url", "https://radar.example.invalid/"]

    override func setUp() { continueAfterFailure = true }

    @MainActor private func shot(_ app: XCUIApplication, _ name: String) {
        let screenshot = app.screenshot()
        if name.hasPrefix("dark-") { XCTAssertLessThan(UITestLaunch.meanLuminance(screenshot.image), 0.6, "\(name) is not dark") }
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor private func launch(_ appearance: XCUIDevice.Appearance, _ extra: [String]) -> XCUIApplication {
        let app = UITestLaunch.app(extra: UITestLaunch.setAppearance(appearance, extra: extra))
        app.launch()
        return app
    }

    /// The slider is only an accessibility representation, so `adjust` cannot drive it: drag the visible thumb area instead.
    @MainActor private func drag(_ app: XCUIApplication, to position: CGFloat) {
        let slider = app.sliders.firstMatch
        slider.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: slider.coordinate(withNormalizedOffset: CGVector(dx: position, dy: 0.5)))
    }

    @MainActor private func openDewpointLayer(_ app: XCUIApplication) {
        let entry = openLayerEntry(app, group: "Feuchtigkeit", entry: "Taupunkt")
        XCTAssertNotNil(entry)
        entry?.tap()
        sleep(3)
    }

    @MainActor private func largeType(_ appearance: XCUIDevice.Appearance, _ tag: String) {
        let app = launch(appearance, Self.stubs + Self.axxxl)
        XCTAssertTrue(app.buttons["forecast-details"].waitForExistence(timeout: 30))
        sleep(3)
        shot(app, "\(tag)-f2-large-type")
        // F2: the rain statement itself stays on the map at the largest size, not a generic "details" button.
        XCTAssertFalse(app.buttons["forecast-details"].label.contains("Prognosedetails"), "rain statement replaced by a generic label")
        openDewpointLayer(app)
        shot(app, "\(tag)-f1-layer")
        // F1: nothing may move under the status bar (clock, battery), also with a long notice on screen.
        let place = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Ort auswählen:")).firstMatch
        XCTAssertGreaterThanOrEqual(place.frame.minY, 54, "place capsule under the status bar")
        let legend = app.buttons["radar-legend-toggle"]
        legend.tap(); sleep(1)
        shot(app, "\(tag)-f1-legend")
        app.terminate()
    }

    @MainActor func testLargeTypeLight() { largeType(.light, "light") }
    @MainActor func testLargeTypeDark() { largeType(.dark, "dark") }

    /// F1 as found by the review: largest text AND a missing layer image (no radar fixture, so the layer image request fails).
    @MainActor private func missingImage(_ appearance: XCUIDevice.Appearance, _ tag: String) {
        let app = launch(appearance, Self.noImages + Self.axxxl)
        XCTAssertTrue(app.buttons["radar-layer-menu"].waitForExistence(timeout: 30))
        openDewpointLayer(app)
        let notice = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "fehlt")).firstMatch
        XCTAssertTrue(notice.waitForExistence(timeout: 20), "missing image notice")
        sleep(3)
        shot(app, "\(tag)-f1-missing")
        let place = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Ort auswählen:")).firstMatch
        XCTAssertGreaterThanOrEqual(place.frame.minY, 54, "place capsule under the status bar")
        let scroll = app.scrollViews["radar-top-scroll"]
        let pill = app.descendants(matching: .any)["radar-frame-label"]
        XCTAssertTrue(scroll.exists, "top stack scrolls")
        if scroll.exists && pill.exists { XCTAssertLessThanOrEqual(scroll.frame.maxY, pill.frame.minY + 1, "top stack ends above the time pill") }
        // The round buttons stand below the scroll area: always reachable without scrolling.
        app.buttons["radar-legend-toggle"].tap(); sleep(1)
        shot(app, "\(tag)-f1-missing-legend")
        app.terminate()
    }

    @MainActor func testMissingImageLargeTypeLight() { missingImage(.light, "light") }
    @MainActor func testMissingImageLargeTypeDark() { missingImage(.dark, "dark") }

    /// Normal text size: the open legend must not cover the hint about the missing image above the time pill.
    @MainActor func testMissingImageLegendLight() {
        let app = launch(.light, Self.noImages)
        XCTAssertTrue(app.buttons["radar-layer-menu"].waitForExistence(timeout: 30))
        openDewpointLayer(app)
        let status = app.descendants(matching: .any).matching(identifier: "radar-slot-status").firstMatch
        XCTAssertTrue(status.waitForExistence(timeout: 20), "lower hint")
        app.buttons["radar-legend-toggle"].tap()
        let panel = app.descendants(matching: .any).matching(identifier: "radar-legend").firstMatch
        XCTAssertTrue(panel.waitForExistence(timeout: 5))
        sleep(2)
        shot(app, "light-legend-missing-normal")
        XCTAssertLessThanOrEqual(panel.frame.maxY, status.frame.minY + 1, "legend ends above the lower hint")
        app.terminate()
    }

    /// Largest text: the free map below the text and the buttons stays usable (pan, zoom, long press), and the warnings and
    /// info buttons are fully visible without scrolling.
    @MainActor func testMapStaysUsableBelowCardAtLargestType() {
        let app = launch(.light, Self.stubs + Self.axxxl)
        let map = app.otherElements["radar-map"]
        XCTAssertTrue(map.waitForExistence(timeout: 30))
        sleep(8)
        let pill = app.descendants(matching: .any)["radar-frame-label"]
        for button in [app.buttons["radar-warnings-button"], app.buttons["Datenquellen und Datenschutz"]] {
            XCTAssertTrue(button.isHittable, "\(button) is not tappable")
            // XCTest reports the full frame of a half-cut button: it must not sit inside the scrolling text.
            XCTAssertGreaterThanOrEqual(button.frame.minY, app.scrollViews["radar-top-scroll"].frame.maxY - 1, "\(button) is cut off by the scroll area")
            XCTAssertGreaterThanOrEqual(button.frame.height, 46, "\(button) is clipped")
            XCTAssertLessThanOrEqual(button.frame.maxY, pill.frame.minY, "\(button) reaches below the time pill")
            XCTAssertLessThanOrEqual(button.frame.maxX, app.frame.maxX, "\(button) reaches past the screen")
        }
        shot(app, "light-map-xxxl")
        func point(_ dx: CGFloat, _ dy: CGFloat) -> XCUICoordinate { map.coordinate(withNormalizedOffset: CGVector(dx: dx, dy: dy)) }
        // Free strip: below the button row, above Apple's credit and the time pill.
        let free: CGFloat = 0.64
        let start = freeMap(app)
        point(0.2, free).press(forDuration: 0.05, thenDragTo: point(0.7, free))
        sleep(3)
        let panned = freeMap(app)
        XCTAssertGreaterThan(difference(start, panned), 4, "dragging the free map does not move it")
        point(0.3, free).doubleTap()
        sleep(3)
        XCTAssertGreaterThan(difference(panned, freeMap(app)), 4, "double tap does not zoom the free map")
        shot(app, "light-map-panned-xxxl")
        point(0.25, free).press(forDuration: 1)
        let picked = app.buttons["Ort auswählen: Kartenpunkt"].waitForExistence(timeout: 8)
        shot(app, "light-map-press-xxxl")
        XCTAssertTrue(picked, "long press on the free map area does not reach the map")
        app.terminate()
    }

    /// The free strip of the map as a small grayscale picture, so that a moved or zoomed map can be told from a still one.
    @MainActor private func freeMap(_ app: XCUIApplication) -> [UInt8] {
        let image = app.screenshot().image.cgImage!
        let crop = image.cropping(to: CGRect(x: 0, y: Int(Double(image.height) * 0.59), width: image.width, height: Int(Double(image.height) * 0.1)))!
        var pixels = [UInt8](repeating: 0, count: 48 * 12)
        pixels.withUnsafeMutableBytes { buffer in
            let context = CGContext(data: buffer.baseAddress, width: 48, height: 12, bitsPerComponent: 8, bytesPerRow: 48,
                                    space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
            context?.draw(crop, in: CGRect(x: 0, y: 0, width: 48, height: 12))
        }
        return pixels
    }

    private func difference(_ a: [UInt8], _ b: [UInt8]) -> Double {
        Double(zip(a, b).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }) / Double(a.count)
    }

    @MainActor private func timeline(_ appearance: XCUIDevice.Appearance, _ tag: String) {
        let app = launch(appearance, Self.stubs)
        XCTAssertTrue(app.sliders.firstMatch.waitForExistence(timeout: 30))
        sleep(3)
        shot(app, "\(tag)-f3-now")
        drag(app, to: 0.2)
        sleep(2)
        shot(app, "\(tag)-f3-past")
        drag(app, to: 0.98)
        sleep(2)
        shot(app, "\(tag)-f3-forecast")
        app.terminate()
    }

    @MainActor func testTimelineLight() { timeline(.light, "light") }
    @MainActor func testTimelineDark() { timeline(.dark, "dark") }

    @MainActor private func sheets(_ appearance: XCUIDevice.Appearance, _ tag: String) {
        var app = launch(appearance, Self.stubs)
        let place = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Ort auswählen:")).firstMatch
        XCTAssertTrue(place.waitForExistence(timeout: 30))
        place.tap(); sleep(2)
        shot(app, "\(tag)-f4-places")
        app.terminate()

        app = launch(appearance, Self.stubs)
        let warnings = app.buttons["radar-warnings-button"]
        XCTAssertTrue(warnings.waitForExistence(timeout: 30))
        warnings.tap(); sleep(2)
        shot(app, "\(tag)-f4-warnings")
        app.terminate()

        app = launch(appearance, Self.stubs)
        XCTAssertTrue(app.buttons["forecast-details"].waitForExistence(timeout: 30))
        app.buttons["forecast-details"].tap(); sleep(2)
        shot(app, "\(tag)-f4-details")
        app.terminate()

        app = launch(appearance, Self.stubs)
        let info = app.buttons["Datenquellen und Datenschutz"]
        XCTAssertTrue(info.waitForExistence(timeout: 30))
        info.tap(); sleep(2)
        shot(app, "\(tag)-f4-info")
        app.terminate()

        app = launch(appearance, Self.stubs)
        XCTAssertTrue(app.buttons["radar-legend-toggle"].waitForExistence(timeout: 30))
        openDewpointLayer(app)
        app.buttons["radar-legend-toggle"].tap(); sleep(1)
        shot(app, "\(tag)-f4-legend")
        app.terminate()

        let setup = ["-UITestSetup", "-UITestSetupClean", "-UITestPush", "fakedeny", "-UITestForecast", "current", "-UITestRadar", "fixture",
                     "-UITestWarnings", "empty", "-UITestWarnCapabilities", "none", "-UITestDeviceLinkWindow", "closed"]
        app = launch(appearance, setup)
        XCTAssertTrue(app.staticTexts["Willkommen bei Showers"].waitForExistence(timeout: 30))
        shot(app, "\(tag)-f4-welcome")
        app.buttons["setup-primary"].tap()
        if app.staticTexts["Dein Standort"].waitForExistence(timeout: 5) { app.buttons["setup-later"].tap() }
        let field = app.textFields["setup-search"]
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        field.tap(); field.typeText("Teststadt\n")
        let result = app.buttons.matching(identifier: "setup-result").firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        result.tap(); sleep(1)
        app.buttons["setup-primary"].tap()
        let toggle = app.switches.matching(identifier: "setup-alert-place").firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        app.buttons["setup-primary"].tap()
        let dialog = app.alerts["Regenhinweis aktivieren?"]
        if dialog.waitForExistence(timeout: 5) { dialog.buttons["Weiter"].tap() }
        sleep(3)
        shot(app, "\(tag)-f4-rain-alert")
        app.terminate()
    }

    @MainActor func testSheetsLight() { sheets(.light, "light") }
    @MainActor func testSheetsDark() { sheets(.dark, "dark") }
}
