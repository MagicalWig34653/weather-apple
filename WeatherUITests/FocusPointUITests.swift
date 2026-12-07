import XCTest

/// Karte 953FF375 (TestFlight, iPhone): "Ich kann keinen Fokuspunkt mehr setzen".
/// Setting a point on the map: a tap on a 2 m field reads the value there (scope capsule), a long press picks the place.
@MainActor
final class FocusPointUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ appearance: XCUIDevice.Appearance) -> XCUIApplication {
        let app = UITestLaunch.app(extra: UITestLaunch.setAppearance(appearance, extra: [
            "-UITestForecast", "current", "-UITestRadar", "fixture", "-UITestLayers", "all"]))
        app.launch()
        return app
    }

    private func shot(_ app: XCUIApplication, _ name: String) {
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }

    func testTapSetsReadoutPointOnTemperature() throws {
        for (appearance, name) in [(XCUIDevice.Appearance.light, "hell"), (.dark, "dunkel")] {
            let app = launch(appearance)
            XCTAssertTrue(app.buttons["radar-layer-menu"].waitForExistence(timeout: 30))
            let entry = try XCTUnwrap(openLayerEntry(app, group: nil, entry: "Temperatur"))
            entry.tap()
            sleep(3)
            shot(app, "fokus-vorher-\(name)")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.45)).tap()
            XCTAssertTrue(app.descendants(matching: .any)["radar-readout"].waitForExistence(timeout: 10), "\(name): Tippen setzt den Messpunkt")
            shot(app, "fokus-nachher-\(name)")
            app.terminate()
        }
    }

    func testLongPressPicksPlace() throws {
        for (appearance, name) in [(XCUIDevice.Appearance.light, "hell"), (.dark, "dunkel")] {
            let app = launch(appearance)
            XCTAssertTrue(app.buttons["radar-layer-menu"].waitForExistence(timeout: 30))
            sleep(2)
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.45)).press(forDuration: 1.2)
            let picked = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Kartenpunkt")).firstMatch
            XCTAssertTrue(picked.waitForExistence(timeout: 10), "\(name): Langdruck wählt einen Kartenpunkt")
            shot(app, "fokus-langdruck-\(name)")
            app.terminate()
        }
    }

    /// The live server delivers the temperature from the WMS source (no native scale). The tap must set the focus point AND name
    /// the temperature there, taken from the DWD point query (stubbed: 3.4 °C), and the point stays (Karte 953FF375).
    func testTapOnWmsTemperatureShowsTheValueAtThePoint() throws {
        for (appearance, name) in [(XCUIDevice.Appearance.light, "hell"), (.dark, "dunkel")] {
            let app = UITestLaunch.app(extra: UITestLaunch.setAppearance(appearance, extra: [
                "-UITestForecast", "current", "-UITestRadar", "fixture", "-UITestLayers", "wms"]))
            app.launch()
            XCTAssertTrue(app.buttons["radar-layer-menu"].waitForExistence(timeout: 30))
            let entry = try XCTUnwrap(openLayerEntry(app, group: nil, entry: "Temperatur"))
            entry.tap()
            sleep(3)
            shot(app, "fokus-wms-vorher-\(name)")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.45)).tap()
            let value = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "radar-readout", "3 °C")).firstMatch
            XCTAssertTrue(value.waitForExistence(timeout: 10), "\(name): Tippen zeigt die Temperatur am Punkt")
            sleep(4)
            XCTAssertTrue(value.exists, "\(name): der Fokuspunkt bleibt gesetzt")
            shot(app, "fokus-wms-nachher-\(name)")
            app.buttons["radar-read-center"].tap()
            XCTAssertTrue(value.waitForExistence(timeout: 10), "\(name): Knopf Kartenmitte zeigt ebenfalls den Wert")
            shot(app, "fokus-wms-mitte-\(name)")
            app.terminate()
        }
    }

    /// Loading, no value for this time, not loaded: each says what is going on (and what to do) in the capsule.
    func testTapOnWmsTemperatureShowsLoadingAndErrorStates() throws {
        let states = [("loading", "wird geladen", "Wert lädt noch, unten steht der Ladehinweis."),
                      ("time", "neuere Zeit", "DWD hat für die Zeit nichts, unten steht der nächste Schritt."),
                      ("failed", "Tippe noch einmal", "Abruf gescheitert, unten steht der nächste Schritt.")]
        var lightness: [String: Double] = [:]
        for (appearance, name) in [(XCUIDevice.Appearance.light, "hell"), (.dark, "dunkel")] {
            for (state, text, caption) in states {
                let app = UITestLaunch.app(extra: UITestLaunch.setAppearance(appearance, extra: [
                    "-UITestForecast", "current", "-UITestRadar", "fixture", "-UITestLayers", "wms"]))
                app.launchEnvironment["UITEST_POINT"] = state
                app.launch()
                XCTAssertTrue(app.buttons["radar-layer-menu"].waitForExistence(timeout: 30))
                // With the fixture arguments the appearance set before launch does not reach the app: switch while it runs.
                XCUIDevice.shared.appearance = appearance == .dark ? .light : .dark
                XCUIDevice.shared.appearance = appearance
                let entry = try XCTUnwrap(openLayerEntry(app, group: nil, entry: "Temperatur"))
                entry.tap()
                sleep(3)
                let point = CGVector(dx: 0.4, dy: 0.45)
                app.coordinate(withNormalizedOffset: point).tap()
                let capsule = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "radar-readout", text)).firstMatch
                XCTAssertTrue(capsule.waitForExistence(timeout: 10), "\(name) \(state)")
                sleep(1)
                captionedShot(app, "zustand-\(state)-\(name)", mark: point, caption: "Testdaten. Hier prüfen: \(caption)")
                let lum = UITestLaunch.meanLuminance(app.screenshot().image)
                if appearance == .light { lightness[state] = lum } else {
                    XCTAssertLessThan(lum, try XCTUnwrap(lightness[state]) - 0.05, "\(state): das Dunkelbild ist wirklich dunkel")
                }
                app.terminate()
            }
        }
    }

    /// Largest text size: the longest message stays clear of the button column (it ran underneath it).
    func testLongReadoutStaysClearOfTheButtonsAtLargestText() throws {
        let app = UITestLaunch.app(extra: UITestLaunch.setAppearance(.light, extra: [
            "-UITestForecast", "current", "-UITestRadar", "fixture", "-UITestLayers", "wms",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]))
        app.launchEnvironment["UITEST_POINT"] = "time"
        app.launch()
        XCTAssertTrue(app.buttons["radar-layer-menu"].waitForExistence(timeout: 30))
        let entry = try XCTUnwrap(openLayerEntry(app, group: nil, entry: "Temperatur"))
        entry.tap()
        sleep(3)
        let point = CGVector(dx: 0.4, dy: 0.45)
        app.coordinate(withNormalizedOffset: point).tap()
        let capsule = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "radar-readout", "neuere Zeit")).firstMatch
        XCTAssertTrue(capsule.waitForExistence(timeout: 10))
        sleep(1)
        captionedShot(app, "zustand-time-groesste-schrift", mark: point, caption: "Testdaten, größte Schrift. Hier prüfen: Meldung ganz lesbar, Knöpfe frei.")
        let column = app.buttons["radar-read-center"].frame
        XCTAssertLessThanOrEqual(capsule.frame.maxX, column.minX, "Meldung \(capsule.frame) liegt unter dem Knopf \(column)")
    }
}
