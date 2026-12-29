import XCTest

@MainActor
final class WeatherSmokeTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    func testTimelineSliderExposesAccessibilityValue() throws {
        let app = launchApp()
        let slider = app.sliders["Radarzeitpunkt"]
        guard slider.waitForExistence(timeout: 25) else { throw XCTSkip("Keine Live-Radarzeiten verfügbar") }
        XCTAssertEqual(slider.label, "Radarzeitpunkt")
        let before = slider.value as? String ?? ""
        let pattern = #"^(.+, )?\d{1,2}:\d{2}, (Messung|Vorhersage)$"#
        XCTAssertNotNil(before.range(of: pattern, options: .regularExpression), before)
        dragSlider(slider, to: 0.9)
        let after = slider.value as? String ?? ""
        XCTAssertNotEqual(before, after)
        XCTAssertNotNil(after.range(of: pattern, options: .regularExpression), after)
    }

    func testInformationExplainsPrivacyWithoutLocationPermission() throws {
        let app = launchApp()
        let information = app.buttons["Datenquellen und Datenschutz"]
        XCTAssertTrue(information.waitForExistence(timeout: 15))
        information.tap()

        XCTAssertTrue(app.navigationBars["Über Showers"].waitForExistence(timeout: 5))
        let privacy = app.buttons["info-row-privacy"]
        XCTAssertTrue(privacy.isHittable)
        privacy.tap()
        let explanation = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Kein Konto und keine")).firstMatch
        XCTAssertTrue(explanation.waitForExistence(timeout: 5))

        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Fertig"].tap()
        XCTAssertTrue(information.waitForExistence(timeout: 5))
    }

    /// Every row of the info sheet opens its own page with its text.
    func testInformationSubpagesAreReachable() throws {
        let app = launchApp()
        let information = app.buttons["Datenquellen und Datenschutz"]
        XCTAssertTrue(information.waitForExistence(timeout: 15))
        information.tap()
        XCTAssertTrue(app.navigationBars["Über Showers"].waitForExistence(timeout: 5))
        let pages: [(row: String, page: String, text: String)] = [
            ("sources", "info-page-sources", "Karte und Ortssuche: Apple MapKit"),
            ("privacy", "info-page-privacy", "Kein Konto und keine"),
            ("widgets", "info-page-widgets", "Widgets verwenden deine gespeicherten Orte"),
            ("alerts", "info-page-alerts", "Einstellen kannst du Regenhinweise"),
            ("past", "info-page-past", "Wie weit die Zeitleiste"),
            ("support", "info-page-support", "Datenschutzerklärung"),
        ]
        for entry in pages {
            let row = app.buttons["info-row-\(entry.row)"]
            XCTAssertTrue(row.waitForExistence(timeout: 5), entry.row)
            row.tap()
            XCTAssertTrue(app.descendants(matching: .any)[entry.page].waitForExistence(timeout: 5), entry.page)
            let text = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", entry.text)).firstMatch
            for _ in 0..<6 where !text.exists { app.swipeUp() }
            XCTAssertTrue(text.exists, entry.text)
            app.navigationBars.buttons.firstMatch.tap()
        }
    }

    private func openInformation(window: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-UITestDeviceLinkWindow", window]
        app.launch()
        let information = app.buttons["Datenquellen und Datenschutz"]
        XCTAssertTrue(information.waitForExistence(timeout: 15))
        information.tap()
        XCTAssertTrue(app.navigationBars["Über Showers"].waitForExistence(timeout: 5))
        return app
    }

    /// No operator window: the section must not exist in the view hierarchy at all.
    func testOperatorDiagnosticsSectionIsAbsentWithoutWindow() throws {
        let app = openInformation(window: "closed")
        XCTAssertTrue(app.buttons["info-row-privacy"].isHittable)
        // Give the asynchronous status check time to (wrongly) insert the section.
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(app.descendants(matching: .any)["device-link-section"].exists)
        XCTAssertFalse(app.switches["device-link-toggle"].exists)
        XCTAssertFalse(app.staticTexts["Betreiber-Diagnose"].exists)
    }

    /// Simulated open operator window: section with switch and remaining time at the very bottom.
    func testOperatorDiagnosticsSectionAppearsWithOpenWindow() throws {
        let app = openInformation(window: "open")
        let toggle = app.descendants(matching: .any)["device-link-toggle"]
        for _ in 0..<15 where !toggle.exists { app.swipeUp(); Thread.sleep(forTimeInterval: 0.5) }
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["device-link-window"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["device-link-section"].exists)
        XCTAssertTrue(app.staticTexts["Betreiber-Diagnose"].exists)
    }

    /// Fixed forecast and radar like the other timeline tests: with the live services the radar service sometimes reports the announced DWD run as
    /// not yet available (2 of 18 runs on c0386e1), the details sheet then shows "Keine Ortsprognose" and no "Einordnung". Assertions unchanged.
    func testRadarControlsOpenDetailsAndReturnToCurrentFrame() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"] + timelineStubArguments
        app.launch()
        let slider = app.sliders["Radarzeitpunkt"]
        guard slider.waitForExistence(timeout: 25) else {
            throw XCTSkip("Der Live-Kartendienst hat keine Radarzeitpunkte geliefert.")
        }
        let valueBeforeDrag = slider.value as? String ?? "nil"
        dragSlider(slider, to: 1)
        let reachedForecast = waitForValue(slider, containing: "Vorhersage")
        if !reachedForecast {   // state for the failure: value before/after, frames, screenshot (1 of 12 runs with fixed data on a57385a)
            print("DETAILS_DRAG not reached: value before '\(valueBeforeDrag)', after '\(slider.value as? String ?? "nil")', slider \(slider.frame) hittable \(slider.isHittable), pill '\(timePill(app).label)' \(timePill(app).frame), screen \(app.frame)")
            let shot = XCTAttachment(screenshot: app.screenshot()); shot.name = "details-drag-not-reached"; shot.lifetime = .keepAlways; add(shot)
        }
        XCTAssertTrue(reachedForecast)
        timePill(app).press(forDuration: 0.8)
        XCTAssertTrue(waitForValue(slider, containing: "Messung"))
        timePill(app).tap()
        XCTAssertTrue(app.descendants(matching: .any)["radar-frame-label"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Animation pausieren"].waitForExistence(timeout: 2))
        app.buttons["Animation pausieren"].tap()
        let details = app.buttons["forecast-details"]
        XCTAssertTrue(details.waitForExistence(timeout: 5))
        details.tap()
        XCTAssertTrue(app.buttons["Fertig"].waitForExistence(timeout: 5))
        let interpretation = app.staticTexts["Einordnung"]
        for _ in 0..<5 where !interpretation.isHittable { app.swipeUp() }
        if !interpretation.isHittable {   // state for the failure: what the sheet shows instead (live forecast missing or late?)
            print("DETAILS_NO_INTERPRETATION texts \(app.staticTexts.allElementsBoundByIndex.map { $0.label })")
        }
        XCTAssertTrue(interpretation.isHittable)
        XCTAssertTrue(app.staticTexts["Einordnung vorhandener Radardaten; keine zusätzliche Vorhersage oder amtliche Warnung."].exists)
        app.buttons["Fertig"].tap()
        XCTAssertTrue(slider.waitForExistence(timeout: 5))
    }

    func testLayerMenuTopRightOffersLayersAndReload() throws {
        // The fixture offers every layer (the group "Feuchtigkeit" is only listed once the backend reports a member).
        let app = UITestLaunch.app(language: .german, extra: ["-UITestLayers", "all"])
        app.launch()
        let menu = app.buttons["radar-layer-menu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        sleep(3)
        XCTAssertGreaterThanOrEqual(menu.frame.height, 44)
        XCTAssertGreaterThan(menu.frame.midX, app.frame.midX, "Die Ebenenwahl sitzt oben rechts.")
        XCTAssertLessThan(menu.frame.minY, 160)
        XCTAssertEqual(menu.value as? String, "Regenradar")
        XCTAssertFalse(app.buttons["Wetterdaten aktualisieren"].exists, "Kein eigener Neuladen-Knopf mehr.")
        menu.tap()
        for entry in ["Regen", "Luftdruck", "Feuchtigkeit"] {
            XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", entry)).firstMatch.waitForExistence(timeout: 5), "Untermenü \(entry)")
        }
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Zusatzebenen")).firstMatch.exists, "Gruppe Zusatzebenen entfällt")
        XCTAssertFalse(app.buttons["radar-layer-quick-radar"].exists, "keine Symbolreihe mehr")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Darstellung")).firstMatch.exists, "Darstellung entfällt")
        XCTAssertTrue(app.buttons["Daten neu laden"].exists)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "layer-menu-open"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    func testTimelineIsCompactAndNearBottom() throws {
        let app = launchApp()
        let slider = app.sliders["Radarzeitpunkt"]
        guard slider.waitForExistence(timeout: 25) else { throw XCTSkip("Keine Live-Radarzeiten verfügbar") }
        let pill = timePill(app)
        XCTAssertTrue(pill.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Radaranimation starten"].exists, "Der Play-Knopf ist entfallen.")
        XCTAssertGreaterThanOrEqual(pill.frame.height, 44)
        XCTAssertLessThan(app.frame.maxY - slider.frame.minY, 90, "Die Zeitleistenkarte ist kompakt am unteren Rand (Regler + Home-Indikator-Bereich).")
        XCTAssertLessThanOrEqual(pill.frame.maxY, slider.frame.minY, "Die Zeit-Pille liegt über dem Regler.")
        XCTAssertEqual(pill.frame.midX, app.frame.midX, accuracy: 1, "Die Pille ist zentriert.")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "timeline-normal"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        print("TIMELINE_NORMAL slider=\(slider.frame) pill=\(pill.frame) screen=\(app.frame)")
    }

    /// Stubbed forecast (`current`) and radar (`fixture`) instead of the live services: with the live DWD forecast down (Build 57 full run:
    /// header "Prognosedetails" without a forecast, error notices) the stack above grows at this size, the slider can sit below the screen
    /// edge and the drag then hits the system's bottom-edge gesture (app switcher, Settings in the screenshot). The requirement checked
    /// here (pill above the slider, below the header, controls hittable, drag to the end names the forecast, long press returns to the
    /// measurement) does not depend on live data, so the data is fixed; every assertion stays as it was.
    func testTimelineAtMaximumDynamicTypeKeepsControlsSeparate() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
                               "-UITestForecast", "current", "-UITestRadar", "fixture"]
        app.launch()
        let slider = app.sliders["Radarzeitpunkt"]
        guard slider.waitForExistence(timeout: 25) else { throw XCTSkip("Keine Live-Radarzeiten verfügbar") }
        let pill = timePill(app)
        XCTAssertTrue(pill.waitForExistence(timeout: 5))
        XCTAssertTrue(pill.isHittable)
        XCTAssertGreaterThanOrEqual(pill.frame.height, 44)
        XCTAssertLessThanOrEqual(pill.frame.maxY, slider.frame.minY, "Die Zeit-Pille liegt über dem Regler.")
        XCTAssertGreaterThan(pill.frame.minY, app.buttons["forecast-details"].frame.maxY, "Die Pille liegt nicht über dem Header.")
        XCTAssertTrue(app.buttons["forecast-details"].isHittable)
        let valueBeforeDrag = slider.value as? String ?? "nil"
        // The drag starts INSIDE the slider's frame. A slider pushed below the screen edge (frame beyond `app.frame`) turns the drag into the
        // system's bottom-edge swipe (app switcher), so the value never changes: say that, with the screen state, before it happens.
        if !slider.isHittable || slider.frame.maxY > app.frame.maxY {
            let state = XCTAttachment(screenshot: app.screenshot())
            state.name = "timeline-maximum-dynamic-type-slider-off-screen"
            state.lifetime = .keepAlways
            add(state)
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "timeline-maximum-dynamic-type-hierarchy"
            tree.lifetime = .keepAlways
            add(tree)
            print("TIMELINE_AXMAX_OFFSCREEN slider \(slider.frame) hittable \(slider.isHittable) screen \(app.frame) texts \(app.staticTexts.allElementsBoundByIndex.map { "\($0.label)@\($0.frame.minY)" })")
            XCTFail("slider not reachable before the drag: frame \(slider.frame), hittable \(slider.isHittable), screen \(app.frame)")
        }
        dragSlider(slider, to: 1)
        let reachedForecast = waitForValue(slider, containing: "Vorhersage")
        // Diagnosis for a failure (values were printed only on success before): value, frames and a screenshot of the failing state.
        let afterDrag = "slider value before '\(valueBeforeDrag)', after '\(slider.value as? String ?? "nil")', slider \(slider.frame), pill \(pill.frame), header \(app.buttons["forecast-details"].frame) value '\(app.buttons["forecast-details"].value as? String ?? "nil")' label '\(app.buttons["forecast-details"].label)', screen \(app.frame)"
        print("TIMELINE_AXMAX_DRAG reached=\(reachedForecast) \(afterDrag)")
        if !reachedForecast {
            let failed = XCTAttachment(screenshot: app.screenshot())
            failed.name = "timeline-maximum-dynamic-type-no-forecast"
            failed.lifetime = .keepAlways
            add(failed)
        }
        XCTAssertTrue(reachedForecast, "after dragging to the end the slider value must name the forecast: \(afterDrag)")
        pill.press(forDuration: 0.8)
        XCTAssertTrue(waitForValue(slider, containing: "Messung"))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "timeline-maximum-dynamic-type"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        print("TIMELINE_AXMAX slider=\(slider.frame) pill=\(pill.frame)")
    }

    /// The time is one standing pill (no bubble, no Jetzt button, no second time label); the pill never overlaps the slider.
    func testTimeShownOnceAsStandingPill() throws {
        for large in [false, true] {
            let app = XCUIApplication()
            // Fixed data (like the stable-timeline test below): the live radar query hung for 4.2 s without a stub (Build 57, accessibility snapshot).
            app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
                + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] : [])
                + timelineStubArguments
            app.launch()
            let slider = app.sliders["Radarzeitpunkt"]
            guard slider.waitForExistence(timeout: 25) else { throw XCTSkip("Keine Live-Radarzeiten verfügbar") }
            XCTAssertFalse(app.buttons["Jetzt"].exists, "Der Jetzt-Button ist entfallen (large=\(large)).")
            dragSlider(slider, to: 0.8)
            let pills = app.descendants(matching: .any).matching(identifier: "radar-frame-label")
            XCTAssertEqual(pills.count, 1, "Genau eine Zeit-Pille (large=\(large)).")
            let times = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "(.*[,·] )?\\d{1,2}:\\d{2}( [AP]M)?"))
            // Ignore the status bar clock and the pill's own text child (inside the pill's frame, not a separate element for VoiceOver).
            let pillFrame = timePill(app).frame
            let timeLabels = times.allElementsBoundByIndex.filter { $0.frame.minY > 100 && !pillFrame.contains($0.frame) }
            XCTAssertEqual(timeLabels.count, 0, "Keine zweite Zeitanzeige oder Bubble (large=\(large)): \(timeLabels.map { "\($0.label)@\($0.frame)" })")
            let time = timePill(app)
            XCTAssertTrue(time.isHittable)
            XCTAssertFalse(time.frame.intersects(slider.frame), "Zeit-Pille und Regler überlappen nicht (large=\(large)).")
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = large ? "timeline-time-maximum-type" : "timeline-time-normal"
            shot.lifetime = .keepAlways
            add(shot)
            writeShot(app, "pill-future-\(large ? "xxxl" : "normal")")
            dragSlider(slider, to: 0.0)
            let reachedPast = waitForValue(slider, containing: "Messung")
            if !reachedPast {   // state for the failure: value, frames, header, screenshot and hierarchy (the live run gave no value at all)
                print("PILL_STANDING not reached (large=\(large)): slider value '\(slider.value as? String ?? "nil")' frame \(slider.frame), pill \(timePill(app).frame), header \(app.buttons["forecast-details"].frame)")
                let shot = XCTAttachment(screenshot: app.screenshot()); shot.name = "pill-standing-not-reached-large-\(large)"; shot.lifetime = .keepAlways; add(shot)
                let tree = XCTAttachment(string: app.debugDescription); tree.name = "pill-standing-hierarchy-large-\(large)"; tree.lifetime = .keepAlways; add(tree)
            }
            XCTAssertTrue(reachedPast)
            let past = XCTAttachment(screenshot: app.screenshot())
            past.name = large ? "timeline-past-maximum-type" : "timeline-past-normal"
            past.lifetime = .keepAlways
            add(past)
            writeShot(app, "pill-past-\(large ? "xxxl" : "normal")")
            app.terminate()
        }
    }

    /// Optional PNG export for manual contrast checks (`TEST_RUNNER_SHOT_DIR`).
    private func writeShot(_ app: XCUIApplication, _ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] else { return }
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }

    private func timePill(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "radar-frame-label").firstMatch
    }

    private func waitForLabel(_ element: XCUIElement, _ text: String, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "label == %@", text)
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout) == .completed
    }

    /// A query that hangs past the deadline without a matching value leaves the waiter without a second try, so the value is read
    /// once more after the deadline (like `waitForExistence`, which looks again after its own). The expected text stays required.
    private func waitForValue(_ element: NSObject, containing text: String, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "value CONTAINS %@", text)
        if XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout) == .completed { return true }
        if let query = element as? XCUIElement, !query.exists { return false }
        return predicate.evaluate(with: element)
    }

    /// One of 36 runs of `testRadarControlsOpenDetailsAndReturnToCurrentFrame` failed on "Vorhersage" after the drag although the
    /// recording showed the slider at the end: the only query of the wait hung for 4.3 s, past the 5 s deadline (normally 0.02 to
    /// 0.2 s), and no second one followed. XCTest accepts a late answer that matches (checked with this stand-in and 5.5 s), so
    /// that query brought no matching value. This stand-in does the same: the first query hangs past the deadline without a value.
    func testWaitForValueLooksOnceMoreWhenTheOnlyQueryOutlastsTheDeadline() {
        let late = StalledElement(stall: 5.5, answer: "11:40, Vorhersage")
        let reached = waitForValue(late, containing: "Vorhersage")
        print("STALLED_ELEMENT reached=\(reached) queries=\(late.queries)")
        XCTAssertTrue(reached, "the value was right all along; only the query outlasted the deadline")
        // The late look accepts only the expected text, and no value stays no value.
        XCTAssertFalse(waitForValue(StalledElement(stall: 5.5, answer: "09:50, Messung"), containing: "Vorhersage"))
        XCTAssertFalse(waitForValue(StalledElement(stall: 5.5, answer: nil), containing: "Vorhersage"))
        XCTAssertFalse(waitForValue(StalledElement(stall: 0, answer: "09:50, Messung"), containing: "Vorhersage", timeout: 2))
    }

    /// Tap plays/pauses; long press jumps to "Now" (Messung = reference slot or earlier, Vorhersage = later).
    func testTimePillTapTogglesPlaybackAndLongPressJumpsToNow() throws {
        let app = launchApp()
        let slider = app.sliders["Radarzeitpunkt"]
        guard slider.waitForExistence(timeout: 25) else { throw XCTSkip("Keine Live-Radarzeiten verfügbar") }
        let pill = timePill(app)
        XCTAssertTrue(pill.waitForExistence(timeout: 5))
        XCTAssertEqual(pill.label, "Animation abspielen")
        pill.tap()
        XCTAssertTrue(waitForLabel(pill, "Animation pausieren"), "Tippen startet die Animation.")
        pill.tap()
        XCTAssertTrue(waitForLabel(pill, "Animation abspielen"), "Erneutes Tippen pausiert.")
        dragSlider(slider, to: 1)
        XCTAssertTrue(waitForValue(slider, containing: "Vorhersage"))
        pill.press(forDuration: 0.8)
        XCTAssertTrue(waitForValue(slider, containing: "Messung"), "Gedrückt halten springt auf Jetzt.")
    }

    /// Stubbed forecast (`current`) and radar (`fixture`) for the stability test: the checked requirement (slider and pill keep their frame
    /// between measurement and forecast) does not depend on live data, and with live data the test failed in the Build 57 full run and in
    /// repeat runs (forecast missing at the largest size: slider below the screen edge, drag becomes the system edge gesture; reference frame
    /// read while the slider still animates in). Every assertion stays as it was.
    private let timelineStubArguments = ["-UITestForecast", "current", "-UITestRadar", "fixture"]

    func testTimelineLayoutStaysStableBetweenMeasurementAndForecast() throws {
        for large in [false, true] {
            let app = XCUIApplication()
            app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
                + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] : [])
                + timelineStubArguments
            app.launch()
            let slider = app.sliders["Radarzeitpunkt"]
            guard slider.waitForExistence(timeout: 25) else { throw XCTSkip("Keine Live-Radarzeiten verfügbar") }
            let pill = timePill(app)
            XCTAssertTrue(pill.waitForExistence(timeout: 5))
            func frames() -> [CGRect] { [slider.frame, pill.frame] }
            // State for a failing drag (values were not printed before): slider value, frames, header, screen, screenshot and hierarchy.
            func state(_ step: String) -> String {
                "\(step) (large=\(large)): slider value '\(slider.value as? String ?? "nil")' frame \(slider.frame) hittable \(slider.isHittable), pill \(pill.frame), header \(app.buttons["forecast-details"].frame), screen \(app.frame)"
            }
            func reach(_ text: String, _ step: String) {
                let reached = waitForValue(slider, containing: text)
                print("TIMELINE_STABLE reached=\(reached) \(state(step))")
                if !reached {
                    let shot = XCTAttachment(screenshot: app.screenshot())
                    shot.name = "timeline-stable-\(step)-large-\(large)"
                    shot.lifetime = .keepAlways
                    add(shot)
                    let tree = XCTAttachment(string: app.debugDescription)
                    tree.name = "timeline-stable-hierarchy-\(step)-large-\(large)"
                    tree.lifetime = .keepAlways
                    add(tree)
                }
                XCTAssertTrue(reached, "slider value must contain '\(text)': \(state(step))")
            }
            let reference = frames()
            print("TIMELINE_STABLE \(state("start"))")
            dragSlider(slider, to: 1)
            reach("Vorhersage", "drag-to-forecast")
            let forecast = frames()
            dragSlider(slider, to: 0)
            reach("Messung", "drag-to-measurement")
            let past = frames()
            // Vertical position and the slider never move; the centred pill keeps its centre (its width may follow the text by a few points).
            for (name, frame) in [("Vorhersage", forecast), ("Messung", past)] {
                XCTAssertEqual(frame[0], reference[0], "Regler bleibt stehen (\(name), large=\(large))")
                XCTAssertEqual(frame[1].origin.y, reference[1].origin.y, accuracy: 0.5, "Pille Höhe (\(name), large=\(large))")
                XCTAssertEqual(frame[1].midX, reference[1].midX, accuracy: 0.5, "Pille bleibt zentriert (\(name), large=\(large))")
            }
            app.terminate()
        }
    }

    func testNoGlowWhenOpeningForecastDetails() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-UITestExposeGlow"]
        app.launch()
        let details = app.buttons["forecast-details"]
        XCTAssertTrue(details.waitForExistence(timeout: 15))
        details.tap()
        let done = app.buttons["Fertig"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["forecast-glow"].exists, "Kein Glow beim Betreten der Prognose.")
        XCTAssertFalse(app.descendants(matching: .any)["scrub-glow"].exists)
        done.tap()
    }

    func testNewMapPlaceCanBeSavedRenamedPersistedAndDeleted() throws {
        let app = launchApp()
        let suffix = UUID().uuidString.prefix(8)
        let originalName = "UITest-\(suffix)"
        let renamedName = "UITest-neu-\(suffix)"
        var createdNames = [originalName, renamedName]
        defer { removeCreatedPlaces(in: app, named: createdNames) }

        // A fresh map point gets a new place ID, so saving never renames an existing user place.
        let map = app.otherElements["radar-map"]
        XCTAssertTrue(map.waitForExistence(timeout: 15))
        // Keep the real long press on free map space, away from the selected-place pin.
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.42)).press(forDuration: 1)
        XCTAssertTrue(app.buttons["Ort auswählen: Kartenpunkt"].waitForExistence(timeout: 5))

        app.buttons["Ausgewählten Ort speichern oder umbenennen"].tap()
        let saveAlert = app.alerts["Ort speichern"]
        XCTAssertTrue(saveAlert.waitForExistence(timeout: 5))
        replaceText(in: saveAlert.textFields.firstMatch, with: originalName)
        confirm(saveAlert)
        XCTAssertTrue(app.buttons["Ort auswählen: \(originalName)"].waitForExistence(timeout: 5))

        openPlaces(in: app)
        let originalRow = placeButton(in: app, named: originalName)
        XCTAssertTrue(originalRow.waitForExistence(timeout: 5))
        originalRow.swipeRight()
        let renameAlert = app.alerts["Ort umbenennen"]
        // A full leading swipe can invoke the only action immediately.
        if !renameAlert.waitForExistence(timeout: 1) {
            let renameAction = app.buttons["Umbenennen"]
            XCTAssertTrue(renameAction.waitForExistence(timeout: 5))
            renameAction.tap()
        }
        XCTAssertTrue(renameAlert.waitForExistence(timeout: 5))
        replaceText(in: renameAlert.textFields.firstMatch, with: renamedName)
        confirm(renameAlert)
        let renamedRow = placeButton(in: app, named: renamedName)
        XCTAssertTrue(renamedRow.waitForExistence(timeout: 5))
        renamedRow.tap()
        XCTAssertTrue(app.buttons["Ort auswählen: \(renamedName)"].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        openPlaces(in: app)
        let persistedRow = placeButton(in: app, named: renamedName)
        XCTAssertTrue(persistedRow.waitForExistence(timeout: 5), "Der gespeicherte Ort muss nach App-Neustart bestehen bleiben.")
        persistedRow.swipeLeft()
        // A full trailing swipe may already have performed deletion.
        if app.buttons["Löschen"].exists { app.buttons["Löschen"].tap() }
        XCTAssertTrue(placeButton(in: app, named: renamedName).waitForNonExistence(timeout: 5))
        createdNames.removeAll()
    }

    /// Temperature and dew point appear only with a manifest (Debug stub `-UITestLayers d2`), the timeline stays usable,
    /// the legend names the model value; relative humidity (not offered by the stub server) stays hidden.
    func testTemperatureLayersAppearWithManifestAndKeepTimelineUsable() throws {
        for large in [false, true] {
            let app = XCUIApplication()
            app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-UITestLayers", "d2"]
                + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] : [])
            app.launch()
            let menu = app.buttons["radar-layer-menu"]
            XCTAssertTrue(menu.waitForExistence(timeout: 15))
            func layerButton(_ prefix: String) -> XCUIElement {
                app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
            }
            let temperatureEntry = openLayerEntry(app, group: nil, entry: "Temperatur")
            XCTAssertNotNil(temperatureEntry, "Temperatur erscheint, sobald der Server sie meldet (large=\(large)).")
            let temperature = temperatureEntry ?? layerButton("Temperatur")
            XCTAssertTrue(layerButton("Feuchtigkeit").exists, "Untermenü Feuchtigkeit")
            temperature.tap()
            let slider = app.sliders["Zeitpunkt Temperatur"]
            XCTAssertTrue(slider.waitForExistence(timeout: 10))
            XCTAssertTrue((slider.value as? String ?? "").contains("Modell"), slider.value as? String ?? "")
            if !large {
                dragSlider(slider, to: 0.9)
                let forecast = NSPredicate(format: "value CONTAINS %@", "Modellvorhersage")
                XCTAssertEqual(XCTWaiter().wait(for: [expectation(for: forecast, evaluatedWith: slider)], timeout: 5), .completed,
                               slider.value as? String ?? "")
            }
            // XXXL: the stub serves no images, so the (honest) missing-image banners crowd the layout and push the
            // slider partly off screen; the timeline itself is covered by the radar XXXL tests. Here only existence and value.
            let legendToggle = app.buttons["radar-legend-toggle"]
            // At XXXL the top stack scrolls (HIG F1), so the toggle may start below the visible area.
            if large && !legendToggle.isHittable { app.scrollViews["radar-top-scroll"].swipeUp() }
            XCTAssertTrue(legendToggle.isHittable)
            legendToggle.tap()
            let legend = app.descendants(matching: .any)["radar-legend"]
            let found = legend.waitForExistence(timeout: 5)
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = large ? "temperature-legend-xxxl" : "temperature-legend-normal"
            screenshot.lifetime = .keepAlways
            add(screenshot)
            XCTAssertTrue(found)
            XCTAssertTrue(app.staticTexts["Temperatur 2 m (Modell)"].exists)
            XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "kein Messwert")).firstMatch.exists)
        }
    }

    /// Native scale legend, humidity switch (stub `d2rh`), forest switch and its source line, centre readout button.
    /// The stub serves no images, so the readout itself is covered by unit tests.
    func testScaleLegendHumiditySwitchAndForestAttribution() throws {
        for large in [false, true] {
            let app = XCUIApplication()
            app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-UITestLayers", "d2rh"]
                + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] : [])
            app.launch()
            let menu = app.buttons["radar-layer-menu"]
            XCTAssertTrue(menu.waitForExistence(timeout: 15))
            let placeButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Ort auswählen")).firstMatch
            XCTAssertTrue(placeButton.waitForExistence(timeout: 5))
            let placeWidth = placeButton.frame.width   // under the short radar title the name is shown in full
            let dewEntry = openLayerEntry(app, group: "Feuchtigkeit", entry: "Taupunkt")
            XCTAssertNotNil(dewEntry)
            let dew = dewEntry ?? app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Taupunkt")).firstMatch
            XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Relativ")).firstMatch.exists)
            dew.tap()
            // Header: the long layer title must not squeeze the place name (used to shrink to "Be…").
            XCTAssertTrue(placeButton.waitForExistence(timeout: 5))
            XCTAssertGreaterThan(placeButton.frame.width, 100, "Ortsname darf nicht vom Ebenen-Menü verdrängt werden")
            XCTAssertGreaterThanOrEqual(placeButton.frame.width, placeWidth - 0.5, "Ortskapsel darf unter dem langen Ebenentitel nicht schmaler werden")
            let header = XCTAttachment(screenshot: app.screenshot())
            header.name = large ? "header-dew-xxxl" : "header-dew-normal"
            header.lifetime = .keepAlways
            add(header)
            app.buttons["radar-legend-toggle"].tap()
            XCTAssertTrue(app.descendants(matching: .any)["radar-legend"].waitForExistence(timeout: 5))
            let early = XCTAttachment(screenshot: app.screenshot())
            early.name = large ? "scale-legend-xxxl" : "scale-legend-normal"
            early.lifetime = .keepAlways
            add(early)
            XCTAssertTrue(app.descendants(matching: .any)["temperature-scale"].exists, "numerische Skala")
            XCTAssertTrue(app.descendants(matching: .any)["humidity-switch"].exists, "Umschalter Taupunkt/relative Feuchte")
            XCTAssertTrue(app.buttons["radar-read-center"].exists)
            XCTAssertFalse(app.staticTexts["forest-attribution"].exists, "Wald standardmäßig aus")
            let forest = app.descendants(matching: .any)["forest-toggle"]
            XCTAssertTrue(forest.exists)
            XCTAssertFalse(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "WorldCover")).firstMatch.exists)
            // At XXXL the stub's "image missing" banners push the panel partly off screen: existence only there.
            if large {
                let screenshot = XCTAttachment(screenshot: app.screenshot())
                screenshot.name = "scale-legend-forest-xxxl"
                screenshot.lifetime = .keepAlways
                add(screenshot)
                continue
            }
            forest.switches.firstMatch.tap()
            XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "ESA WorldCover")).firstMatch.waitForExistence(timeout: 5),
                          "Quellzeile nennt WorldCover bei eingeblendetem Wald")
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "scale-legend-forest-normal"
            screenshot.lifetime = .keepAlways
            add(screenshot)
            // Setting is remembered: switch off again so later runs start clean.
            forest.switches.firstMatch.tap()
        }
    }

    /// The numeric scale legend stays inside its glass panel and between the header and the time pill / source line
    /// (build 43 fix: the panel used to run out at the bottom on iPhone 6.3"/6.9"). Screenshots go to `SHOT_DIR` if set.
    func testScaleLegendStaysWithinPanelAboveTimePill() throws {
        let shotDir = ProcessInfo.processInfo.environment["SHOT_DIR"]
        for large in [false, true] {
            let app = XCUIApplication()
            app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-UITestLayers", "d2rh"]
                + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] : [])
            app.launch()
            let menu = app.buttons["radar-layer-menu"]
            XCTAssertTrue(menu.waitForExistence(timeout: 15))
            let dewEntry = openLayerEntry(app, group: "Feuchtigkeit", entry: "Taupunkt")
            XCTAssertNotNil(dewEntry)
            let dew = dewEntry ?? app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Taupunkt")).firstMatch
            dew.tap()
            app.buttons["radar-legend-toggle"].tap()
            let panel = app.descendants(matching: .any)["radar-legend"]
            XCTAssertTrue(panel.waitForExistence(timeout: 5))
            sleep(1)
            let window = app.windows.firstMatch.frame
            let pill = app.descendants(matching: .any)["radar-frame-label"]
            let attribution = app.staticTexts["radar-attribution"]
            // The credit sits below the slider (devices with a home indicator) or above it (home button): count it only above the slider.
            let slider = app.sliders["radar-timeline"]
            let creditAbove = attribution.exists && slider.exists && attribution.frame.maxY <= slider.frame.minY
            let pillTop = [pill, creditAbove ? attribution : pill].filter { $0.exists }.map { $0.frame.minY }.min() ?? window.maxY
            // At XXXL the top text scrolls (HIG F1): its visible area and the open legend both have to end above the pill.
            if large { XCTAssertLessThanOrEqual(app.scrollViews["radar-top-scroll"].frame.maxY, pillTop + 1, "Top text ends above the time pill") }
            XCTAssertLessThanOrEqual(panel.frame.maxY, pillTop + 1, "Legende endet über Zeit-Pille und Quellzeile (large=\(large))")
            XCTAssertLessThanOrEqual(panel.frame.maxY, window.maxY)
            let scale = app.descendants(matching: .any)["temperature-scale"]
            XCTAssertTrue(scale.exists)
            if !large {
                for row in scale.staticTexts.allElementsBoundByIndex where row.isHittable {
                    XCTAssertTrue(panel.frame.insetBy(dx: -1, dy: -1).contains(row.frame), "Skalenzeile \(row.label) im Panel")
                }
            }
            if let shotDir {
                try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: shotDir).appendingPathComponent("legend-\(large ? "xxxl" : "normal").png"))
            }
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = large ? "legend-bounded-xxxl" : "legend-bounded-normal"
            shot.lifetime = .keepAlways
            add(shot)
            app.terminate()
        }
    }

    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        return app
    }

    private func openPlaces(in app: XCUIApplication) {
        let title = app.navigationBars["Deine Orte"]
        if title.exists { return }
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Ort auswählen:")).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 5))
    }

    private func placeButton(in app: XCUIApplication, named name: String) -> XCUIElement {
        // The map header is also exposed behind the sheet as "Ort auswählen: <name>".
        // Exact equality selects only this test's saved-place row, never that header.
        app.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch
    }

    /// With the keyboard up, the first tap on an alert button can be swallowed (keyboard/autocorrect commit); retry once.
    private func confirm(_ alert: XCUIElement) {
        alert.buttons["Speichern"].tap()
        if !alert.waitForNonExistence(timeout: 2) { alert.buttons["Speichern"].tap() }
    }

    /// The timeline slider is an accessibility representation over a custom drag control, so
    /// `adjust(toNormalizedSliderPosition:)` cannot read scrubber attributes; drag on its frame instead.
    private func dragSlider(_ slider: XCUIElement, to position: CGFloat) {
        let start = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: slider.coordinate(withNormalizedOffset: CGVector(dx: position, dy: 0.5)))
    }

    private func replaceText(in field: XCUIElement, with text: String) {
        field.tap()
        let existing = field.value as? String ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count) + text)
    }

    private func removeCreatedPlaces(in app: XCUIApplication, named names: [String]) {
        guard !names.isEmpty else { return }
        // Only names with this test's random suffix are ever considered for removal.
        if app.state != .runningForeground { app.launch() }
        for alert in app.alerts.allElementsBoundByIndex where alert.exists {
            if alert.buttons["Abbrechen"].exists { alert.buttons["Abbrechen"].tap() }
        }
        let selector = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Ort auswählen:")).firstMatch
        if !app.navigationBars["Deine Orte"].exists {
            guard selector.waitForExistence(timeout: 5) else { return }
            selector.tap()
        }
        for name in names {
            let row = placeButton(in: app, named: name)
            if row.exists {
                row.swipeLeft()
                if app.buttons["Löschen"].exists { app.buttons["Löschen"].tap() }
            }
        }
    }
}

/// Stand-in for an element whose accessibility query hangs: the first `value` query blocks for `stall` seconds and returns
/// nothing, every later one answers at once.
private final class StalledElement: NSObject {
    private let stall: TimeInterval
    private let answer: String?
    private(set) var queries = 0

    init(stall: TimeInterval, answer: String?) {
        self.stall = stall
        self.answer = answer
    }

    @objc var value: String? {
        queries += 1
        guard queries == 1, stall > 0 else { return answer }
        Thread.sleep(forTimeInterval: stall)
        return nil
    }
}

final class WarnSettingsUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    private func openAlerts(capabilities: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-UITestWarnCapabilities", capabilities]
        app.launch()
        let information = app.buttons["Datenquellen und Datenschutz"]
        XCTAssertTrue(information.waitForExistence(timeout: 15))
        information.tap()
        let row = app.buttons["info-row-alerts"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.otherElements["info-page-alerts"].waitForExistence(timeout: 5)
                      || app.collectionViews["info-page-alerts"].waitForExistence(timeout: 5))
        return app
    }

    func testNoWarningsSectionWithoutCapability() throws {
        let app = openAlerts(capabilities: "none")
        XCTAssertTrue(app.staticTexts["push-status"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.switches["warn-toggle"].exists)
        XCTAssertFalse(app.staticTexts["warn-disclaimer"].exists)
    }

    func testWarningsSectionWithCapabilityShowsDisclaimerAndConfirmation() throws {
        let app = openAlerts(capabilities: "push")
        let toggle = app.switches["warn-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Kein Ersatz für amtliche Warnkanäle (WarnWetter-App, NINA)."].exists)
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        // The explanation (with the disclaimer) comes before the system permission prompt; cancel keeps the switch off.
        XCTAssertTrue(app.buttons["Einschalten"].waitForExistence(timeout: 5))
        app.buttons["Abbrechen"].tap()
        XCTAssertEqual(app.switches["warn-toggle"].value as? String, "0")
        XCTAssertFalse(app.switches["warn-time-sensitive"].exists)
    }
}

final class WarningsUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    private func launch(mode: String?, xxxl: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        var args = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        if let mode { args += ["-UITestWarnings", mode] } else { args += ["-UITestWarnCapabilities", "none"] }
        if xxxl { args += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] }
        app.launchArguments = args
        app.launch()
        return app
    }

    private func openSheet(_ app: XCUIApplication) {
        let button = app.buttons["radar-warnings-button"]
        XCTAssertTrue(button.waitForExistence(timeout: 15))
        sleep(1)
        app.screenshot().writeForW5("radar")
        button.tap()
        XCTAssertTrue(app.navigationBars["Amtliche Warnungen"].waitForExistence(timeout: 5))
    }

    func testNoEntryWithoutCapability() throws {
        let app = launch(mode: nil)
        XCTAssertTrue(app.buttons["Datenquellen und Datenschutz"].waitForExistence(timeout: 15))
        sleep(2)
        XCTAssertFalse(app.buttons["radar-warnings-button"].exists)
    }

    func testListShowsWarningWithSourceAndDetailKeepsDWDText() throws {
        let app = launch(mode: "fixture")
        openSheet(app)
        // "Meine Orte" is the standard (stubbed place Berlin): only the thunderstorm and frost warning apply.
        let row = app.descendants(matching: .any).matching(identifier: "warning-row").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.label.contains("Stufe 3"))
        XCTAssertTrue(row.label.contains("Quelle: Deutscher Wetterdienst"))
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "warning-row").count, 2)
        XCTAssertTrue(app.staticTexts["Kein Ersatz für amtliche Warnkanäle (WarnWetter-App, NINA)."].exists)
        // Grouped by place: header "Berlin", one calm stand line, disclaimer as footer text.
        XCTAssertTrue(app.staticTexts["Berlin"].exists)
        XCTAssertTrue(app.staticTexts["warn-stand"].label.hasPrefix("Stand der Daten:"))
        app.screenshot().writeForW5("liste")
        // Scope "Alle" adds the level 4 warning of another district.
        app.buttons["Alle"].tap()
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "warning-row").count, 3)
        app.descendants(matching: .any).matching(identifier: "warning-row").containing(NSPredicate(format: "label CONTAINS 'GEWITTER'")).firstMatch.tap()
        XCTAssertEqual(app.staticTexts["warning-headline"].label, "Amtliche UNWETTERWARNUNG vor GEWITTER")
        XCTAssertEqual(app.staticTexts["warning-text"].label,
                       "Es treten Gewitter auf. Dabei gibt es Windböen bis 70 km/h (Bft 8) sowie Starkregen um 25 l/qm in einer Stunde.")
        XCTAssertTrue(app.staticTexts["warning-instruction"].label.hasPrefix("ACHTUNG! Hinweis auf mögliche Gefahren"))
        XCTAssertTrue(app.staticTexts["warning-source"].label.hasPrefix("Quelle: Deutscher Wetterdienst, ausgegeben"))
        app.screenshot().writeForW5("detail")
    }

    func testOfflineWithoutCacheIsHonest() throws {
        let app = launch(mode: "offline")
        openSheet(app)
        let text = app.staticTexts["warn-empty"]
        XCTAssertTrue(text.waitForExistence(timeout: 5))
        XCTAssertTrue(text.label.contains("nicht abrufbar"))
        XCTAssertFalse(text.label.hasPrefix("Keine aktiven"))
        XCTAssertTrue(app.buttons["Erneut versuchen"].exists)
        app.screenshot().writeForW5("offline")
    }

    func testStaleDataShowsNotice() throws {
        let app = launch(mode: "stale")
        openSheet(app)
        XCTAssertTrue(app.staticTexts["warn-stale"].waitForExistence(timeout: 5))
        app.screenshot().writeForW5("stale")
    }

    func testEmptyState() throws {
        let app = launch(mode: "empty")
        openSheet(app)
        XCTAssertTrue(app.staticTexts["warn-empty"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["warn-empty"].label.localizedCaseInsensitiveContains("keine aktiven Warnungen"))
        XCTAssertTrue(app.staticTexts["warn-disclaimer"].exists)
        app.screenshot().writeForW5("leer")
    }

    func testMapModeShowsMap() throws {
        let app = launch(mode: "fixture")
        openSheet(app)
        XCTAssertFalse(app.segmentedControls["warn-mode"].exists, "list/map is a toolbar symbol, not a second segmented control")
        XCTAssertEqual(app.segmentedControls.count, 1)
        XCTAssertEqual(app.buttons["warn-mode"].label, "Karte")
        app.buttons["warn-mode"].tap()
        XCTAssertEqual(app.buttons["warn-mode"].label, "Liste")
        XCTAssertTrue(app.maps["warn-map"].waitForExistence(timeout: 5) || app.otherElements["warn-map"].waitForExistence(timeout: 5))
        sleep(2)
        app.screenshot().writeForW5("karte")
    }

    func testStatesXXXLScreenshots() throws {
        for mode in ["empty", "stale", "offline"] {
            let app = launch(mode: mode, xxxl: true)
            openSheet(app)
            XCTAssertTrue(app.buttons["Fertig"].isHittable)
            sleep(1)
            app.screenshot().writeForW5("\(mode)-xxxl")
            app.terminate()
        }
    }

    func testAccessibilityXXXL() throws {
        let app = launch(mode: "fixture", xxxl: true)
        openSheet(app)
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "warning-row").firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Fertig"].isHittable)
        app.screenshot().writeForW5("liste-xxxl")
    }
}

private extension XCUIScreenshot {
    /// Screenshots for the manual check (directory from `W5_SHOTS`, otherwise skipped).
    func writeForW5(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["W5_SHOTS"] ?? (try? String(contentsOfFile: "/tmp/w5-shots-dir"))?.trimmingCharacters(in: .whitespacesAndNewlines),
              !dir.isEmpty else { return }
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        try? pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("w5-\(name).png"))
    }
}
