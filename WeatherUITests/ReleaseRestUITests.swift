import Network
import XCTest

/// Karte 265510D8: V4 Lizenzlinks unter (i) › Datenquellen, V6 Quellenzeilen in der App-Sprache (echte HTTP-Anfragen an
/// einen lokalen Server im Testprozess), V8 kleine Texte. Bilder als Anhänge.
@MainActor
final class ReleaseRestUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws { XCUIDevice.shared.appearance = .light }

    private func shot(_ screen: XCUIScreenshot, _ name: String) {
        let a = XCTAttachment(screenshot: screen)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func shot(_ name: String) {
        sleep(1)
        shot(XCUIScreen.main.screenshot(), name)
    }

    /// Light/dark is measured, not assumed (a freshly created simulator once stayed light, 28.11.).
    private func assertAppearance(_ appearance: XCUIDevice.Appearance, _ tag: String) {
        let luminance = UITestLaunch.meanLuminance(XCUIScreen.main.screenshot().image)
        if appearance == .dark { XCTAssertLessThan(luminance, 0.35, tag) } else { XCTAssertGreaterThan(luminance, 0.6, tag) }
    }

    private func openInfoPage(_ app: XCUIApplication, _ row: String, german: Bool) {
        let info = app.buttons[german ? "Datenquellen und Datenschutz" : "Data sources and privacy"]
        XCTAssertTrue(info.waitForExistence(timeout: 20))
        info.tap()
        let button = app.buttons["info-row-\(row)"]
        XCTAssertTrue(button.waitForExistence(timeout: 5), row)
        button.tap()
    }

    private func scroll(_ app: XCUIApplication, to element: XCUIElement) {
        for _ in 0..<8 where !(element.exists && element.isHittable) { app.swipeUp() }
    }

    // MARK: V4

    private static let links: [(id: String, de: String, en: String, host: String)] = [
        ("source-link-ccby", "CC BY 4.0 · Lizenz", "CC BY 4.0 · Licence", "creativecommons.org"),
        ("source-link-eumetsat-policy", "EUMETSAT · Datenrichtlinie (PDF)", "EUMETSAT · Data Policy (PDF)", "eumetsat.int"),
        ("source-link-meteogate", "EUMETNET OPERA · MeteoGate", "EUMETNET OPERA · MeteoGate", "eumetnet.github.io"),
        ("source-link-nodd", "NOAA · Open Data Dissemination (NODD)", "NOAA · Open Data Dissemination (NODD)", "noaa.gov"),
    ]

    private func sourceLinks(_ language: UITestLaunch.Language, _ appearance: XCUIDevice.Appearance, _ tag: String) {
        let de = language == .german
        let app = UITestLaunch.app(language: language, extra: UITestLaunch.setAppearance(appearance, extra: ["-UITestLayers", "all"]))
        app.launch()
        openInfoPage(app, "sources", german: de)
        for (index, link) in Self.links.enumerated() {
            let element = app.descendants(matching: .any).matching(identifier: link.id).firstMatch
            scroll(app, to: element)
            XCTAssertTrue(element.exists && element.isHittable, "Link \(link.id) (\(tag))")
            XCTAssertEqual(element.label, de ? link.de : link.en, tag)
            if index == 0 { shot("quellen-links-oben-\(tag)") }
        }
        shot("quellen-links-unten-\(tag)")
        assertAppearance(appearance, tag)
    }

    func testSourceLinksGermanLight() { sourceLinks(.german, .light, "de-hell") }
    func testSourceLinksGermanDark() { sourceLinks(.german, .dark, "de-dunkel") }
    func testSourceLinksEnglishLight() { sourceLinks(.english, .light, "en-hell") }
    func testSourceLinksEnglishDark() { sourceLinks(.english, .dark, "en-dunkel") }

    /// End to end: every link really opens the browser on the provider's page (network needed).
    func testSourceLinksOpenTheProviderPages() {
        executionTimeAllowance = 240
        let app = UITestLaunch.app(language: .english, extra: ["-UITestLayers", "all"])
        app.launch()
        openInfoPage(app, "sources", german: false)
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        for link in Self.links {
            let element = app.descendants(matching: .any).matching(identifier: link.id).firstMatch
            scroll(app, to: element)
            XCTAssertTrue(element.exists && element.isHittable, link.id)
            element.tap()
            XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 20), "Safari opens for \(link.id)")
            let address = safari.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS[c] %@ OR value CONTAINS[c] %@", link.host, link.host)).firstMatch
            let found = address.waitForExistence(timeout: 20)
            sleep(3)
            shot(XCUIScreen.main.screenshot(), "safari-\(link.id)")
            XCTAssertTrue(found, "Safari shows \(link.host): \(safari.debugDescription.prefix(3000))")
            app.activate()
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        }
    }

    // MARK: Build-63-Folgepunkte (Karte 6E31FF1D)

    /// The stub uses the production wording for rain Europe and the two Meteosat layers.
    private func followUpLines(_ language: UITestLaunch.Language, _ appearance: XCUIDevice.Appearance, _ tag: String) {
        let de = language == .german
        let app = UITestLaunch.app(language: language, extra: UITestLaunch.setAppearance(appearance, extra: ["-UITestLayers", "all"]))
        app.launch()
        openInfoPage(app, "sources", german: de)
        let europe = app.descendants(matching: .any)["layer-source-radar_eu"]
        XCTAssertTrue(europe.waitForExistence(timeout: 10), tag)
        scroll(app, to: europe)
        shot("quellzeile-europa-\(tag)")
        let europeLabel = europe.label
        let clouds = app.descendants(matching: .any)["layer-source-clouds"]
        scroll(app, to: clouds)
        XCTAssertTrue(clouds.exists && clouds.isHittable, tag)
        shot("quellzeile-wolken-\(tag)")
        let cloudsLabel = clouds.label
        let sun = app.descendants(matching: .any)["layer-source-cloudmask"]
        scroll(app, to: sun)
        XCTAssertTrue(sun.exists && sun.isHittable, tag)
        shot("quellzeile-sonne-\(tag)")
        let sunLabel = sun.label
        let forest = app.descendants(matching: .any)["layer-source-worldcover"]
        scroll(app, to: forest)
        XCTAssertTrue(forest.exists, tag)
        shot("waldzeile-\(tag)")
        continueAfterFailure = true
        // English since Karte 7FB1B3EF (the server still sends German).
        XCTAssertEqual(europeLabel.components(separatedBy: de ? "umprojiziert" : "reprojected").count - 1, 1, "\(tag): \(europeLabel)")
        XCTAssertTrue(europeLabel.contains(de ? "CC BY 4.0, Quelle: MeteoGate." : "CC BY 4.0, Source: MeteoGate."), "\(tag): \(europeLabel)")
        XCTAssertTrue(europeLabel.contains(de ? "DBZH), Daten umprojiziert, gefiltert und eingefärbt." : "DBZH), data reprojected, filtered and coloured."),
                      "\(tag): \(europeLabel)")
        XCTAssertFalse(europeLabel.contains(".."), "\(tag): \(europeLabel)")
        let credit = "Contains modified EUMETSAT Meteosat data 2026."
        XCTAssertTrue(cloudsLabel.contains(credit), "\(tag): \(cloudsLabel)")
        XCTAssertTrue(sunLabel.contains(credit), "\(tag): \(sunLabel)")
        XCTAssertTrue(cloudsLabel.contains(de ? "verlustbehaftet komprimiert (WebP)." : "compressed (lossy WebP)."), "\(tag): \(cloudsLabel)")
        XCTAssertTrue(sunLabel.contains(de ? "(WebP, verlustfrei)." : "(lossless WebP)."), "\(tag): \(sunLabel)")
        if !de {
            XCTAssertFalse(cloudsLabel.contains("Datenbasis:"), "\(tag): \(cloudsLabel)")
            XCTAssertFalse(sunLabel.contains("Datenbasis:"), "\(tag): \(sunLabel)")
        }
        XCTAssertTrue(forest.label.hasSuffix(de ? "eigene Färbung." : "own colouring."), "\(tag): \(forest.label)")
        XCTAssertFalse(forest.label.contains("Faerbung"), "\(tag): \(forest.label)")
        assertAppearance(appearance, tag)
    }

    func testFollowUpLinesGermanLight() { followUpLines(.german, .light, "de-hell") }
    func testFollowUpLinesGermanDark() { followUpLines(.german, .dark, "de-dunkel") }
    func testFollowUpLinesEnglishLight() { followUpLines(.english, .light, "en-hell") }
    func testFollowUpLinesEnglishDark() { followUpLines(.english, .dark, "en-dunkel") }

    // MARK: Karte 7FB1B3EF

    /// Every source line of the sources page, top to bottom (the stub serves the production wording of 3.12.2026).
    private static let allSourceLines = ["radar-source-dwd", "layer-source-radar_eu", "layer-source-radar_world", "layer-source-pressure",
                                         "layer-source-pressure_eu", "layer-source-temperature", "layer-source-dewpoint", "layer-source-humidity",
                                         "layer-source-lightning", "layer-source-clouds", "layer-source-cloudmask", "layer-source-icon",
                                         "layer-source-worldcover"]
    private static let germanWords = ["Quelle:", "Datenbasis", "bildlich", "Rasterdaten", "Isobaren", "umprojiziert", "eingefärbt",
                                      "geschätzt", "Daten ", "Radardaten", "Waldfläche"]

    private func remainingLines(_ language: UITestLaunch.Language, _ appearance: XCUIDevice.Appearance, _ tag: String) {
        let de = language == .german
        let app = UITestLaunch.app(language: language, extra: UITestLaunch.setAppearance(appearance, extra: ["-UITestLayers", "all"]))
        app.launch()
        openInfoPage(app, "sources", german: de)
        var labels: [String: String] = [:]
        var page = 0
        for id in Self.allSourceLines {
            let line = app.descendants(matching: .any)[id]
            for _ in 0..<8 where !(line.waitForExistence(timeout: 2) && line.isHittable) {
                shot("quellzeilen-\(page)-\(tag)"); page += 1
                app.swipeUp()
            }
            XCTAssertTrue(line.exists && line.isHittable, "\(id) (\(tag))")
            labels[id] = line.label
        }
        shot("quellzeilen-\(page)-\(tag)")
        continueAfterFailure = true
        for id in Self.allSourceLines {
            let label = labels[id] ?? ""
            if de {
                XCTAssertFalse(label.contains("Source:"), "\(tag) \(id): \(label)")
            } else {
                for word in Self.germanWords { XCTAssertFalse(label.contains(word), "\(tag) \(id) contains \(word): \(label)") }
            }
        }
        let forest = labels["layer-source-worldcover"] ?? ""
        XCTAssertTrue(forest.contains(de ? "(CC BY 4.0). Auf ca. 550 m" : "(CC BY 4.0). Forest share averaged"), "\(tag): \(forest)")
        XCTAssertFalse(forest.contains("; "), "\(tag): \(forest)")
        if !de {
            XCTAssertTrue(labels["radar-source-dwd"]?.hasPrefix("Source: Deutscher Wetterdienst. Data source: Deutscher Wetterdienst, raster data shown as images.") == true,
                          "\(tag): \(labels["radar-source-dwd"] ?? "")")
            XCTAssertTrue(labels["layer-source-pressure"]?.hasSuffix("Data source: Deutscher Wetterdienst (ICON), isobars shown as images.") == true,
                          "\(tag): \(labels["layer-source-pressure"] ?? "")")
        }
        assertAppearance(appearance, tag)
    }

    func testRemainingSourceLinesEnglishLight() { remainingLines(.english, .light, "en-hell") }
    func testRemainingSourceLinesEnglishDark() { remainingLines(.english, .dark, "en-dunkel") }
    func testRemainingSourceLinesGermanLight() { remainingLines(.german, .light, "de-hell") }

    /// End to end: the CC BY link shows the licence in Safari, not the site's full-screen campaign notice above it, which
    /// looked empty before it was painted (Build 63; network needed).
    private func ccByTarget(_ language: UITestLaunch.Language, _ appearance: XCUIDevice.Appearance, _ tag: String) {
        executionTimeAllowance = 180
        let de = language == .german
        let app = UITestLaunch.app(language: language, extra: UITestLaunch.setAppearance(appearance, extra: ["-UITestLayers", "all"]))
        app.launch()
        openInfoPage(app, "sources", german: de)
        let link = app.descendants(matching: .any).matching(identifier: "source-link-ccby").firstMatch
        scroll(app, to: link)
        XCTAssertTrue(link.exists && link.isHittable, tag)
        link.tap()
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 20), "Safari (\(tag))")
        let terms = safari.webViews.staticTexts[de ? "Sie dürfen:" : "You are free to:"]
        let found = terms.waitForExistence(timeout: 30)
        sleep(3)
        shot(XCUIScreen.main.screenshot(), "cc-by-ziel-\(tag)")
        XCTAssertTrue(found && terms.isHittable, "\(tag): licence terms on screen (found \(found), frame \(found ? terms.frame : .zero))")
        app.activate()
    }

    func testCcByTargetGermanLight() { ccByTarget(.german, .light, "de-hell") }
    func testCcByTargetGermanDark() { ccByTarget(.german, .dark, "de-dunkel") }
    func testCcByTargetEnglishLight() { ccByTarget(.english, .light, "en-hell") }
    func testCcByTargetEnglishDark() { ccByTarget(.english, .dark, "en-dunkel") }

    /// Sources page against the production server (read only: no stub, nothing switched on): the manifests sent with the
    /// app language still arrive and their source lines are shown. Opt-in with `TEST_RUNNER_RELEASE_REST_REAL=1`.
    private func productionSources(_ appearance: XCUIDevice.Appearance, _ tag: String) throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["RELEASE_REST_REAL"] == "1", "production run only on request")
        let app = UITestLaunch.app(language: .english, extra: UITestLaunch.setAppearance(appearance, extra: []))
        app.launch()
        openInfoPage(app, "sources", german: false)
        for layer in ["radar_eu", "radar_world", "clouds", "cloudmask"] {   // order of the list: it only scrolls down
            let line = app.descendants(matching: .any)["layer-source-\(layer)"]
            for _ in 0..<10 where !(line.waitForExistence(timeout: 2) && line.isHittable) { app.swipeUp() }
            XCTAssertTrue(line.exists, "\(layer): source line from the production manifest (\(tag))")
            let label = line.label
            print("RELEASE_REST production \(tag) \(layer): \(label)")
            if layer == "radar_eu" {
                XCTAssertEqual(label.components(separatedBy: "umprojiziert").count - 1, 1, label)
            }
            if layer == "clouds" || layer == "cloudmask" {
                XCTAssertTrue(label.contains("Contains modified EUMETSAT Meteosat data"), label)
                XCTAssertFalse(label.contains("Datenbasis:"), label)
            }
            shot("produktion-quellzeile-\(layer)-\(tag)")
        }
        let last = app.descendants(matching: .any).matching(identifier: "source-link-nodd").firstMatch
        scroll(app, to: last)
        XCTAssertTrue(last.exists && last.isHittable, tag)
        shot("produktion-links-\(tag)")
        assertAppearance(appearance, tag)
    }

    func testProductionReadOnlySourcesLight() throws { try productionSources(.light, "en-hell") }
    func testProductionReadOnlySourcesDark() throws { try productionSources(.dark, "en-dunkel") }

    // MARK: V6

    /// The server answers every layer manifest with the `Accept-Language` it received inside the source line.
    private func sourceLine(_ language: String, expected: String, _ appearance: XCUIDevice.Appearance, _ tag: String) throws {
        let server = try EchoManifestServer()
        let url = try server.start()
        defer { server.stop() }
        let app = XCUIApplication()
        app.launchArguments = UITestLaunch.setAppearance(appearance, extra: [
            "-AppleLanguages", "(\(language))", "-AppleLocale", language == "de" ? "de_DE" : language == "fr" ? "fr_FR" : "en_US",
            "-radar-backend-url", url.absoluteString])
        app.launch()
        openInfoPage(app, "sources", german: language == "de")
        let line = app.descendants(matching: .any)["layer-source-clouds"]
        for _ in 0..<8 where !line.waitForExistence(timeout: 2) { app.swipeUp() }
        scroll(app, to: line)
        XCTAssertTrue(line.exists, "Quellzeile Wolken vom lokalen Server (\(tag)); Anfragen: \(server.seen)")
        shot("quellzeile-sprache-\(tag)")
        XCTAssertTrue(line.label.contains("E2E source [\(expected)]"), "\(tag): \(line.label)")
        let manifests = server.seen.filter { $0.path.hasSuffix(".json") }
        XCTAssertTrue(manifests.contains { $0.path == "/v1/radar/latest.json" }, "\(manifests)")
        XCTAssertEqual(Set(manifests.map(\.language)), [expected], "every manifest request names the app language: \(manifests)")
        assertAppearance(appearance, tag)
    }

    func testSourceLineEnglishLight() throws { try sourceLine("en", expected: "en", .light, "en-hell") }
    func testSourceLineEnglishDark() throws { try sourceLine("en", expected: "en", .dark, "en-dunkel") }
    func testSourceLineGermanLight() throws { try sourceLine("de", expected: "de", .light, "de-hell") }
    /// A French device sees the English app, so the server has to be told `en`, not `fr`.
    func testSourceLineFrenchDeviceAsksForEnglish() throws { try sourceLine("fr", expected: "en", .light, "fr-hell") }

    // MARK: V8

    private func regionAndInstallationTexts(_ appearance: XCUIDevice.Appearance, _ tag: String) {
        let app = UITestLaunch.app(language: .german, extra: UITestLaunch.setAppearance(appearance, extra: ["-UITestPush", "fake", "-UITestPushRegions"]))
        app.launch()
        let places = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Ort auswählen:")).firstMatch
        XCTAssertTrue(places.waitForExistence(timeout: 20))
        places.tap()
        let new = app.buttons["region-new"]
        for _ in 0..<5 where !(new.exists && new.isHittable) { app.swipeUp() }
        XCTAssertTrue(new.waitForExistence(timeout: 5))
        XCTAssertTrue(new.wait(for: \.isEnabled, toEqual: true, timeout: 10), "regions supported with the fake backend")
        new.tap()
        let footnote = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "An den Server gehen:")).firstMatch
        scroll(app, to: footnote)
        XCTAssertTrue(footnote.waitForExistence(timeout: 5))
        shot("region-fussnote-\(tag)")
        XCTAssertTrue(footnote.label.contains("eine zufällige Installationskennung"), footnote.label)
        let add = app.buttons["region-add"]
        for _ in 0..<5 where !(add.exists && add.isHittable) { app.swipeDown() }
        add.tap()
        let confirm = app.alerts.buttons["Weiter"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.navigationBars["Deine Orte"].waitForExistence(timeout: 10))
        app.navigationBars["Deine Orte"].buttons["Fertig"].tap()
        openInfoPage(app, "alerts", german: true)
        let identifier = app.staticTexts["push-installation-id"]
        scroll(app, to: identifier)
        XCTAssertTrue(identifier.waitForExistence(timeout: 5))
        let hint = app.staticTexts["Nenne diese Kennung bei einer Auskunftsanfrage."]
        scroll(app, to: hint)
        shot("kennung-hinweis-\(tag)")
        XCTAssertTrue(hint.exists, "Hinweis in Du-Form")
        assertAppearance(appearance, tag)
    }

    func testRegionAndInstallationTextsLight() { regionAndInstallationTexts(.light, "de-hell") }
    func testRegionAndInstallationTextsDark() { regionAndInstallationTexts(.dark, "de-dunkel") }

    /// The purpose string in the system dialog follows the language of the device, not the launch argument: run on an
    /// English simulator.
    private func locationDialog(_ appearance: XCUIDevice.Appearance, _ tag: String) throws {
        try XCTSkipUnless(Locale.preferredLanguages.first?.hasPrefix("en") == true, "needs a simulator set to English")
        let app = UITestLaunch.app(language: .english, extra: UITestLaunch.setAppearance(appearance, extra: []))
        app.resetAuthorizationStatus(for: .location)
        app.launch()
        let current = app.buttons["Use current location"].firstMatch
        XCTAssertTrue(current.waitForExistence(timeout: 20))
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        if !alert.waitForExistence(timeout: 3) { current.tap() }
        XCTAssertTrue(alert.waitForExistence(timeout: 15), "location dialog")
        shot(springboard.screenshot(), "standort-dialog-\(tag)")
        let text = alert.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: " ")
        XCTAssertTrue(text.contains("Your location centres the map"), text)
        alert.buttons.element(boundBy: alert.buttons.count - 1).tap()
    }

    func testLocationDialogEnglishLight() throws { try locationDialog(.light, "en-hell") }
    func testLocationDialogEnglishDark() throws { try locationDialog(.dark, "en-dunkel") }
}

/// Minimal HTTP server on 127.0.0.1 for the UI test: `latest.json` of the radar and of the cloud layer; each source line
/// repeats the received `Accept-Language`, everything else is 404.
final class EchoManifestServer: @unchecked Sendable {
    struct Seen: Equatable, CustomStringConvertible {
        let path: String, language: String
        var description: String { "\(path) [\(language)]" }
    }

    private let listener: NWListener
    private let queue = DispatchQueue(label: "uitest.echo-manifest-server")
    private let lock = NSLock()
    private var requests: [Seen] = []
    var seen: [Seen] { lock.lock(); defer { lock.unlock() }; return requests }

    init() throws {
        let parameters = NWParameters.tcp
        parameters.requiredInterfaceType = .loopback
        listener = try NWListener(using: parameters)
    }

    func start() throws -> URL {
        let ready = DispatchSemaphore(value: 0)
        listener.stateUpdateHandler = { if case .ready = $0 { ready.signal() } }
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { return }
            connection.start(queue: self.queue)
            self.receive(connection, Data())
        }
        listener.start(queue: queue)
        guard ready.wait(timeout: .now() + 10) == .success, let port = listener.port?.rawValue else { throw URLError(.cannotConnectToHost) }
        return URL(string: "http://127.0.0.1:\(port)/v1/radar/")!
    }

    func stop() { listener.cancel() }

    private func receive(_ connection: NWConnection, _ buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] data, _, done, error in
            guard let self else { return }
            let all = buffer + (data ?? Data())
            if let text = String(data: all, encoding: .utf8), text.contains("\r\n\r\n") { self.answer(connection, text) }
            else if done || error != nil { connection.cancel() }
            else { self.receive(connection, all) }
        }
    }

    private func answer(_ connection: NWConnection, _ request: String) {
        let lines = request.components(separatedBy: "\r\n")
        let path = lines.first?.split(separator: " ").dropFirst().first.map(String.init) ?? ""
        let language = lines.first { $0.lowercased().hasPrefix("accept-language:") }
            .map { String($0.dropFirst("accept-language:".count)).trimmingCharacters(in: .whitespaces) } ?? "-"
        lock.lock(); requests.append(Seen(path: path, language: language)); lock.unlock()
        let body = Self.manifest(path: path, language: language)
        let head = "HTTP/1.1 \(body == nil ? "404 Not Found" : "200 OK")\r\nContent-Type: application/json\r\nContent-Length: \(body?.count ?? 0)\r\nConnection: close\r\n\r\n"
        connection.send(content: Data(head.utf8) + (body ?? Data()), completion: .contentProcessed { _ in connection.cancel() })
    }

    private static func manifest(path: String, language: String) -> Data? {
        let layer: String?
        switch path {
        case "/v1/radar/latest.json": layer = nil
        case "/v1/layers/clouds/latest.json": layer = "clouds"
        default: return nil
        }
        let iso = ISO8601DateFormatter()
        let step = 300.0
        let newest = Date(timeIntervalSince1970: (Date().timeIntervalSince1970 / step).rounded(.down) * step - step)
        let slots: [[String: Any]] = (0..<4).map { index in
            let time = newest.addingTimeInterval(Double(index - 3) * step)
            return ["time": iso.string(from: time), "kind": layer == nil ? "analysis" : "observation", "path": "run/\(index).webp"]
        }
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX"); format.timeZone = TimeZone(identifier: "UTC")
        format.dateFormat = "yyyyMMdd'T'HHmm'Z'"
        var object: [String: Any] = [
            "schema": 1, "run": format.string(from: newest), "reference_time": iso.string(from: newest),
            "generated_at": iso.string(from: Date().addingTimeInterval(-30)), "step_minutes": 5, "forecast_horizon_minutes": 0,
            "image": ["format": "image/webp", "width": 1024, "height": 1311, "projection": "EPSG:3857",
                      "bbox": [612257.0, 5942074.0, 1736584.0, 7381298.0], "bbox_wgs84": [5.5, 47.0, 15.6, 55.1]],
            "slots": slots, "attribution": "E2E source [\(language)]", "modification_notice": "E2E notice"]
        if let layer { object.merge(["layer": layer, "title": "Clouds", "kind": "observation"]) { $1 } }
        return try? JSONSerialization.data(withJSONObject: object)
    }
}
