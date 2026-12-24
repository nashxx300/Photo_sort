import Foundation
import Observation
import PhotoSortCore

/// Filter und Sortierung des aktiven Tabs (Sterne, Etikett, Dateityp, Sortierung, Unterordner).
/// Reine Datenhaltung; die Anwendung auf die Fotoliste geschieht in `visiblePhotos(from:rating:)`.
@Observable @MainActor
public final class FilterState {
    public var starsFilter: Set<Int> = IngestSettings.allStars {
        didSet { if starsFilter != oldValue { notifyFilterChanged() } }
    }
    public var fileTypes: SessionImport.FileTypes = .all {
        didSet { if fileTypes != oldValue { notifyFilterChanged() } }
    }
    /// Gezeigte Etiketten (leer = alle); "" steht für „ohne Etikett“.
    public var labelFilters: Set<String> = [] {
        didSet { if labelFilters != oldValue { notifyFilterChanged() } }
    }
    /// Das eine gewählte Etikett; `nil` bei keinem oder mehreren.
    public var labelFilter: String? {
        get { labelFilters.count == 1 ? labelFilters.first : nil }
        set { labelFilters = newValue.map { [$0] } ?? [] }
    }
    /// „Nur Fotos (ohne Videos)“. Nur für die Ansicht; der Import kennt diese Wahl nicht.
    public var excludeVideos = false {
        didSet { if excludeVideos != oldValue { notifyFilterChanged() } }
    }
    /// Dateityp samt „Nur Fotos“, für die Auswahllisten.
    public var fileChoice: ViewFileChoice {
        get { excludeVideos ? .photos : .types(fileTypes) }
        set {
            switch newValue {
            case .photos:
                fileTypes = .all
                excludeVideos = true
            case .types(let t):
                excludeVideos = false
                fileTypes = t
            }
        }
    }
    public var sortOrder: PhotoSortOrder = .date {
        didSet { if sortOrder != oldValue { notifyFilterChanged() } }
    }
    /// Suche nach Dateiname (Teiltreffer, Groß-/Kleinschreibung egal).
    public var searchText = "" {
        didSet { if searchText != oldValue { notifyFilterChanged() } }
    }
    /// In der Zeitleiste gewählter Tag oder Monat. Gilt nur für die geöffnete Quelle.
    public var period: DateInterval? {
        didSet { if period != oldValue { notifyFilterChanged() } }
    }
    private var searchQuery: String { searchText.trimmingCharacters(in: .whitespaces) }
    /// „Unterordner mit einlesen“ – ändert die Quelle, nicht die Sichtbarkeit; löst ein Neuladen aus.
    public var includeSubfolders = false {
        didSet { if includeSubfolders != oldValue { onSubfoldersChanged?() } }
    }

    /// Wird nach jeder Änderung von Sterne/Dateityp/Etikett/Sortierung gerufen (nicht beim stillen Setzen).
    @ObservationIgnored public var onFilterChanged: (() -> Void)?
    @ObservationIgnored public var onSubfoldersChanged: (() -> Void)?
    @ObservationIgnored private var silent = false

    public init() {}

    private func notifyFilterChanged() {
        guard !silent else { return }
        onFilterChanged?()
    }

    // MARK: Filterleiste (Bedienung)

    /// `true`, wenn Sterne, Dateityp, Etikett oder Suche vom Standard abweichen (Sortierung zählt nicht als Filter).
    public var isFiltered: Bool {
        starsFilter != IngestSettings.allStars || fileChoice != .types(.all) || !labelFilters.isEmpty || !searchQuery.isEmpty || period != nil
    }

    /// Andere Quelle geöffnet: Dort gibt es den Zeitraum meist nicht.
    func clearPeriodSilently() {
        silent = true
        period = nil
        silent = false
    }

    public func toggleStar(_ n: Int) {
        if starsFilter.contains(n) { starsFilter.remove(n) } else { starsFilter.insert(n) }
    }

    /// Etikettfilter: Klick zeigt nur dieses (erneut: alle); mit `adding` (⌘ oder ⇧) kommt es dazu bzw. fällt weg.
    public func toggleLabel(_ name: String, adding: Bool = false) {
        if adding {
            labelFilters.formSymmetricDifference([name])
        } else {
            labelFilters = labelFilters == [name] ? [] : [name]
        }
    }

    /// Setzt Sterne, Dateityp, Etikett, Suche und Zeitraum zurück (Sortierung und Unterordner bleiben).
    public func resetFilters() {
        starsFilter = IngestSettings.allStars
        fileTypes = .all
        excludeVideos = false
        labelFilters = []
        searchText = ""
        period = nil
    }

    /// Übernimmt den Zustand eines Tabs, ohne `onFilterChanged` auszulösen.
    public func apply(tab: BrowserTab) {
        silent = true
        starsFilter = tab.starsFilter
        fileTypes = tab.fileTypes
        labelFilters = tab.labelFilters
        excludeVideos = tab.excludeVideos
        searchText = tab.searchText
        sortOrder = tab.sortOrder
        silent = false
    }

    /// Filter + Sortierung auf eine Fotoliste anwenden (ohne `period`, das wendet `BrowserModel` an).
    public func visiblePhotos(from photos: [PhotoInfo], rating: (PhotoInfo) -> Rating) -> [PhotoInfo] {
        let query = searchQuery
        let filtered = photos.filter { p in
            guard fileTypes.accepts(p.url), !(excludeVideos && p.isVideo) else { return false }
            if !query.isEmpty, !p.fileName.localizedStandardContains(query) { return false }
            let r = rating(p)
            if !labelFilters.isEmpty, !labelFilters.contains(r.label ?? "") { return false }
            if p.isVideo && r.stars == 0 && !starsFilter.isEmpty { return true }
            return starsFilter.contains(r.stars)
        }
        return Self.sorted(filtered, by: sortOrder)
    }

    nonisolated static func sorted(_ list: [PhotoInfo], by order: PhotoSortOrder) -> [PhotoInfo] {
        switch order {
        case .date:
            return list.sorted { a, b in
                let da = a.date ?? .distantPast
                let db = b.date ?? .distantPast
                if da != db { return da < db }
                return a.fileName.localizedStandardCompare(b.fileName) == .orderedAscending
            }
        case .name:
            return list.sorted {
                $0.fileName.localizedStandardCompare($1.fileName) == .orderedAscending
            }
        case .folder:
            // Ordnernamen einmal bestimmen statt bei jedem Vergleich.
            return list.map { (folder: $0.url.deletingLastPathComponent().lastPathComponent, name: $0.fileName, info: $0) }.sorted { a, b in
                if a.folder != b.folder { return a.folder.localizedStandardCompare(b.folder) == .orderedAscending }
                return a.name.localizedStandardCompare(b.name) == .orderedAscending
            }.map(\.info)
        }
    }
}

/// Eintrag der Dateityp-Auswahl im Filter.
public enum ViewFileChoice: Hashable, Sendable {
    case types(SessionImport.FileTypes)
    /// Alles außer Videos.
    case photos

    public static let all: [ViewFileChoice] = [.types(.all), .photos] + SessionImport.FileTypes.allCases.dropFirst().map { .types($0) }

    public var title: String {
        switch self {
        case .types(let t): t.title
        case .photos: L("Nur Fotos (ohne Videos)")
        }
    }
    public var filterTitle: String {
        if case .types(let t) = self { return t.filterTitle }
        return title
    }
}
