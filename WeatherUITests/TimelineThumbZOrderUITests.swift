import XCTest

/// Zeit-Regler im Radar: Der Knopf (Glas-Pille) liegt VOR der 2-pt-Linie Vergangenheit/Zukunft unter dem Regler.
/// TestFlight-Rückmeldung iPad, iOS 26.7.1: die Linie lief quer durch den Knopf (sie lag als Overlay über dem Regler).
/// Gemessen wird am Screenshot (nicht im Accessibility-Baum): In der Zeile der Linie muss der Knopf aussehen wie die
/// Zeilen darüber und darunter im Knopf; als Gegenprobe muss die Linie neben dem Knopf wirklich gezeichnet sein.
@MainActor
final class TimelineThumbZOrderUITests: XCTestCase {
    /// Abstand der Linie zur Mitte des Reglers (RadarScreen: `.offset(y: 7)`).
    private static let lineOffset: CGFloat = 7
    private static let shotDirectory = "/private/tmp/claude-501/schieberegler-shots"

    override func setUpWithError() throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws { XCUIDevice.shared.appearance = .light }

    func testThumbIsInFrontOfLineLight() throws { try run(.light, "hell") }
    func testThumbIsInFrontOfLineDark() throws { try run(.dark, "dunkel") }

    private func run(_ appearance: XCUIDevice.Appearance, _ suffix: String) throws {
        let app = UITestLaunch.app(extra: UITestLaunch.setAppearance(appearance, extra: [
            "-UITestForecast", "current", "-UITestRadar", "fixture", "-UITestRadarHistoryHours", "48", "-radarPastHours", "48"]))
        app.launch()
        let slider = app.sliders["radar-timeline"]
        XCTAssertTrue(slider.waitForExistence(timeout: 30))
        sleep(2)
        if appearance == .dark { XCTAssertLessThan(UITestLaunch.meanLuminance(app.screenshot().image), 0.45, "dark run shows a light screen") }

        // Thumb to 30 % of the track by a tap (the slider jumps to the touched slot), then let the lift animation end.
        let frame = slider.frame
        let inset: CGFloat = 10 + 20   // card padding + half thumb
        let track = frame.width - 2 * inset
        let thumbX = frame.minX + inset + 0.30 * track
        slider.coordinate(withNormalizedOffset: CGVector(dx: (thumbX - frame.minX) / frame.width, dy: 0.5)).tap()
        sleep(2)

        let image = app.screenshot().image
        let centerY = frame.midY
        let lineY = centerY + Self.lineOffset
        // The tap quantises to a slot (a few points), so measure only the middle of the 40 pt thumb.
        let inside = (-8...8).map { thumbX + CGFloat($0) }
        let insideDiffs = inside.compactMap { x in contrast(image, x: x, lineY: lineY, centerY: centerY, probe: 4) }
        let outsideX: [CGFloat] = [frame.minX + inset + 0.08 * track, frame.minX + inset + 0.62 * track]
        let outsideDiffs = outsideX.compactMap { x in contrast(image, x: x, lineY: lineY, centerY: centerY, probe: 4) }
        let thumbWorst = insideDiffs.max() ?? -1
        let lineBest = outsideDiffs.max() ?? -1
        let measured = "Linie neben dem Knopf (Gegenprobe) \(lineBest), Linie im Knopf (schlechtester Wert) \(thumbWorst), Zeilen \(insideDiffs.count)/\(outsideDiffs.count)"
        let size = app.windows.firstMatch.frame.size
        let device = "\(Int(size.width))x\(Int(size.height))"
        note("messung-\(device)-\(suffix)", measured)
        save(image, crop: frame, name: "\(device)-\(suffix)")

        XCTAssertFalse(insideDiffs.isEmpty, "no pixels measured in the thumb")
        XCTAssertGreaterThan(lineBest, 60, "control: the line next to the thumb must be drawn and clearly differ from its surroundings (\(suffix))")
        XCTAssertLessThan(thumbWorst, 40, "the line shows through / over the thumb: the thumb must be in front of the line (\(suffix), diff \(thumbWorst))")
    }

    /// Largest channel difference (0...255) between the pixel in the line row and the rows `probe` pt above and below it.
    private func contrast(_ image: UIImage, x: CGFloat, lineY: CGFloat, centerY: CGFloat, probe: CGFloat) -> Int? {
        guard let line = pixel(image, x: x, y: lineY),
              let above = pixel(image, x: x, y: lineY - probe),
              let below = pixel(image, x: x, y: lineY + probe) else { return nil }
        let reference = (0..<3).map { (Int(above[$0]) + Int(below[$0])) / 2 }
        return (0..<3).map { abs(Int(line[$0]) - reference[$0]) }.max()
    }

    private func pixel(_ image: UIImage, x: CGFloat, y: CGFloat) -> [UInt8]? {
        guard let cg = image.cgImage else { return nil }
        let s = image.scale
        let rect = CGRect(x: (x * s).rounded(.down), y: (y * s).rounded(.down), width: 1, height: 1)
        guard let cropped = cg.cropping(to: rect) else { return nil }
        var px = [UInt8](repeating: 0, count: 4)
        guard let ctx = CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(cropped, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return px
    }

    private func note(_ name: String, _ text: String) {
        let a = XCTAttachment(string: text)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
        print("MESSUNG \(name): \(text)")
    }

    /// Crop of the slider card (a little wider than the frame) for the before/after pictures; `phase.txt` names vorher/nachher.
    private func save(_ image: UIImage, crop frame: CGRect, name: String) {
        let phase = (try? String(contentsOfFile: Self.shotDirectory + "/phase.txt", encoding: .utf8))?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "nachher"
        try? FileManager.default.createDirectory(atPath: Self.shotDirectory, withIntermediateDirectories: true)
        let s = image.scale
        let area = frame.insetBy(dx: -4, dy: -40)
        let rect = CGRect(x: max(0, area.minX * s), y: max(0, area.minY * s), width: area.width * s, height: area.height * s)
        let cropped = image.cgImage?.cropping(to: rect).map { UIImage(cgImage: $0, scale: s, orientation: .up) }
        try? cropped?.pngData()?.write(to: URL(fileURLWithPath: Self.shotDirectory).appendingPathComponent("\(phase)-\(name)-slider.png"))
        try? image.pngData()?.write(to: URL(fileURLWithPath: Self.shotDirectory).appendingPathComponent("\(phase)-\(name)-voll.png"))
        let a = XCTAttachment(image: cropped ?? image)
        a.name = "slider-\(phase)-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }
}
