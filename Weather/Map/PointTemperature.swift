import Foundation

/// Temperature at one point for the WMS-coloured temperature image (no native scale): the DWD answers the value itself
/// (GetFeatureInfo) for the layer, time and model run of the shown image. Nothing is guessed from colours (ADR 8.11.2026).
enum PointTemperature {
    enum Result: Equatable, Sendable {
        case value(Double)
        /// Outside the model area.
        case outside
        /// The DWD no longer (or not yet) has this time or run.
        case unavailableTime
        case failed
    }

    /// The point leaves the device: only to the DWD, like the place forecast (see the privacy text).
    static func url(layer: String, latitude: Double, longitude: Double, time: Date, run: Date?) -> URL {
        let box = [latitude - 0.005, longitude - 0.005, latitude + 0.005, longitude + 0.005].map { String($0) }.joined(separator: ",")
        var parameters = [
            "SERVICE": "WMS", "VERSION": "1.3.0", "REQUEST": "GetFeatureInfo", "LAYERS": layer, "QUERY_LAYERS": layer,
            "STYLES": "", "CRS": "EPSG:4326", "BBOX": box, "WIDTH": "3", "HEIGHT": "3", "I": "1", "J": "1",
            "FORMAT": "image/png", "INFO_FORMAT": "application/json", "TIME": DWDRequest.timestamp(time)
        ]
        if let run { parameters["DIM_REFERENCE_TIME"] = DWDRequest.timestamp(run) }
        var components = URLComponents(url: DWDRequest.endpoint, resolvingAgainstBaseURL: false)!
        components.queryItems = parameters.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        return components.url!
    }

    /// The DWD reports errors (unknown time or run) as XML with HTTP 200.
    static func parse(_ data: Data) -> Result {
        if String(decoding: data.prefix(600), as: UTF8.self).contains("InvalidDimensionValue") { return .unavailableTime }
        struct Collection: Decodable {
            struct Feature: Decodable { let properties: Properties }
            struct Properties: Decodable {
                let value: Double?
                enum CodingKeys: String, CodingKey { case value = "Temperature_height_level_above_ground" }
            }
            let features: [Feature]
        }
        guard let collection = try? JSONDecoder().decode(Collection.self, from: data) else { return .failed }
        guard let feature = collection.features.first else { return .outside }
        guard let value = feature.properties.value, (-90...60).contains(value) else { return .failed }
        return .value(value)
    }

    /// Model run of a slot image: its folder is the run id, e.g. `…/20261206T1800Z/20261206T1900Z.webp`.
    static func run(of slotURL: URL) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd'T'HHmm'Z'"
        return formatter.date(from: slotURL.deletingLastPathComponent().lastPathComponent)
    }

    static func text(_ result: Result) -> String {
        switch result {
        case .value(let value):
            return String(format: NSLocalizedString("TEMP_READOUT", value: "Etwa %@ (Modell)", comment: "Readout"), "\(Int(value.rounded())) °C")
        case .outside: return NSLocalizedString("TEMP_READOUT_NONE", value: "Kein Wert an dieser Stelle", comment: "Readout without value")
        case .unavailableTime: return NSLocalizedString("TEMP_READOUT_TIME", value: "Zu dieser Zeit kein Wert. Wähle eine neuere Zeit.", comment: "Readout")
        case .failed: return NSLocalizedString("TEMP_READOUT_FAILED", value: "Wert nicht geladen. Tippe noch einmal.", comment: "Readout")
        }
    }

    /// The DWD answers `InvalidDimensionValue` now and then for times it does have (observed on GetMap), so it is asked again.
    static func load(_ url: URL, attempts: Int = 3) async -> Result {
        #if DEBUG
        if RadarLayerStore.uiTestMode != nil {
            // UI tests pick the capsule state with UITEST_POINT; without it the point has a value.
            switch ProcessInfo.processInfo.environment["UITEST_POINT"] {
            case "loading": try? await Task.sleep(for: .seconds(600)); return .failed
            case "time": return .unavailableTime
            case "failed": return .failed
            default: return .value(3.4)
            }
        }
        #endif
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 10
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        var result = Result.failed
        for _ in 0..<attempts {
            guard !Task.isCancelled else { return .failed }
            guard let (data, response) = try? await session.data(from: url), (response as? HTTPURLResponse)?.statusCode == 200 else {
                result = .failed
                continue
            }
            result = parse(data)
            if result != .unavailableTime { return result }
        }
        return result
    }
}

extension RadarLayerManifest {
    /// DWD layer behind a WMS-coloured temperature image (the one its legend names); `nil` = no point query.
    var pointQueryLayer: String? {
        guard layer == .temperature, source == "wms", let url = legend?.url, url.host == "maps.dwd.de" else { return nil }
        return URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name.lowercased() == "layer" }?.value
    }
}
