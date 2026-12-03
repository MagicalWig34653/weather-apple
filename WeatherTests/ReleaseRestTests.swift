import XCTest
@testable import Weather

/// Karte 265510D8 (docs/release-attribution-pruefung.md): V6 Layer-Manifeste mit Accept-Language, V8 kleine Texte.
final class ReleaseRestTests: XCTestCase {
    private final class Recorder: @unchecked Sendable {
        private let lock = NSLock()
        private var stored: [URLRequest] = []
        var requests: [URLRequest] { lock.lock(); defer { lock.unlock() }; return stored }
        private func record(_ request: URLRequest) { lock.lock(); stored.append(request); lock.unlock() }
        func transport() -> RadarBackendClient.Transport {
            { request in
                self.record(request)
                return (Data(), HTTPURLResponse(url: request.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!)
            }
        }
    }

    private let base = URL(string: "https://radar.example.invalid/v1/radar/")!

    // MARK: V4

    /// Only addresses documented in docs/release-attribution-pruefung.md and the report of 19.11. (all HTTP 200 on 29.11.).
    /// CC BY jumps to the licence terms: above them a campaign notice fills the first screen (Karte 6E31FF1D).
    func testSourceLinksPointToTheDocumentedProviderPages() {
        func urls(_ german: Bool) -> [String] { SourceLink.all(german: german).map(\.url.absoluteString) }
        let rest = ["https://www-cdn.eumetsat.int/files/2026-01/45173%20-%20Data_Policy.pdf",
                    "https://eumetnet.github.io/meteogate-documentation/",
                    "https://www.noaa.gov/information-technology/open-data-dissemination"]
        XCTAssertEqual(urls(true), ["https://creativecommons.org/licenses/by/4.0/deed.de#rights"] + rest)
        XCTAssertEqual(urls(false), ["https://creativecommons.org/licenses/by/4.0/deed.en#rights"] + rest)
        XCTAssertEqual(SourceLink.all(german: true).map(\.id), ["ccby", "eumetsat-policy", "meteogate", "nodd"])
    }

    // MARK: V6

    func testLayerManifestRequestNamesTheAppLanguage() async {
        let recorder = Recorder()
        let client = RadarLayerClient(radarBaseURL: base, transport: recorder.transport())
        _ = await client.latest(.clouds)
        XCTAssertEqual(recorder.requests.map { $0.url?.lastPathComponent }, ["latest.json"])
        XCTAssertEqual(recorder.requests.first?.value(forHTTPHeaderField: "Accept-Language"), AppLanguage.code)
    }

    func testRadarManifestAndHistoryRequestsNameTheAppLanguage() async {
        let recorder = Recorder()
        let client = RadarBackendClient(baseURL: base, transport: recorder.transport())
        _ = await client.latest()
        _ = await client.history()
        XCTAssertEqual(recorder.requests.map { $0.url?.lastPathComponent }, ["latest.json", "history.json"])
        XCTAssertEqual(recorder.requests.map { $0.value(forHTTPHeaderField: "Accept-Language") }, [AppLanguage.code, AppLanguage.code])
    }

    // MARK: V8

    private func strings(_ lang: String, table: String = "Localizable") throws -> [String: String] {
        let bundlePath = try XCTUnwrap(Bundle.main.path(forResource: lang, ofType: "lproj"), "\(lang).lproj not found in the app bundle")
        let path = try XCTUnwrap(Bundle(path: bundlePath)?.path(forResource: table, ofType: "strings"), "\(table).strings (\(lang)) not found")
        return try XCTUnwrap(NSDictionary(contentsOfFile: path) as? [String: String], "\(table).strings (\(lang)) unreadable")
    }

    func testInstallationIDHintSaysDu() throws {
        XCTAssertEqual(try strings("de")["PUSH_INSTALLATION_ID_HINT"], "Nenne diese Kennung bei einer Auskunftsanfrage.")
    }

    func testInstallationIDIsOneWordEverywhere() throws {
        let hyphenated = try strings("de").filter { $0.value.contains("Installations-Kennung") }.map(\.key)
        XCTAssertEqual(hyphenated, [])
        XCTAssertTrue(try XCTUnwrap(strings("de")["REGION_PRIVACY_FOOTNOTE"]).contains("eine zufällige Installationskennung"))
    }

    /// The English app uses British spelling (colour, centre, kilometre): no American "center" in any visible text.
    func testEnglishSpellsCentreTheBritishWay() throws {
        for table in ["Localizable", "InfoPlist"] {
            let american = try strings("en", table: table)
                .filter { $0.value.range(of: #"\bcenter(s|ed|ing)?\b"#, options: [.regularExpression, .caseInsensitive]) != nil }
                .map(\.key)
            XCTAssertEqual(american, [], table)
        }
    }

    // MARK: Build-63-Folgepunkte (Karte 6E31FF1D)

    private func lproj(_ lang: String) throws -> Bundle {
        let path = try XCTUnwrap(Bundle.main.path(forResource: lang, ofType: "lproj"), "\(lang).lproj")
        return try XCTUnwrap(Bundle(path: path))
    }

    /// The production manifest of rain Europe already ends its attribution with a period (de and, once the server
    /// translates, en): the source line must not show "..".
    func testLayerSourceLineHasNoDoubledPeriod() {
        XCTAssertEqual(SourceSentence.join("Radardaten Europa: EUMETNET OPERA (CIRRUS), CC BY 4.0, Quelle: MeteoGate; umprojiziert und eingefärbt.",
                                           "Datenbasis: EUMETNET OPERA (CIRRUS, DBZH), Daten umprojiziert, gefiltert und eingefärbt"),
                       "Radardaten Europa: EUMETNET OPERA (CIRRUS), CC BY 4.0, Quelle: MeteoGate; umprojiziert und eingefärbt. Datenbasis: EUMETNET OPERA (CIRRUS, DBZH), Daten umprojiziert, gefiltert und eingefärbt.")
        XCTAssertEqual(SourceSentence.join("Radar data Europe: EUMETNET OPERA (CIRRUS), CC BY 4.0, source: MeteoGate; reprojected and coloured. ",
                                           "Data basis: EUMETNET OPERA (CIRRUS, DBZH), reprojected, filtered and coloured."),
                       "Radar data Europe: EUMETNET OPERA (CIRRUS), CC BY 4.0, source: MeteoGate; reprojected and coloured. Data basis: EUMETNET OPERA (CIRRUS, DBZH), reprojected, filtered and coloured.")
        // Texts without a final period still get one (the other layers).
        XCTAssertEqual(SourceSentence.join("Quelle: Deutscher Wetterdienst", "Datenbasis: Deutscher Wetterdienst"),
                       "Quelle: Deutscher Wetterdienst. Datenbasis: Deutscher Wetterdienst.")
    }

    func testVisibleSunChannelKeepsAttributionAndLocalizesProcessingDetails() throws {
        let attribution = "Contains modified EUMETSAT Meteosat data 2026"
        let notice = "Datenbasis: EUMETSAT Meteosat (EUMETView), Bild ausgeschnitten und reprojiziert (Graustufen, WebP, verlustfrei)"
        XCTAssertEqual(SourceSentence.layer(.cloudmaskVis, attribution: attribution, notice: notice, bundle: try lproj("de")),
                       "\(attribution). \(notice).")
        XCTAssertEqual(SourceSentence.layer(.cloudmaskVis, attribution: attribution, notice: notice, bundle: try lproj("en")),
                       "\(attribution). Data source: EUMETSAT Meteosat (EUMETView), image cropped and reprojected (greyscale, lossless WebP).")
    }

    func testLayerSourceLinePreservesUnknownOrAlreadyLocalizedNotices() {
        let attribution = "Contains modified EUMETSAT Meteosat data 2027"
        let notice = "RGB image with calibrated brightness"
        XCTAssertEqual(SourceSentence.layer(.clouds, attribution: attribution, notice: notice), "\(attribution). \(notice).")

        let operaCredit = "Quelle: MeteoGate; umprojiziert und eingefärbt."
        let operaNotice = "Daten für das Display skaliert"
        XCTAssertEqual(SourceSentence.layer(.radarEU, attribution: operaCredit, notice: operaNotice),
                       "\(operaCredit) \(operaNotice).")
    }

    // MARK: Karte 7FB1B3EF: remaining German source lines in English, forest line capitalisation

    /// Production wording of 3.12.2026 (the server answers `Accept-Language: en` in German): layer, attribution, notice,
    /// expected English line.
    private static let productionLines: [(RadarLayer, String, String, String)] = [
        (.radarEU, "Radardaten Europa: EUMETNET OPERA (CIRRUS), CC BY 4.0, Quelle: MeteoGate; umprojiziert und eingefärbt.",
         "Datenbasis: EUMETNET OPERA (CIRRUS, DBZH), Daten umprojiziert, gefiltert und eingefärbt",
         "Radar data Europe: EUMETNET OPERA (CIRRUS), CC BY 4.0, Source: MeteoGate. Data source: EUMETNET OPERA (CIRRUS, DBZH), data reprojected, filtered and coloured."),
        (.radarWorld, "Quelle: NOAA, von Showers verarbeitet; aus Satellitendaten geschätzt, ungenauer",
         "Datenbasis: NOAA Enterprise Rainfall Rate (RRQPE, Blend), Daten umprojiziert, gefiltert und eingefärbt; aus Satellitendaten geschätzt",
         "Source: NOAA, processed by Showers; estimated from satellite data, less accurate. Data source: NOAA Enterprise Rainfall Rate (RRQPE, Blend), data reprojected, filtered and coloured; estimated from satellite data."),
        (.pressure, "Quelle: Deutscher Wetterdienst", "Datenbasis: Deutscher Wetterdienst (ICON), Isobaren bildlich wiedergegeben",
         "Source: Deutscher Wetterdienst. Data source: Deutscher Wetterdienst (ICON), isobars shown as images."),
        (.pressureEU, "Quelle: Deutscher Wetterdienst", "Datenbasis: Deutscher Wetterdienst (ICON), Isobaren bildlich wiedergegeben",
         "Source: Deutscher Wetterdienst. Data source: Deutscher Wetterdienst (ICON), isobars shown as images."),
        (.temperature, "Quelle: Deutscher Wetterdienst", "Datenbasis: Deutscher Wetterdienst (ICON), Lufttemperatur 2 m bildlich wiedergegeben",
         "Source: Deutscher Wetterdienst. Data source: Deutscher Wetterdienst (ICON), 2 m air temperature shown as images."),
        (.temperature, "Quelle: Deutscher Wetterdienst", "Datenbasis: Deutscher Wetterdienst (ICON-D2), Lufttemperatur 2 m bildlich wiedergegeben",
         "Source: Deutscher Wetterdienst. Data source: Deutscher Wetterdienst (ICON-D2), 2 m air temperature shown as images."),
        (.dewpoint, "Quelle: Deutscher Wetterdienst", "Datenbasis: Deutscher Wetterdienst (ICON-D2), Taupunkt 2 m bildlich wiedergegeben",
         "Source: Deutscher Wetterdienst. Data source: Deutscher Wetterdienst (ICON-D2), 2 m dew point shown as images."),
        (.humidity, "Quelle: Deutscher Wetterdienst", "Datenbasis: Deutscher Wetterdienst (ICON-EU), relative Feuchte 2 m bildlich wiedergegeben",
         "Source: Deutscher Wetterdienst. Data source: Deutscher Wetterdienst (ICON-EU), 2 m relative humidity shown as images."),
        (.lightning, "Quelle: Deutscher Wetterdienst", "Datenbasis: Deutscher Wetterdienst, Rasterdaten bildlich wiedergegeben",
         "Source: Deutscher Wetterdienst. Data source: Deutscher Wetterdienst, raster data shown as images."),
    ]

    func testEveryKnownServerSourceLineIsEnglishInEnglish() throws {
        let en = try lproj("en"), de = try lproj("de")
        for (layer, attribution, notice, english) in Self.productionLines {
            XCTAssertEqual(SourceSentence.layer(layer, attribution: attribution, notice: notice, bundle: en), english, layer.rawValue)
            let german = SourceSentence.layer(layer, attribution: attribution, notice: notice, bundle: de)
            XCTAssertTrue(german.contains("Datenbasis: "), "\(layer.rawValue): German stays German: \(german)")
        }
    }

    /// The Germany radar line on the sources page ("%1$@. %2$@. Precipitation values ...") comes from the radar manifest.
    func testRadarAttributionFromTheManifestIsEnglishInEnglish() throws {
        let en = try lproj("en")
        let value = RadarAttribution.localized(attribution: "Quelle: Deutscher Wetterdienst",
                                               notice: "Datenbasis: Deutscher Wetterdienst, Rasterdaten bildlich wiedergegeben", bundle: en)
        XCTAssertEqual(value.attribution, "Source: Deutscher Wetterdienst")
        XCTAssertEqual(value.modificationNotice, "Data source: Deutscher Wetterdienst, raster data shown as images")
    }

    /// Forest line: the notice starts a sentence of its own, so its capital letter is right (not "…(CC BY 4.0); Forest share").
    func testForestLineStartsTheNoticeAsANewSentence() throws {
        let forest = try XCTUnwrap(ForestInfo.bundled)
        let en = try XCTUnwrap(ModelLayerSources.lines(modelLayersAvailable: true, forest: forest, bundle: try lproj("en")).last).text
        XCTAssertTrue(en.hasPrefix("Optional forest cover: © ESA WorldCover project 2021"), en)
        XCTAssertTrue(en.hasSuffix("consortium (CC BY 4.0). Forest share averaged to about 550 m and rounded to 4 levels, own colouring."), en)
        let de = try XCTUnwrap(ModelLayerSources.lines(modelLayersAvailable: true, forest: forest, bundle: try lproj("de")).last).text
        XCTAssertTrue(de.hasSuffix("consortium (CC BY 4.0). Auf ca. 550 m gemittelter und in 4 Stufen gerundeter Waldanteil, eigene Färbung."), de)
        let icon = try XCTUnwrap(ModelLayerSources.lines(modelLayersAvailable: true, forest: nil, bundle: try lproj("en")).first).text
        XCTAssertTrue(icon.hasPrefix("Temperature, dew point and humidity maps"), icon)
    }

    /// Forest line: "Färbung" with umlaut in German, an English notice in English (the JSON holds the German original).
    func testForestNoticeIsSpelledRightInGermanAndEnglish() throws {
        let info = try XCTUnwrap(ForestInfo.bundled)
        XCTAssertEqual(info.localizedNotice(try lproj("de")), "Auf ca. 550 m gemittelter und in 4 Stufen gerundeter Waldanteil, eigene Färbung")
        XCTAssertEqual(info.localizedNotice(try lproj("en")), "Forest share averaged to about 550 m and rounded to 4 levels, own colouring")
        XCTAssertFalse(info.modificationNotice.contains("Faerbung"), info.modificationNotice)
    }
}
