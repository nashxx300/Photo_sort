import PhotoSortCore
import SwiftUI

/// Antwort einer Host-App auf einen Tastendruck (`BrowserEmbedding.routeKey`).
public enum KeyRouting: Equatable, Sendable {
    /// Diese Aktion ausführen (nach der Belegung der Host-App).
    case action(ShortcutAction)
    /// Die Host-App hat die Taste selbst erledigt.
    case handled
    /// Taste nicht anfassen, sie geht an das System weiter.
    case unhandled
    /// Belegung aus Photo_sort anwenden.
    case standard
}

/// Einbettung der Sichten-Ansicht in eine andere App. Ohne Einbettung (`BrowserModel.embedding == nil`) läuft
/// Photo_sort als eigene App. Eingebettet gibt es nur „Sichten“: keine Arbeitsbereiche, Projekte, Stufen,
/// Schnell-Entwicklung. Alle Anschlüsse sind freiwillig.
@MainActor
public struct BrowserEmbedding {
    /// Doppelklick oder ⏎ im Raster (auf Speicherkarten und bei Videos öffnet sich weiterhin die Lupe).
    public var openPhotos: (([URL]) -> Void)?
    /// Eigene Einträge ganz oben im Kontextmenü: angeklicktes Foto und Ziele der Aktion.
    public var photoMenu: ((PhotoInfo, [URL]) -> AnyView)?
    /// Zusätzliches Abzeichen in der Rasterzelle.
    public var cellBadge: ((URL) -> AnyView?)?
    /// Rechts in der Kopfzeile einer Serie.
    public var seriesAccessory: ((Series) -> AnyView)?
    /// Zusätzlicher Abschnitt unten im Inspektor, für das gezeigte Foto.
    public var inspectorExtra: ((URL?) -> AnyView)?
    /// Zusätzlicher Abschnitt oben in der Seitenleiste.
    public var sidebarExtra: (() -> AnyView)?
    /// Eigene Tastenbelegung der Host-App; gefragt wird nur beim Drücken, nie aus Textfeldern.
    public var routeKey: ((KeyPress, KeyView) -> KeyRouting)?
    public var onSessionActivated: ((Session) -> Void)?
    public var onSourceChanged: ((LibrarySource?) -> Void)?
    /// Ordner, der wie eine Speicherkarte gesichtet wird (Sterne in der App, Dateien bleiben unverändert);
    /// `nil` = nur echte Karten.
    public var cardRatings: ((URL) -> CardRatings?)?
    /// Ordner, der immer samt Unterordnern gelesen wird (auch ohne den Filter „Mit Unterordnern“).
    public var recursiveFolder: ((URL) -> Bool)?
    /// Session aus der Oberfläche geöffnet: `true` = die Host-App übernimmt (z. B. in einem anderen Fenster).
    public var interceptSession: ((Session) -> Bool)?
    /// Aufnahmen, die die Host-App ausblendet. Ändert sich die Regel: `BrowserModel.refilter()`.
    public var hidesPhoto: ((PhotoInfo) -> Bool)?
    /// Rasterzelle abgeblendet zeigen.
    public var isDimmed: ((URL) -> Bool)?
    /// Dateien wurden verschoben, umbenannt oder in den Session-Papierkorb gelegt (alt → neu).
    public var onFilesMoved: (([URL: URL]) -> Void)?
    /// Aufnahmen von der Karte auf einen Ordner gezogen: `true` = die Host-App kopiert sie dorthin. Sonst bleibt die
    /// Karte unverändert und es erscheint nur ein Hinweis.
    public var importFromCard: ((_ photos: [URL], _ folder: URL) -> Bool)?
    /// Ersetzt die Mitte (Tabs, Filter, Raster) durch eine Ansicht der Host-App; `nil` = normal.
    public var contentOverride: (() -> AnyView?)?
    /// Eine Quelle wird gelesen.
    public var onLoadSource: ((LibrarySource) -> Void)?
    /// Die Liste steht und das erste Foto ist gewählt; Aufnahmedaten folgen noch.
    public var onApplied: ((LibrarySource) -> Void)?
    /// Alle Aufnahmedaten und Import-Häkchen sind gelesen.
    public var onLoaded: ((LibrarySource) -> Void)?
    /// Zuletzt geöffnete Sessions der Host-App (Session-Menü); ohne Angabe die eigenen.
    public var recentSessions: (() -> [URL])?
    /// Ersetzt die Lupe für eine Aufnahme, z. B. um Videos abzuspielen; `nil` = Lupe.
    public var loupeOverride: ((PhotoInfo) -> AnyView?)?
    /// Zusätzliche Einträge im Kontextmenü eines Ordners der Seitenleiste.
    public var folderMenu: ((URL) -> AnyView)?
    /// Zusätzliche Einträge im Kontextmenü eines intelligenten Albums.
    public var smartAlbumMenu: ((SmartAlbum) -> AnyView)?
    /// Die Lupe behält Zoom und Ausschnitt beim Blättern.
    public var keepsLoupeZoom = false
    /// Doppelklick in der Lupe: 100 % an der geklickten Stelle ein/aus (statt zurück ins Raster); „100 %“ ist dann
    /// ein Bildpunkt je Bildschirmpunkt.
    public var doubleClickZooms = false
    /// Entwickeltes Vollbild eines RAWs: Lupe und Vergleich zeigen ab 100 % erst das eingebettete JPEG, dann dieses.
    public var loupeFullImage: (@Sendable (URL) async -> CGImage?)?
    /// Kürzel der Host-App für Menüs und Tooltips; `""` = keine Taste, `nil` = Belegung aus Photo_sort.
    public var keyHint: ((ShortcutAction) -> String?)?
    /// Anzeigename des Auswahlordners der Session.
    public var selectsFolderName: String?

    public init(
        openPhotos: (([URL]) -> Void)? = nil,
        photoMenu: ((PhotoInfo, [URL]) -> AnyView)? = nil,
        cellBadge: ((URL) -> AnyView?)? = nil,
        seriesAccessory: ((Series) -> AnyView)? = nil,
        inspectorExtra: ((URL?) -> AnyView)? = nil,
        sidebarExtra: (() -> AnyView)? = nil,
        routeKey: ((KeyPress, KeyView) -> KeyRouting)? = nil,
        onSessionActivated: ((Session) -> Void)? = nil,
        onSourceChanged: ((LibrarySource?) -> Void)? = nil,
        cardRatings: ((URL) -> CardRatings?)? = nil
    ) {
        self.openPhotos = openPhotos
        self.photoMenu = photoMenu
        self.cellBadge = cellBadge
        self.seriesAccessory = seriesAccessory
        self.inspectorExtra = inspectorExtra
        self.sidebarExtra = sidebarExtra
        self.routeKey = routeKey
        self.onSessionActivated = onSessionActivated
        self.onSourceChanged = onSourceChanged
        self.cardRatings = cardRatings
    }
}

extension BrowserModel {
    public var isEmbedded: Bool { embedding != nil }

    /// Aktionen, die es eingebettet nicht gibt (Arbeitsbereiche, Stufen, Schnell-Entwicklung, Landscape Post).
    func isUnavailableWhenEmbedded(_ action: ShortcutAction) -> Bool {
        guard isEmbedded else { return false }
        if action.tierValue != nil { return true }
        return [.tierPromote, .tierDemote, .swapCompareTiers, .workspaceImport, .workspaceBrowse, .workspacePhotobook,
                .openInLandscapePost, .toggleBeforeAfter].contains(action)
    }

    /// Sammlungen, die sich wählen lassen: eingebettet ohne die Stufen der Projekte.
    var selectableCollections: [VirtualCollection] {
        isEmbedded ? collectionStore.collections.filter { $0.tier == nil } : collectionStore.collections
    }

    /// Schnell-Entwicklung, wie sie angezeigt und ausgegeben wird (eingebettet: keine).
    func developSettings(for url: URL) -> QuickDevelopSettings {
        isEmbedded ? QuickDevelopSettings() : developStore.settings(for: url)
    }

    /// Doppelklick (und eingebettet ⏎) auf eine Rasterzelle.
    public func openFromGrid(_ url: URL) {
        if let open = embedding?.openPhotos, cardRatings == nil, !MediaTypes.isVideo(url) {
            if !selection.selection.contains(url) { selection.select(only: url) }
            open(selection.targets.filter { !MediaTypes.isVideo($0) })
            return
        }
        selection.select(only: url)
        loupe = true
        requestGridFocus()
    }
}

extension BrowserModel {
    /// Pfeil auf/ab im Raster: eine Zeile weiter in derselben Spalte, auch über Serien-Abschnitte hinweg.
    func moveInGrid(down: Bool, extend: Bool) {
        let sections = groupsBySeries ? series.map { $0.photos.map(\.url) } : [selection.order]
        guard let focus = selection.focus,
              let target = Self.verticalTarget(sections: sections, columns: gridColumns, from: focus, down: down) else {
            if let first = selection.order.first, selection.focus == nil { selection.select(only: first) }
            return
        }
        if extend { selection.click(target, modifiers: .shift) } else { selection.select(only: target) }
    }

    /// Ziel eine Zeile darüber bzw. darunter; jeder Abschnitt beginnt eine neue Zeile. `nil` am Rand.
    nonisolated static func verticalTarget<T: Equatable>(sections: [[T]], columns: Int, from: T, down: Bool) -> T? {
        let n = max(columns, 1)
        let rows = sections.flatMap { s in
            stride(from: 0, to: s.count, by: n).map { Array(s[$0 ..< min($0 + n, s.count)]) }
        }
        guard let row = rows.firstIndex(where: { $0.contains(from) }), let col = rows[row].firstIndex(of: from) else { return nil }
        let next = row + (down ? 1 : -1)
        guard rows.indices.contains(next) else { return nil }
        return rows[next][min(col, rows[next].count - 1)]
    }

    /// Neu filtern, wenn sich die Regel von `hidesPhoto` geändert hat.
    public func refilter() {
        let previous = selection.order
        refreshVisible()
        selection.reconcile(previousOrder: previous)
    }

    /// Schließt die gezeigte Quelle, z. B. nach dem Auswerfen der Karte.
    public func clearSource() {
        loadTask?.cancel()
        prefetchTask?.cancel()
        resetSeries()
        activeSource = nil
        folder = nil
        cardRatings = nil
        photos = []
        ratingsByURL = [:]
        importedURLs = []
        scanning = false
        selection.reset()
        syncActiveTabState()
    }

    /// Eingebettet bleibt eine Karte unverändert: keine Etiketten, nichts verschieben, umbenennen oder löschen.
    var isCardReadOnly: Bool { isEmbedded && cardRatings != nil }

    /// Meldet den Grund und liefert `true`, wenn die Karte nicht verändert werden darf.
    func refusesOnCard() -> Bool {
        guard isCardReadOnly else { return false }
        status = L("Die Karte bleibt beim Sichten unverändert")
        return true
    }
}
