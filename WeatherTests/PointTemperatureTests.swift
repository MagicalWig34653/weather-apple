import XCTest
@testable import Weather

/// Karte 953FF375: the focus point on the WMS temperature names the DWD value of the shown time and run.
final class PointTemperatureTests: XCTestCase {
    private func manifest(_ fixture: String) throws -> RadarLayerManifest {
        let bundle = Bundle(for: Self.self)
        let url = try XCTUnwrap(bundle.url(forResource: fixture, withExtension: "json", subdirectory: "Fixtures")
                                ?? bundle.url(forResource: fixture, withExtension: "json"))
        return try RadarLayerManifest.parse(Data(contentsOf: url), expected: .temperature,
                                            layersBaseURL: URL(string: "https://example.org/v1/layers/temperature/")!)
    }

    func testOnlyTheWmsTemperatureNamesAQueryLayer() throws {
        XCTAssertEqual(try manifest("layer-temperature-wms").pointQueryLayer?.hasPrefix("dwd:"), true)
        XCTAssertNil(try manifest("layer-temperature-d2").pointQueryLayer, "ICON-D2 reads from the image")
    }

    func testQueryCarriesPointTimeAndRunOfTheShownImage() throws {
        let run = try XCTUnwrap(PointTemperature.run(of: URL(string: "https://example.org/v1/layers/temperature/20261206T1800Z/20261206T2000Z.webp")!))
        XCTAssertEqual(run, DWDRequest.date("2026-12-06T18:00:00Z"))
        let url = PointTemperature.url(layer: "dwd:Icon-eu_reg00625_fd_gl_T", latitude: 52, longitude: 11,
                                       time: run.addingTimeInterval(7200), run: run)
        let items = Dictionary(uniqueKeysWithValues: (URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        XCTAssertEqual(url.host, "maps.dwd.de")
        XCTAssertEqual(items["QUERY_LAYERS"], "dwd:Icon-eu_reg00625_fd_gl_T")
        XCTAssertEqual(items["TIME"], "2026-12-06T20:00:00.000Z")
        XCTAssertEqual(items["DIM_REFERENCE_TIME"], "2026-12-06T18:00:00.000Z")
        XCTAssertEqual(items["BBOX"], "51.995,10.995,52.005,11.005")
    }

    /// Bodies as the DWD sent them on 7.12.2026.
    func testParsesValueAreaAndMissingTime() {
        let value = #"{"type":"FeatureCollection","features":[{"type":"Feature","properties":{"Temperature_height_level_above_ground":-1.28546142578125,"TIME":"2026-12-06T20:00:00Z"}}]}"#
        XCTAssertEqual(PointTemperature.parse(Data(value.utf8)), .value(-1.28546142578125))
        XCTAssertEqual(PointTemperature.parse(Data(#"{"type":"FeatureCollection","features":[]}"#.utf8)), .outside)
        let error = #"<?xml version="1.0"?><ServiceExceptionReport><ServiceException code="InvalidDimensionValue" locator="time"/></ServiceExceptionReport>"#
        XCTAssertEqual(PointTemperature.parse(Data(error.utf8)), .unavailableTime)
        XCTAssertEqual(PointTemperature.parse(Data("<html>".utf8)), .failed)
    }

    func testTextRoundsWithoutNegativeZero() {
        XCTAssertTrue(PointTemperature.text(.value(-0.2)).contains(" 0 °C"))
        XCTAssertFalse(PointTemperature.text(.value(-0.2)).contains("-0"))
    }
}
