import PhotoSortCore
import SwiftUI

/// Eigenständige Sichten- & Sortier-Ansicht für `Photo_sort.app` (Wurzel-View eines Fensters):
/// linke Bibliotheks-Navigationsleiste, Ordner-Tabs, Multi-Ordner-Ansicht, Arbeitsbereiche (Import, Sichten, Fotobuch),
/// Datei-/Ordner-Operationen (Umbenennen, Kopieren, Verschieben, Löschen, Drag & Drop, ⌘Z),
/// Sterne 1–5 / 0 / X mit Auto-Advance, Lupe und direkter Import.
///
/// Der Fachzustand lebt in den Modellen (`BrowserModel`, `SelectionModel`, `FilterState`, …), die hier je Fenster
/// als `@State` erzeugt und per Environment verteilt werden. Die View behält nur flüchtigen UI-Zustand.
public struct PhotoSortBrowserView: View {
    @State private var browser: BrowserModel

    private let syncsOffline: Bool

    /// `syncsOffline`: Offline-Vorschauen von selbst abgleichen (nur in der App, nicht für Tests und Bildschirmfotos).
    public init(initialFolder: URL? = nil, syncsOffline: Bool = false) {
        self.syncsOffline = syncsOffline
        self._browser = State(initialValue: BrowserModel(initialFolder: initialFolder))
    }

    /// Für Tests: eigenes Modell.
    init(browser: BrowserModel) {
        syncsOffline = false
        self._browser = State(initialValue: browser)
    }

    /// Fensterhülle (Seitenleiste | Arbeitsbereich | Inspektor); Tastatur und Dialoge kommen aus `BrowserShell`.
    public var body: some View {
        RootView()
            .modifier(BrowserShell(browser: browser, syncsOffline: syncsOffline))
    }
}
