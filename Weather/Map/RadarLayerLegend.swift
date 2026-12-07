import ImageIO
import SwiftUI

/// Legend content per layer. Radar keeps its fixed colour scale (`RadarLegendPanel`); the others are
/// notes (pressure, clouds) or the legend image the manifest points to (lightning).
enum RadarLayerLegendText {
    static func hint(for layer: RadarLayer) -> String {
        switch layer {
        case .radar: NSLocalizedString("LEGEND_RADAR_HINT", value: "Niederschlag in Millimeter pro Stunde.", comment: "Legend hint")
        case .radarEU: NSLocalizedString("LEGEND_RADAR_EU_HINT", value: "Niederschlag in Europa aus dem OPERA-Radarverbund von EUMETNET, alle 5 Minuten. Die Farben entsprechen der Skala des Deutschland-Radars; die Daten sind umprojiziert und eingefärbt.", comment: "Legend hint")
        case .radarWorld: NSLocalizedString("LEGEND_RADAR_WORLD_HINT", value: "Niederschlag weltweit von NOAA, aus Satellitendaten geschätzt und deshalb ungenauer als Radarmessungen. Es gibt Lücken, und Stärke und Ort können abweichen.", comment: "Legend hint")
        case .pressure: NSLocalizedString("LEGEND_PRESSURE_HINT", value: "Linien gleichen Luftdrucks auf Meereshöhe (Isobaren) in Hektopascal, berechnet vom Wettermodell ICON des DWD, stündlich und mit Vorhersage. Je enger die Linien beieinander liegen, desto stärker weht in der Regel der Wind.", comment: "Legend hint")
        case .pressureEU: NSLocalizedString("LEGEND_PRESSURE_EU_HINT", value: "Linien gleichen Luftdrucks auf Meereshöhe (Isobaren) in Hektopascal, berechnet vom Wettermodell ICON des DWD, stündlich und mit Vorhersage, Ausschnitt Europa. Je enger die Linien beieinander liegen, desto stärker weht in der Regel der Wind.", comment: "Legend hint")
        case .lightning: NSLocalizedString("LEGEND_LIGHTNING_HINT", value: "Blitzdichte der letzten 15 Minuten (NowCastMIX des DWD). Je kräftiger die Farbe, desto mehr Blitze in dem Gebiet.", comment: "Legend hint")
        case .clouds: NSLocalizedString("LEGEND_CLOUDS_HINT", value: "Satellitenbild von Meteosat: Wolken erscheinen weiß bis grau. Es gibt keine Farbskala, und das Bild zeigt Bewölkung, keinen Niederschlag.", comment: "Legend hint")
        case .cloudmask, .cloudmaskVis: NSLocalizedString("LEGEND_SUN_HINT", value: "Rückblick, keine Vorhersage: Wolkenmaske von Meteosat (Satellit, 25 bis 40 Minuten alt) kombiniert mit dem berechneten Sonnenstand. Die Maske kennt nur klar oder bewölkt, keine Wolkendicke: dünne Wolken zählen als bewölkt. Tagsüber verfeinert, wenn der Server ihn liefert, der sichtbare Kanal die Bewölkung weich; bei tiefem Sonnenstand und nachts gilt nur die Maske. Kein Schattenwurf, Nebel kann als klar erscheinen.", comment: "Legend hint")
        case .temperature:
            NSLocalizedString("LAYER_TEMPERATURE_HINT", value: "Lufttemperatur 2 m über Grund in Grad Celsius, stündlich bis 48 Stunden voraus. Modellprognose des DWD, kein Messwert: im Gelände, in Tälern und Städten kann es deutlich abweichen.", comment: "Legend hint")
        case .dewpoint:
            NSLocalizedString("LAYER_DEWPOINT_HINT", value: "Taupunkt 2 m über Grund in Grad Celsius, stündlich bis 48 Stunden voraus. Je höher der Taupunkt, desto mehr Wasserdampf enthält die Luft. Modellprognose des DWD, kein Messwert.", comment: "Legend hint")
        case .humidity:
            NSLocalizedString("LAYER_HUMIDITY_HINT", value: "Relative Feuchte 2 m über Grund in Prozent, stündlich bis 48 Stunden voraus. Sie schwankt stark mit der Tageszeit. Modellprognose des DWD, kein Messwert.", comment: "Legend hint")
        }
    }

    /// Extra note when the manifest names a source or scale this app version cannot show as a legend.
    /// Fail closed: the overlay stays, but no raster is guessed.
    static func sourceNote(for layer: RadarLayer, manifest: RadarLayerManifest?) -> String? {
        guard layer.isAirField, let manifest else { return nil }
        if manifest.nativeScale != nil { return nil }
        switch (manifest.source, manifest.scale) {
        case ("wms", nil), (nil, nil): return nil
        default:
            // A scale (or source) without a native table yet: only the notes, no legend raster.
            return NSLocalizedString("LAYER_SCALE_UNKNOWN", value: "Für diese Datenquelle gibt es keine Farbskala, daher keine Legende, nur diesen Hinweis. Die Karte zeigt Modellwerte.", comment: "Legend note")
        }
    }

    /// Legend image loaded from the manifest: lightning, and WMS temperature (the DWD colours the image).
    static func usesLegendImage(for layer: RadarLayer, manifest: RadarLayerManifest?) -> Bool {
        switch layer {
        case .lightning: true
        case .temperature: manifest?.source == "wms" && manifest?.scale == nil
        default: false
        }
    }

    static func title(for layer: RadarLayer) -> String {
        switch layer {
        case .radar: NSLocalizedString("LEGEND_TITLE_RADAR", value: "Niederschlag in mm/h", comment: "Legend title")
        case .radarEU: NSLocalizedString("LEGEND_TITLE_RADAR_EU", value: "Niederschlag Europa", comment: "Legend title")
        case .radarWorld: NSLocalizedString("LEGEND_TITLE_RADAR_WORLD", value: "Niederschlag Welt (Schätzung)", comment: "Legend title")
        case .pressure: NSLocalizedString("LEGEND_TITLE_PRESSURE", value: "Luftdruck (Isobaren)", comment: "Legend title")
        case .pressureEU: NSLocalizedString("LEGEND_TITLE_PRESSURE_EU", value: "Luftdruck Europa (Isobaren)", comment: "Legend title")
        case .lightning: NSLocalizedString("LEGEND_TITLE_LIGHTNING", value: "Blitzdichte", comment: "Legend title")
        case .clouds: NSLocalizedString("LAYER_CLOUDS_TITLE", value: "Wolken", comment: "Legend title")
        case .cloudmask, .cloudmaskVis: NSLocalizedString("LAYER_SUN_TITLE", value: "Sonne", comment: "Legend title")
        case .temperature: NSLocalizedString("LAYER_TEMPERATURE_LEGEND_TITLE", value: "Temperatur 2 m (Modell)", comment: "Legend title")
        case .dewpoint: NSLocalizedString("LAYER_DEWPOINT_LEGEND_TITLE", value: "Taupunkt 2 m (Modell)", comment: "Legend title")
        case .humidity: NSLocalizedString("LAYER_HUMIDITY_LEGEND_TITLE", value: "Relative Feuchte 2 m (Modell)", comment: "Legend title")
        }
    }

    /// Hint for the legend toggle button.
    static func toggleHint(for layer: RadarLayer) -> String {
        switch layer {
        case .radar, .radarEU, .radarWorld: NSLocalizedString("LEGEND_TOGGLE_RADAR", value: "Zeigt oder verbirgt die Farbskala in Millimeter pro Stunde", comment: "Legend toggle hint")
        case .pressure, .pressureEU: NSLocalizedString("LEGEND_TOGGLE_PRESSURE", value: "Zeigt oder verbirgt den Hinweis zu den Isobaren", comment: "Legend toggle hint")
        case .lightning: NSLocalizedString("LEGEND_TOGGLE_LIGHTNING", value: "Zeigt oder verbirgt die Legende der Blitzdichte", comment: "Legend toggle hint")
        case .clouds: NSLocalizedString("LEGEND_TOGGLE_CLOUDS", value: "Zeigt oder verbirgt den Hinweis zum Satellitenbild", comment: "Legend toggle hint")
        case .cloudmask, .cloudmaskVis: NSLocalizedString("LEGEND_TOGGLE_SUN", value: "Zeigt oder verbirgt die Legende der Sonnenebene", comment: "Legend toggle hint")
        case .temperature, .dewpoint, .humidity:
            NSLocalizedString("LAYER_FIELD_TOGGLE_HINT", value: "Zeigt oder verbirgt die Legende und den Hinweis zum Modellwert", comment: "Legend toggle hint")
        }
    }
}

/// Classes of the sun layer legend. Only what the overlay really draws (`SunOverlay`) and the cloud mask supports:
/// no "heiter" class, because the mask has no cloud thickness.
enum SunLegend {
    static let entries: [MapLegendEntry] = [
        .init(id: "sunny", label: NSLocalizedString("LEGEND_SUN_SUNNY", value: "Sonnig (Tag, klar)", comment: "Sun legend"), spokenLabel: NSLocalizedString("LEGEND_SUN_SUNNY_SPOKEN", value: "Sonnig: Sonne über dem Horizont und laut Satellit klar", comment: "Sun legend"),
              red: UInt8(SunOverlay.sunny.r), green: UInt8(SunOverlay.sunny.g), blue: UInt8(SunOverlay.sunny.b), opacity: SunOverlay.sunny.a + 0.2),
        .init(id: "cloudy", label: NSLocalizedString("LEGEND_SUN_CLOUDY", value: "Bewölkt (Tag)", comment: "Sun legend"), spokenLabel: NSLocalizedString("LEGEND_SUN_CLOUDY_SPOKEN", value: "Bewölkt: Sonne über dem Horizont, laut Satellit bedeckt", comment: "Sun legend"),
              red: UInt8(SunOverlay.cloudy.r), green: UInt8(SunOverlay.cloudy.g), blue: UInt8(SunOverlay.cloudy.b), opacity: SunOverlay.cloudy.a + 0.3),
        .init(id: "civil", label: NSLocalizedString("LEGEND_SUN_TWILIGHT", value: "Dämmerung", comment: "Sun legend"), spokenLabel: NSLocalizedString("LEGEND_SUN_TWILIGHT_SPOKEN", value: "Dämmerung: Sonne bis 18 Grad unter dem Horizont, zunehmend dunkler", comment: "Sun legend"),
              red: 8, green: 14, blue: 42, opacity: 0.3),
        .init(id: "night", label: NSLocalizedString("LEGEND_SUN_NIGHT", value: "Nacht", comment: "Sun legend"), spokenLabel: NSLocalizedString("LEGEND_SUN_NIGHT_SPOKEN", value: "Nacht: Sonne mehr als 18 Grad unter dem Horizont", comment: "Sun legend"),
              red: 8, green: 14, blue: 42, opacity: 0.68),
        .init(id: "terminator", label: NSLocalizedString("LEGEND_SUN_TERMINATOR", value: "Grenze Tag/Nacht", comment: "Sun legend"), spokenLabel: NSLocalizedString("LEGEND_SUN_TERMINATOR_SPOKEN", value: "Dünne helle Linie: Grenze zwischen Tag und Nacht", comment: "Sun legend"),
              red: 255, green: 236, blue: 190)
    ]
}

/// Loads a legend image the manifest points to. https and the known map hosts only, size-limited,
/// no cookies, memory only. Called when the user opens the legend.
enum RadarLegendImageLoader {
    static let maximumBytes = 300_000
    nonisolated(unsafe) private static let cache = NSCache<NSURL, CGImageBox>()
    private final class CGImageBox { let image: CGImage; init(_ image: CGImage) { self.image = image } }

    static func decode(_ data: Data, reference: RadarLayerLegendRef) -> CGImage? {
        guard !data.isEmpty, data.count <= maximumBytes,
              let source = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(source) == 1,
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              (1...2000).contains(image.width), (1...2000).contains(image.height) else { return nil }
        return image
    }

    static func load(_ reference: RadarLayerLegendRef) async -> CGImage? {
        guard reference.url.scheme == "https", let host = reference.url.host,
              RadarLayerLegendRef.allowedHosts.contains(host) else { return nil }
        if let cached = cache.object(forKey: reference.url as NSURL) { return cached.image }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCredentialStorage = nil
        configuration.timeoutIntervalForRequest = 8
        configuration.timeoutIntervalForResource = 12
        var request = URLRequest(url: reference.url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
        request.httpShouldHandleCookies = false
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        guard let (data, response) = try? await session.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let image = decode(data, reference: reference) else { return nil }
        cache.setObject(CGImageBox(image), forKey: reference.url as NSURL)
        return image
    }
}

/// Legend panel of an optional layer: loaded legend image (if the manifest has one), the explanatory note
/// and the layer's source line with the modification notice.
struct RadarLayerLegendPanel: View {
    let layer: RadarLayer
    let manifest: RadarLayerManifest?
    /// 2 m fields: dew point / relative humidity layers the server offers (switch only with both) and the action.
    var humidityChoices: [RadarLayer] = []
    var onSelectLayer: (RadarLayer) -> Void = { _ in }
    @AppStorage(ForestPreference.key) private var showForest = false
    /// Height the panel may use (between header and time pill); `nil` = unknown yet, then a fixed fallback.
    var maxHeight: CGFloat?
    @State private var image: CGImage?
    @State private var contentHeight: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Panel content. At the largest Dynamic Type sizes the long notes would make the glass panel taller than the
    /// GPU's texture limit (the app crashed in MapKit's renderer), so there it scrolls within a bounded height.
    @ViewBuilder private var content: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(RadarLayerLegendText.title(for: layer)).font(.caption.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 6) {
                    if RadarLayerLegendText.usesLegendImage(for: layer, manifest: manifest), let image {
                        Image(decorative: image, scale: 1)
                            .resizable().scaledToFit()
                            .frame(maxWidth: 150, maxHeight: layer == .lightning ? 220 : 300)
                            .padding(4)
                            .background(.white, in: RoundedRectangle(cornerRadius: 6))
                            .accessibilityHidden(true)
                    }
                    if humidityChoices.count > 1, humidityChoices.contains(layer) { humiditySwitch }
                    if layer.isAirField { forestSwitch }
                    if let scale = manifest?.nativeScale { scaleRows(scale) }
                    if layer == .cloudmask {
                        VStack(alignment: .leading, spacing: 3) {
                            ForEach(SunLegend.entries) { entry in
                                HStack(spacing: 8) {
                                    RoundedRectangle(cornerRadius: 3).fill(entry.color)
                                        .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(.secondary.opacity(0.5), lineWidth: 0.5) }
                                        .frame(width: 20, height: 12)
                                    Text(entry.label).font(.caption2)
                                }
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(entry.spokenLabel)
                            }
                        }
                    }
                    Text(RadarLayerLegendText.hint(for: layer)).font(.caption2)
                    if let note = RadarLayerLegendText.sourceNote(for: layer, manifest: manifest) {
                        Text(note).font(.caption2)
                    }
                    if layer.isAirField, manifest?.nativeScale != nil {
                        Text(NSLocalizedString("TEMP_READOUT_HINT", value: "Antippen der Karte nennt den Modellwert an dieser Stelle. Die Abfrage läuft auf dem Gerät, ohne Netz und ohne Standort.", comment: "Readout hint"))
                            .font(.caption2)
                    } else if manifest?.pointQueryLayer != nil {
                        Text(NSLocalizedString("TEMP_READOUT_HINT_DWD", value: "Antippen der Karte nennt den Modellwert an dieser Stelle. Dafür fragt die App den DWD nach diesem Punkt.", comment: "Readout hint"))
                            .font(.caption2)
                    }
                    if let manifest {
                        Text(manifest.sourceLine)
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    if ForestPreference.isShown(layer: layer, visible: showForest, info: ForestInfo.bundled), let info = ForestInfo.bundled {
                        Text(info.sourceLine).font(.caption2).foregroundStyle(.secondary)
                            .accessibilityIdentifier("forest-attribution")
                    }
            }
        }
    }

    /// Dew point / relative humidity: only the layers the server really offers.
    @ViewBuilder private var humiditySwitch: some View {
        let picker = Picker(NSLocalizedString("TEMP_HUMIDITY_SWITCH", value: "Feuchte", comment: "Switch label"),
                            selection: Binding(get: { layer }, set: { onSelectLayer($0) })) {
            ForEach(humidityChoices) { choice in
                Text(choice == .dewpoint ? NSLocalizedString("TEMP_SWITCH_DEWPOINT", value: "Taupunkt", comment: "Switch")
                                         : NSLocalizedString("TEMP_SWITCH_HUMIDITY", value: "Rel. Feuchte", comment: "Switch")).tag(choice)
            }
        }
        if dynamicTypeSize.isAccessibilitySize {
            picker.pickerStyle(.menu).accessibilityIdentifier("humidity-switch")
        } else {
            picker.pickerStyle(.segmented).accessibilityIdentifier("humidity-switch")
        }
    }

    /// Numerical scale: one row per label step (highest on top), swatches plus text, never colour alone.
    private func scaleRows(_ scale: TemperatureScale) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(scale.legendRows.reversed()) { row in
                HStack(spacing: 8) {
                    HStack(spacing: 0) {
                        ForEach(Array(row.bands.enumerated()), id: \.offset) { _, band in
                            Rectangle().fill(Color(.sRGB, red: Double(band.red) / 255, green: Double(band.green) / 255, blue: Double(band.blue) / 255))
                        }
                    }
                    .frame(width: 30, height: 12)
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                    .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(.secondary.opacity(0.5), lineWidth: 0.5) }
                    Text(row.label).font(.caption2.monospacedDigit())
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(row.spokenLabel)
            }
            Text(scale.unit == "%" ? "%" : "°C").font(.caption2.weight(.semibold)).accessibilityHidden(true)
        }
        .accessibilityIdentifier("temperature-scale")
    }

    private var forestSwitch: some View {
        VStack(alignment: .leading, spacing: 2) {
            Toggle(NSLocalizedString("FOREST_TOGGLE", value: "Wald", comment: "Forest switch"), isOn: $showForest)
                .font(.caption.weight(.semibold))
                // The system switch is wider than its layout slot at this size and was clipped flat by the scroll view.
                .padding(.trailing, 6)
                .accessibilityIdentifier("forest-toggle")
            Text(NSLocalizedString("FOREST_CAPTION", value: "Waldfläche zur Orientierung, ohne Einfluss auf die Werte", comment: "Forest caption"))
                .font(.caption2).foregroundStyle(.secondary)
        }
    }

    /// The glass panel never exceeds the space the screen gives it (also keeps it below the GPU texture limit):
    /// content taller than that scrolls inside the panel and is clipped to it.
    private var scrollHeight: CGFloat? {
        let limit = max(80, (maxHeight ?? (dynamicTypeSize.isAccessibilitySize ? 360 : 300)) - 20)
        guard contentHeight > 0 else { return limit }
        return min(contentHeight, limit)
    }

    var body: some View {
        Group {
            ScrollView { content.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 } }
                .scrollBounceBehavior(.basedOnSize)
                // Taller than the panel: the text below scrolls; the indicator flashes so that this is visible.
                .scrollIndicatorsFlash(onAppear: true)
                .frame(height: scrollHeight)
        }
        .padding(10)
        .frame(width: dynamicTypeSize.isAccessibilitySize ? 260 : (layer == .cloudmask ? 220 : 190), alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .readableGlass(RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String(format: NSLocalizedString("RADAR_LEGEND_LABEL", value: "Legende %@", comment: "Radar"), layer.title))
        .accessibilityIdentifier("radar-legend")
        .task(id: manifest?.legend?.url) {
            guard RadarLayerLegendText.usesLegendImage(for: layer, manifest: manifest), let reference = manifest?.legend else { image = nil; return }
            image = await RadarLegendImageLoader.load(reference)
        }
    }
}
