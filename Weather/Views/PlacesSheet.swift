import MapKit
import SwiftUI

/// The one place search (German map section) behind the places sheet and the setup wizard.
/// Only the answer to the newest search counts; emptying the query discards everything.
@MainActor @Observable final class PlaceSearch {
    typealias Lookup = @MainActor (String) async throws -> [MKMapItem]

    private(set) var results: [MKMapItem] = []
    private(set) var isSearching = false
    private(set) var message: String?
    /// Changes with every new search and every reset.
    private(set) var generation = UUID()
    @ObservationIgnored private let lookup: Lookup
    /// What an outage says; the setup wizard has no map to offer instead.
    @ObservationIgnored private let unavailableMessage: String

    init(unavailableMessage: String = PlaceSearchMessage.unavailable, lookup: @escaping Lookup = PlaceSearch.mapKit) {
        self.unavailableMessage = unavailableMessage
        self.lookup = lookup
    }

    func search(_ query: String) async {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return }
        let requestID = UUID()
        generation = requestID
        isSearching = true
        message = nil
        results = []
        do {
            let items = try await lookup(term)
            guard generation == requestID else { return }
            results = items
            if items.isEmpty { message = PlaceSearchMessage.noResults }
        } catch {
            guard generation == requestID else { return }
            results = []
            message = PlaceSearchMessage.failure(error, unavailable: unavailableMessage)
        }
        isSearching = false
    }

    func reset() {
        generation = UUID()
        results = []
        isSearching = false
        message = nil
    }

    static func mapKit(_ term: String) async throws -> [MKMapItem] {
        #if DEBUG
        if let fixed = try await PushUITestStub.searchResults(for: term) { return fixed }
        #endif
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = term
        request.region = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 51.1, longitude: 10.4),
                                            span: MKCoordinateSpan(latitudeDelta: 9, longitudeDelta: 14))
        return try await MKLocalSearch(request: request).start().mapItems
    }
}

private enum RegionRoute: Hashable { case new, edit(UUID) }

struct PlacesSheet: View {
    @Bindable var store: WeatherStore
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var placeSearch = PlaceSearch()
    @State private var renamePlace: SavedPlace?
    @State private var newName = ""
    @State private var pushPlaceID: UUID?
    @State private var regionRoute: RegionRoute?
    @Environment(PushManager.self) private var push

    private static let searchTopID = "place-search-top"

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            List {
                if let message = store.storageMessage {
                    Section { Label(message, systemImage: "exclamationmark.triangle") }
                }
                if placeSearch.isSearching {
                    Section { HStack { ProgressView(); Text(NSLocalizedString("PLACES_SEARCHING", value: "Orte werden gesucht …", comment: "Places")) }.id(Self.searchTopID) }
                }
                if let message = placeSearch.message {
                    Section { Text(message).foregroundStyle(Color.secondaryText).id(Self.searchTopID) }
                }
                if !placeSearch.results.isEmpty {
                    Section(header: Text(NSLocalizedString("PLACES_RESULTS_SECTION", value: "Suchergebnisse", comment: "Places")).foregroundStyle(Color.secondaryText)) {
                        ForEach(Array(placeSearch.results.enumerated()), id: \.offset) { offset, item in
                            Button {
                                let coordinate = item.location.coordinate
                                store.select(SavedPlace(name: item.name ?? NSLocalizedString("PLACES_SELECTED_FALLBACK", value: "Ausgewählter Ort", comment: "Places"), coordinate: WeatherCoordinate(
                                    latitude: coordinate.latitude, longitude: coordinate.longitude)))
                                dismiss()
                            } label: {
                                resultLabel(item)
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .compactHitTarget { resultLabel(item) }
                            .id(offset == 0 ? Self.searchTopID : "place-result-\(offset)")
                        }
                    }
                }
                if !store.places.isEmpty {
                    Section(header: Text(NSLocalizedString("PLACES_SAVED_SECTION", value: "Gespeicherte Orte", comment: "Places")).foregroundStyle(Color.secondaryText)) {
                        ForEach(store.places) { place in
                            HStack {
                                Button {
                                    store.select(place)
                                    dismiss()
                                } label: {
                                    rowLabel(place)
                                        .frame(minHeight: 44)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.borderless)
                                .accessibilityAddTraits(place.id == store.selectedPlace.id ? .isSelected : [])
                                .compactHitTarget { rowLabel(place) }
                                Button {
                                    pushPlaceID = place.id
                                } label: {
                                    bellImage(place)
                                        .frame(minWidth: 44, minHeight: 44)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.borderless)
                                .compactHitTarget { bellImage(place) }
                                .accessibilityLabel(String(format: NSLocalizedString("PLACES_ALERT_FOR", value: "Regenhinweis für %@", comment: "Places"), place.name))
                                .accessibilityInputLabels([String(format: NSLocalizedString("PLACES_ALERT_FOR", value: "Regenhinweis für %@", comment: "Places"), place.name),
                                                           NSLocalizedString("PUSH_ALERT_LABEL", value: "Regenhinweis", comment: "Places")])
                                .accessibilityValue(push.settings(for: place.id) != nil ? NSLocalizedString("PLACES_ALERT_ON", value: "An", comment: "Places") : NSLocalizedString("PLACES_ALERT_OFF", value: "Aus", comment: "Places"))
                                .accessibilityIdentifier("place-push")
                            }
                            .swipeActions(edge: .leading) {
                                Button(NSLocalizedString("PLACES_RENAME", value: "Umbenennen", comment: "Places")) { newName = place.name; renamePlace = place }.tint(.blue)
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    guard let index = store.places.firstIndex(where: { $0.id == place.id }) else { return }
                                    store.deletePlaces(at: IndexSet(integer: index))
                                } label: {
                                    Label(NSLocalizedString("COMMON_DELETE", value: "Löschen", comment: "Common"), systemImage: "trash")
                                }
                                .accessibilityIdentifier("delete-place")
                            }
                        }.onDelete(perform: store.deletePlaces)
                    }
                }
                regionsSection
                Section {
                    Button {
                        store.requestLocation()
                        dismiss()
                    } label: { Label(NSLocalizedString("RADAR_USE_LOCATION", value: "Aktuellen Standort verwenden", comment: "Radar"), systemImage: "location") }
                }
                Section {
                    Text(NSLocalizedString("PLACES_FOOTNOTE", value: "Orte und eigene Namen bleiben auf diesem Gerät. Die Suche verwendet Apple-Kartendienste. Zum Speichern eines ausgewählten Orts auf das Lesezeichen in der Karte tippen.", comment: "Places"))
                        .font(.footnote).foregroundStyle(Color.secondaryText)
                }
            }
            // The search field sits below the list: whatever was scrolled, a new search shows its answer at the top.
            // Not `.top`: that pushes the section header out of the sheet. The list stops at its own top anyway.
            .onChange(of: placeSearch.generation) { proxy.scrollTo(Self.searchTopID, anchor: UnitPoint(x: 0.5, y: 0.2)) }
            .navigationTitle(NSLocalizedString("PLACES_TITLE", value: "Deine Orte", comment: "Places"))
            .navigationDestination(item: $pushPlaceID) { id in
                if let place = store.places.first(where: { $0.id == id }) { PlacePushSettingsView(place: place) }
            }
            .navigationDestination(item: $regionRoute) { route in
                switch route {
                case .new: RegionCreateView(store: store)
                case .edit(let id): RegionSettingsView(regionID: id)
                }
            }
            .task {
                #if DEBUG
                PushUITestStub.seedPlaces(store)
                #endif
                await push.refreshRegionSupport()
            }
            .searchable(text: $query, prompt: NSLocalizedString("PLACES_SEARCH_PROMPT", value: "Stadt, Adresse oder Ort", comment: "Places"))
            .onSubmit(of: .search) { Task { await placeSearch.search(query) } }
            .onChange(of: query) { _, value in
                if value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    placeSearch.reset()
                }
            }
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(NSLocalizedString("COMMON_DONE", value: "Fertig", comment: "Common")) { dismiss() } } }
            .alert(NSLocalizedString("PLACES_RENAME_TITLE", value: "Ort umbenennen", comment: "Places"), isPresented: Binding(get: { renamePlace != nil }, set: { if !$0 { renamePlace = nil } })) {
                TextField(NSLocalizedString("COMMON_NAME", value: "Name", comment: "Text field"), text: $newName)
                Button(NSLocalizedString("COMMON_SAVE", value: "Speichern", comment: "Common")) {
                    if let place = renamePlace { store.rename(place, name: newName) }
                    renamePlace = nil
                }
                Button(NSLocalizedString("COMMON_CANCEL", value: "Abbrechen", comment: "Common"), role: .cancel) { renamePlace = nil }
            }
            }
        }
    }

    @ViewBuilder private var regionsSection: some View {
        Section {
            ForEach(push.regionsSorted, id: \.id) { entry in
                Button { regionRoute = .edit(entry.id) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Label(RegionText.title(entry.settings), systemImage: "circle.dashed").foregroundStyle(.primary)
                            Text(RegionText.detail(entry.settings)).font(.caption).foregroundStyle(Color.secondaryText)
                        }
                        Spacer()
                        Image(systemName: push.regionStatus(for: entry.id) == .active ? "bell.fill" : "clock").foregroundStyle(Color.secondaryText)
                    }.contentShape(Rectangle())
                }
                .accessibilityIdentifier("region-row")
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) { Task { await push.removeRegion(id: entry.id) } } label: { Label(NSLocalizedString("COMMON_DELETE", value: "Löschen", comment: "Common"), systemImage: "trash") }
                }
            }
            Button { regionRoute = .new } label: { Label(NSLocalizedString("REGION_ADD", value: "Region hinzufügen", comment: "Places"), systemImage: "plus.circle") }
                .disabled(push.regionSupport != .supported || !push.canAddRegion)
                .accessibilityIdentifier("region-new")
            if push.regionSupport != .supported { RegionSupportNote(support: push.regionSupport).font(.footnote) }
            else if !push.canAddRegion {
                Label(String(format: NSLocalizedString("PLACES_REGION_LIMIT", value: "Höchstens %1$lld Regionen (insgesamt höchstens %2$lld Hinweise).", comment: "Places"), PushGrid.maxRegions, PushManager.maxSubscriptions), systemImage: "info.circle")
                    .font(.footnote).foregroundStyle(Color.secondaryText)
            }
            if let notice = push.regionNotice { Label(notice, systemImage: "exclamationmark.triangle").font(.footnote).foregroundStyle(Color.warningText) }
        } header: { Text(NSLocalizedString("PLACES_REGIONS_HEADER", value: "Regionen", comment: "Places")).foregroundStyle(Color.secondaryText) }
        footer: { Text(NSLocalizedString("PLACES_REGIONS_FOOTER", value: "Regenhinweis für einen Umkreis (5, 10 oder 25 km) statt für einen einzelnen Ort. Name und Mittelpunkt bleiben auf diesem Gerät; der Server erhält nur einen groben Bereich.", comment: "Places")).foregroundStyle(Color.secondaryText) }
    }
}

/// Messages of the place search, shared by the places sheet and the setup wizard.
enum PlaceSearchMessage {
    static var noResults: String { NSLocalizedString("PLACES_NO_RESULTS", value: "Keine passenden Orte gefunden.", comment: "Places") }
    static var unavailable: String { NSLocalizedString("PLACES_SEARCH_UNAVAILABLE", value: "Die Ortssuche ist gerade nicht verfügbar. Du kannst einen Punkt auf der Karte auswählen.", comment: "Places") }

    static var unavailableWithoutMap: String { NSLocalizedString("PLACES_SEARCH_UNAVAILABLE_NO_MAP", value: "Die Ortssuche ist gerade nicht verfügbar. Versuch es gleich noch einmal oder mach ohne Ort weiter.", comment: "Setup") }

    /// `MKLocalSearch` throws `placemarkNotFound` instead of returning an empty list.
    static func failure(_ error: Error, unavailable: String = PlaceSearchMessage.unavailable) -> String {
        (error as? MKError)?.code == .placemarkNotFound ? noResults : unavailable
    }
}

extension PlacesSheet {
    @ViewBuilder fileprivate func rowLabel(_ place: SavedPlace) -> some View {
        HStack {
            Label(place.name, systemImage: "mappin.circle.fill")
            Spacer()
            if place.id == store.selectedPlace.id { Image(systemName: "checkmark").accessibilityHidden(true) }
        }
        .foregroundStyle(.primary)
    }

    fileprivate func bellImage(_ place: SavedPlace) -> some View {
        Image(systemName: push.settings(for: place.id) != nil ? "bell.fill" : "bell")
    }

    @ViewBuilder fileprivate func resultLabel(_ item: MKMapItem) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.name ?? NSLocalizedString("PLACES_ITEM_FALLBACK", value: "Ort", comment: "Places")).foregroundStyle(.primary)
            if let address = item.address?.shortAddress {
                Text(address).font(.caption).foregroundStyle(Color.secondaryText)
            }
        }
    }
}

/// Layout of a control with an enlarged touch target: it occupies only the size of the invisible `natural` copy of its
/// content, while the control itself (its own frame of at least 44 pt, also the accessibility frame) is centered over it and
/// overflows into the row's own padding. So the list row looks as before while the hit area is at least 44 pt.
private struct CompactHitTarget: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.count == 2 ? subviews[1].sizeThatFits(proposal) : .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        subviews[1].place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: ProposedViewSize(bounds.size))
        let size = subviews[0].sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
        let width = max(size.width, bounds.width), height = max(size.height, bounds.height)
        subviews[0].place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: ProposedViewSize(width: width, height: height))
    }
}

private struct CompactHitTargetModifier<Natural: View>: ViewModifier {
    let natural: Natural

    func body(content: Content) -> some View {
        CompactHitTarget {
            content
            natural.hidden().accessibilityHidden(true)
        }
    }
}

private extension View {
    func compactHitTarget<Natural: View>(@ViewBuilder natural: () -> Natural) -> some View {
        modifier(CompactHitTargetModifier(natural: natural()))
    }
}
