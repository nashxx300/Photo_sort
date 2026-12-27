import PhotoSortCore
import SwiftUI

/// Filmstreifen unten (Taste F) der Lupe. Liest die Fotos selbst aus dem Modell, damit Zoom und
/// Verschieben der Lupe die Elementliste nicht jedes Mal neu aufbauen.
struct LoupeFilmstripBar: View {
    @Environment(BrowserModel.self) private var browser

    var body: some View {
        // Den Fokus liest erst die innere Ansicht: Beim Weiterblättern bleibt die Liste dieselbe.
        FocusedFilmstrip(items: browser.loupePhotos.map { browser.compareItem(for: $0) })
    }
}

private struct FocusedFilmstrip: View {
    let items: [CompareItem]
    @Environment(BrowserModel.self) private var browser
    @Environment(SelectionModel.self) private var selection

    var body: some View {
        Filmstrip(
            items: items,
            focusedID: selection.focus?.path,
            pinnedID: nil,
            // Ohne die Fotoliste: Die Kacheln tragen diese Funktion mit.
            onSelect: { [browser, selection] id in
                guard let p = browser.loupePhotos.first(where: { $0.url.path == id }) else { return }
                selection.select(only: p.url)
                browser.loadProjectLoupeInfo(for: p.url)
                // Ein Klick in den Filmstreifen darf den Pfeiltasten den Fokus nicht nehmen.
                browser.requestGridFocus()
            }
        )
    }
}
