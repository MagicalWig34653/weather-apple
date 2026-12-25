import XCTest

/// Opt-in E2E against the real services (read only): Showers server manifest and image, the value is read from the server image. No stubs.
/// `TEST_RUNNER_FOKUS_LIVE=nachher` (or `vorher` on an old build); the images carry the tap point and a caption.
@MainActor
final class FocusPointLiveUITests: XCTestCase {
    func testLiveTapOnTemperatureShowsTheValue() throws {
        let phase = ProcessInfo.processInfo.environment["FOKUS_LIVE"] ?? ""
        try XCTSkipUnless(!phase.isEmpty, "opt-in")
        for (appearance, name) in [(XCUIDevice.Appearance.light, "hell"), (.dark, "dunkel")] {
            let app = UITestLaunch.app(extra: UITestLaunch.setAppearance(appearance, extra: []))
            app.launch()
            XCTAssertTrue(app.buttons["radar-layer-menu"].waitForExistence(timeout: 30))
            let entry = try XCTUnwrap(openLayerEntry(app, group: nil, entry: "Temperatur"))
            entry.tap()
            sleep(6)
            let point = CGVector(dx: 0.36, dy: 0.45)
            app.coordinate(withNormalizedOffset: point).tap()
            let value = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "radar-readout", "Modellwert")).firstMatch
            let found = value.waitForExistence(timeout: 20)
            sleep(2)
            captionedShot(app, "live-\(phase)-\(name)", mark: point,
                 caption: phase == "vorher" ? "Build 66 unverändert, echte Daten von heute Abend. Hier prüfen: Im Kreis getippt, unten steht der Wert."
                                            : "HEUTE (Branch), Temperatur, echte Daten. Hier prüfen: Im Kreis getippt, unten steht der Wert.")
            XCTAssertTrue(found, "\(name): Wert am getippten Punkt")
            if phase == "vorher" { app.terminate(); continue }
            app.buttons["radar-read-center"].tap()
            XCTAssertTrue(value.waitForExistence(timeout: 20), "\(name): Wert in Kartenmitte")
            sleep(2)
            captionedShot(app, "live-mitte-\(name)", mark: CGVector(dx: (app.buttons["radar-read-center"].frame.midX) / app.frame.width,
                                                           dy: (app.buttons["radar-read-center"].frame.midY) / app.frame.height),
                 caption: "Knopf (Kreis) gedrückt. Hier prüfen: Wert der Kartenmitte steht unten, „Rechtl. Informationen“ bleibt frei.")
            app.terminate()
        }
    }
}

extension XCTestCase {
    /// Screenshot with a caption above it and a circle at `mark` (evidence images).
    @MainActor
    func captionedShot(_ app: XCUIApplication, _ name: String, mark: CGVector?, caption: String) {
        let image = app.screenshot().image
        let banner: CGFloat = 76
        let size = CGSize(width: image.size.width, height: image.size.height + banner)
        let data = UIGraphicsImageRenderer(size: size).pngData { context in
            UIColor.black.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            (caption as NSString).draw(in: CGRect(x: 14, y: 10, width: size.width - 28, height: banner - 14),
                                       withAttributes: [.font: UIFont.boldSystemFont(ofSize: 17), .foregroundColor: UIColor.white])
            image.draw(at: CGPoint(x: 0, y: banner))
            guard let mark else { return }
            let center = CGPoint(x: mark.dx * image.size.width, y: banner + mark.dy * image.size.height)
            let circle = UIBezierPath(ovalIn: CGRect(x: center.x - 34, y: center.y - 34, width: 68, height: 68))
            circle.lineWidth = 5
            UIColor.systemPink.setStroke()
            circle.stroke()
        }
        let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? NSTemporaryDirectory()
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }
}
