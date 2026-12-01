import Foundation
import Observation

/// Map layers shown over the base map. Exactly one is active; `.radar` is the default and keeps its own
/// code path (cache backend with DWD fallback). All other layers exist only on the cache backend
/// (`/v1/layers/<id>/`) and have NO direct DWD fallback. `cloudmask` is shown as the "Sonne" layer: the app
/// combines the cloud mask with the computed sun position (`SunOverlay`).
enum RadarLayer: String, CaseIterable, Identifiable, Sendable {
    case radar, pressure, pressureEU = "pressure_eu", lightning, clouds, cloudmask
    /// Model fields of the 2 m air (ICON-EU via WMS or ICON-D2): temperature, dew point, relative humidity.
    /// Public ids; the server resolves them to its active source. Only offered once the backend reports them.
    case temperature, dewpoint, humidity
    /// Rain radar beyond Germany: Europe (EUMETNET OPERA composite, re-projected and coloured by the backend) and the
    /// world (NOAA RRQPE, estimated from satellite data, 60° S to 70° N). Both are backend layers without DWD fallback.
    case radarEU = "radar_eu", radarWorld = "radar_world"
    /// Visible channel (Germany grid): never chosen by the user, only refines the sun layer by day.
    case cloudmaskVis = "cloudmask_vis"

    var id: String { rawValue }

    /// Layers the user can choose (the cloud mask is the data basis of the sun layer). Europe is its own entry
    /// (no zoom automatism); `pressureEU` is only offered once the backend reports it (`isOfferedWhenUnavailable`).
    static let selectable: [RadarLayer] = [.radar, .radarEU, .radarWorld, .pressure, .pressureEU, .temperature, .dewpoint, .humidity, .lightning, .clouds, .cloudmask]
    /// Helper layers fetched with their parent layer, not chosen and not probed on their own.
    static let auxiliary: [RadarLayer] = [.cloudmaskVis]
    /// Layers fetched from the backend's `/v1/layers/<id>/` API.
    static let backendLayers: [RadarLayer] = [.radarEU, .radarWorld, .pressure, .pressureEU, .temperature, .dewpoint, .humidity, .lightning, .clouds, .cloudmask, .cloudmaskVis]

    /// `false` for layers newer than the first backend release: while the backend does not report them
    /// (404, not yet asked, unreachable) they are not shown in the menu at all instead of greyed out.
    var isOfferedWhenUnavailable: Bool { self != .pressureEU && self != .radarWorld && !isAirField }

    /// While active and without data, the rain map keeps the map and shows a notice instead of falling back to the
    /// Germany radar (world 19.11., Europe 19.11. on Lino's decision). The other layers keep their quiet fallback.
    var staysActiveWhenUnavailable: Bool { self == .radarWorld || self == .radarEU }

    /// Menu group "Regenebenen" (nested submenu): DWD Germany, OPERA Europe, NOAA world.
    static let rainLayers: [RadarLayer] = [.radar, .radarEU, .radarWorld]
    /// Menu structure (top to bottom): Regen > rainLayers, Luftdruck > pressureLayers, Feuchtigkeit > humidityLayers,
    /// then the single entries. Exactly one layer stays active (unchanged behaviour).
    static let pressureLayers: [RadarLayer] = [.pressure, .pressureEU]
    static let humidityLayers: [RadarLayer] = [.dewpoint, .humidity]
    static let singleMenuLayers: [RadarLayer] = [.temperature, .lightning, .clouds, .cloudmask]

    var isRain: Bool { Self.rainLayers.contains(self) }

    /// Entry text inside the rain submenu (the capsule keeps `title`).
    var menuTitle: String {
        switch self {
        case .radar: NSLocalizedString("LAYER_RADAR_DE_MENU", value: "Deutschland (DWD)", comment: "Layer menu entry")
        case .radarEU: NSLocalizedString("LAYER_RADAR_EU_MENU", value: "Europa (OPERA)", comment: "Layer menu entry")
        case .radarWorld: NSLocalizedString("LAYER_RADAR_WORLD_MENU", value: "Welt (NOAA)", comment: "Layer menu entry")
        case .pressure: NSLocalizedString("LAYER_PRESSURE_MENU", value: "Deutschland", comment: "Layer menu entry")
        case .pressureEU: NSLocalizedString("LAYER_PRESSURE_EU_MENU", value: "Europa", comment: "Layer menu entry")
        case .dewpoint: NSLocalizedString("LAYER_DEWPOINT_MENU", value: "Taupunkt", comment: "Layer menu entry")
        case .humidity: NSLocalizedString("LAYER_HUMIDITY_MENU", value: "Relativ", comment: "Layer menu entry")
        default: title
        }
    }

    /// 2 m model fields (temperature, dew point, relative humidity): hourly forecast, always shown as model values.
    var isAirField: Bool { self == .temperature || self == .dewpoint || self == .humidity }

    /// Layer that is drawn with the Europe extent (own bounds from its manifest).
    var isEurope: Bool { self == .pressureEU }

    var isBackendLayer: Bool { self != .radar }

    var title: String {
        switch self {
        case .radar: NSLocalizedString("LAYER_RADAR_TITLE", value: "Regenradar", comment: "Layer name or caption")
        case .radarEU: NSLocalizedString("LAYER_RADAR_EU_TITLE", value: "Regenradar Europa", comment: "Layer name or caption")
        case .radarWorld: NSLocalizedString("LAYER_RADAR_WORLD_TITLE", value: "Regenradar Welt", comment: "Layer name or caption")
        case .pressure: NSLocalizedString("LAYER_PRESSURE_TITLE", value: "Luftdruck", comment: "Layer name or caption")
        case .pressureEU: NSLocalizedString("LAYER_PRESSURE_EU_TITLE", value: "Luftdruck Europa", comment: "Layer name or caption")
        case .lightning: NSLocalizedString("LAYER_LIGHTNING_TITLE", value: "Blitze", comment: "Layer name or caption")
        case .clouds: NSLocalizedString("LAYER_CLOUDS_TITLE", value: "Wolken", comment: "Layer name or caption")
        case .cloudmask: NSLocalizedString("LAYER_SUN_TITLE", value: "Sonne", comment: "Layer name or caption")
        case .cloudmaskVis: NSLocalizedString("LAYER_SUN_VIS_TITLE", value: "Sonne (sichtbarer Kanal)", comment: "Layer name or caption")
        case .temperature: NSLocalizedString("LAYER_TEMPERATURE_TITLE", value: "Temperatur", comment: "Layer name or caption")
        case .dewpoint: NSLocalizedString("LAYER_DEWPOINT_TITLE", value: "Feuchte (Taupunkt)", comment: "Layer name or caption")
        case .humidity: NSLocalizedString("LAYER_HUMIDITY_TITLE", value: "Feuchte (relativ)", comment: "Layer name or caption")
        }
    }

    /// VoiceOver name.
    var spokenName: String {
        switch self {
        case .radar: NSLocalizedString("LAYER_RADAR_SPOKEN", value: "Regenradar", comment: "Layer name or caption")
        case .radarEU: NSLocalizedString("LAYER_RADAR_EU_SPOKEN", value: "Regenradar Europa, OPERA", comment: "Layer name or caption")
        case .radarWorld: NSLocalizedString("LAYER_RADAR_WORLD_SPOKEN", value: "Regenradar Welt, aus Satellitendaten geschätzt, ungenauer", comment: "Layer name or caption")
        case .pressure: NSLocalizedString("LAYER_PRESSURE_SPOKEN", value: "Luftdruck, Isobaren", comment: "Layer name or caption")
        case .pressureEU: NSLocalizedString("LAYER_PRESSURE_EU_SPOKEN", value: "Luftdruck Europa, Isobaren", comment: "Layer name or caption")
        case .lightning: NSLocalizedString("LAYER_LIGHTNING_SPOKEN", value: "Blitze", comment: "Layer name or caption")
        case .clouds: NSLocalizedString("LAYER_CLOUDS_SPOKEN", value: "Wolken, Satellitenbild", comment: "Layer name or caption")
        case .cloudmask, .cloudmaskVis: NSLocalizedString("LAYER_SUN_SPOKEN", value: "Sonne, Rückblick aus Satellit und Sonnenstand", comment: "Layer name or caption")
        case .temperature: NSLocalizedString("LAYER_TEMPERATURE_SPOKEN", value: "Temperatur 2 Meter über Grund, Modellwert", comment: "Layer name or caption")
        case .dewpoint: NSLocalizedString("LAYER_DEWPOINT_SPOKEN", value: "Feuchte als Taupunkt 2 Meter über Grund, Modellwert", comment: "Layer name or caption")
        case .humidity: NSLocalizedString("LAYER_HUMIDITY_SPOKEN", value: "Relative Feuchte 2 Meter über Grund, Modellwert", comment: "Layer name or caption")
        }
    }

    var symbolName: String {
        switch self {
        case .radar: "cloud.rain"
        case .radarEU: "globe.europe.africa"
        case .radarWorld: "globe"
        case .pressure, .pressureEU: "gauge.with.dots.needle.33percent"
        case .lightning: "bolt.fill"
        case .clouds: "cloud"
        case .cloudmask, .cloudmaskVis: "sun.max"
        case .temperature: "thermometer.medium"
        case .dewpoint, .humidity: "humidity"
        }
    }

    /// VoiceOver label of the time slider.
    var timeAxisLabel: String {
        isRain ? NSLocalizedString("LAYER_TIME_AXIS_RADAR", value: "Radarzeitpunkt", comment: "Layer name or caption")
            : String(format: NSLocalizedString("LAYER_TIME_AXIS", value: "Zeitpunkt %@", comment: "Layer name or caption"), title)
    }

    /// Own time grid per layer (minutes); only documentation/tests, the real step comes from the manifest.
    var nominalStepMinutes: Int {
        switch self {
        case .radar, .radarEU, .lightning: 5
        case .radarWorld: 10
        case .clouds, .cloudmaskVis: 10
        case .cloudmask: 15
        case .pressure, .pressureEU, .temperature, .dewpoint, .humidity: 60
        }
    }

    /// Re-check interval of `latest.json` for the visible, active layer (ETag, 304 is cheap).
    var pollInterval: TimeInterval {
        switch self {
        case .radar, .radarEU, .lightning: 60
        case .radarWorld: 120
        case .clouds, .cloudmask, .cloudmaskVis: 120
        case .pressure, .pressureEU, .temperature, .dewpoint, .humidity: 300
        }
    }

    /// Observation layers: newest slot must not be older than this. A stale "now" would pass for current weather.
    var maximumObservationAge: TimeInterval {
        switch self {
        case .lightning: 30 * 60
        case .radarEU: 30 * 60
        case .radarWorld: 60 * 60
        case .clouds, .cloudmask, .cloudmaskVis: 2 * 3600
        case .pressure, .pressureEU, .radar, .temperature, .dewpoint, .humidity: 0
        }
    }

    /// Forecast layer (pressure): run reference must not be older than this.
    static let maximumForecastRunAge: TimeInterval = 18 * 3600

    /// Most slots prefetched around the selected one (`nil` = the catalogue, but never more than
    /// `RadarBackendPolicy.maximumPrefetchSlots`: a 72 h manifest has 865 slots). Cloud images are
    /// hundreds of KB each, so only a smaller window is preloaded.
    var prefetchSlotLimit: Int? {
        switch self {
        case .clouds, .cloudmask: 19
        // Europe isobars are transparent lossless images, but decode to 17.8 MB each: only a window is preloaded.
        case .pressureEU: 13
        case .radarEU, .radarWorld: 25
        // Hourly +48 h fields (49 images): only a window around the selected slot is preloaded.
        case .temperature, .dewpoint, .humidity: 13
        default: nil
        }
    }

    /// Map overlay opacity. Cloud images are opaque RGB, isobars and lightning are transparent PNG-like.
    var overlayOpacity: Double {
        switch self {
        case .radar, .radarEU: 0.72
        case .radarWorld: 0.65
        case .clouds: 0.8
        case .cloudmask: 0.85
        case .pressure, .pressureEU, .lightning, .cloudmaskVis: 0.9
        // Coloured field over the base map: lets the map show through.
        case .temperature, .dewpoint, .humidity: 0.8
        }
    }

    /// Caption below the slider time.
    func frameCaption(isForecast: Bool) -> String {
        switch self {
        case .cloudmask: NSLocalizedString("LAYER_CAPTION_LOOKBACK", value: "Rückblick", comment: "Layer name or caption")
        case .radar, .radarEU, .lightning, .clouds:
            isForecast ? NSLocalizedString("LAYER_CAPTION_FORECAST", value: "Vorhersage", comment: "Layer name or caption") : NSLocalizedString("LAYER_CAPTION_MEASUREMENT", value: "Messung", comment: "Layer name or caption")
        case .pressure, .pressureEU:
            isForecast ? NSLocalizedString("LAYER_CAPTION_FORECAST", value: "Vorhersage", comment: "Layer name or caption") : NSLocalizedString("LAYER_CAPTION_MODEL", value: "Modell", comment: "Layer name or caption")
        case .cloudmaskVis: NSLocalizedString("LAYER_CAPTION_LOOKBACK", value: "Rückblick", comment: "Layer name or caption")
        // Satellite estimate: never called a measurement.
        case .radarWorld: NSLocalizedString("LAYER_CAPTION_ESTIMATE", value: "Schätzung", comment: "Layer name or caption")
        // Never a measurement: "Modell" for the analysis slot, "Modellvorhersage" for later slots.
        case .temperature, .dewpoint, .humidity:
            isForecast ? NSLocalizedString("LAYER_CAPTION_MODEL_FORECAST", value: "Modellvorhersage", comment: "Layer name or caption")
                : NSLocalizedString("LAYER_CAPTION_MODEL", value: "Modell", comment: "Layer name or caption")
        }
    }

    var backendPathComponent: String { rawValue }

    /// Satellite layers of EUMETSAT (Meteosat); their credit under the slider is the manifest line with the year.
    var isEUMETSATSatellite: Bool {
        switch self {
        case .clouds, .cloudmask, .cloudmaskVis: true
        default: false
        }
    }

    /// Short credit on the map (licence-relevant name stays visible, the full text is in the information screen).
    /// The EUMETSAT layers show the manifest line instead (`displayShortAttribution`); this is only the fallback name.
    var shortAttribution: String {
        switch self {
        case .radar, .pressure, .pressureEU, .lightning, .temperature, .dewpoint, .humidity: "\u{00A9} DWD"
        case .radarEU: "\u{00A9} EUMETNET"
        case .radarWorld: "NOAA"
        case .clouds, .cloudmask, .cloudmaskVis: "\u{00A9} EUMETSAT"
        }
    }
}

enum LayerAvailability: Equatable, Sendable {
    /// Not asked yet.
    case unknown
    case available
    /// `404`: the operator did not enable the layer (`LAYERS`) or nothing is published yet.
    case notPublished
    /// Network error or server error; may work later.
    case unreachable
    /// Unreadable or unsupported manifest.
    case invalid
    /// Manifest is valid but its data is too old to be shown as current.
    case stale

    /// Offered in the picker. `404`/invalid/stale layers are greyed out; unknown and unreachable can be tried.
    var isSelectable: Bool {
        switch self {
        case .unknown, .available, .unreachable: true
        case .notPublished, .invalid, .stale: false
        }
    }

    var hint: String? {
        switch self {
        case .unknown, .available: nil
        case .notPublished: NSLocalizedString("LAYER_STATE_UNAVAILABLE", value: "nicht verfügbar", comment: "Layer state")
        case .unreachable: NSLocalizedString("LAYER_STATE_UNREACHABLE", value: "nicht erreichbar", comment: "Layer state")
        case .invalid: NSLocalizedString("LAYER_STATE_UNREADABLE", value: "nicht lesbar", comment: "Layer state")
        case .stale: NSLocalizedString("LAYER_STATE_STALE", value: "nicht aktuell", comment: "Layer state")
        }
    }
}

// MARK: - Manifest

struct RadarLayerLegendRef: Equatable, Sendable {
    let url: URL
    let width: Int
    let height: Int
    /// Legend images are only loaded from the sources the backend names (DWD, EUMETView), over https.
    static let allowedHosts: Set<String> = ["maps.dwd.de", "view.eumetsat.int"]
}

/// `/v1/layers/<layer>/latest.json` (schema 1): own slot catalogue, time grid and sources per layer.
/// The slot images are served exactly like radar images, so the whole-image overlay is reused through
/// `backend` (a `RadarManifest` with the layer's slots, kind `observation` mapped to `.analysis`).
struct RadarLayerManifest: Equatable, Sendable {
    enum Kind: String, Sendable { case forecast, observation }

    let layer: RadarLayer
    let title: String
    let kind: Kind
    let run: String
    let referenceTime: Date
    let generatedAt: Date
    let stepMinutes: Int
    let forecastHorizonMinutes: Int?
    let historyHours: Int?
    let legend: RadarLayerLegendRef?
    /// Data source of the 2 m fields (`wms` or `icon_d2`); `nil` for the other layers.
    let source: String?
    /// Colour scale id (`t2m-d2-v1` …) when the server colours the image itself; `nil` with a DWD legend image.
    let scale: String?
    let backend: RadarManifest

    var attribution: String { backend.attribution }
    var modificationNotice: String { backend.modificationNotice }
    var sourceLine: String { SourceSentence.layer(layer, attribution: attribution, notice: modificationNotice) }
    var slots: [RadarManifest.Slot] { backend.slots }
    var radarAttribution: RadarAttribution { RadarAttribution(attribution: attribution, modificationNotice: modificationNotice) }

    /// 72 hours at 5 minutes are 865 times (plus the forecast part of a model layer): room for that, nothing more.
    static let maximumSlots = 1000
    /// Past valid times of a model layer (`past_slots`): hourly, at most 72 hours; more is not plausible.
    static let maximumPastSlots = 500

    /// Observation: newest slot not older than the layer's limit. Forecast: run young enough and not exhausted.
    func isFresh(at now: Date) -> Bool {
        guard generatedAt.timeIntervalSince(now) <= 60, let first = slots.first?.time, let last = slots.last?.time else { return false }
        switch kind {
        case .observation:
            return last.timeIntervalSince(now) <= 60 && now.timeIntervalSince(last) <= layer.maximumObservationAge
        case .forecast:
            return referenceTime.timeIntervalSince(now) <= 60
                && now.timeIntervalSince(referenceTime) <= RadarLayer.maximumForecastRunAge
                && last >= now && first <= last
        }
    }

    /// The "now" marker of this layer's own time axis: the newest slot for observations, the slot of the
    /// current hour (latest slot not after `now`) for the forecast layer.
    func nowSlotTime(at now: Date) -> Date {
        let times = slots.map(\.time)
        switch kind {
        case .observation:
            return times.last(where: { $0 <= referenceTime }) ?? times.last ?? referenceTime
        case .forecast:
            return times.last(where: { $0 <= now }) ?? times.first ?? referenceTime
        }
    }

    /// Hours of past the server reports for this layer (`history.hours`, else `history_hours`, else the span actually present).
    var offeredHistoryHours: Int? {
        if let hours = backend.history?.hours { return hours }
        if let hours = historyHours { return hours }
        guard let first = slots.first?.time else { return nil }
        return max(0, Int(referenceTime.timeIntervalSince(first) / 3600))
    }

    /// The timeline with the past cut to the user's choice (`pastHours`, the same for every layer); `nil` shows all slots.
    /// The backend copy used by the overlay and the prefetch is cut the same way, so nothing outside the slider is loaded.
    func timeline(at now: Date, pastHours: Int?) -> RadarTimeline {
        let reference = nowSlotTime(at: now)
        guard let pastHours else { return timeline(at: now) }
        let start = reference.addingTimeInterval(-Double(pastHours) * 3600)
        let cut = backend.cut(from: start)
        guard !cut.slots.isEmpty else { return timeline(at: now) }
        let dates = cut.slots.map(\.time)
        return RadarTimeline(referenceTime: reference, dates: dates, backend: cut,
                             gaps: RadarTimelineGaps(dates: dates, stepMinutes: stepMinutes, history: backend.history, windowStart: start))
    }

    func timeline(at now: Date) -> RadarTimeline {
        let dates = slots.map(\.time)
        return RadarTimeline(referenceTime: nowSlotTime(at: now), dates: dates, backend: backend,
                             gaps: RadarTimelineGaps(dates: dates, stepMinutes: stepMinutes, history: backend.history))
    }

    /// The backend's `history` block (hours, oldest, gaps); `nil` when absent or malformed.
    var historyInfo: RadarHistoryInfo? { backend.history }

    // MARK: Parsing

    private struct SchemaProbe: Decodable { let schema: Int }
    private struct Raw: Decodable {
        struct RawSlot: Decodable { let time: String, kind: String, path: String }
        struct RawLegend: Decodable { let url: String, width: Int, height: Int }
        let schema: Int, layer: String, title: String, kind: String, run: String
        let referenceTime: String, generatedAt: String
        let stepMinutes: Int
        let forecastHorizonMinutes: Int?, historyHours: Int?
        let image: RadarImageInfo
        let slots: [RawSlot]
        let attribution: String, modificationNotice: String
        let legend: RawLegend?
        let source: String?, scale: String?
    }
    /// `past_slots` of the model layers, decoded on its own: a broken list must not make the layer unusable.
    private struct PastProbe: Decodable {
        struct Item: Decodable { let time: String, kind: String, path: String }
        let pastSlots: [Item]?
    }

    /// Optional short ids only: empty, over-long or odd strings count as absent (never shown, never guessed).
    private static func cleaned(_ value: String?) -> String? {
        guard let value, (1...32).contains(value.count),
              value.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }) else { return nil }
        return value
    }

    /// Past valid times (`past_slots`) of a model layer, ascending and strictly before the latest run's first slot;
    /// `nil` when absent or when anything in it is unusable (then the layer shows the latest run alone).
    private static func pastSlots(from data: Data, layersBaseURL: URL, latest: [RadarManifest.Slot]) -> [RadarManifest.Slot]? {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let items = (try? decoder.decode(PastProbe.self, from: data))?.pastSlots, !items.isEmpty,
              items.count <= maximumPastSlots, let firstLatest = latest.first?.time else { return nil }
        var result: [RadarManifest.Slot] = []
        for item in items {
            guard let time = DWDRequest.date(item.time), RadarManifest.isSafe(path: item.path),
                  let kind = RadarManifest.Kind(rawValue: item.kind),
                  let url = URL(string: item.path, relativeTo: layersBaseURL)?.absoluteURL,
                  url.host == layersBaseURL.host, url.scheme == layersBaseURL.scheme,
                  url.path.hasPrefix(layersBaseURL.path) else { return nil }
            if let last = result.last, time <= last.time { return nil }
            if time > firstLatest { return nil }
            if time == firstLatest { continue }   // the latest run wins at the same time
            result.append(RadarManifest.Slot(time: time, kind: kind, path: item.path, url: url))
        }
        return result.isEmpty ? nil : result
    }

    /// `layersBaseURL` is `…/v1/layers/<layer>/`; slot URLs must stay below it on the same origin.
    static func parse(_ data: Data, expected: RadarLayer, layersBaseURL: URL) throws -> RadarLayerManifest {
        guard !data.isEmpty, data.count <= RadarBackendConfig.maximumManifestBytes else { throw RadarBackendError.invalid }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let probe: SchemaProbe
        do { probe = try decoder.decode(SchemaProbe.self, from: data) } catch { throw RadarBackendError.invalid }
        guard probe.schema == 1 else { throw RadarBackendError.unsupportedSchema(probe.schema) }
        let raw: Raw
        do { raw = try decoder.decode(Raw.self, from: data) } catch { throw RadarBackendError.invalid }

        guard raw.layer == expected.rawValue, let kind = Kind(rawValue: raw.kind),
              RadarManifest.isRunID(raw.run),
              let reference = DWDRequest.date(raw.referenceTime), let generated = DWDRequest.date(raw.generatedAt),
              (1...180).contains(raw.stepMinutes),
              let bounds = raw.image.validatedBounds,
              !raw.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !raw.attribution.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !raw.modificationNotice.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              (1...maximumSlots).contains(raw.slots.count) else { throw RadarBackendError.invalid }

        var slots: [RadarManifest.Slot] = []
        for item in raw.slots {
            guard let time = DWDRequest.date(item.time), RadarManifest.isSafe(path: item.path),
                  let url = URL(string: item.path, relativeTo: layersBaseURL)?.absoluteURL,
                  url.host == layersBaseURL.host, url.scheme == layersBaseURL.scheme,
                  url.path.hasPrefix(layersBaseURL.path) else { throw RadarBackendError.invalid }
            let slotKind: RadarManifest.Kind
            switch (kind, item.kind) {
            case (.observation, "observation"): slotKind = .analysis
            case (.forecast, "analysis"): slotKind = .analysis
            case (.forecast, "forecast"): slotKind = .forecast
            default: throw RadarBackendError.invalid
            }
            if let last = slots.last, time <= last.time { throw RadarBackendError.invalid }
            slots.append(RadarManifest.Slot(time: time, kind: slotKind, path: item.path, url: url))
        }

        // Model layers (kind forecast): the past valid times come first, the latest run follows. Any unusable entry drops
        // the whole list (honest fallback to the latest run alone). A past time that the latest run also covers loses.
        if kind == .forecast, let past = pastSlots(from: data, layersBaseURL: layersBaseURL, latest: slots) {
            slots = past + slots
        }

        var legend: RadarLayerLegendRef?
        if let rawLegend = raw.legend {
            // A malformed legend reference only drops the legend; the layer itself stays usable.
            if let url = URL(string: rawLegend.url), url.scheme == "https",
               let host = url.host, RadarLayerLegendRef.allowedHosts.contains(host),
               (1...2000).contains(rawLegend.width), (1...2000).contains(rawLegend.height) {
                legend = RadarLayerLegendRef(url: url, width: rawLegend.width, height: rawLegend.height)
            }
        }

        let backend = RadarManifest(run: raw.run, referenceTime: reference, generatedAt: generated,
                                    stepMinutes: raw.stepMinutes, imageWidth: raw.image.width,
                                    imageHeight: raw.image.height, bounds: bounds, slots: slots,
                                    attribution: raw.attribution, modificationNotice: raw.modificationNotice,
                                    history: RadarHistoryInfo.parse(manifestData: data))
        return RadarLayerManifest(layer: expected, title: raw.title, kind: kind, run: raw.run, referenceTime: reference,
                                  generatedAt: generated, stepMinutes: raw.stepMinutes,
                                  forecastHorizonMinutes: raw.forecastHorizonMinutes, historyHours: raw.historyHours,
                                  legend: legend,
                                  source: Self.cleaned(raw.source), scale: Self.cleaned(raw.scale), backend: backend)
    }
}

extension RadarBackendConfig {
    /// `…/v1/radar/` -> `…/v1/layers/<layer>/` (also for a Debug `-radar-backend-url` override).
    static func layersBaseURL(for layer: RadarLayer, radarBaseURL: URL = RadarBackendConfig.baseURL()) -> URL {
        var root = radarBaseURL
        if root.lastPathComponent == "radar" { root.deleteLastPathComponent() }
        return root.appendingPathComponent("layers", isDirectory: true)
            .appendingPathComponent(layer.backendPathComponent, isDirectory: true)
    }
}

// MARK: - Client

actor RadarLayerClient {
    enum Outcome: Equatable, Sendable {
        case fresh(RadarLayerManifest)
        /// `404`: layer not enabled or nothing published. Not an error for the user.
        case notPublished
        case unreachable
        case invalid
        case stale
        /// The fetch was cancelled (layer switch, task or scene change): says nothing about the server, changes no state.
        case cancelled
    }

    private struct Cached { var etag: String?; var manifest: RadarLayerManifest }

    let radarBaseURL: URL
    private let transport: RadarBackendClient.Transport
    private let clock: @Sendable () -> Date
    private var cache: [RadarLayer: Cached] = [:]

    init(radarBaseURL: URL = RadarBackendConfig.baseURL(), transport: RadarBackendClient.Transport? = nil,
         clock: @escaping @Sendable () -> Date = { Date() }) {
        self.radarBaseURL = radarBaseURL
        self.transport = transport ?? RadarBackendClient.makeTransport()
        self.clock = clock
    }

    private static func isCancellation(_ error: Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled || Task.isCancelled
    }

    func latest(_ layer: RadarLayer) async -> Outcome {
        guard layer.isBackendLayer else { return .invalid }
        let base = RadarBackendConfig.layersBaseURL(for: layer, radarBaseURL: radarBaseURL)
        var request = URLRequest(url: base.appendingPathComponent("latest.json"),
                                 cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 6)
        request.httpShouldHandleCookies = false
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(AppLanguage.code, forHTTPHeaderField: "Accept-Language")
        if let etag = cache[layer]?.etag { request.setValue(etag, forHTTPHeaderField: "If-None-Match") }
        let data: Data, response: HTTPURLResponse
        do { (data, response) = try await transport(request) } catch {
            if Self.isCancellation(error) { return .cancelled }
            return .unreachable
        }
        let manifest: RadarLayerManifest
        switch response.statusCode {
        case 304:
            guard let cached = cache[layer] else { return .invalid }
            manifest = cached.manifest
        case 200:
            do { manifest = try RadarLayerManifest.parse(data, expected: layer, layersBaseURL: base) }
            catch { return .invalid }
            cache[layer] = Cached(etag: response.value(forHTTPHeaderField: "ETag"), manifest: manifest)
        case 404:
            cache[layer] = nil
            return .notPublished
        default:
            return .unreachable
        }
        return manifest.isFresh(at: clock()) ? .fresh(manifest) : .stale
    }
}

// MARK: - State

/// What the app knows about one layer.
struct LayerSnapshot: Equatable {
    var availability: LayerAvailability = .unknown
    var manifest: RadarLayerManifest?
    var timeline: RadarTimeline?
    var selectedFrame = 0
}

extension RadarTimeline: Equatable {
    static func == (lhs: RadarTimeline, rhs: RadarTimeline) -> Bool {
        lhs.referenceTime == rhs.referenceTime && lhs.dates == rhs.dates && lhs.backend == rhs.backend && lhs.gaps == rhs.gaps
    }
}

/// Layer choice and per-layer manifests. Exactly one layer is active; selecting a layer never changes
/// the radar timeline or its fallback logic.
@MainActor @Observable
final class RadarLayerStore {
    private(set) var active: RadarLayer = .radar
    private(set) var snapshots: [RadarLayer: LayerSnapshot] = [:]
    private(set) var loading: Set<RadarLayer> = []
    /// The user's chosen maximum past (hours), the same setting for every layer (`nil`: never chosen).
    /// `nil` = no choice: every layer shows what its own server window offers.
    private(set) var pastHours: Int? = nil
    /// Changes the setting for every layer: the timelines are cut again; each layer keeps the instant it shows when that
    /// instant is still inside the window, else it goes to its oldest slot.
    func setPastHours(_ hours: Int?) {
        guard hours != pastHours else { return }
        pastHours = hours
        for layer in Array(snapshots.keys) { reapply(layer) }
    }
    /// Hours of past the layer's own server data offers; `nil` while nothing is loaded (never guessed).
    func offeredHistoryHours(_ layer: RadarLayer) -> Int? { snapshot(layer).manifest?.offeredHistoryHours }

    /// The instant each layer's timeline was last built for (a change of the setting rebuilds it for the same instant).
    @ObservationIgnored private var appliedAt: [RadarLayer: Date] = [:]

    private func reapply(_ layer: RadarLayer) {
        guard var value = snapshots[layer], let manifest = value.manifest else { return }
        let timeline = manifest.timeline(at: appliedAt[layer] ?? clock(), pastHours: pastHours)
        let previousDate = value.timeline.flatMap { $0.dates.indices.contains(value.selectedFrame) ? $0.dates[value.selectedFrame] : nil }
        value.selectedFrame = RadarTimelineSelection.index(
            previous: previousDate, previousReference: value.timeline?.referenceTime,
            dates: timeline.dates, reference: timeline.referenceTime)
        value.timeline = timeline
        snapshots[layer] = value
    }

    @ObservationIgnored private let client: RadarLayerClient
    @ObservationIgnored private let clock: () -> Date
    @ObservationIgnored private var lastProbe = Date.distantPast
    /// Minimum distance between two availability probes of all layers.
    static let probeInterval: TimeInterval = 300

    init(radarBaseURL: URL = RadarBackendConfig.baseURL(), client: RadarLayerClient? = nil,
         clock: @escaping () -> Date = { Date() }) {
        self.client = client ?? RadarLayerClient(radarBaseURL: radarBaseURL)
        self.clock = clock
    }

    func snapshot(_ layer: RadarLayer) -> LayerSnapshot { snapshots[layer] ?? LayerSnapshot() }
    func availability(_ layer: RadarLayer) -> LayerAvailability {
        layer == .radar ? .available : snapshot(layer).availability
    }
    func isSelectable(_ layer: RadarLayer) -> Bool { availability(layer).isSelectable }
    /// Shown in the layer menu: everything selectable; newer layers (Europe) only after the backend reported them.
    func isOffered(_ layer: RadarLayer) -> Bool {
        layer.isOfferedWhenUnavailable || availability(layer) == .available
    }
    var offeredLayers: [RadarLayer] { RadarLayer.selectable.filter(isOffered) }

    /// Entry of the rain submenu. A layer the backend does not report yet (world) stays visible as "soon", disabled.
    struct RainMenuEntry: Equatable {
        let layer: RadarLayer
        var isSoon: Bool
    }
    var rainMenuEntries: [RainMenuEntry] {
        // The active world map that lost its data stays a normal entry (checkmark plus state), not "soon".
        RadarLayer.rainLayers.map { RainMenuEntry(layer: $0, isSoon: !isOffered($0) && active != $0) }
    }
    /// The offered members of a menu group (an empty result hides the group).
    func offered(_ group: [RadarLayer]) -> [RadarLayer] { group.filter(isOffered) }

    /// Manifest of the visible-channel helper layer for the sun layer, only when it is fresh and has the same
    /// extent as the cloud mask (else `nil`: the sun layer uses the mask alone).
    var sunVisibleManifest: RadarLayerManifest? {
        let vis = snapshot(.cloudmaskVis)
        guard vis.availability == .available, let manifest = vis.manifest,
              let mask = snapshot(.cloudmask).manifest, manifest.backend.bounds == mask.backend.bounds,
              manifest.backend.imageWidth == mask.backend.imageWidth,
              manifest.backend.imageHeight == mask.backend.imageHeight else { return nil }
        return manifest
    }
    var isLoading: Bool { loading.contains(active) }

    var activeTimeline: RadarTimeline? { active == .radar ? nil : snapshot(active).timeline }
    var activeManifest: RadarLayerManifest? { active == .radar ? nil : snapshot(active).manifest }

    /// Chooses a layer. Unavailable layers (404, invalid, stale) are refused; the data is loaded right away.
    @discardableResult
    func select(_ layer: RadarLayer) -> Bool {
        guard RadarLayer.selectable.contains(layer), isSelectable(layer), isOffered(layer) else { return false }
        active = layer
        if layer.isBackendLayer { Task { await refresh(layer) } }
        return true
    }

    func setFrame(_ index: Int, for layer: RadarLayer) {
        guard layer.isBackendLayer, var value = snapshots[layer], let count = value.timeline?.dates.count,
              (0..<count).contains(index), value.selectedFrame != index else { return }
        value.selectedFrame = index
        snapshots[layer] = value
    }

    /// Loads `latest.json` of one layer and updates its state. A layer that turns out to be unavailable
    /// while active silently hands the map back to the radar (no error banner for `404`).
    func refresh(_ layer: RadarLayer) async {
        guard layer.isBackendLayer, !loading.contains(layer) else { return }
        loading.insert(layer)
        let outcome = await client.latest(layer)
        loading.remove(layer)
        if outcome == .cancelled { return }   // not a server answer: state and notes stay as they are
        apply(outcome, to: layer, now: clock())
        // The sun layer's visible-channel helper follows its parent; a 404 there is silent (mask only).
        if layer == .cloudmask, availability(.cloudmask) == .available { await refresh(.cloudmaskVis) }
    }

    func apply(_ outcome: RadarLayerClient.Outcome, to layer: RadarLayer, now: Date) {
        var value = snapshots[layer] ?? LayerSnapshot()
        switch outcome {
        case .cancelled:
            return
        case .fresh(let manifest):
            let timeline = manifest.timeline(at: now, pastHours: pastHours)
            appliedAt[layer] = now
            if value.manifest != manifest || value.timeline != timeline {
                let previousDate = value.timeline.flatMap { $0.dates.indices.contains(value.selectedFrame) ? $0.dates[value.selectedFrame] : nil }
                value.selectedFrame = RadarTimelineSelection.index(
                    previous: previousDate, previousReference: value.timeline?.referenceTime,
                    dates: timeline.dates, reference: timeline.referenceTime)
                value.manifest = manifest
                value.timeline = timeline
            }
            value.availability = .available
        case .notPublished, .invalid, .stale:
            value.availability = outcome == .notPublished ? .notPublished : outcome == .invalid ? .invalid : .stale
            value.manifest = nil
            value.timeline = nil
            value.selectedFrame = 0
        case .unreachable:
            // Keep still-fresh data over a short outage; otherwise there is nothing honest to show.
            if let manifest = value.manifest, manifest.isFresh(at: now) {
                value.availability = .available
            } else {
                value.availability = .unreachable
                value.manifest = nil
                value.timeline = nil
                value.selectedFrame = 0
            }
        }
        if snapshots[layer] != value { snapshots[layer] = value }
        // The world and Europe rain maps stay chosen and say why they show nothing (`RainLayerNotice`): a silent switch to
        // the DWD radar would pass another source off as the chosen one. The other layers keep their quiet fallback.
        if active == layer, !value.availability.isSelectable, !layer.staysActiveWhenUnavailable { active = .radar }
    }

    /// Asks all optional layers once whether they exist (404 -> greyed out). Throttled; with
    /// `restricted` (Low Power / Low Data) only the active layer is refreshed.
    func probeAll(force: Bool = false, restricted: Bool = false) async {
        let now = clock()
        guard force || now.timeIntervalSince(lastProbe) >= Self.probeInterval else { return }
        lastProbe = now
        // The visible-channel helper is refreshed together with the cloud mask (`refresh`), not probed on its own.
        let targets = restricted ? [active].filter(\.isBackendLayer) : RadarLayer.selectable.filter(\.isBackendLayer)
        let tasks = targets.map { layer in Task { await self.refresh(layer) } }
        for task in tasks { await task.value }
    }

    /// Visible-app poll for the active backend layer; returns when the layer changes or the task is cancelled.
    func runPolling(for layer: RadarLayer, restricted: @escaping () -> Bool = { false },
                    sleep: (TimeInterval) async throws -> Void = { try await Task.sleep(for: .seconds($0)) }) async {
        guard layer.isBackendLayer else { return }
        while !Task.isCancelled, active == layer {
            await refresh(layer)
            do { try await sleep(layer.pollInterval * (restricted() ? 2 : 1)) } catch { return }
        }
    }
}

// MARK: - Display state (active layer or radar)

extension WeatherStore {
    var activeLayer: RadarLayer { layers.active }

    /// Timeline shown on the map and the slider: the radar's, or the active layer's own.
    var displayTimeline: RadarTimeline? { layers.active == .radar ? timeline : layers.activeTimeline }

    var displayFrameIndex: Int {
        get { layers.active == .radar ? selectedFrame : layers.snapshot(layers.active).selectedFrame }
        set {
            if layers.active == .radar { selectedFrame = newValue } else { layers.setFrame(newValue, for: layers.active) }
        }
    }

    var displayFrameDate: Date? {
        guard let timeline = displayTimeline, timeline.dates.indices.contains(displayFrameIndex) else { return nil }
        return timeline.dates[displayFrameIndex]
    }

    var displayFrameReference: Date? {
        guard let timeline = displayTimeline, let date = displayFrameDate else { return nil }
        return min(date, timeline.referenceTime)
    }

    var displayIsForecastFrame: Bool {
        guard let date = displayFrameDate, let timeline = displayTimeline else { return false }
        return date > timeline.referenceTime
    }

    /// Short credit line of the active layer under the map; `nil` while there is no data to credit.
    var displayShortAttribution: String? {
        if layers.active == .radar {
            guard timeline != nil else { return nil }
            return layers.active.shortAttribution
                + (historyStatus == .unavailable && radarSource == .cache
                   ? NSLocalizedString("RADAR_HISTORY_UNAVAILABLE_SUFFIX", value: " · Historie nicht verfügbar", comment: "Source line suffix") : "")
        }
        guard let manifest = layers.activeManifest else { return nil }
        // EUMETSAT Data Policy Art. 6.3: the credit under the slider is the server's line with the year of publication.
        if layers.active.isEUMETSATSatellite { return manifest.attribution }
        return layers.active.shortAttribution
    }
}
