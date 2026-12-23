# Photo_sort – UI-Spezifikation 1.1 (Implementierungsvorlage, auf umgesetzten Stand gebracht)

Stand: 06.12.2026 (Abgleich mit dem Code auf `integration`, Meilensteine M0–M7) · Zielgruppe: Senior Developer · Ergänzt `docs/Konzept.md`, Teil B
Visuelle Referenz: `docs/UI-Mockup.html` (im Browser öffnen; zeigt Fenster, Zellzustände, Vergleich, Tokens)

> **Lesehinweis:** Das Dokument war die Vorlage für das Redesign und ist jetzt nachgeführt. Wo der Code von der
> ursprünglichen Vorlage abweicht, steht das im Abschnitt „Umsetzungsstand“ und als Hinweis „Umgesetzt:“ im jeweiligen Kapitel.
> **Im Zweifel gilt der Code** (`Sources/PhotoSortUI/`).

> **Verhältnis zum Konzept:** `Konzept.md` Teil B beschreibt *was* und *warum* (Prinzipien, Tokens, Ansichten).
> Dieses Dokument beschreibt *wie*: Architektur, Komponenten mit API, Maße, Zustände, Tastatur,
> Performance-Budgets und Abnahmekriterien je Phase. Bei Widerspruch gilt **dieses Dokument**;
> die Abweichungen stehen gesammelt in Kapitel 1.

---

## Umsetzungsstand (Stand `integration`)

Das Redesign ist bis einschließlich M7 umgesetzt. Es gibt **nur noch das neue Layout**: der frühere Umschalter
„Neues Layout (Vorschau)“, die alte Fensterhülle, der Assistenten-Dialog (`CurationWizardSheet`) und der
Import-Dialog (`PhotoSortImportSheet`) sind gelöscht.

### Umgesetzt

| Bereich | Stand im Code |
|---|---|
| Hülle | `App/RootView.swift`: `NavigationSplitView` (Seitenleiste / Inhalt) + `.inspector`, anpassbare Werkzeugleiste `.toolbar(id: "main")` (`Views/Shell/ShellToolbar.swift`), Filterleiste, Statusleiste, Toasts. Seitenleiste 200–360 pt (ideal 240), Inspektor 280–400 pt (ideal 300; im Arbeitsbereich Import 340–480 pt) |
| Arbeitsbereiche | **Import** (⌘1), **Sichten** (⌘2), **Fotobuch** (⌘3); `Model/Workspace.swift`. Kein Arbeitsbereich „Entwickeln“ (E1); ⌘E übergibt an Landscape Post |
| Modelle | `BrowserModel` (+ `+Compare`, `+Undo`), `SelectionModel`, `FilterState`, `RatingService`, `FileActionService`, `ActivityCenter`, `ToastCenter`, `ImportModel`, `PhotobookModel`, `CurationModel`, `ExportRecipes` unter `Sources/PhotoSortUI/Model/` |
| Befehle und Tastatur | Menübefehle über `FocusedValue` (`App/AppCommands.swift`); alle Einzeltasten über den `KeyRouter` (`PhotoSortCore/KeyRouter.swift`) mit `ShortcutAction`/`ShortcutSettings` und Konfliktprüfung je Geltungsbereich (`ActionScope`). Capture-One-Preset: Zielsammlung auf **⇧B** |
| Tokens und Komponenten | `DK` in `Sources/PhotoSortUI/Design/DK.swift` (**im Repo**, nicht in einem eigenen Paket) und die Komponenten `DKPanel`, `DKSidebarSection/Row`, `DKTierFillRow`, `DKTierBadge`, `DKTierSegment`, `DKRatingControl`, `DKLabelPicker`, `DKLabelStripe`, `DKValueSlider`, `DKHistogram`, `DKEmptyState`, `DKBanner`, `DKToastView`, `DKSheet`, `FilterChip`, `DKSectionHeader` im selben Ordner |
| Erscheinungsbild | `DKAppearance` (Dunkel empfohlen / System / Hell), Standard Dunkel, Einstellung in den Einstellungen |
| Raster | `Views/Grid/ThumbGrid.swift` + `ThumbCell.swift` auf **`LazyVGrid`** (Messung: `docs/Messung-Raster.md`), Dichte `J`, Stapel `S`, Zustandsmatrix aus Kap. 6 |
| Inspektor | Info mit Histogramm, Bewertung (Sterne, Etikett, Stufe, „gemischt“, Auto-Weiter), Schnell-Entwicklung mit `DKValueSlider` (`Views/Inspector/`) |
| Lupe, Vergleich, Übersicht | Lupe mit Filmstreifen unten (`F`), Info-Einblendung (`I`), Zoom an der Maus, Vorladen der Nachbarn; Vergleich `C` (`⏎` fixiert den Kandidaten, `⌥⏎` tauscht die Stufen), Übersicht `N` (`Views/Compare/`) |
| Fotobuch | Arbeitsbereich mit Projektwahl, Bändern (`TierBandsView`), Tages-Streifen (`DayStripChart`, Swift Charts), Stapel, Einstellungen in der rechten Spalte (`PhotobookInspector`, Expertenmodus), geführter Assistent (`Views/Assistant/`, Kap. 7.3.1), Themen-Regler (`ThemeMixView`, Kap. 7.3.2), kein modaler Dialog |
| Import | Arbeitsbereich mit Quelle, Raster und Inspektor (`ImportWorkspaceView`, `ImportInspector`, `ImportModel`); der Import läuft im Hintergrund weiter (Statusleiste/`ActivityCenter`, Toast am Ende) |
| Export | `DKSheet`-basierter Export-Dialog mit **Export-Rezepten** (`ExportRecipes`); Umbenennen/Neue Sammlung als `TextPromptSheet` bzw. `DKSheet`; Bestätigungen als `confirmationDialog` |
| Hilfe | Help Book aus `docs/Benutzerhandbuch.md` (`scripts/md2help.swift`, `scripts/build-help.sh`), Hilfe-Menü (`HelpCommands`), `HelpAnchor`/`HelpCenter`, ?-Knopf in den `DKSheet`s |
| Qualität | `scripts/check-design.sh` und `scripts/check-tooltips.sh` (je mit `--strict`), Kontrast-Test (`ContrastTests`), Barrierefreiheit (Zellen, Segment, Etikett, Histogramm, Reduce Motion) |

### Abweichungen von der ursprünglichen Vorlage

| Thema | Vorlage | Umgesetzt |
|---|---|---|
| Tokens (E2) | Paket `PhotoDesignKit` (`../PhotoDesignKit`) | Tokens und `DK…`-Komponenten **im Repo** unter `Sources/PhotoSortUI/Design/`; ein gemeinsames Paket mit Landscape Post folgt später als eigenes Repo |
| Raster (E3) | `NSCollectionView` nach Messung | **`LazyVGrid`** behalten; Messung `docs/Messung-Raster.md`. Variante B ist nicht implementiert (`ThumbGridKind.collectionView` fällt auf A zurück). Folge: **keine Gummiband-Auswahl** |
| Tertiärtext | `Color.primary.opacity(0.40)` | **0,58** (darunter unter 4,5 : 1 im hellen Modus auf `Surface.hover`/`sunken`, geprüft in `ContrastTests`) |
| Etikett Blau | `0x3E8AF7` | **`0x3E63DD`** (Indigo, bewusst von der Akzentfarbe abgesetzt) |
| Fokusring | `Color.white` | `Color.dynamic(dark: 0xFFFFFF, light: 0x000000)` |
| `DK.Font.micro` | `.caption.monospacedDigit()` | `system(size: 11).monospacedDigit()` (Untergrenze 11 pt; `.caption` wäre 10 pt) |
| Zusätzliche Tokens | – | `State.scrimSolid`, `scrimStrong`, `dimmed` (0,45), `tintFill`, `Rating.starOnPanel`, `Feedback.info/warningFill/warningSolid`, `Motion.reduced`, `DKShell` (Maße der Hülle) |
| Capture-One-Taste B (B5) | Konflikt | gelöst: Zielsammlung im Preset *Capture One* auf **⇧B** |
| Fenstergröße | min. 1100 × 700 | **min. 1000 × 640** (`PhotoSortApp.swift`) |
| Werkzeugleiste | u. a. Zurück/Vor, Suche (⌘F) | **ohne** Zurück/Vor und **ohne Suchfeld**. Standardbelegung: Seitenleiste, Arbeitsbereich, Ansicht, Ordner/Karte, (Als Tabs), Landscape Post, Inspektor. *Importieren* und *Assistent* sind über „Werkzeugleiste anpassen …“ einblendbar (standardmäßig ausgeblendet) |
| Tab-Leiste und Filterleiste | Filterleiste nur in Sichten | beide nur im Arbeitsbereich **Sichten** (`BrowserMainContent`) |
| Filterleiste | Chips | Sternfilter, Dateityp, Sortierung, Unterordner, Etikett-Punkte, „Filter zurücksetzen“ |
| Lupe: HUD, Vorher/Nachher, `O` | Glass-HUD in der Lupe, Vorher/Nachher, Überbelichtungswarnung `O` | **nicht umgesetzt** in der Lupe; die Glass-Kapsel (`glassEffect`) gibt es nur im Vergleich (`CompareHUD`) |
| Import-Raster | auf `ThumbCell` umgestellt | `ImportGridView` hat ein **eigenes** `LazyVGrid` (nicht `ThumbCell`/`ThumbGrid`) |
| Menü | `⌥⌘I` fest im Menü | ⌘1–⌘3 und ⌥⌘I laufen nur über den `KeyRouter` (konfigurierbar), das Menü hat dafür bewusst kein festes Kürzel |
| Tooltip-/Handbuch-Phasen | nach D7 | umgesetzt (M7) |

### Offen

- **Import: Karte löschen/auswerfen nach dem Import** – die Schalter (*Importierte Dateien von der Karte löschen*, *Karte danach auswerfen*) und die Übergabe an den Import (`ImportModel`) sind vorhanden; die Abnahme in der laufenden App mit einer echten Karte steht aus.
- **Rückgängig für Bewertungen** – `UndoManager` (⌘Z/⇧⌘Z) ist angebunden für Datei-, Sammlungs- und Stufenaktionen; Sterne und Etiketten setzen im `RatingService` keinen Undo-Schritt.
- **Hell-Modus-Entscheidung** – Hell ist wählbar und die Tokens haben Hell-Werte; ob Hell dauerhaft angeboten wird (Pflegeaufwand), ist nicht entschieden (Kap. 11, Frage 4).
- **Snapshot-Tests** – es gibt Logik-, Modell- und Kontrasttests (`Tests/`), aber keine Snapshot-Tests der Ansichten.
- **Bildschirmfotos** für das Handbuch – Arbeitsanleitung in `docs/Bildschirmfotos.md`.
- **Prüfung in der laufenden App** – Abnahme je Phase (Kap. 10) und die Messung mit echten Fotos / 60- bzw. 120-Hz-Display (`docs/Messung-Raster.md`) sind noch nicht erfolgt; die Hilfe-Registrierung (Help Book, `helpd`) ist in der laufenden App zu prüfen.
- **Nicht umgesetzte Punkte der Vorlage:** Vorher/Nachher und Überbelichtungswarnung `O` in der Lupe, Suchfeld (⌘F), Gummiband-Auswahl (nur mit `NSCollectionView`), Zurück/Vor im Quellen-Verlauf.

---

## 0. Befund aus dem Code (zusätzlich zu Konzept Kap. 7) – historisch

Stand vor dem Redesign. B1–B3 und B5–B7 sind mit M0–M7 behoben (B1/B2: Modelle und Zerlegung der Seitenleiste, B3: `FocusedValue`, B5: `KeyRouter` und ⇧B, B6/B7: Tokens `DK`); B4 ist durch die Messung entschieden (E3).

| # | Befund | Fundstelle | Folge für das Redesign |
|---|---|---|---|
| B1 | `PhotoSortBrowserView` hat **2.396 Zeilen und 48 `@State`**; alles (Tabs, Filter, Auswahl, Lupe, Undo, Dateioperationen) lebt in einer View | `PhotoSortBrowserView.swift` | Ein Layout-Umbau (Inspektor, Arbeitsbereiche) ist ohne vorheriges Herauslösen des Zustands nicht sauber machbar → **Phase P0** |
| B2 | Seitenleiste bekommt **42 Closures** über den Initialisierer, hat selbst 38 `@State` | `PhotoSortBrowserView.swift:185–222` | Ersetzen durch gemeinsames Modell im Environment |
| B3 | Menübefehle laufen über **`NotificationCenter`** (15 Stellen) | `PhotoSortApp.swift` | Ersetzen durch `FocusedValue` – Menüeinträge werden dann automatisch (de)aktiviert, mehrere Fenster funktionieren |
| B4 | Raster ist `LazyVGrid` in `ScrollView`, Auswahl/Fokus/Hover selbst gebaut, kein Gummiband-Auswählen | `gridView`, `photoCard` | Bei 3.000–4.000 Fotos Leistungsgrenze; siehe Entscheidung E3 |
| B5 | **Tastenkonflikt:** Im Preset *Capture One* ist `b` = Etikett Blau. Die Kürzel-Tabelle wird vor der Taste `B` (Zielsammlung) geprüft → `B` für Sammlung ist in diesem Preset **tot** | `ShortcutSettings.swift:209`, `PhotoSortBrowserView.swift:~2221` | Auch alle neuen Einzeltasten (`C`, `N`, `S`, `F`, `I`, `J`, `O`) müssen in die zentrale `ShortcutSettings`-Tabelle mit Konfliktprüfung, nicht hart in `handleKey` |
| B6 | Schwester-App *Landscape Post* hat bereits ein `PanelKit` (`Panel`, `DockColumn`, zusammenklappbar mit `@AppStorage`) – Photo_sort baut dasselbe in `sectionHeader` neu | `Landscape_Post/Sources/LandscapePost/PanelKit.swift` | Gemeinsames Design-Paket, siehe E2 |
| B7 | 70× `.system(size:)`, 28 verschiedene `opacity(...)`-Werte, Radien 3/4/5/6/8, Erscheinungsbild folgt dem System (kein `preferredColorScheme`) | alle UI-Dateien | Bestätigt Konzept Kap. 7 |

---

## 1. Entscheidungen und Abweichungen vom Konzept

| ID | Entscheidung | Begründung | Ergebnis |
|---|---|---|---|
| **E1** | **Drei Arbeitsbereiche statt vier:** `Import` (⌘1), `Sichten` (⌘2), `Fotobuch` (⌘3). **Kein** Arbeitsbereich „Entwickeln“. Schnell-Entwicklung bleibt ein Inspektor-Feld in *Sichten*; ernsthafte Entwicklung = Übergabe an Landscape Post (`⌘E`). | Klare Produktgrenze: Photo_sort = Sichten & Auswählen (wie Photo Mechanic / C1-Bibliothek), Landscape Post = Entwickeln. Spart ca. 4 h und vermeidet zwei konkurrierende Entwicklungs-UIs. | **Bestätigt und umgesetzt.** Drei Arbeitsbereiche (`Workspace`), ⌘E → Landscape Post, Schnell-Entwicklung im Inspektor. |
| **E2** | **Gemeinsames SwiftPM-Paket `PhotoDesignKit`** (lokaler Pfad `../PhotoDesignKit`) für Tokens + Basiskomponenten, genutzt von Photo_sort **und** Landscape Post. Startpunkt: `PanelKit.swift` aus Landscape Post. | Beide Apps teilen Sessions, `Importe.json` und eine Übergabe – sie müssen wie eine Produktfamilie aussehen. Ein Ort für Tokens verhindert Auseinanderlaufen. | **Geändert:** Tokens `DK` und Komponenten liegen **im Repo** (`Sources/PhotoSortUI/Design/`). Ein gemeinsames Paket mit Landscape Post entsteht später als eigenes Repo; Landscape Post ist unverändert. |
| **E3** | **Raster als `NSCollectionView`** (über `NSViewRepresentable`, Zelle = `NSHostingView` mit SwiftUI-Inhalt oder reine `CALayer`-Zelle). **Vorher 2-h-Messung** (siehe P0.4): Bleibt `LazyVGrid` bei 4.000 Fotos / Zellbreite 160 auf M-Chip flüssig (≥ 60 fps, kein Ruckeln beim Schnellscrollen), darf es bleiben. | Gummiband-Auswahl, Tastaturnavigation, Drag-Session und Zellrecycling bringt AppKit fertig mit; Capture One/Lightroom-Niveau beim Scrollen ist mit `LazyVGrid` auf macOS schwer zu erreichen. | **`LazyVGrid` nach Messung** (`docs/Messung-Raster.md`, `GridBench`): 0 relative Hänger bei 4.000 Zellen / 160 pt; `NSCollectionView` nicht gebaut. Messung mit echten Fotos und 120 Hz steht aus. Schnittstelle `ThumbGridConfig` ist implementierungsneutral. |
| **E4** | Kürzel `⌘1–⌘3` für Arbeitsbereiche, **identisch** zur Logik in Landscape Post (dort ⌘1–⌘5 Stationen). | Familienkonsistenz | **Umgesetzt** (`ShortcutAction.workspaceImport/Browse/Photobook`, über den `KeyRouter`, in den Einstellungen änderbar). |
| **E5** | Eigene Tab-Leiste bleibt (Zusammenführen/Aufteilen ist ein Alleinstellungsmerkmal), wird aber im neuen Stil gezeichnet und sitzt **unter** der Werkzeugleiste. Keine nativen Fenster-Tabs. | Native Tabs können keine Ordner zusammenführen. | **Umgesetzt** (`BrowserTabBarView` im Arbeitsbereich Sichten, über dem Raster). |
| **E6** | Standard-Erscheinungsbild **Dunkel** (`.preferredColorScheme(.dark)` am Fenster), Einstellung „Dunkel / System / Hell“. Die Fotofläche (`surface.canvas`) ist in allen Modi neutralgrau. | wie Konzept 9.1 | **Umgesetzt** (`DKAppearance`, Standard Dunkel). Ob Hell dauerhaft angeboten wird, ist offen. |

---

## 2. Architektur (Voraussetzung für alles Weitere)

### 2.1 Struktur (umgesetzt)

```
Sources/PhotoSortUI/
  App/        RootView.swift (NavigationSplitView + Inspector + Toolbar + StatusBar), AppCommands.swift (@FocusedValue)
  Model/      BrowserModel (+Compare, +Undo), SelectionModel, FilterState, RatingService, FileActionService,
              ActivityCenter, ToastCenter, ImportModel, PhotobookModel (+ PhotobookLogic, PhotobookDraft+Options),
              CurationModel, ExportRecipes, Workspace (enum Workspace { import, library, photobook }), BrowserViewMode
  Views/
    Shell/      ShellToolbar, FilterBar, StatusBar, ToastOverlay
    Sidebar/    SidebarView + je Abschnitt eine Datei (Session, Folders, Albums, Collections, FilterKeywords)
    Grid/       ThumbGrid (LazyVGrid), ThumbCell
    Compare/    CompareView, SurveyView, CompareHUD, CompareZoomState, Filmstrip, CompareItem, CompareHosts
    Loupe/      LoupeFilmstripBar, LoupeInfoOverlay (die Lupe selbst: PhotoSortLoupeView.swift)
    Inspector/  InspectorView, InspectorLogic, InspectorInfoLoader
    Photobook/  PhotobookScreen, PhotobookWorkspaceView, PhotobookInspector, TierBandsView, DayStripChart, PhotobookFoldersPicker, …
    Import/     ImportWorkspaceView (+ ImportInspector), ImportComponents, ImportMetadata
    Dialogs/    TextPromptSheet
  Design/     DK.swift (Tokens) und DK…-Komponenten (siehe Umsetzungsstand), DKAppearance, DKShellMetrics
  Help/       HelpAnchor, HelpCenter, HelpCommands, HelpWindow
  Tooltips.swift, Tooltips+Photobook.swift   (Katalog `Tip`)
```

Unterschied zur ursprünglichen Vorlage: kein Ordner `Workspaces/` (die Arbeitsbereiche liegen in `Views/…`), kein
`PhotoGrid.swift` (heißt `ThumbGrid.swift`), und die Design-Bausteine sind kein eigenes Paket.
`PhotoSortBrowserView.swift` hält nur noch Sheets, Alerts und die Tastaturanbindung.

### 2.2 Regeln

1. **Views besitzen keinen Fachzustand.** Nur flüchtiger UI-Zustand (`hover`, `isEditing`) darf `@State` sein. Alles andere lebt in Modellen, die per `.environment(model)` hineinkommen.
2. **Ein Modell pro Fenster:** `RootView` erzeugt `BrowserModel`, `SelectionModel`, `FilterState` als `@State` und reicht sie per Environment weiter. Zwei Fenster = zwei unabhängige Zustände.
3. **Befehle über `FocusedValue`:**
   ```swift
   extension FocusedValues { @Entry var browser: BrowserModel? }
   // RootView: .focusedSceneValue(\.browser, browser)
   // AppCommands:
   @FocusedValue(\.browser) var browser
   Button("Importieren …") { browser?.workspace = .import }
       .keyboardShortcut("i", modifiers: [.command, .shift])
       .disabled(browser == nil)
   ```
4. **Alle Einzeltasten** laufen über **einen** Dispatcher (`KeyRouter` in `PhotoSortCore`), der `ShortcutSettings` befragt. `ShortcutSettings.RatingAction` wird zu `ShortcutAction` erweitert (Stufen, Sterne, Etiketten **und** Ansicht/Navigation). Die bestehende Konfliktprüfung deckt damit automatisch alle Tasten ab (behebt B5).
5. **Undo:** Statt eigenem `undoStack` → `UndoManager` (`BrowserModel+Undo`); das Bearbeiten-Menü zeigt „Rückgängig: …“, ⌘Z/⇧⌘Z funktionieren für Datei-, Sammlungs- und Stufenaktionen. **Umgesetzt:** Sterne und Etiketten sind (noch) nicht rückgängig zu machen (offen).
6. **Keine Farben, Schriften, Abstände als Literale** außerhalb von `Sources/PhotoSortUI/Design/` (geprüft durch `scripts/check-design.sh`, Kap. 9).

### 2.3 Auswahlmodell (präzise, weil es überall gebraucht wird)

```swift
@Observable @MainActor final class SelectionModel {
    var selection: Set<PhotoID> = []      // markiert
    var focus: PhotoID?                   // Tastatur-Cursor, immer genau einer oder nil
    var anchor: PhotoID?                  // Startpunkt für ⇧-Bereich
    var pinned: PhotoID?                  // fixiertes Bild im Vergleich (C)
    var targets: [PhotoID] { selection.isEmpty ? focus.map { [$0] } ?? [] : order(selection) }
}
```

| Aktion | Ergebnis |
|---|---|
| Klick | `selection = [p]`, `focus = p`, `anchor = p` |
| ⌘-Klick | `p` in `selection` umschalten, `focus = p` |
| ⇧-Klick / ⇧-Pfeil | Bereich `anchor…p` (in sichtbarer Reihenfolge), `focus = p` |
| Pfeiltaste | `focus` bewegen, `selection = [focus]` |
| ⌘A / ⇧⌘A | alle sichtbaren / keine |
| Bewertung mit Auto-Weiter | wirkt auf `targets`; bei **einem** Ziel `focus` → nächstes sichtbares Foto |
| Filter blendet fokussiertes Foto aus | `focus` springt zum nächsten sichtbaren Nachbarn (nicht an den Anfang) |

---

## 3. Design-Tokens (`Sources/PhotoSortUI/Design/DK.swift`)

Werte aus Konzept Kap. 9, hier vollständig und **mit Hell-Variante** und den fehlenden Tokens (Fokus, Scrim, Stapel, Drop-Ziel). Das Listing ist die Vorlage mit den Korrekturen aus dem Abgleich; maßgeblich ist `DK.swift` (zusätzliche Tokens siehe „Umsetzungsstand“).

```swift
import SwiftUI

public enum DK {                              // „Design Kit“
    // MARK: Flächen – (dunkel, hell)
    public enum Surface {
        public static let canvas  = Color.dynamic(dark: 0x1B1B1C, light: 0x6E6E70) // Fotofläche, neutral
        public static let panel   = Color.dynamic(dark: 0x232325, light: 0xECECEE)
        public static let raised  = Color.dynamic(dark: 0x2C2C2F, light: 0xFFFFFF)
        public static let hover   = Color.dynamic(dark: 0x353539, light: 0xE2E2E6)
        public static let sunken  = Color.dynamic(dark: 0x161617, light: 0xDCDCE0) // Eingabefelder, Histogramm
    }
    public enum Text {
        public static let primary   = Color.primary.opacity(0.92)
        public static let secondary = Color.primary.opacity(0.62)
        public static let tertiary  = Color.primary.opacity(0.58)   // nicht niedriger: sonst < 4,5 : 1 (ContrastTests)
        public static let onPhoto   = Color.white                       // Overlays auf Fotos, immer mit Scrim
    }
    public enum Line {
        public static let separator = Color.primary.opacity(0.08)
        public static let strong    = Color.primary.opacity(0.16)
    }
    // MARK: Zustände
    public enum State {
        public static let accent       = Color.accentColor                  // Auswahl, Hauptaktion
        public static let selectedFill = Color.accentColor.opacity(0.16)
        public static let focusRing    = Color.dynamic(dark: 0xFFFFFF, light: 0x000000) // Tastaturfokus
        public static let dropTarget   = Color.accentColor.opacity(0.28)
        public static let scrim        = LinearGradient(colors: [.black.opacity(0), .black.opacity(0.55)],
                                                        startPoint: .center, endPoint: .bottom)
        public static let rejectedDim  = 0.40                               // Deckkraft abgelehnter Fotos
    }
    // MARK: Bedeutung
    public enum Rating { public static let star = Color.white.opacity(0.92); public static let starEmpty = Color.white.opacity(0.28) }
    public enum Label {                                                     // Lightroom-Standard
        public static let red = Color(hex: 0xE5484D), yellow = Color(hex: 0xF5D90A), green = Color(hex: 0x46A758)
        public static let blue = Color(hex: 0x3E63DD), purple = Color(hex: 0x8E4EC6)
    }
    public enum Tier {                                                      // Fotobuch-Stufen: eigene Farbe + Symbol
        public static func color(_ t: CurationTier) -> Color {
            switch t { case .mustHave: Color(hex: 0xE0A526); case .nice: Color(hex: 0x3BA7A0)
                       case .additional: Color(hex: 0x8C93A8); case .rest: DK.Text.tertiary }
        }
        public static func symbol(_ t: CurationTier) -> String {
            switch t { case .mustHave: "diamond.fill"; case .nice: "circle.fill"
                       case .additional: "triangle.fill"; case .rest: "circle" }
        }
        public static func short(_ t: CurationTier) -> String {
            switch t { case .mustHave: "MH"; case .nice: "N"; case .additional: "A"; case .rest: "R" }
        }
    }
    public enum Feedback { public static let success = Color.green, warning = Color.orange, error = Color.red }

    // MARK: Schrift – nur diese fünf
    public enum Font {
        public static let title   = SwiftUI.Font.title3.weight(.semibold)
        public static let section = SwiftUI.Font.subheadline.weight(.semibold)   // + .textCase(.uppercase).tracking(0.5)
        public static let body    = SwiftUI.Font.body
        public static let meta    = SwiftUI.Font.callout.monospacedDigit()
        public static let micro   = SwiftUI.Font.system(size: 11).monospacedDigit() // Untergrenze 11 pt
    }
    // MARK: Raster
    public enum Space  { public static let xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0, xxl = 32.0 }
    public enum Radius { public static let thumb = 3.0, control = 6.0, card = 10.0, sheet = 14.0 }
    public enum Motion {
        public static let fast  = Animation.easeOut(duration: 0.15)    // Hover, Auf-/Zuklappen
        public static let medium = Animation.easeOut(duration: 0.25)   // Arbeitsbereich, Inspektor
        // bei accessibilityReduceMotion: .linear(duration: 0.1) + .opacity statt .move
    }
}
```

`Color.dynamic(dark:light:)` = `Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? … : … })`.

---

## 4. Fenster und Maße

| Bereich | Maß | Technik |
|---|---|---|
| Fenster | Vorlage: min. 1100 × 700, Standard 1440 × 900. **Umgesetzt:** min. **1000 × 640** | `.frame(minWidth:minHeight:)` in `PhotoSortApp.swift` |
| Werkzeugleiste | systemhoch (unified, ca. 52 pt) | `.toolbar(id: "main")` (`ShellToolbar`) |
| Tab-Leiste | **30 pt**, Tab min 120 / max 240 pt, aktiver Tab `surface.raised` | eigene View (`BrowserTabBarView`) im Arbeitsbereich Sichten oberhalb des Rasters |
| Filterleiste | **32 pt**, nur in *Sichten* (`DKShell.filterBarHeight`) | ersetzt Filter-Picker aus der Werkzeugleiste |
| Seitenleiste | Standard **240**, 200–360 pt; Zeilenhöhe **26 pt**; Einzug je Ebene 14 pt | `NavigationSplitView` `.navigationSplitViewColumnWidth(min:200, ideal:240, max:360)` |
| Inspektor | Standard **300**, 280–400 pt; Feld-Innenabstand 12 pt | `.inspector(isPresented:)` + `.inspectorColumnWidth(min:280, ideal:300, max:400)` |
| Statusleiste | **24 pt**, `DK.Font.micro` | `.safeAreaInset(edge: .bottom)` in `RootView` |
| Raster | Zellbreite **120–320 pt** (Regler in der Statusleiste, Schritt 20; `DKShell.thumbRange`), Zellabstand 8, Rand 12 | Zelle: Bild 4:3-Box, Foto `aspectFit` darin |
| Filmstreifen (Lupe) | unten, `F` blendet ein/aus (Vorlage: 88 pt hoch, Miniatur 64 pt) | `LoupeFilmstripBar`, `Filmstrip` |
| Vergleich | 2 gleich große Felder, Trenner 1 pt, Feldkopf 28 pt | `C` / `N` |

### 4.1 Werkzeugleiste (umgesetzt, links → rechts)

| Platzierung | Element (`id`) | Symbol | Kürzel |
|---|---|---|---|
| `.navigation` | Seitenleiste (`sidebar`) | `sidebar.left` | ⌥⌘S |
| `.principal` | **Arbeitsbereich-Umschalter** (Segment, Text) `Import · Sichten · Fotobuch` (`workspace`) | – | ⌘1–⌘3 |
| `.primaryAction` | Ansicht: Raster / Lupe / Vergleich / Übersicht (`viewMode`, Symbole) | `square.grid.2x2` / `photo` / `rectangle.split.2x1` / `square.grid.3x2` | G / E (Leertaste) / C / N |
| `.primaryAction` | Ordner / Karte … (`openFolder`) | `folder` | ⌘O (Menü) |
| `.primaryAction` | Als Tabs (`asTabs`, nur bei Mehr-Ordner-Quelle) | `rectangle.on.rectangle` | – |
| `.primaryAction` | Übergabe an Landscape Post (`landscapePost`) | `arrow.up.forward.app` | ⌘E |
| `.primaryAction` | Inspektor (`inspector`) | `sidebar.right` | ⌥⌘I |
| ausgeblendet (über „Werkzeugleiste anpassen …“) | Importieren (`import`) → Arbeitsbereich Import | `square.and.arrow.down` | ⇧⌘I (Menü) |
| ausgeblendet | Assistent (`wizard`) → neues Fotobuch-Projekt | `wand.and.stars` | – |

**Nicht umgesetzt** (in der Vorlage vorgesehen): Zurück/Vor (Quellen-Verlauf) und das Suchfeld (⌘F).

Entfallen aus der Werkzeugleiste (zieht um): Sterne-/Typ-/Sortier-Filter → **Filterleiste**; „Weiter“-Schalter → **Inspektor › Bewertung** (Auto-Weiter); Schnell-Entwicklung → **Inspektor-Feld**; „Assistent“ → **Arbeitsbereich Fotobuch**; „Importieren“ → **Arbeitsbereich Import**; Miniaturgröße → **Statusleiste rechts** (wie Capture One/Lightroom).

### 4.2 Statusleiste

`[3.527 Fotos · 12 ausgewählt]  [Filter: ★≥3 · RAW ✕]  ……  [⟳ Analyse 1.240/3.527 ▮▮▮▯]  [▭━━●━━▭ Größe]` (umgesetzt in `Views/Shell/StatusBar.swift`)

- Filter-Chip mit ✕ setzt Filter zurück.
- Aktivität: Klick öffnet Popover mit allen Aufgaben aus `ActivityCenter` (Titel, Fortschritt, Abbrechen).

---

## 5. Komponentenbibliothek (`Sources/PhotoSortUI/Design` + `Views`)

Jede Komponente bekommt ein `#Preview` in **dunkel und hell**, mit allen Zuständen. Umgesetzt sind die Komponenten dieser Tabelle mit zwei Abweichungen: `ActivityIndicator` sitzt in `Views/Shell/StatusBar.swift` (Daten aus `ActivityCenter`), `DKToast` heißt `DKToastView` (+ `ToastOverlay`, Daten aus `ToastCenter`). `DKSectionHeader` und `DKLabelStripe` sind dazugekommen. `DKSheet` hat den ?-Knopf (`help:`) fest eingebaut.

| Komponente | API (Kurzform) | Zustände | Ersetzt |
|---|---|---|---|
| `DKPanel` | `DKPanel("Histogramm", icon:, id:, modified:, reset:) { … }` | auf/zu (persistiert), geändert-Punkt, Hover zeigt Zurücksetzen | LP `Panel`, Photo_sort `sectionHeader` |
| `DKSidebarSection` | `DKSidebarSection("SAMMLUNGEN", id:, count:, add: {}) { … }` | auf/zu, „+“ nur bei Hover | `sectionHeader(_:isExpanded:trailing:)` |
| `DKSidebarRow` | `DKSidebarRow(icon:, title:, count:, level:, isSelected:, isDropTarget:, accessory:)` | normal, Hover, ausgewählt, Drop-Ziel, umbenennen (Inline-Textfeld) | `sidebarRow(selected:isDropTarget:indent:…)` |
| `DKTierFillRow` | `DKTierFillRow(tier:, count:, target:)` | unter/auf/über Ziel (Balken: Stufenfarbe / voll / Warnung) | Stufen-Zeilen in der Seitenleiste |
| `ThumbCell` | `ThumbCell(photo:, rating:, tier:, flags:, density:, state:)` | siehe Kap. 6 | `photoCard(_:showFolderBadge:)` |
| `DKRatingControl` | `DKRatingControl(stars: Binding<Int?>, size: .regular/.compact)` | leer, 1–5, abgelehnt, **gemischt** (Mehrfachauswahl: halbtransparent, „–“) | `StarsView`, Sterne-Kontextmenü |
| `DKLabelPicker` | `DKLabelPicker(label: Binding<String?>)` | 5 Farben + keine, gemischt; Tooltip mit Name + Kürzel | Etikett-Kontextmenü |
| `DKTierBadge` | `DKTierBadge(tier:, style: .symbol/.symbolAndShort/.full)` | – | `Color(tier)` in Wizard/Raster |
| `DKTierSegment` | `DKTierSegment(tier: Binding<CurationTier?>)` | ◆ ● ▲ ○, gemischt | Stufen-Kontextmenü |
| `FilterChip` | `FilterChip("★ ≥ 3", isActive:, menu: { … })` | inaktiv, aktiv (Akzent-Rand), Hover, Menü offen | `StarFilterPicker`, Typ-/Sortier-Picker |
| `DKValueSlider` | `DKValueSlider("Belichtung", value:, range:, default:, format: .ev)` | Ruhe, Ziehen (Wert hervorgehoben), geändert (Punkt), Doppelklick = Standard, Klick auf Zahl = Eingabe | Regler in `QuickDevelopPanelView` |
| `DKHistogram` | `DKHistogram(data: HistogramData?)` | lädt (Skeleton), RGB, Lumi, Clipping-Dreiecke | neu |
| `DKEmptyState` | `DKEmptyState(symbol:, title:, message:, action: ("Sitzung öffnen", {}))` | – | `emptyState`, „Keine Sitzung geöffnet“ |
| `DKBanner` | `DKBanner(.warning, "Laufwerk nicht verbunden", action: ("Erneut versuchen", {}))` | info / warning / error | Status-Texte bei Fehlern |
| `DKToast` | über `ToastCenter.show("3 Fotos nach Nice verschoben", undo: {...})` | ein / aus nach 4 s, Hover hält | Statuszeilen-Meldungen |
| `DKSheet` | `DKSheet(title:, help: HelpAnchor?, primary: ("Exportieren", {}), cancel:) { Form {…}.formStyle(.grouped) }` | primär aktiv/inaktiv, arbeitet (Spinner im Knopf) | alle `.sheet`-Inhalte |
| `ActivityIndicator` | liest `ActivityCenter` | idle (versteckt), 1 Aufgabe (Ring + Text), n Aufgaben (Zahl) | `status`-Text bei langen Aufgaben |
| `Filmstrip` | `Filmstrip(photos:, focus:, height: 88)` | Fokus, Auswahl, Hover | vertikaler Streifen in `PhotoSortLoupeView` |

---

## 6. Rasterzelle – Zustandsmatrix

Aufbau (Dichte **Standard**): Zelle `surface.raised`, Radius 6, Innenabstand 8. Bild in 4:3-Box, Radius 3.
Untere Zeile **im Bild** auf Scrim (nicht darunter): Sterne links, Stufe + Quelle rechts. Etikett = **3-pt-Streifen am linken Zellrand** (ganze Höhe). Status-Symbole oben rechts (🔖 Sammlung, ⚙ entwickelt, ✓ importiert), je 14 pt, mit Schatten.

| Zustand | Zellfläche | Rahmen | Bild | Sonstiges |
|---|---|---|---|---|
| Normal | `raised` | – | 100 % | – |
| Hover | `hover` | – | 100 % | ⓘ oben Mitte, Sterne werden klickbar (leere Sterne sichtbar), Drehen ↺ ↻ |
| Ausgewählt | `raised` + `selectedFill` | Akzent **2 pt** außen | 100 % | – |
| Fokus (nicht ausgewählt) | `raised` | `focusRing` **2 pt** | 100 % | – |
| Ausgewählt + Fokus | `selectedFill` | Akzent 2 pt außen + Weiß 1 pt innen | 100 % | – |
| Abgelehnt / 1★ | `raised` | wie oben | **40 %** | ⊘ in `Feedback.error` unten links statt Sterne |
| Drop-Ziel (Ordner-Gruppe) | `dropTarget` | Akzent 2 pt gestrichelt | 100 % | – |
| Lädt | `raised` | – | `sunken` + Shimmer (bei Reduce Motion statisch) | Dateiname zentriert, `micro` |
| Datei fehlt | `raised` | – | `sunken` | `exclamationmark.triangle`, „Datei nicht gefunden“ |
| Stapel (Motiv-Serie) | 2 versetzte Kartenränder hinter der Zelle (+3/+6 pt) | wie oben | 100 % | Zähler `⧉ 7` oben links |

**Dichte (`J`, reihum):** *Nur Bild* (keine Overlays außer Etikett-Streifen und Auswahl) → *Standard* → *Ausführlich* (zusätzlich unter dem Bild: Dateiname · Uhrzeit, und Blende · Zeit · ISO in `micro`). Gespeichert pro Arbeitsbereich.

**VoiceOver** (umgesetzt in M7): `accessibilityLabel("DSC_4711, 3 Sterne, Etikett Grün, Must Have, Handyfoto")`, Aktionen `accessibilityAction(named: "Ablehnen")` usw.

---

## 7. Ansichten – Verhalten im Detail

### 7.1 Lupe
- Hintergrund `surface.canvas` (Einstellung: Schwarz / Dunkelgrau / 18 % Grau).
- **Laden in zwei Stufen:** sofort eingebettetes JPEG (`CGImageSourceCreateThumbnailAtIndex`, `kCGImageSourceCreateThumbnailFromImageIfAbsent = false`), dann volle Auflösung im Hintergrund; nächste/vorige 2 Bilder vorladen.
- **HUD** unten Mitte als Glass-Kapsel (`.glassEffect()`): ← → · Sterne · Etikett · Zoom (Einpassen/100 %) · Vorher/Nachher. Blendet nach **2 s Mausruhe** aus, Tastatur blendet es nicht ein. **Umgesetzt:** nur im **Vergleich** (`CompareHUD`, mit opaker Rückfallfläche); die Lupe hat kein HUD und kein Vorher/Nachher.
- **Info-Einblendung (`I`)**, oben links, 3 Stufen: aus → Name + Bewertung → volle EXIF.
- **Zoom:** `Z` umschalten Einpassen ↔ 100 % **an Mausposition**; Pinch; Ziehen verschiebt den Ausschnitt. (Nicht umgesetzt: Leertaste halten = Hand – die Leertaste wechselt zwischen Raster und Lupe; Überbelichtungswarnung `O`.)

### 7.2 Vergleich `C` (2-up) und Übersicht `N`
- `C` mit 1 Fokusfoto: links fixiert (`pinned`), rechts der nächste Kandidat. ← → blättert **nur rechts**. Zoom/Pan synchron (gemeinsamer `ZoomState`), `⌥` gedrückt beim Zoomen = entkoppeln.
- `⏎` = Kandidat wird neues fixiertes Bild. In Fotobuch-Kontext: `⌥⏎` tauscht die Stufen von A und B (Toast mit Rückgängig).
- Feldkopf (28 pt): Rolle („FIXIERT“ / „KANDIDAT“), Dateiname, Sterne, Stufe. Aktives Feld (empfängt Bewertungstasten) hat Akzent-Unterstrich.
- `N` mit 2–12 ausgewählten Fotos: alle eingepasst in gleich großen Kacheln; `⌫` entfernt aus der Übersicht (nicht aus der Datei/Sammlung!), Klick fokussiert, Bewertungstasten wirken auf die fokussierte Kachel.

### 7.3 Arbeitsbereich Fotobuch
Layout wie Konzept Kap. 12 (umgesetzt in `Views/Photobook/`). Ergänzungen:
- Stufen-Bänder: Vorlage war **eine** gemeinsame Rasterinstanz mit Abschnitten. **Umgesetzt:** `TierBandsView` mit je einem Band pro Stufe (Zellen über `ThumbCell`).
- Drag & Drop zwischen Bändern = Stufe ändern; Drop-Ziel-Band bekommt `dropTarget`-Fläche.
- Tages-Streifen: Balkendiagramm aus Swift Charts (`BarMark`, Höhe 64 pt), MH-Anteil als Stufenfarbe im Balken. Klick = Tagesfilter (Chip in der Filterleiste erscheint). **Umgesetzt** als `DayStripChart`.
- Neu verteilen läuft als Aufgabe im `ActivityCenter`; während der Analyse bleibt die UI bedienbar, Bänder zeigen Lade-Skeleton.

#### 7.3.1 Assistent (seit 1.5.0)
- Neue Fotobücher und Kalender beginnen mit dem Assistenten (`AssistantView`), solange „Neue Projekte mit Assistent anlegen“ eingeschaltet ist. Er füllt den Arbeitsbereich; die rechte Spalte und die Bänder sind solange nicht zu sehen.
- Links (200 pt) die Schritte mit Kurzantwort, darunter Analyse-Fortschritt, „Expertenmodus“ und „Abbrechen“. Rechts eine Frage mit Erklärung, „Warum fragt Photo_sort das?“ und ?-Knopf, Inhalt höchstens 640 pt breit. Unten „Zurück“ und „Weiter“ bzw. „Projekt anlegen“ / „Projekt aktualisieren“; ein gesperrter Knopf nennt den Grund.
- Schritte Fotobuch: Fotos · Zeitraum · Umfang · Themen · Feinheiten · Ergebnis. Kalender: Jahr & Format · Fotos · Umfang · Themen · Ergebnis.
- Die Analyse läuft nach dem Schritt „Fotos“ im Hintergrund. Gespeichert wird erst am Ende.
- Keine eigenen Einstellungen: Der Assistent bearbeitet `draft` bzw. `calendarDraft` wie die rechte Spalte (`ProjectAssistant`). „Mit Assistent bearbeiten …“ und „Mit Assistent weiter“ stehen im Projektmenü am Titel.
- Tasten wirken im Assistenten nicht auf Fotos; nur der Wechsel des Arbeitsbereichs gilt.

#### 7.3.2 Themen-Regler (seit 1.5.0)
- `ThemeMixView`: eine Zeile je Thema (Menschen, Landschaft, Vögel, Insekten, Andere Tiere, Pflanzen & Blumen, Stadt & Gebäude), Symbol, Regler 0–100 % in 5-%-Schritten, Wert bzw. „auto“, „auto“-Knopf, Zahl in Must Have (gefunden).
- Ohne festen Anteil zeigt der Regler blass den tatsächlichen Anteil. Zusammen höchstens 100 %. „nur N gefunden“ mit Warnzeichen, wenn der Vorrat nicht reicht.
- Zwei Formen: schmal in den Inspektoren (Abschnitt „Themen“, anfangs zu), breit im Assistenten.
- Kontextmenü eines Fotos im Projekt: „Thema“ (auch Mehrfachauswahl, ⌘Z), „Automatisch erkennen“ nach einer eigenen Wahl.

### 7.4 Arbeitsbereich Import
- Mitte: Quelle im Raster (`ImportGridView` mit eigenem `LazyVGrid`; **nicht** auf `ThumbCell` umgestellt; Badge `NEU` / `✓ Importiert`).
- Quelle in der Leiste über dem Raster (`ImportSourceBar`). Inspektor-Abschnitte (umgesetzt): **Filter & Auswahl** · **Ziel** · **Dateiname** (Umbenennen, Variablen) · **Danach** (Nur neue, Karte löschen, Karte auswerfen) · **Sicherung** (Sekundärziel) · **Vorschau**; Metadaten über „Vorlage …“, Vorgaben über das Menü.
- Unten im Inspektor fest: Zusammenfassung „214 neu · 3,8 GB“ + Hauptknopf **Importieren** (Akzent). Fortschritt im `ActivityCenter`; man kann während des Imports schon sichten (Hintergrund-Import). **Offen:** Abnahme von „Karte löschen/auswerfen“ mit echter Karte.

---

## 8. Tastatur – vollständige Belegung

Alle Einzeltasten sind `ShortcutAction`s in `ShortcutSettings` (`PhotoSortCore/ShortcutAction.swift`) und damit änderbar + konfliktgeprüft; der `KeyRouter` löst sie nach Arbeitsbereich, Ansicht und Kontext auf. Umgesetzt mit Ausnahme von `O`. Im Capture-One-Preset liegt die Zielsammlung auf **⇧B** (B5 gelöst).

| Taste | Aktion | Kontext | Neu? |
|---|---|---|---|
| ⌘1 / ⌘2 / ⌘3 | Import / Sichten / Fotobuch | global | neu |
| G / E / Leertaste | Raster / Lupe / umschalten | Sichten | G, E neu |
| C / N | Vergleich / Übersicht | Sichten, Fotobuch | neu |
| F | Filmstreifen | Lupe, Vergleich | neu |
| I | Info-Einblendung | Lupe | neu |
| J | Info-Dichte | Raster | neu |
| S | Stapel auf/zu | Raster | neu |
| Z | Einpassen ↔ 100 % | Lupe, Vergleich | – |
| 0–5, X, 6–9, L | Sterne, Ablehnen, Etiketten | Preset LR | – |
| B | Zielsammlung | – | **Konflikt im C1-Preset** (Etikett Blau = `b`) → im C1-Preset Zielsammlung auf `⇧B` legen; Konfliktprüfung zeigt es an |
| ⌥1–⌥4, ⌥↑/⌥↓ | Stufe setzen / hoch / runter | Fotobuch-Kontext | – |
| ⌥⏎ | Stufen von A/B tauschen | Vergleich im Fotobuch | neu |
| ⌘E | In Landscape Post öffnen | global | neu |
| ⌥⌘S / ⌥⌘I / Tab | Seitenleiste / Inspektor / beide | global | ⌥⌘I, Tab neu (Tab nur, wenn kein Textfeld fokussiert) |
| ⌘⌫, ⌘J, ⌘Z, ⇧⌘Z | wie heute + Wiederholen | – | ⇧⌘Z neu |

---

## 9. Qualität, Leistung, Barrierefreiheit – messbar

| Kriterium | Ziel | Messung |
|---|---|---|
| Scrollen im Raster | 4.000 Fotos, Zellbreite 160: keine sichtbaren Ruckler, Hauptthread-Hänger < 16 ms | Instruments „Animation Hitches“. **Stand:** synthetische Messung mit `GridBench` bestanden (`docs/Messung-Raster.md`); Lauf mit echten Fotos, 120 Hz und Instruments offen |
| Erstes Raster sichtbar | < 300 ms nach Ordnerwahl (Stubs), Miniaturen folgen | Signpost `os_signpost` |
| Lupe: nächstes Bild | Vorschau < 50 ms (vorgeladen), volle Auflösung < 600 ms (NEF 45 MP) | Signpost |
| Arbeitsbereich-Wechsel | < 100 ms, Zustand (Scrollposition, Auswahl) bleibt je Bereich erhalten | manuell + Signpost |
| Kontrast | Text ≥ 4,5 : 1 auf allen `Surface`-Tokens, beide Modi | `ContrastTests` (umgesetzt; ergab Tertiärtext 0,58) und Accessibility Inspector |
| Reduce Motion / Transparency / Increase Contrast | werden beachtet (Glass → opake `panel`-Fläche) | manuell |
| Design-Disziplin | `scripts/check-design.sh` findet 0 Treffer für `.system(size:`, `Color(red:`, `Color.(red|green|yellow|orange|blue)`, `opacity(0.` außerhalb `Sources/PhotoSortUI/Design/` | `scripts/check-design.sh --strict` (Exit 1 bei Treffern) |

Das Skript `scripts/check-design.sh` (Warnmodus ohne Argument, `--strict` mit Exit 1) prüft zusätzlich `.font(.caption/.callout)`, nackte Signalfarben und `foregroundStyle(.secondary)`; es schließt `Design/` aus.

---

## 10. Phasenplan mit Abnahmekriterien

Ersetzt die Tabelle in Konzept Kap. 15 für den UI-Teil. Jede Phase: eigener Branch, `swift test` grün, `./scripts/make-app.sh`, Abnahme in der App. **Stand:** alle Phasen sind im Code umgesetzt (Meilensteine M0–M7 auf `integration`); die Abnahme in der laufenden App steht aus (siehe „Umsetzungsstand › Offen“).

| Phase | Inhalt | Aufwand | Abgenommen, wenn … |
|---|---|---|---|
| **P0** Fundament | P0.1 `BrowserModel`/`SelectionModel`/`FilterState` aus der Browser-View lösen · P0.2 `FocusedValue`-Commands statt `NotificationCenter` · P0.3 `UndoManager` · P0.4 Raster-Messung (E3) | 8 h | App verhält sich **unverändert**; `PhotoSortBrowserView` < 800 Zeilen; 0× `NotificationCenter` für Befehle; Messprotokoll E3 liegt in `docs/` |
| **D1** Tokens & Dunkel | Tokens `DK` im Repo anlegen (statt Paket `PhotoDesignKit`, siehe E2), Tokens Kap. 3, Dunkel-Standard + Einstellung, Stufen-Farben/Symbole | 4 h | `check-design.sh` läuft (Warnmodus); Stufe und Etikett nie mehr gleichfarbig |
| **D2** Gerüst | `NavigationSplitView` + `.inspector`, native Toolbar (4.1), Filterleiste, Statusleiste + `ActivityCenter`, Toast | 6 h | Alle Funktionen der alten Werkzeugleiste sind erreichbar (Checkliste 4.1); ⌥⌘S/⌥⌘I/Tab funktionieren |
| **D3** Raster & Seitenleiste | `ThumbCell` mit Zustandsmatrix (Kap. 6), Dichte `J`, ggf. `NSCollectionView`, Seitenleiste auf `DKSidebarSection/Row`, Füllstände | 6–10 h | Alle 10 Zustände in `#Preview` sichtbar; Leistungsziel Kap. 9 erfüllt; Gummiband-Auswahl (falls NSCollectionView) |
| **D4** Inspektor | Histogramm, Info, Bewertung (inkl. „gemischt“ + Auto-Weiter), Sammlungen & Stufe, Schnell-Entwicklung mit `DKValueSlider` | 6 h | Mehrfachauswahl zeigt „gemischt“ korrekt; Regler: Doppelklick = Standard, Zahleneingabe |
| **D5** Lupe & Vergleich | Filmstreifen unten, HUD, Info `I`, Zoom an Mausposition, **Vergleich C / Übersicht N** | 8 h | Synchroner Zoom; ⏎/⌥⏎ mit Undo; Lupen-Leistungsziel |
| **D6** Fotobuch | Arbeitsbereich (7.3), Tages-Streifen, Bänder mit D&D, Assistent als Inspektor, Stapel `S` | 10 h | Ganzer Ablauf „Projekt anlegen → analysieren → umsortieren → exportieren“ ohne modalen Dialog |
| **D7** Import & Dialoge | Arbeitsbereich Import (7.4), `DKSheet` für Export/Umbenennen/Neu, Export-Rezepte, Leerzustände, Banner | 7 h | Kein Dialog mehr mit eigenem Layout; alle Leerzustände mit genau einer Aktion |
| **D8** Feinschliff | Barrierefreiheit (Kap. 6 + 9), `check-design.sh` auf Fehlermodus, LP-Umstellung auf ein gemeinsames Paket entfällt vorerst (E2) | 4 h | Design-Check 0 Treffer; VoiceOver-Rundgang Raster → Lupe → Fotobuch ohne „Taste“-Ansagen |

**Summe ca. 59–63 h.** Reihenfolge P0 → D1 → D2 ist zwingend; danach ist D5 (Vergleich) und D6 (Fotobuch) der größte Nutzen. Die Tooltip-/Handbuch-Phasen H1–H8 aus dem Konzept sind mit M7 umgesetzt.

---

## 11. Fragen an den Product Owner – Stand

1. **E1** (Arbeitsbereich „Entwickeln“ streichen): **bestätigt**, umgesetzt.
2. **E2** (Landscape Post auf das gemeinsame Paket umstellen): Tokens liegen vorerst im Repo von Photo_sort; das gemeinsame Paket entsteht später als **eigenes Repo**, Landscape Post bleibt vorerst unberührt.
3. **B5** (Capture One: Zielsammlung): **`⇧B`** umgesetzt (Etikett Blau bleibt `b`).
4. **Hell-Modus:** **offen.** Hell ist wählbar (`DKAppearance`), Pflegeaufwand und dauerhaftes Angebot sind nicht entschieden.
