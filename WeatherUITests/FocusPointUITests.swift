import XCTest

/// Karte 953FF375 (TestFlight, iPhone): "Ich kann keinen Fokuspunkt mehr setzen".
/// Setting a point on the map: a tap on a 2 m field reads the value there from the shown image (scope capsule), a long press picks the place.
@MainActor
final class FocusPointUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ appearance: XCUIDevice.Appearance, layers: String, extra: [String] = []) -> XCUIApplication {
        let app = UITestLaunch.app(extra: UITestLaunch.setAppearance(appearance, extra: [
            "-UITestForecast", "current", "-UITestRadar", "fixture", "-UITestLayers", layers] + extra))
        app.launch()
        XCTAssertTrue(app.buttons["radar-layer-menu"].waitForExistence(timeout: 30))
        // With the fixture arguments the appearance set before launch does not reach the app: switch while it runs.
        XCUIDevice.shared.appearance = appearance == .dark ? .light : .dark
        XCUIDevice.shared.appearance = appearance
        return app
    }

    private func readout(_ app: XCUIApplication, containing text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "radar-readout", text)).firstMatch
    }

    private func tapTemperature(_ app: XCUIApplication, at point: CGVector) throws {
        try XCTUnwrap(openLayerEntry(app, group: nil, entry: "Temperatur")).tap()
        sleep(3)
        app.coordinate(withNormalizedOffset: point).tap()
    }

    /// ICON-D2 with its native scale (the way since P5): the value comes from the shown image, light and dark.
    func testTapShowsTheTemperatureFromTheImage() throws {
        var lightness = 0.0
        for (appearance, name) in [(XCUIDevice.Appearance.light, "hell"), (.dark, "dunkel")] {
            let app = launch(appearance, layers: "all", extra: ["-UITestScaleImage"])
            let point = CGVector(dx: 0.4, dy: 0.45)
            try tapTemperature(app, at: point)
            let value = readout(app, containing: "Modellwert")
            XCTAssertTrue(value.waitForExistence(timeout: 10), "\(name): Tippen zeigt die Temperatur am Punkt")
            sleep(4)
            XCTAssertTrue(value.exists, "\(name): der Fokuspunkt bleibt gesetzt")
            captionedShot(app, "alt-wert-\(name)", mark: point, caption: "Testdaten. Hier prüfen: Im Kreis getippt, unten steht der Wert.")
            let lum = UITestLaunch.meanLuminance(app.screenshot().image)
            if appearance == .light { lightness = lum } else { XCTAssertLessThan(lum, lightness - 0.05, "das Dunkelbild ist wirklich dunkel") }
            app.terminate()
        }
    }

    func testLongPressPicksPlace() throws {
        for (appearance, name) in [(XCUIDevice.Appearance.light, "hell"), (.dark, "dunkel")] {
            let app = launch(appearance, layers: "all")
            sleep(2)
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.45)).press(forDuration: 1.2)
            let picked = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Kartenpunkt")).firstMatch
            XCTAssertTrue(picked.waitForExistence(timeout: 10), "\(name): Langdruck wählt einen Kartenpunkt")
            app.terminate()
        }
    }

    /// Server fallback without a native scale (WMS image): the point is set and the capsule says there is no value right now.
    /// No value is fetched elsewhere (the tapped point stays on the device).
    func testWmsFallbackSetsThePointAndSaysThereIsNoValue() throws {
        for (appearance, name) in [(XCUIDevice.Appearance.light, "hell"), (.dark, "dunkel")] {
            let app = launch(appearance, layers: "wms")
            let point = CGVector(dx: 0.4, dy: 0.45)
            try tapTemperature(app, at: point)
            let note = readout(app, containing: "Gerade kein Wert")
            XCTAssertTrue(note.waitForExistence(timeout: 10), "\(name): Tippen setzt den Punkt und sagt, dass gerade kein Wert da ist")
            XCTAssertFalse(readout(app, containing: "Modellwert").exists, "\(name): kein Wert aus anderer Quelle")
            sleep(2)
            captionedShot(app, "alt-ersatz-\(name)", mark: point, caption: "Testdaten, Server-Ersatzbild. Hier prüfen: Punkt gesetzt, ehrliche Meldung.")
            app.terminate()
        }
    }

    /// Server fallback: the crosshair button is there, sets the point in the map centre and shows the same message as a tap.
    func testWmsFallbackReadCentreButtonSetsThePoint() throws {
        for (appearance, name) in [(XCUIDevice.Appearance.light, "hell"), (.dark, "dunkel")] {
            let app = launch(appearance, layers: "wms")
            try XCTUnwrap(openLayerEntry(app, group: nil, entry: "Temperatur")).tap()
            sleep(3)
            XCTAssertFalse(readout(app, containing: "Gerade kein Wert").exists, "\(name): vor dem Knopf ist kein Punkt gesetzt")
            let button = app.buttons["radar-read-center"]
            XCTAssertTrue(button.waitForExistence(timeout: 10), "\(name): der Fadenkreuz-Knopf ist auch ohne Skala da")
            button.tap()
            XCTAssertTrue(readout(app, containing: "Gerade kein Wert").waitForExistence(timeout: 10), "\(name): gleiche Meldung wie beim Tippen")
            XCTAssertFalse(readout(app, containing: "Modellwert").exists, "\(name): kein Wert aus anderer Quelle")
            sleep(2)
            captionedShot(app, "knopf-ersatz-\(name)", mark: nil, caption: "Testdaten, Server ohne Werte. Hier prüfen: Fadenkreuz-Knopf rechts, Punkt in der Mitte, Meldung unten.")
            app.terminate()
        }
    }

    /// With the native scale the button still shows the value from the image.
    func testReadCentreButtonShowsTheValueWithScale() throws {
        let app = launch(.light, layers: "all", extra: ["-UITestScaleImage"])
        try XCTUnwrap(openLayerEntry(app, group: nil, entry: "Temperatur")).tap()
        sleep(3)
        let button = app.buttons["radar-read-center"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.tap()
        XCTAssertTrue(readout(app, containing: "Modellwert").waitForExistence(timeout: 10))
    }

    /// Largest text size: the longest message stays clear of the button column (it ran underneath it).
    func testLongReadoutStaysClearOfTheButtonsAtLargestText() throws {
        let app = launch(.light, layers: "wms", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        let point = CGVector(dx: 0.4, dy: 0.45)
        try tapTemperature(app, at: point)
        let capsule = readout(app, containing: "Gerade kein Wert")
        XCTAssertTrue(capsule.waitForExistence(timeout: 10))
        sleep(1)
        captionedShot(app, "alt-ersatz-groesste-schrift", mark: point, caption: "Testdaten, größte Schrift. Hier prüfen: Meldung ganz lesbar, Knöpfe frei.")
        let column = app.buttons["radar-legend-toggle"].frame
        XCTAssertLessThanOrEqual(capsule.frame.maxX, column.minX, "Meldung \(capsule.frame) liegt unter dem Knopf \(column)")
    }
}
