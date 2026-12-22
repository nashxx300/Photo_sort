# Photo_sort – Konzept: Hilfe und UI-Design

Stand: 04.12.2026 · Grundlage: Durchsicht aller Bedienelemente in `Sources/PhotoSortUI` aus Sicht eines Erstnutzers und eines UI-Designers.

Das Konzept hat drei Teile, die zusammenspielen:

- **Tooltips** (Kapitel 1–4) erklären ein einzelnes Element in einem Satz.
- **Benutzerhandbuch in der Hilfe** (Kapitel 5–6) erklärt Abläufe. Es ist über das Hilfe-Menü, die macOS-Hilfesuche und direkt aus Dialogen (?, ⓘ) erreichbar.
- **UI-Design** (Kapitel 7–14) beschreibt ein durchgängiges, modernes Erscheinungsbild nach dem Vorbild professioneller Foto-Apps.

Die **Gesamtreihenfolge** steht in Kapitel 15.

> **Umsetzungsstand (06.12.2026):** Teil A (Hilfe) und Teil B (UI-Design) sind im Code auf dem Zweig `integration`
> umgesetzt (Meilensteine M0–M7). Unter jeder Kapitelüberschrift steht ein kurzer **Status**. Aussagen im Fließtext, die
> den Zustand *vor* dem Redesign beschreiben (Kap. 1, 7), sind **historisch**. Die verbindliche Beschreibung des Neuen
> ist `docs/UI-Spezifikation.md` (mit Abschnitt „Umsetzungsstand“); bei Widerspruch gilt der Code.
> Wichtigste Abweichungen vom ursprünglichen Konzept: **drei** Arbeitsbereiche (kein „Entwickeln“), der Assistenten-Dialog und der Import-Dialog sind
> gelöscht (Arbeitsbereiche *Fotobuch* und *Import*), Tokens `DK` liegen im Repo (`Sources/PhotoSortUI/Design/`, nicht `Theme.swift`), Raster als `LazyVGrid`.

# Teil A: Hilfe

## 1. Befund: Wie gut sind die Tooltips heute?

> **Status:** *historisch.* Die Zählung (73 Tooltips, Lücken in Import, Assistent und Export) beschreibt den Zustand vor M7. Heute stehen alle Texte im Katalog `Tip` (rund 180 Einträge); die Lücken sind geschlossen, die Dialoge selbst wurden durch Arbeitsbereiche ersetzt (Kapitel 4).

Insgesamt gibt es **73 `.help(...)`-Tooltips**. Verteilt sind sie sehr ungleich:

| Bereich | Abdeckung | Eindruck als Erstnutzer |
|---|---|---|
| Lupe (Einzelbild) | fast vollständig | gut: Zoom, Sterne und Etiketten sind erklärt, mit Tastenkürzel |
| Import-Raster (Sichten der Karte) | gut | gut: Auswahl-Knöpfe nennen sogar die Anzahl |
| Tabs | gut | gut |
| Seitenleiste | Plus/Minus-Knöpfe alle erklärt | gut; Kontextmenüs brauchen keine Tooltips |
| Browser-Werkzeugleiste | 9 von 13 | Lücken bei Dateityp-Filter, Miniaturgröße, „Ordner / Karte …“ und dem Sternfilter-Menü (heißt nur „Vorgaben“) |
| Assistent (Fotobuch) | 10 von ca. 40 | **Hauptlücke**: Zielgrößen, Vorgaben, Zeitraum, die meisten Regeln und die Abschnittsköpfe sind nicht erklärt |
| Import-Dialog | 1 von ca. 30 | **Hauptlücke**: Ziel, Sekundärziel, „Nach Import löschen“, Umbenennen und Variablen sind nicht erklärt |
| Fotobuch-Export | 0 von 9 | **Lücke**: Größe, JPEG-Qualität und „Output vorziehen“ sind unklar |
| Schnell-Entwicklung | 1 von 14 | Schieberegler sind meist selbsterklärend; Auto-Optimieren, Kopieren/Einfügen und Landscape Post fehlen |
| Einstellungen | 2 von ca. 8 | Vorgaben-Knöpfe (Profile) und der Kürzel-Rekorder sind unklar |

Aufgefallene Probleme:

1. **Lücken genau dort, wo es fachlich wird.** Dazu gehören Import, Assistent und Export. Hier trifft ein Erstnutzer Entscheidungen mit Folgen (Dateien löschen, Sammlungen ersetzen), ohne dass die App sie erklärt.
2. **Tooltips sind teils zu lang.** Der Tooltip „Ähnliche Motive bündeln“ hat 190 Zeichen, „Sterne respektieren“ 240. macOS-Tooltips erscheinen verzögert, verschwinden beim Bewegen der Maus und eignen sich nicht zum Lesen von Absätzen.
3. **Gesperrte Knöpfe sagen nicht, warum.** Beispiele:
   - „4 Sammlungen anlegen“ ist vor der Analyse grau.
   - „Export starten“ bleibt grau, solange kein Ziel gewählt ist.
   - „Einfügen“ in der Schnell-Entwicklung ist ohne kopierte Einstellungen grau.
   - „Importieren“ ist bei `!canRun` grau.

   Positiv: Die Seitenleiste macht es mit `renameReason` und `moveTrashReason` schon richtig vor.
4. **Tastenkürzel sind fest im Text verdrahtet**, z. B. „(⌘J)“, „(⌥↑)“ oder „Taste B“. Seit die Kürzel in den Einstellungen änderbar sind, kann der Tooltip falsch werden.
5. **Uneinheitlicher Stil.** Mal steht nur ein Wort da („Vorgaben“, „Zuletzt benutzt“), mal eine Anleitung. Mal steht das Kürzel in Klammern, mal als „Taste Z“.

## 2. Regeln für alle Tooltips (Styleguide)

> **Status:** umgesetzt; `scripts/check-tooltips.sh` meldet Symbol-Knöpfe ohne `.help` (mit `--strict` Exit 1). Abweichung: Die Regel „Anrede neutral“ wird im Arbeitsbereich Fotobuch nicht überall eingehalten (Leerzustand: „aus deinen Ordnern“); das Handbuch siezt.

1. **Pflicht** sind Tooltips für:
   - jeden Knopf ohne Text (nur Symbol),
   - jeden Schalter, Regler oder jede Auswahl, deren Wirkung nicht aus dem Label folgt,
   - jede Aktion, die Dateien verändert, verschiebt oder löscht.
2. **Form:** ein Satz, höchstens ca. 100 Zeichen, im Imperativ oder als Beschreibung der Wirkung. Ein zweiter kurzer Satz ist nur für eine **Folge** erlaubt, z. B. „Originale bleiben erhalten.“
3. **Kürzel immer am Ende, in Klammern**, z. B. `(⌘J)`. Das Kürzel wird zur Laufzeit erzeugt, nicht fest geschrieben (siehe 3.2).
4. **Gesperrt = Grund nennen.** Ist ein Element deaktiviert, erklärt der Tooltip, was fehlt, z. B. „Zuerst Fotos analysieren“.
5. **Längere Erklärungen gehören nicht in den Tooltip.** Dafür gibt es ein ⓘ-Symbol mit Popover (siehe 3.3) oder eine Fußnote unter dem Abschnitt. Der Tooltip bleibt dann kurz.
6. **Keine Wiederholung des Labels.** Ein Toggle mit dem Text „Umbenennen“ braucht den Tooltip „Dateien beim Import nach dem Namensmuster unten umbenennen“, nicht „Umbenennen“.
7. **Sprache:** Deutsch, Anrede neutral (ohne „Sie“/„du“), Begriffe wie in der Oberfläche: Sitzung, Sammlung, Stufe, Must Have, Nice to Have, Additional, Rest.

## 3. Technische Umsetzung

### 3.1 Zentraler Textkatalog

> **Status:** umgesetzt in `Tooltips.swift` (`Tip.Grid`, `Inspector`, `Sidebar`, `Browser`, `Compare`, `Wizard`, `Import`, `Export`, `Develop`, `Settings`, `Common`) und `Tooltips+Photobook.swift` (`Tip.Photobook`). Die Enums `Tip.Browser`, `Tip.Compare`, `Tip.Inspector` und `Tip.Photobook` sind neu gegenüber dem Konzept.

Neue Datei `Sources/PhotoSortUI/Tooltips.swift`. Alle Texte stehen an einem Ort, so dass Stil, Übersetzung und Kontrolle einfach sind:

```swift
enum Tip {
    enum Browser {
        static let openFolder   = "Ordner, Sitzung oder Speicherkarte zum Sichten öffnen"
        static let fileTypes    = "Nur bestimmte Dateitypen anzeigen (RAW, JPEG/HEIC, Videos)"
        static let thumbSize    = "Größe der Miniaturen"
        static let starPresets  = "Schnellauswahl für den Sternfilter (alle, ab n ★, keine)"
    }
    enum Wizard { … }
    enum Import { … }
    enum Export { … }
    enum Develop { … }
    enum Settings { … }
}
```

### 3.2 Tooltips mit aktuellem Tastenkürzel

> **Status:** umgesetzt. `RatingAction` ist inzwischen ein `typealias` auf `ShortcutAction` (`PhotoSortCore`); die Werkzeugleiste hängt das Kürzel an (`help(_:action:settings:)`).

Neue Hilfsfunktion, die das Kürzel aus `ShortcutSettings` liest und nur anhängt, wenn eines belegt ist:

```swift
extension View {
    /// Tooltip mit dem aktuell belegten Kürzel, z. B. „In Stufe Must Have verschieben (⌥1)“.
    /// `settings` ist der `@State shortcutSettings` der jeweiligen Ansicht, damit Änderungen sofort greifen.
    func help(_ text: String, action: RatingAction, settings: ShortcutSettings) -> some View {
        let sc = settings.shortcut(for: action)
        return help(sc.isAssigned ? "\(text) (\(sc.displayString))" : text)
    }
}
```

Für feste Systemkürzel wie ⌘W oder ⌘Z genügt der Text im Katalog.

### 3.3 Gesperrte Elemente und lange Erklärungen

> **Status:** umgesetzt (`help(_:disabledReason:)`, `InfoButton`). Abweichung: `InfoButton` hat statt `anchor: HelpAnchor?` einen Closure-Parameter `onMore`, der `HelpCenter.open(…)` aufruft. **Offen:** ob macOS 26 Tooltips auf gesperrten Knöpfen zeigt, ist in der laufenden App zu prüfen.

```swift
extension View {
    /// Zeigt im gesperrten Zustand den Grund statt der normalen Erklärung.
    func help(_ text: String, disabledReason: String?) -> some View {
        self.disabled(disabledReason != nil)
            .help(disabledReason ?? text)
    }
}

/// Kleines ⓘ neben einem Toggle; Klick öffnet ein Popover mit der ausführlichen Erklärung
/// und optional einem Link ins passende Kapitel des Handbuchs (siehe Kapitel 5).
struct InfoButton: View {
    let text: String
    var anchor: HelpAnchor? = nil
    @State private var shown = false
    var body: some View {
        Button { shown.toggle() } label: { Image(systemName: "info.circle") }
            .buttonStyle(.borderless)
            .help("Mehr erfahren")
            .popover(isPresented: $shown) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(text)
                    if let anchor {
                        Button("Im Handbuch lesen …") { HelpCenter.open(anchor) }
                            .buttonStyle(.link)
                    }
                }
                .padding().frame(width: 320)
            }
    }
}
```

> Zu prüfen beim Einbau: Ob SwiftUI unter macOS 26 Tooltips auf deaktivierten Knöpfen anzeigt. Falls nicht, kommt `.help` an einen umschließenden Container (z. B. `HStack`) statt an den Knopf.

### 3.4 Kontrolle gegen neue Lücken

> **Status:** umgesetzt als `scripts/check-tooltips.sh` (Warnmodus; `--strict` mit Exit 1).

Das Skript `scripts/check-tooltips.sh` meldet Knöpfe, die nur ein Symbol und kein `.help` in den folgenden ca. 8 Zeilen haben. Es ist eine Heuristik per `grep`/`awk`, läuft vor jedem Commit und ist bewusst als Warnung gedacht, nicht als Fehler.

## 4. Tooltip-Texte (Stand: Code) – ursprünglich „Fehlende Tooltips mit Textvorschlag“

> **Status:** umgesetzt (M7). Die Textvorschläge der ersten Fassung sind durch die **tatsächlichen Texte** aus
> `Sources/PhotoSortUI/Tooltips.swift` und `Tooltips+Photobook.swift` ersetzt; **bei Abweichungen gilt der Code.**
> Die Dialoge, nach denen die Tabellen ursprünglich gegliedert waren, sind gelöscht: der **Import-Dialog**
> (`PhotoSortImportSheet`) ist der Arbeitsbereich *Import* (`ImportWorkspaceView`, `ImportComponents`), der
> **Assistenten-Dialog** (`CurationWizardSheet`) ist der Inspektor des Arbeitsbereichs *Fotobuch* (`PhotobookInspector`,
> `PhotobookScreen`). Die Spalte „Prio“ stammt aus dem Konzept: **A** = Folgen für Dateien oder Ergebnis, **B** = unklar für Erstnutzer, **C** = Komfort.
> „Im Katalog, derzeit nicht angebunden“ heißt: der Text steht im Katalog, ist aber in keiner Ansicht per `Tip.…` verwendet.
> Kürzel am Ende in Klammern ergänzt `help(_:action:settings:)` zur Laufzeit.

### Arbeitsbereich Import (früher `PhotoSortImportSheet.swift`)

| Element (Beschriftung im Code) | Prio | Tooltip im Code | Anmerkung |
|---|---|---|---|
| Menü „Karten“ | B | Erkannte Speicherkarten und Kameras auswählen |  |
| „Wählen …“ (Quelle) | B | Ordner oder Speicherkarte als Quelle wählen |  |
| „Erst sichten …“ | B | Karte zuerst im Raster ansehen, bewerten und auswählen; danach importieren |  |
| Auswahl „Alle der Karte / Nur die n ausgewählten“ | B | Alles importieren oder nur die beim Sichten ausgewählten Aufnahmen |  |
| Sterne | B | Nur Aufnahmen mit diesen Sternen aus dem Sichten importieren |  |
| Dateien (Dateityp) | B | Nur RAW, nur JPEG/HEIC oder auch Videos importieren | Neu gegenüber der ersten Fassung. |
| „In die Dateien schreiben (XMP)“ | A | Bewertungen und IPTC-Daten als XMP-Sidecar neben die Dateien schreiben |  |
| „Vorlage …“ | C | IPTC-Felder wie Urheber, Ort und Stichwörter bearbeiten |  |
| „Importieren in“ | A | Neue Sitzung anlegen oder in die gerade geöffnete Sitzung importieren |  |
| Ziel „Wählen …“ | B | Ordner, in dem neue Sitzungen entstehen |  |
| „Umbenennen“ | B | Dateien beim Import nach dem Namensmuster unten umbenennen |  |
| „Variablen …“ | C | Verfügbare Platzhalter für das Namensmuster anzeigen |  |
| „Umlaute in Namen ersetzen (ü → ue)“ | C | ä → ae, ü → ue, ß → ss in Datei- und Ordnernamen, für NAS und Windows |  |
| „Nur neue (schon importierte überspringen)“ | B | Schon importierte Aufnahmen auf der Karte erkennen und überspringen |  |
| „Importierte Dateien von der Karte löschen“ | **A** | Nach erfolgreichem Kopieren werden die Originale auf der Karte gelöscht. Nicht rückgängig zu machen. |  |
| „Karte danach auswerfen“ | C | Speicherkarte nach dem Import automatisch auswerfen |  |
| „Sekundärziel“ | A | Zusätzlich eine Sicherungskopie in einen zweiten Ordner schreiben, z. B. auf das NAS |  |
| Sekundärziel „Wählen …“ | B | Ordner für die Sicherungskopie wählen |  |
| Menü „Vorgaben“ | C | Import-Einstellungen als Vorgabe sichern oder laden |  |
| „Bereits importierte abwählen“ | B | Aufnahmen, die schon einmal importiert wurden, aus der Auswahl nehmen | Der Knopf besteht in dieser Form nicht mehr (Arbeitsbereich Import). Im Katalog, derzeit nicht angebunden. |
| Hauptknopf „n Aufnahmen importieren“ | A | Ausgewählte Aufnahmen in das Ziel kopieren |  |
| „Import abbrechen“ | B | Laufenden Import abbrechen; bereits kopierte Dateien bleiben erhalten |  |
| Hauptknopf gesperrt: Quelle fehlt | A | Zuerst eine Quelle wählen |  |
| Hauptknopf gesperrt: Ziel fehlt | A | Kein Zielordner festgelegt |  |
| Hauptknopf gesperrt: Sekundärziel fehlt | A | Kein Ordner für das Sekundärziel festgelegt |  |
| Hauptknopf gesperrt: nichts ausgewählt | A | Keine Aufnahmen ausgewählt |  |
| Hauptknopf gesperrt: wird noch ermittelt | A | Aufnahmen werden noch ermittelt |  |
| Hauptknopf gesperrt: läuft bereits | A | Import läuft bereits |  |
| Haken an einer Miniatur | B | Aufnahme für den Import auswählen |  |
| Haken (abwählen) | B | Aufnahme vom Import ausnehmen |  |
| ‹ › in der Großansicht | C | Vorherige Aufnahme der Karte zeigen (←) | Der Pfeil „›“ hat „Import.nextPhoto“: Nächste Aufnahme der Karte zeigen (→) |

### Arbeitsbereich Fotobuch, Inspektor „Assistent“ (früher `CurationWizardSheet.swift`)

Die früheren Einträge „Abschnittsköpfe“ und „Alle zuklappen / aufklappen“ entfallen (die Abschnitte sind `DKPanel`s ohne eigenen Tooltip).

| Element (Beschriftung im Code) | Prio | Tooltip im Code | Anmerkung |
|---|---|---|---|
| Projektname | B | Name des Projekts; die vier Stufen-Sammlungen tragen ihn im Namen |  |
| Projektwahl | C | Fotobuch-Projekt wählen oder ein neues anlegen |  |
| „Neues Projekt“ | B | Neues Fotobuch-Projekt anlegen: Ordner wählen, analysieren, Stufen anlegen |  |
| „Bestehendes Projekt ersetzen“ | **A** | Das vorhandene Projekt gleichen Namens beim Anlegen ersetzen; manuelle Verschiebungen darin gehen verloren | Die ältere Fassung `Wizard.replaceExisting` ist nicht mehr angebunden. |
| Hinweis beim Bearbeiten | A | Beim Aktualisieren werden die vier Stufen neu verteilt; manuelle Verschiebungen gehen verloren (⌘Z stellt sie wieder her). Zum reinen Umbenennen: Rechtsklick auf das Projekt in der Seitenleiste. |  |
| „Sitzungen & Ordner …“ | B | Fenster mit allen Sitzungen und Unterordnern des Projekts öffnen: hinzufügen, entfernen, ausschließen |  |
| Auswahlfenster: „Übernehmen“ | B | Auswahl für das Projekt übernehmen; die Ordner selbst bleiben unverändert |  |
| Auswahlfenster: „Alle hinzufügen“ | C | Alle angezeigten Sitzungen zu den Quellen hinzufügen |  |
| Auswahlfenster: „+“ | C | Ausgewählte Ordner zu den Quellen hinzufügen |  |
| Auswahlfenster: „−“ | C | Ausgewählte Quellen entfernen, ausgewählte Unterordner ausschließen |  |
| „Handy / Ordner …“ | B | Beliebige Ordner (z. B. Handyfotos) im Finder-Dialog als Quelle wählen; Ordner lassen sich auch hierher ziehen |  |
| Quelle entfernen | B | Diesen Ordner aus den Quellen entfernen; der Ordner selbst bleibt unverändert |  |
| „Leeren“ | B | Alle Quellordner aus der Liste entfernen; die Ordner selbst bleiben unverändert |  |
| „Unterordner einbeziehen“ | B | Auch Fotos in Unterordnern der gewählten Ordner berücksichtigen |  |
| „Papierkorb & Output überspringen“ | B | Sitzungs-Papierkorb und exportierte Bilder in Output/ nicht mit einbeziehen |  |
| „Videos ausschließen“ | C | Nur Fotos auswählen; Videos landen in keiner Stufe |  |
| Vorgaben „Kompakt / Fotobuch / Große Reise“ | B | z. B. „Fotobuch: Zielgrößen 100 / 180 / 300 setzen“ (Name und Zahlen aus der Vorgabe) | Zahlen: 60/100/150, 100/180/300, 150/250/400. |
| Stepper Must Have / Nice / Additional | B | Gewünschte Anzahl Fotos in dieser Stufe; der Rest landet in „Rest“ |  |
| „Urlaubstage gleichmäßig abdecken“ | B | Jeder Tag bekommt Plätze im Verhältnis zu seinen Motiven, damit kein Tag fehlt |  |
| „Ähnliche Motive bündeln“ | B | Serien und fast gleiche Bilder als ein Motiv zählen | Langtext im ⓘ: „Serien (Belichtungs- und Fokusreihen, Serienbilder) und sehr ähnliche Aufnahmen werden zu einem Motiv zusammengefasst. In die Auswahl kommt je Motiv nur das beste Foto, damit das Fotobuch nicht mehrfach dasselbe zeigt.“ |
| „Bestehende Sterne respektieren“ | B | 5★ bevorzugen, 1★ und Abgelehnte in Rest | Langtext im ⓘ: „Sterne-Schema: 3★ gilt als Standard, 2★ und 4★ kennzeichnen Fokus- und Belichtungsreihen, 5★ sind die besten Aufnahmen, 1★ ist Ausschuss. 5★ werden bevorzugt, 1★ und abgelehnte Fotos landen in „Rest“.“ |
| „Personen bevorzugen“ | C | Fotos mit erkannten Gesichtern bekommen einen kleinen Bonus |  |
| „Screenshots & Belege nach Rest“ | B | Erkannte Screenshots, Dokumente und Fehlaufnahmen nie in die Auswahl übernehmen |  |
| „Kamera-RAW vor Handyfoto“ | B | Bei Doppelungen die Kamera-Aufnahme dem Handyfoto vorziehen |  |
| „Nur Fotos aus diesem Zeitraum“ | B | Nur Fotos verwenden, deren EXIF-Aufnahmedatum im Zeitraum liegt |  |
| „Fotos ohne EXIF-Datum behalten“ | B | Z. B. Screenshots oder Messenger-Bilder, deren Aufnahmedatum unbekannt ist, trotzdem berücksichtigen |  |
| „Gesamt“ (Zeitraum) | C | Zeitraum auf das erste und letzte gefundene Aufnahmedatum setzen |  |
| Handy-Regler | B | Anteil der Handyfotos je Stufe; 0 % = nur Kamera |  |
| „Anteil automatisch (nach Motiven)“ | B | Handy-Anteil automatisch aus den Motiven ableiten |  |
| „Analysieren“ | A | Fotos der Quellordner analysieren und auf die Stufen verteilen; läuft im Hintergrund | Ersetzt „Neu analysieren“ der ersten Fassung. |
| „Analyse abbrechen“ | B | Laufende Analyse abbrechen |  |
| „Neu verteilen“ | A | Fotos mit den aktuellen Einstellungen neu auf die Stufen verteilen; ohne neue Bildanalyse, wenn möglich |  |
| „Sammlungen anlegen“ | A | Sammlungen Must Have, Nice, Additional und Rest anlegen; Originale bleiben, wo sie sind |  |
| „Projekt aktualisieren“ | A | Sammlungen des Projekts neu berechnen; Originale bleiben, wo sie sind |  |
| Gesperrt: noch keine Analyse | A | Zuerst Fotos analysieren |  |
| Band auf-/zuklappen | C | Stufenband auf- oder zuklappen |  |
| Stufenband als Drop-Ziel | B | Fotos hierher ziehen, um sie in diese Stufe zu verschieben (⌘Z macht es rückgängig) |  |
| Tages-Streifen | B | Aufnahmetage; ein Klick filtert die Bänder auf diesen Tag, erneut klicken hebt den Filter auf |  |
| Tagesfilter-Chip | C | Tagesfilter aufheben |  |
| Stapel (S) | B | Ähnliche Fotos zu einem Stapel zusammenklappen (S) |  |
| Vorschlag verwerfen | C | Den Vorschlag verwerfen und wieder die gespeicherten Sammlungen zeigen | Im Katalog, derzeit nicht angebunden. |
| Projekt schließen | C | Projekt schließen und zur Projektwahl zurückkehren | Im Katalog, derzeit nicht angebunden. |
| Hilfe (?) | C | Hilfe zum Fotobuch-Assistenten öffnen |  |

### Fotobuch-Export (`PhotobookExportSheet.swift`)

| Element (Beschriftung im Code) | Prio | Tooltip im Code | Anmerkung |
|---|---|---|---|
| „Wählen …“ (Zielordner) | B | Zielordner für die JPEGs wählen |  |
| „Größe (lange Kante)“ | B | Längste Bildseite in Pixel; 3600 px entsprechen 300 DPI bei etwa 30 cm |  |
| JPEG-Qualität | B | Höher = bessere Qualität, größere Dateien; 0,9 ist für Fotobücher meist ideal |  |
| „Chronologisch nummerieren“ | C | Dateinamen 001_, 002_ … nach Aufnahmezeit, damit der Fotobuch-Editor richtig sortiert |  |
| „Schnell-Entwicklung anwenden“ | B | Belichtung, Farbe und Beschnitt aus Photo_sort in die JPEGs übernehmen |  |
| „Fertige Exporte aus Output/ vorziehen“ | B | Gibt es schon ein fertiges Bild in Output/, wird es statt des RAWs exportiert |  |
| Hauptknopf „Exportieren“ | A | JPEGs in den Zielordner exportieren; Originale bleiben unverändert |  |
| Gesperrt: Zielordner fehlt | A | Zuerst einen Zielordner wählen |  |
| Gesperrt: keine Fotos | A | Keine Fotos ausgewählt |  |
| Gesperrt: läuft bereits | A | Export läuft bereits |  |
| „Ordner im Finder öffnen“ | C | Exportierte Dateien im Finder zeigen |  |
| Abbrechen | C | Export abbrechen | Im Katalog, derzeit nicht angebunden. |
| Auswahl „Rezept“ | B | Gespeicherte Export-Einstellungen wählen; das Standard-Rezept entspricht den Vorgaben | Neu (Export-Rezepte). |
| „Als Rezept sichern …“ | B | Die aktuellen Einstellungen (ohne Zielordner) unter einem Namen als Rezept speichern | Neu. |
| „Löschen“ (Rezept) | B | Das gewählte Rezept löschen | Neu. |
| „Löschen“, gesperrt beim Standard-Rezept | B | Das Standard-Rezept lässt sich nicht löschen | Neu. |

### Werkzeugleiste, Filterleiste, Statusleiste (früher `PhotoSortBrowserView.swift`)

| Element (Beschriftung im Code) | Prio | Tooltip im Code | Anmerkung |
|---|---|---|---|
| Seitenleiste | B | Navigationsleiste mit Sitzungen, Ordnern und Sammlungen ein- oder ausblenden |  |
| Arbeitsbereich-Umschalter | B | Arbeitsbereich wechseln: Import, Sichten oder Fotobuch | Das Kürzel (⌘1 / ⌘2 / ⌘3) hängt die Werkzeugleiste zur Laufzeit an. |
| Ansicht: Raster | B | Raster: alle Fotos als Miniaturen |  |
| Ansicht: Lupe | B | Lupe: ein Foto groß, mit Zoom und Filmstreifen |  |
| Ansicht: Vergleich | B | Vergleich: links das fixierte Foto, rechts der Kandidat zum Durchblättern |  |
| Ansicht: Übersicht | B | Übersicht: die ausgewählten Fotos (2 bis 12) gleich groß nebeneinander |  |
| „Ordner / Karte …“ | B | Beliebigen Ordner oder eine Speicherkarte zum Sichten öffnen |  |
| „Als Tabs“ | C | Jeden ausgewählten Ordner in einem eigenen Tab öffnen |  |
| „Landscape Post“ | B | Ausgewählte Fotos zur ausführlichen Bearbeitung in Landscape Post öffnen |  |
| „Importieren …“ (ausgeblendet) | B | Aufnahmen von Speicherkarte oder Ordner importieren |  |
| „Assistent“ (ausgeblendet) | B | Vorauswahl- und Fotobuch-Assistent: legt die 4 Stufen-Sammlungen automatisch an |  |
| Inspektor | B | Inspektor mit Info, Bewertung und Schnell-Entwicklung ein- oder ausblenden |  |
| Dateityp-Auswahl | B | Nur RAW, nur JPEG/HEIC oder auch Videos anzeigen |  |
| Sortierung | C | Sortierung: Aufnahmezeit, Dateiname oder nach Ordner gruppiert |  |
| Unterordner | C | Unterordner mit einlesen (bei großen Archiven langsamer) |  |
| „Filter zurücksetzen“ | C | Sterne-, Etikett- und Dateityp-Filter zurücksetzen | |
| Etikett-Filter (Punkt) | C | Nur Fotos mit Etikett „<Name>“ zeigen; erneuter Klick hebt den Filter auf | Text aus `Tip.Browser.labelFilter(_:)`. |
| Miniaturgröße (Regler in der Statusleiste) | C | Größe der Miniaturen im Raster |  |
| Aktivität (Statusleiste) | C | Laufende Aufgaben anzeigen |  |
| Aufgabe abbrechen | C | Diese Aufgabe abbrechen |  |
| Toast „Rückgängig“ | C | Die letzte Aktion rückgängig machen |  |
| Sternfilter-Menü | B | Schnellauswahl für den Sternfilter: alle, ab n ★ oder keine | Im Katalog, derzeit nicht angebunden. |
| „Nach Bewertung weiter“ (Inspektor) | C | Nach einer Bewertung (1–5) automatisch zum nächsten Foto weiter | Ersetzt „Weiter“ der Werkzeugleiste. |
| Hoch-/Abstufen, Stufen-Menü | B | Foto eine Stufe höher einordnen | Texte: „Foto eine Stufe niedriger einordnen“, „Foto direkt in eine Stufe verschieben“; im Code nicht angebunden (Stufen setzt der Inspektor). Im Katalog, derzeit nicht angebunden. |
| Dichte-Schalter | C | Info-Dichte der Miniaturen: nur Bild, Standard oder ausführlich | Im Katalog, derzeit nicht angebunden. |

### Inspektor

| Element (Beschriftung im Code) | Prio | Tooltip im Code | Anmerkung |
|---|---|---|---|
| Sterne (Inspektor) | B | Sterne für alle ausgewählten Fotos setzen; erneuter Klick entfernt sie, ⊘ lehnt ab |  |
| Etikett (Inspektor) | B | Farbetikett für alle ausgewählten Fotos setzen; erneuter Klick entfernt es |  |
| Stufe (Inspektor) | B | Ausgewählte Fotos in diese Stufe des Fotobuch-Projekts verschieben |  |
| Gesperrt: nichts ausgewählt | B | Zuerst ein Foto auswählen |  |

### Schnell-Entwicklung (`QuickDevelopPanelView.swift`, jetzt im Inspektor)

| Element (Beschriftung im Code) | Prio | Tooltip im Code | Anmerkung |
|---|---|---|---|
| „Auto-Optimieren“ | B | Belichtung, Kontrast und Farbe automatisch verbessern; die Regler wirken zusätzlich |  |
| Regler, allgemein | C | Doppelklick setzt zurück |  |
| Belichtung | C | Belichtung in Blendenstufen · Doppelklick setzt zurück |  |
| Beschnitt | C | Seitenverhältnis für den Beschnitt (z. B. 4:3 oder 1:1 für das Fotobuch) |  |
| „Kopieren“ | B | Einstellungen dieses Fotos merken |  |
| „Einfügen“ | B | Gemerkte Einstellungen auf das aktuelle Foto übertragen |  |
| „Einfügen“, gesperrt | B | Zuerst Einstellungen kopieren |  |
| „Auf n ausgewählte anwenden“ | B | „Kopierte Einstellungen auf alle n ausgewählten Fotos übertragen“ (bei 1 Foto: „…auf das ausgewählte Foto…“) | |
| „Zurücksetzen“ | C | Alle Anpassungen dieses Fotos entfernen; das Original ist nie verändert |  |
| „In Landscape Post öffnen“ | C | Foto zur ausführlichen Bearbeitung in Landscape Post öffnen |  |
| „Als Fotobuch-JPEG exportieren …“ | C | Foto mit diesen Anpassungen als JPEG für das Fotobuch speichern |  |

### Vergleich und Übersicht

| Element (Beschriftung im Code) | Prio | Tooltip im Code | Anmerkung |
|---|---|---|---|
| Vorheriger Kandidat | B | Vorheriger Kandidat (das fixierte Foto bleibt stehen) |  |
| Nächster Kandidat | B | Nächster Kandidat (das fixierte Foto bleibt stehen) |  |
| Einpassen (beide) | B | Beide Fotos einpassen |  |
| 100 % (beide) | B | Beide Fotos in 100 % zeigen (Zoom folgt der Maus) |  |
| Zoom koppeln | B | Zoom und Verschieben beider Fotos koppeln (⌥ beim Ziehen entkoppelt kurz) |  |
| „Kandidat fixieren“ (⏎) | B | Den Kandidaten zum fixierten Foto machen; das nächste Foto wird Kandidat |  |
| „Stufen tauschen“ (⌥⏎) | B | Die Stufen der beiden Fotos tauschen (nur in einer Fotobuch-Sammlung, rückgängig mit ⌘Z) |  |
| Filmstreifen | C | Filmstreifen ein- oder ausblenden |  |
| Info-Einblendung | C | Info-Einblendung wechseln: aus, Name und Bewertung, alle Belichtungsdaten | Im Katalog, derzeit nicht angebunden. |
| Aus der Übersicht entfernen | B | Foto aus der Übersicht entfernen; Datei, Sammlung und Auswahl bleiben unverändert |  |
| Übersicht schließen | C | Zurück zum Raster | Im Katalog, derzeit nicht angebunden. |

### Einstellungen (`PhotoSortSettingsView.swift`)

| Element (Beschriftung im Code) | Prio | Tooltip im Code | Anmerkung |
|---|---|---|---|
| Vorgabe Lightroom / Bridge | B | Belegung wie in Lightroom und Bridge übernehmen | Im Katalog, derzeit nicht angebunden. |
| Vorgabe „Photo Mechanic“ | B | Belegung wie in Photo Mechanic übernehmen | **Widerspruch:** `ShortcutPreset` kennt nur *Lightroom / Bridge* und *Capture One*. Im Katalog, derzeit nicht angebunden. |
| „Zurücksetzen“ | B | Alle Tastenkürzel auf die Standardbelegung zurücksetzen | Im Katalog, derzeit nicht angebunden. |
| Kürzel-Rekorder | B | Klicken und neue Taste drücken; Esc bricht ab | Im Katalog, derzeit nicht angebunden. |
| Doppelt belegte Taste / „Belegung entfernen“ | B | „Diese Taste ist mehrfach belegt“ / „Belegung entfernen“ (direkt im Einstellungsfenster) | |

## 5. Benutzerhandbuch in der Hilfe

> **Status Kapitel 5:** umgesetzt (Help Book, Hilfe-Menü, `HelpAnchor`/`HelpCenter`, ?-Knopf in `DKSheet`). Offen: Prüfung der Registrierung in der laufenden App (Zwischenspeicher `helpd`) und die Bildschirmfotos (`docs/Bildschirmfotos.md`).

### 5.1 Ausgangslage

> **Status:** *historisch.* Inzwischen gibt es ein Hilfe-Menü (`HelpCommands`: „Photo_sort-Hilfe“ `⌘?`, „Erste Schritte“, „Fotobuch-Assistent“, „Tastenkürzel“) und ein Help Book.

- Das Handbuch existiert als Entwurf in `docs/Benutzerhandbuch.md` mit 12 Kapiteln.
- In der App gibt es noch **kein Hilfe-Menü mit Inhalt**. Das Standardmenü „Hilfe“ meldet nur „Hilfe ist für Photo_sort nicht verfügbar“.
- Die App wird mit `scripts/make-app.sh` gebaut. `Info.plist` und `Contents/Resources` entstehen dort, also ist auch das der Ort für die Hilfe.

### 5.2 Ziel aus Sicht des Nutzers

> **Status:** umgesetzt. Der ?-Knopf sitzt in `DKSheet` (Export, Metadaten-Vorlage, Umbenennen, Neue Sammlung/Sitzung, Ordnerwahl des Assistenten) und im Fotobuch-Inspektor. Der frühere Assistenten-, Import- und Einstellungsdialog mit eigenem ?-Knopf existiert nicht mehr; die Einstellungen haben keinen ?-Knopf.

1. **Hilfe → Photo_sort-Hilfe** (`⌘?`) öffnet das Handbuch.
2. Das **Suchfeld im Hilfe-Menü** findet Handbuch-Kapitel, nicht nur Menüpunkte. Wer z. B. „Handyfotos“ tippt, landet im Assistenten-Kapitel.
3. Weitere Menüpunkte springen direkt an die richtige Stelle: **Erste Schritte**, **Tastenkürzel** und **Fotobuch-Assistent**.
4. **Aus jedem Dialog direkt in die Hilfe:**
   - Assistent, Import, Export und Einstellungen bekommen unten links den runden **?**-Knopf (macOS-Standard).
   - Er öffnet das passende Kapitel.
5. **ⓘ-Popover** aus Kapitel 3.3 enden mit **„Im Handbuch lesen …“**.
6. Das Handbuch funktioniert **offline** und gehört zur App-Version. Was in der Hilfe steht, passt also immer zur installierten App.

### 5.3 Technik: Apple Help Book (Empfehlung)

> **Status:** umgesetzt. Abweichungen: Der Suchindex entsteht mit `hiutil -I corespotlight … PhotoSort.cshelpindex` (Endung `.cshelpindex`, nicht `.helpindex`); das Help Book heißt `PhotoSort.help` und wird nach `build/` gebaut; die Seiten heißen u. a. `fenster`, `importieren`, `bewerten`, `sammlungen`, `assistent`, `feinschliff`, `entwicklung-export`, `einstellungen`, `tastenkuerzel`, `faq`, `daten` (siehe `HelpAnchor.page`). `HelpAnchor` hat inzwischen 19 Fälle (zusätzlich `arbeitsbereiche`, `importArbeitsbereich`, `vergleich`, `fotobuchArbeitsbereich`, `exportRezepte`, `erscheinungsbild`); die Kennungen stehen in `scripts/help-anchors.txt` und werden vom Build gegen das Handbuch geprüft. Die Tabelle „Wo welcher Anker verlinkt wird“ unten ist auf den Code angepasst.

Ein *Help Book* ist der macOS-Standard. Nur damit erscheinen Handbuch-Treffer im Suchfeld des Hilfe-Menüs, und nur damit funktioniert der ?-Knopf über Anker.

**Eine Quelle, zwei Ausgaben.**

- `docs/Benutzerhandbuch.md` bleibt die einzige Quelle.
- Beim Bauen entsteht daraus das Help Book. Doppelte Pflege gibt es nicht.

**Aufbau im App-Bundle:**

```
Photo_sort.app/Contents/
  Info.plist                      ← CFBundleHelpBookFolder = PhotoSort.help
                                    CFBundleHelpBookName   = io.github.nashxx300.PhotoSort.help
  Resources/PhotoSort.help/
    Contents/Info.plist           ← HPDBookTitle, HPDBookAccessPath (index.html),
                                    HPDBookIndexPath, CFBundleIdentifier …
    Contents/Resources/de.lproj/
      index.html                  ← Startseite mit Inhaltsverzeichnis
      erste-schritte.html, importieren.html, sichten.html, ordnen.html,
      assistent.html, feinschliff.html, export.html, einstellungen.html,
      tastenkuerzel.html, faq.html, daten.html
      bilder/…                    ← Bildschirmfotos (die [Bild: …]-Platzhalter)
      hilfe.css                   ← hell/dunkel per prefers-color-scheme
      PhotoSort.helpindex         ← Suchindex, erzeugt mit hiutil
```

**Build-Schritt** (neu: `scripts/build-help.sh`, wird von `make-app.sh` aufgerufen):

1. **Markdown → HTML.** Pro Kapitel (`## n. …`) entsteht eine Seite mit Kopf, Navigation (zurück / Inhalt / weiter) und eingebettetem CSS.
   - Weder `pandoc` noch `cmark` sind installiert. Deshalb gibt es einen kleinen eigenen Konverter: `scripts/md2help.swift`, ca. 200 Zeilen, ohne Abhängigkeiten.
   - Er deckt nur den Umfang ab, den das Handbuch nutzt: Überschriften, Absätze, Listen, Tabellen, Hinweisblöcke (`>`), **fett**, `Code` und Links.
   - Bei Unbekanntem bricht er ab, damit kein kaputtes HTML entsteht.
   - Alternative wäre das Paket `swift-markdown` von Apple als eigenes Build-Werkzeug. Dann brauchte der Build aber Netz und eine Paket-Abhängigkeit.
2. **Anker setzen.** Jede Kapitel- und Abschnittsüberschrift bekommt einen festen Anker, z. B. `<a name="assistent-handyfotos">`. Er stammt aus einer Kennung im Markdown, nicht aus dem Überschriftentext, damit Umformulieren keine Links bricht:

   ```markdown
   ### Handyfotos {#assistent-handyfotos}
   ```

3. **Suchindex.** Der Befehl `hiutil -I corespotlight -Caf PhotoSort.helpindex de.lproj` ist auf dem Mac vorhanden.
4. **Kopieren und eintragen.** Das Help Book kommt nach `Contents/Resources/`, die zwei Schlüssel nach `Info.plist`.

**In der App:**

```swift
/// Alle Sprungziele an einem Ort – dieselben Kennungen wie {#…} im Handbuch.
enum HelpAnchor: String {
    case start = "start", import_ = "importieren", rating = "bewerten",
         collections = "sammlungen", wizard = "assistent",
         wizardPhone = "assistent-handyfotos", wizardDateRange = "assistent-zeitraum",
         tiers = "feinschliff", develop = "schnell-entwicklung", export = "export",
         settings = "einstellungen", shortcuts = "tastenkuerzel", faq = "faq"
}

enum HelpCenter {
    static func open(_ anchor: HelpAnchor) {
        NSHelpManager.shared.openHelpAnchor(anchor.rawValue,
                                            inBook: Bundle.main.object(forInfoDictionaryKey: "CFBundleHelpBookName") as? String)
    }
}
```

- **Hilfe-Menü:** `CommandGroup(replacing: .help)` in `PhotoSortApp.swift` enthält:
  - „Photo_sort-Hilfe“ (`⌘?`)
  - „Erste Schritte“
  - „Fotobuch-Assistent“
  - „Tastenkürzel“
  - Trenner, dann „Was ist neu?“ (Abschnitt im Handbuch, optional)
- **?-Knopf in Dialogen:** SwiftUI bietet ab macOS 14 `HelpLink { HelpCenter.open(.wizard) }` an. Er sitzt links neben „Abbrechen“.

**Wo welcher Anker verlinkt wird:**

| Stelle in der App | Anker |
|---|---|
| Hilfe-Menü „Photo_sort-Hilfe“ | `start` |
| Hilfe-Menü „Tastenkürzel“, Einstellungen-Fenster (?) | `tastenkuerzel` / `einstellungen` |
| Import-Arbeitsbereich: Metadaten-Vorlage (?) | `importieren` |
| Fotobuch-Inspektor (?) und Ordnerwahl des Assistenten (?) | `assistent` |
| Fotobuch-Inspektor, ⓘ bei „Ähnliche Motive bündeln“ / „Sterne respektieren“ | `assistent` (im Code kein Sprung zu `assistent-handyfotos` / `assistent-zeitraum`) |
| Fotobuch-Export (?) und Rezept sichern (?) | `export` |
| Neue Sammlung, Sammlung/Ordner umbenennen (?) | `sammlungen` |
| Umbenennen im Raster (?) | `bewerten` |
| Neue Sitzung, Sitzung/Album umbenennen (?) | `start` |
| Schnell-Entwicklung (ⓘ in der Kopfzeile) | im Code nicht angebunden (Anker `schnell-entwicklung` existiert im Handbuch) |
| Kontextmenü „In Stufe verschieben“ → „Hilfe zu Stufen …“ | im Code nicht angebunden (Anker `feinschliff` existiert) |
| Statusmeldung „Quellordner nicht erreichbar“ → Link | im Code nicht angebunden (Anker `faq` existiert) |

### 5.4 Risiken und Rückfallebene

> **Status:** Rückfallebene umgesetzt: `HelpWindow` (`WKWebView`) zeigt dieselben HTML-Seiten, wenn das Help Book nicht registriert werden kann; `HelpCenter.open` ist die einzige Stelle. Erzwingen zum Testen: `defaults write io.github.nashxx300.PhotoSort PhotoSortHelpFallback -bool YES`. Die Build-Nummer des Help Books ist ein Zeitstempel (jede Fassung neu für `helpd`). **Offen:** Prüfung in der laufenden App.

- **Zwischenspeicher der Hilfe:** Die macOS-Hilfe (`helpd`) speichert Help Books hartnäckig zwischen. Bei Änderungen sieht man oft die alte Fassung.
  - Gegenmittel: Bei jedem Build die Help-Book-Version (`CFBundleVersion` im Help-Book-`Info.plist`) mit hochzählen.
  - Beim Entwickeln zusätzlich `~/Library/Caches/com.apple.helpd` leeren.
- **Registrierung:** Die Hilfe wird erst nach einem App-Start registriert. Bei selbst gebauten, nur ad hoc signierten Apps ist das teils unzuverlässig. Das muss im ersten Schritt ausprobiert werden.
- **Rückfallebene:** Funktioniert das Help Book nicht zuverlässig, zeigt die App dieselben HTML-Seiten in einem **eigenen Hilfe-Fenster** (`Window` mit `WKWebView`, Sprung per `#anker`).
  - `HelpCenter.open` ist die einzige Stelle, die geändert werden müsste.
  - Nachteil: keine Treffer im Suchfeld des Hilfe-Menüs. Ersatz wäre ein Suchfeld im Hilfe-Fenster.

### 5.5 Pflege

> **Status:** gilt weiter. Korrektur zu den Bildschirmfotos: Sie werden im **Erscheinungsbild Dunkel** (Standard der App) mit 1440 × 900 aufgenommen, Ablage `docs/bilder/…png`; die Liste steht in `docs/Bildschirmfotos.md` (statt „Hell-Modus, `docs/hilfe-bilder/`“).

- Jede Funktionsänderung mit sichtbarer Auswirkung ändert auch `docs/Benutzerhandbuch.md`. Das gehört als Punkt auf die Checkliste vor dem Commit.
- `scripts/build-help.sh` prüft, dass jeder `HelpAnchor` im Handbuch als `{#…}` existiert. Fehlt einer, bricht der Build ab, damit kein ?-Knopf ins Leere zeigt.
- **Anrede:** Das Handbuch siezt, die Tooltips sind neutral formuliert.
- Bildschirmfotos bitte im Hell-Modus und einheitlich in 2× (Retina) aufnehmen. Ablage: `docs/hilfe-bilder/`.

## 6. Vorgehen und Aufwand

> **Status:** Schritte 1–8 sind umgesetzt (Tooltips, Handbuch, Help Book, Hilfe in der App, Prüfskripte), siehe Meilenstein M7. Offen: Bildschirmfotos (Schritt 5) und das Durchklicken in der laufenden App (Schritt 8).

Reihenfolge Schritt für Schritt. Jeder Schritt ist für sich nutzbar und wird einzeln gebaut und geprüft.

| Schritt | Inhalt | Aufwand |
|---|---|---|
| 1 | Tooltip-Grundlagen: `Tooltips.swift`, `help(_:action:settings:)`, `help(_:disabledReason:)`, `InfoButton` (zunächst ohne Handbuch-Link) | ca. 1 h |
| 2 | Tooltips Priorität A: Import, Assistent und Export (Löschen, Ersetzen, Ziel, gesperrte Knöpfe) | ca. 2 h |
| 3 | Tooltips Priorität B: lange Assistenten-Texte kürzen und mit ⓘ versehen | ca. 2 h |
| 4 | Vorhandene 73 Texte in den Katalog übernehmen, an den Styleguide angleichen, feste Kürzel ersetzen | ca. 1 h |
| 5 | Handbuch fertigstellen: in der App gegenlesen, Anker `{#…}` setzen, Bildschirmfotos aufnehmen, README-Fehler korrigieren | ca. 2 h + Bildschirmfotos |
| 6 | Help Book bauen: `md2help.swift`, `build-help.sh`, `hiutil`, Einbindung in `make-app.sh` und `Info.plist`. **Zuerst ausprobieren, ob die Hilfe-Registrierung klappt** (sonst Rückfallebene) | ca. 3 h |
| 7 | Hilfe in der App: Hilfe-Menü, `HelpAnchor`/`HelpCenter`, ?-Knöpfe in den Dialogen, „Im Handbuch lesen …“ in den ⓘ-Popovern | ca. 2 h |
| 8 | Prüfung: `scripts/check-tooltips.sh`, Anker-Prüfung im Build, Durchklicken in der laufenden App (inklusive gesperrter Knöpfe und Hilfesuche) | ca. 1 h |

Gesamt ca. 14 h ohne Bildschirmfotos. Tooltips der Priorität C können jederzeit nebenbei nachgezogen werden.

---

# Teil B: UI-Design

> **Status Teil B:** umgesetzt auf `integration` (M0–M7); Details und Abweichungen stehen in `docs/UI-Spezifikation.md`, Abschnitt „Umsetzungsstand“.

> Klickbare Mockups (Sichten, Fotobuch, Vergleich, Gestaltungssystem): `docs/UI-Mockup.html`
>
> **Für die Umsetzung verbindlich:** `docs/UI-Spezifikation.md` (Architektur, Komponenten-API, Maße, Zustände, Abnahmekriterien) mit Pixel-Referenz `docs/UI-Mockup.html`. Sie präzisiert dieses Kapitel und weicht in E1–E6 bewusst ab.

## 7. Befund: Wie wirkt die Oberfläche heute?

> **Status:** *historisch.* Der Befund beschreibt den Zustand vor dem Redesign (HSplitView, 71 feste Schriftgrößen, Stufen- und Etikettfarben gleich, Dialoge für Assistent und Import). Behoben: Hülle mit `NavigationSplitView` + Inspektor, Tokens `DK`, Stufen mit eigener Farbe und Symbol, Vergleich, Aktivitätsanzeige.

Photo_sort ist funktional sehr reich, wirkt aber wie eine **Sammlung von Werkzeugen**, nicht wie eine Foto-App aus einem Guss. Vorbilder sind Capture One, DxO PhotoLab, Luminar Neo und Lightroom Classic.

| Thema | Heute (im Code gefunden) | Wirkung |
|---|---|---|
| Erscheinungsbild | folgt dem System; im Hell-Modus weiße Flächen um die Fotos | Fotos wirken flau, Farben werden falsch eingeschätzt. Profi-Apps arbeiten auf **neutralem Dunkelgrau**. |
| Aufbau | `HSplitView` mit Seitenleiste und Hauptbereich; Werkzeugleiste als eigene `HStack`; Schnell-Entwicklung wird zusätzlich eingeblendet | keine feste rechte **Inspektor-Spalte**, keine native macOS-26-Werkzeugleiste (Liquid Glass, anpassbar) |
| Schriften | 71 feste Größen (`.system(size: 8 … 13)`) neben `.caption`, `.caption2` und `.callout` | uneinheitlich; 8–9 pt ist zu klein und skaliert nicht mit |
| Farben | 33× `accentColor`, dazu verstreut `.green`, `.orange`, `.yellow`, `.blue` und 50 verschiedene `opacity(...)`-Werte | Farbe trägt keine klare Bedeutung |
| **Farbkonflikt** | Stufen: Must Have = gelb, Nice = grün, Additional = blau. Farbetiketten: Gelb, Grün, Blau. | Ein gelber Punkt kann „Must Have“ **oder** „Etikett Gelb“ heißen. |
| Ecken und Abstände | Radien 3, 4, 5, 6 und 8 gemischt; Abstände frei gewählt | unruhig |
| Raster-Zelle | Sterne 8 pt, Etikett als 9-pt-Punkt, Auswahl als blaue Fläche mit 22 % Deckkraft, Fokus als 2-pt-Rahmen | Auswahl und Fokus sind schwer zu unterscheiden; Infos sind winzig |
| Lupe | Filmstreifen senkrecht links; kein Vergleich, kein Vorher/Nachher | Beim Aussortieren von Serien fehlt der **Vergleich** am stärksten. |
| Dialoge | Assistent als langes Formular, Import als Dialog plus eigenes Raster, Export als Formular | drei verschiedene Gestaltungen für ähnliche Aufgaben |
| Hintergrundarbeit | Statusmeldungen als Text | kein zentraler Ort für Fortschritt (Analyse, Cache, Export) |

## 8. Gestaltungsprinzipien

> **Status:** umgesetzt. Korrektur zu Prinzip 4: Es gibt **drei** Arbeitsbereiche (Import, Sichten, Fotobuch), **kein** Entwickeln (Schnell-Entwicklung im Inspektor, ⌘E → Landscape Post).

1. **Das Foto ist der Held.** Die Oberfläche ist neutralgrau, ohne Farbstich und zurückhaltend. Farbe kommt nur aus den Fotos und aus Elementen mit Bedeutung.
2. **Farbe heißt immer etwas.** Jede Farbe hat genau eine Bedeutung im ganzen Programm (Kapitel 9.2). Bedeutung wird nie nur über Farbe vermittelt, sondern immer zusätzlich über Symbol oder Text.
3. **Ein Aufbau für alles.** Links steht, *wo* ich bin (Bibliothek), in der Mitte, *was* ich sehe (Raster, Lupe, Vergleich), rechts, *was* ich damit tue (Inspektor). So arbeiten alle Vorbilder.
4. **Arbeitsbereiche statt Dialogstapel.** Importieren, Sichten und Fotobuch sind Arbeitsbereiche, zwischen denen man mit einem Klick oder Kürzel wechselt (⌘1–⌘3; wie die Module in Lightroom oder die Reiter in PhotoLab). Einen Arbeitsbereich „Entwickeln“ gibt es nicht (Entscheidung E1).
5. **Tastatur zuerst, Maus gleichwertig.** Jede häufige Aktion hat ein Kürzel und ist zugleich sichtbar anklickbar.
6. **Dichte wählbar.** Wie viele Infos auf einer Miniatur stehen, stellt der Nutzer ein (wie die Taste `J` in Lightroom).
7. **macOS-nativ.** Native Werkzeugleiste, Liquid Glass nur für schwebende Bedienelemente, SF Symbols, Systemschrift. Ziel ist eine Profi-Foto-App, die sich wie ein Mac-Programm anfühlt, keine Kopie einer anderen App.

## 9. Gestaltungssystem (Design-Tokens)

> **Status:** umgesetzt als `enum DK` in `Sources/PhotoSortUI/Design/DK.swift` (nicht `Design/Theme.swift`, nicht `Theme`). Abweichungen: Tertiärtext **58 %** statt 40 % (Kontrast, `ContrastTests`), Etikett Blau `0x3E63DD`, `micro` = 11 pt fest statt `.caption`. Die Auswahl des Fotoflächen-Tons (Schwarz / Dunkelgrau / Mittelgrau) ist **nicht** umgesetzt: `surface.canvas` ist fest neutralgrau. Das Codebeispiel unten (`enum Theme`) ist historisch; maßgeblich ist `DK.swift`.

Datei `Sources/PhotoSortUI/Design/DK.swift` (im Konzept: `Theme.swift`). **Alle** Farben, Schriften, Abstände und Radien kommen nur noch von dort.

### 9.1 Flächen (dunkles Erscheinungsbild, Standard)

| Token | Wert | Verwendung |
|---|---|---|
| `surface.canvas` | #1B1B1C | Hintergrund hinter Fotos (Raster, Lupe) – wählbar: Schwarz / **Dunkelgrau** / Mittelgrau 18 % / Hell |
| `surface.panel` | #232325 | Seitenleiste, Inspektor |
| `surface.raised` | #2C2C2F | Raster-Zelle, Karten, Eingabefelder |
| `surface.hover` | #353539 | Hover |
| `separator` | weiß 8 % | Trennlinien |
| `text.primary` / `secondary` / `tertiary` | 92 % / 62 % / **58 %** (im Konzept 40 %) | Text in drei Stufen |

- **Erscheinungsbild** (Einstellung): **Dunkel (empfohlen)**, System oder Hell. Hell ist für Präsentationen gedacht. Die Fotofläche bleibt auch dann neutralgrau.
- **Kontrast:** Text mindestens 4,5 : 1. Die Einstellungen „Kontrast erhöhen“ und „Transparenz reduzieren“ werden beachtet.

### 9.2 Farben mit Bedeutung

| Bedeutung | Farbe | Symbol / Form | Anmerkung |
|---|---|---|---|
| Auswahl, Fokus, Hauptaktion | **Akzent** (System-Akzentfarbe, Standard Blau) | Rahmen | nur für „ausgewählt“ und den Hauptknopf |
| Sterne | Weiß 92 % | ★ | Sterne sind nicht gelb, damit sie nicht mit Etiketten verwechselt werden (wie in Capture One) |
| Abgelehnt / Ausschuss | Rot | ⊘, Miniatur auf 40 % abgedunkelt | |
| Farbetiketten | Rot, Gelb, Grün, Blau (`#3E63DD`, Indigo), Lila (Lightroom-Standard) | **Farbstreifen** an der Zelle, Punkt in Listen | gehören nur dem Nutzer |
| **Stufen im Fotobuch** | **eigene Formensprache statt Etikettfarben**: Must Have ◆ Gold-Bernstein #E0A526, Nice ● Petrol #3BA7A0, Additional ▲ Schiefer #8C93A8, Rest ○ Grau | Symbol + Kurzname „MH / N / A / R“ | löst den Farbkonflikt: Stufen haben eigene Töne **und** eigene Symbole |
| Erfolg / Warnung / Fehler | Grün / Orange / Rot (System) | ✓ / ! / ✕ | nur in Meldungen, nie als Zier |
| Handyfoto vs. Kamera | keine Farbe | 📱-Symbol `iphone` / Kamera `camera` | |

### 9.3 Schrift

Nur noch **fünf Stile**, alle mit Dynamic Type und gleichbreiten Ziffern (`monospacedDigit`) für Zahlen:

| Token | macOS-Stil | Verwendung |
|---|---|---|
| `title` | `.title3.weight(.semibold)` | Titel von Arbeitsbereichen und Dialogen |
| `section` | `.subheadline.weight(.semibold)`, Großbuchstaben, Laufweite +0,5 | Abschnittsköpfe in Seitenleiste und Inspektor |
| `body` | `.body` | Listen, Formulare |
| `meta` | `.callout` + `monospacedDigit` | EXIF, Zähler, Werte der Regler |
| `micro` | 11 pt fest (`system(size: 11)`, nie kleiner) | Raster-Overlays, Statusleiste |

Die 71 festen `.system(size:)`-Angaben entfallen. **Untergrenze 11 pt.**

### 9.4 Abstände, Radien, Bewegung

- **Abstände:** 4 · 8 · 12 · 16 · 24 · 32. Nur diese Werte.
- **Radien:** 3 (Miniatur), 6 (Zelle, Feld, Knopf), 10 (Karte, Popover), 14 (Dialog).
- **Bewegung:** 150 ms `easeOut` für Auf- und Zuklappen und Hover, 250 ms für Wechsel des Arbeitsbereichs. Kein Federn. Bei „Bewegung reduzieren“: Überblenden statt Bewegung.
- **Symbole:** SF Symbols, Gewicht *regular*, Darstellung *hierarchical*. Je Funktion ein Symbol (im Code: `Theme.Icon` nicht angelegt; die Symbole stehen an den Verwendungsstellen).

```swift
enum Theme {
    enum Surface { static let canvas = Color(hex: 0x1B1B1C); static let panel = …; static let raised = … }
    enum Tier    { static func color(_ t: CurationTier) -> Color; static func symbol(_ t: CurationTier) -> String }
    enum Label   { static func color(_ name: String) -> Color }
    enum Font    { static let title = …; static let section = …; static let meta = … }
    enum Space   { static let xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0 }
    enum Radius  { static let thumb = 3.0, control = 6.0, card = 10.0, sheet = 14.0 }
    enum Icon    { static let collection = "bookmark", develop = "slider.horizontal.3", … }
}
```

## 10. Fensteraufbau

> **Status:** umgesetzt (`RootView`, `ShellToolbar`, `StatusBar`). Korrekturen: **drei** Arbeitsbereiche, `⌘1`–`⌘3`; das Schaubild zeigt noch „Entwickeln“ und eine Suche (⌘F), beides gibt es nicht.

### 10.1 Grundgerüst

```
┌──────────────────────────────────────────────────────────────────────────────────────┐
│ ◧  Madeira › Capture           [ Import | Sichten | Fotobuch ]                 │ ← native Werkzeugleiste
│                                            ▦ ▢ ◫ ▥   📁   ↗   ◨                     │   (Liquid Glass; Filter in der Filterleiste)
├────────────┬───────────────────────────────────────────────────────────┬─────────────┤
│ BIBLIOTHEK │  Tab 1 · Capture  │ Tab 2 · Fotobuch MH │ +               │ HISTOGRAMM  │
│  Sitzungen │ ┌─────┐ ┌─────┐ ┌─────┐ ┌─────┐ ┌─────┐                    │ ▁▂▅▇▆▃▁     │
│  Ordner    │ │     │ │     │ │     │ │     │ │     │                    │ ISO 200 f/8 │
│ SAMMLUNGEN │ └─────┘ └─────┘ └─────┘ └─────┘ └─────┘                    ├─────────────┤
│  ▾ Fuerte… │ ┌─────┐ ┌─────┐ ┌─────┐ ┌─────┐ ┌─────┐                    │ BEWERTUNG   │
│   ◆ MH  97 │ │     │ │     │ │     │ │     │ │     │                    │ ★★★☆☆  ●●●  │
│   ● N  180 │ └─────┘ └─────┘ └─────┘ └─────┘ └─────┘                    ├─────────────┤
│   ▲ A  300 │                                                           │ SAMMLUNGEN  │
│   ○ R 2950 │                                                           ├─────────────┤
│ FILTER     │                                                           │ ENTWICKELN  │
│ STICHWÖRTER│                                                           │ (Regler)    │
├────────────┴───────────────────────────────────────────────────────────┴─────────────┤
│ 3.527 Fotos · 12 ausgewählt · Filter: ★≥3, RAW        ⟳ Analyse 1.240 / 3.527  ▮▮▮▯ │ ← Statusleiste
└──────────────────────────────────────────────────────────────────────────────────────┘
```

- **Technik:**
  - `NavigationSplitView` (Seitenleiste | Inhalt) mit `.inspector(isPresented:)` für die rechte Spalte.
  - Echte `.toolbar { … }` mit `ToolbarItem(placement:)`; die Werkzeugleiste ist anpassbar (`.toolbar(id:)`).
  - `⌥⌘S` blendet die Seitenleiste ein und aus, `⌥⌘I` den Inspektor, `Tab` beide (wie in Lightroom).
- **Arbeitsbereich-Umschalter** in der Mitte der Werkzeugleiste, Kürzel `⌘1`–`⌘3`:

  | Arbeitsbereich | Mitte | Inspektor rechts |
  |---|---|---|
  | **Import** | Quelle im Raster (`ImportGridView`) | Ziel, Umbenennen, Metadaten, Vorgaben – hat den Import-Dialog ersetzt (der Dialog `PhotoSortImportSheet` ist gelöscht) |
  | **Sichten** | Raster / Lupe / Vergleich / Übersicht | Info (mit Histogramm), Bewertung (mit Stufe), Schnell-Entwicklung |
  | **Fotobuch** | Stufen-Übersicht (Kapitel 12) | Projekt-Einstellungen (der frühere Assistent, `CurationWizardSheet` ist gelöscht), Ergebnis-Zahlen |

- **Statusleiste** unten:
  - zeigt links Zähler und den aktiven Filter (anklickbar zum Zurücksetzen);
  - zeigt rechts eine **Aktivitätsanzeige** für Analyse, Cache-Aufbau, Export und Import;
  - ein Klick öffnet eine Liste aller laufenden Aufgaben mit Abbrechen (wie der Activity Viewer in Capture One).

### 10.2 Seitenleiste (Bibliothek)

> **Status:** umgesetzt auf `DKSidebarSection`/`DKSidebarRow`/`DKTierFillRow` (`Views/Sidebar/`).

- Abschnittsköpfe in Stil `section` (GROSSBUCHSTABEN, grau), aufklappbar. Der Zustand wird gespeichert.
- Rechts bündig steht ein **Zähler** in `meta`-Schrift.
- **Fotobuch-Projekte** zeigen ihre Stufen mit Symbol, Kurzname und **Füllstand gegenüber dem Ziel**, z. B. `◆ Must Have  97/100` mit dünnem Balken.
- Die Zielsammlung (Taste B) erhält ein festes Symbol `target` statt eines Häkchens im Text.
- Die Plus/Minus-Knöpfe sitzen nicht mehr in jeder Sektion, sondern erscheinen beim Hover am Abschnittskopf. Das macht die Leiste ruhiger.

### 10.3 Inspektor (rechts)

> **Status:** teilweise abweichend umgesetzt: Es gibt drei aufklappbare Felder **Info** (Histogramm und Dateidaten), **Bewertung** (Sterne, Etikett, Stufe, Auto-Weiter, „gemischt“) und **Schnell-Entwicklung**. Die Felder „Datei“, „Sammlungen & Stufe“ und „Metadaten“ der Tabelle sind nicht eigenständig umgesetzt (Metadaten-Vorlage nur im Import).

Ein einziger rechter Bereich mit aufklappbaren Feldern, wie die Werkzeug-Reiter in Capture One oder die Palette in PhotoLab. Welche Felder es gibt, hängt vom Arbeitsbereich ab.

| Feld | Inhalt |
|---|---|
| **Histogramm** | RGB-Histogramm plus Kamera, Objektiv, Brennweite, Blende, Zeit, ISO und Belichtungskorrektur in einer Zeile |
| **Bewertung** | Sterne und Etiketten als große Klickflächen; bei Mehrfachauswahl „gemischt“ |
| **Datei** | Name, Ordner (Klick → Finder), Größe, Maße, Aufnahmedatum (EXIF ✓ / Dateidatum ⚠) |
| **Sammlungen & Stufe** | in welchen Sammlungen das Foto ist; im Fotobuch die Stufe als Segment-Schalter ◆ ● ▲ ○ |
| **Schnell-Entwicklung** | Regler in Gruppen (Licht · Farbe · Geometrie), Zahlenfeld zum Eintippen, Doppelklick setzt zurück, Vorher/Nachher-Knopf |
| **Metadaten** | IPTC, Stichwörter |

## 11. Ansichten in der Mitte

> **Status:** umgesetzt, mit den Ausnahmen in 11.2.

### 11.1 Raster

> **Status:** umgesetzt (`ThumbCell`, Zustandsmatrix, Dichte `J`, Stapel `S`).

```
 ┌──────────────────────┐   normal                     ┌──────────────────────┐   Hover
 ┃▌                 🔖 ⚙┃  ← Etikett-Streifen links,    ┃▌        ⓘ        🔖 ⚙┃
 ┃▌                     ┃    Status-Symbole oben rechts ┃▌                     ┃
 ┃▌      [ Foto ]       ┃                               ┃▌      [ Foto ]       ┃
 ┃▌                     ┃                               ┃▌                     ┃
 ┃ ★★★          ◆   📱  ┃  ← Sterne, Stufe, Quelle      ┃ ☆☆☆☆☆  ↺  ↻   ◆ ▾   ┃ ← klickbar
 └──────────────────────┘                               └──────────────────────┘
   DSC_4711.NEF · 14:32     ← nur bei Dichte „Ausführlich“
```

- **Zelle:** `surface.raised`, Radius 6, Foto mit Radius 3, Innenabstand 8.
- **Auswahl:** Akzent-Rahmen 2 pt und eine etwas hellere Zelle.
- **Fokus** (Tastaturposition): **weißer** Rahmen 2 pt, mit Auswahl zusammen Akzent außen und Weiß innen. So sind beide eindeutig unterscheidbar.
- **Abgelehnt / 1★:** Foto auf 40 % abgedunkelt, ⊘ unten links.
- **Info-Dichte** mit Taste `J`, Werte reihum:
  - Nur Bild
  - **Standard** (Sterne, Etikett, Status)
  - Ausführlich (zusätzlich Dateiname, Uhrzeit, Belichtungsdaten)
- **Serien / Motiv-Stapel** (wie die Stapel in Lightroom oder die Varianten in Capture One):
  - Fotos, die der Assistent als ein Motiv bündelt, werden auf Wunsch zu **einer Zelle mit Stapel-Rand und Zahl** (`⧉ 7`).
  - `S` klappt einen Stapel auf und zu.
  - Das ist die wichtigste neue Hilfe gegen „zu viele gleiche Fotos“.

### 11.2 Lupe

> **Status:** teilweise: Filmstreifen unten (`F`), Info `I`, Zoom an der Maus umgesetzt. **Nicht umgesetzt:** Vorher/Nachher, Überbelichtungswarnung `O`, schwebende Glass-Leiste in der Lupe (die Glass-Kapsel gibt es im Vergleich).

- Hintergrund ist `surface.canvas` (wählbar).
- **Filmstreifen unten** (Standard bei allen Vorbildern), wahlweise links; ein- und ausblenden mit `F`.
- **Info-Einblendung** oben links mit `I`, in drei Stufen: aus, Dateiname + Bewertung, volle EXIF-Daten.
- **Vorher/Nachher** mit `<` bei aktiver Schnell-Entwicklung, als geteilte Ansicht oder umschaltbar.
- **Überbelichtungs- und Unterbelichtungswarnung** mit `O` (rot/blau eingefärbt), später.
- Bedienelemente schweben als **Glass-Leiste** unten in der Mitte und blenden bei Mausruhe aus.

### 11.3 Vergleich (neu, Kürzel `C` bzw. `N`)

> **Status:** umgesetzt. **Korrektur:** `⏎` macht den Kandidaten zum neuen fixierten Foto; **`⌥⏎`** tauscht die Stufen von A und B (nur in einer Fotobuch-Sammlung, mit ⌘Z rückgängig). In der Übersicht übernimmt `⏎` die verbleibenden Fotos in die Auswahl.

Für die Fotobuch-Auswahl ist das der **wichtigste Neuzugang**.

```
┌─────────────────────────────┬─────────────────────────────┐
│  ★ AUSWAHL (fixiert)        │  KANDIDAT  ← → blättern     │
│        [ Foto A ]           │        [ Foto B ]           │
│  ★★★  ◆ Must Have           │  ★★★★ ● Nice                │
└─────────────────────────────┴─────────────────────────────┘
  ↑ Zoom und Ausschnitt synchron      ⏎ = B wird fixiert · ⌥⏎ = Stufen tauschen
```

- **2-up (`C`):** Das linke Foto bleibt fixiert, rechts blättert man durch die Kandidaten. Zoom und Ausschnitt laufen synchron, so lässt sich die Schärfe vergleichen.
  - `⏎` macht den Kandidaten zum neuen fixierten Foto; `⌥⏎` **tauscht** die Stufen von A und B.
- **Übersicht (`N`):** Alle ausgewählten Fotos, z. B. ein Motiv-Stapel, werden nebeneinander eingepasst. Mit `⌫` fliegt eines aus der Übersicht, bis das beste übrig bleibt (wie die Survey-Ansicht in Lightroom).

## 12. Arbeitsbereich „Fotobuch“

> **Status:** umgesetzt (`Views/Photobook/`: Projektwahl, Kopf, Tages-Streifen, Bänder mit Drag & Drop, Inspektor, Stapel). Das frühere `CurationWizardSheet` ist gelöscht. Der „kurze Einstieg mit drei Schritten“ ist nicht als eigener Ablauf umgesetzt: Ohne Projekt zeigt der Arbeitsbereich einen Leerzustand mit der Aktion „Neues Projekt“.

Der Assistent wird vom Formular-Dialog zum **eigenen Arbeitsbereich**:

```
┌──────────────────────────────────────────────────────────────┬────────────────────┐
│ Madeira 2026                         [Neu verteilen ⟳] │ PROJEKT            │
│                                                              │  Quellen  3 · 3527 │
│ TAGE  ▁▃▇▅▆▂▁▄▆▇▅   (Balken = Fotos je Tag, Punkte = MH)     │  Zeitraum 14.–24.11│
│       14 15 16 17 18 19 20 21 22 23 24                       │  Ziel 100/180/300  │
├──────────────────────────────────────────────────────────────┤  Handy auto 40 %   │
│ ◆ MUST HAVE  97/100 ▮▮▮▮▮▮▮▮▮▯                               │  Regeln   6/6      │
│ [■][■][■][■][■][■][■][■][■][■][■][■] …                       ├────────────────────┤
│ ● NICE  180/180                                              │ ERGEBNIS           │
│ [■][■][■][■][■][■][■][■][■][■][■][■] …                       │  Handy MH 38 · N 71│
│ ▲ ADDITIONAL  300/300   ▸                                    │  Ausgeschl. Zeit 412│
│ ○ REST  2950            ▸                                    │                    │
└──────────────────────────────────────────────────────────────┴────────────────────┘
```

- **Oben ein Tages-Streifen:** Er zeigt die Verteilung je Urlaubstag. Ein Klick auf einen Tag filtert alle Stufen auf diesen Tag. Lücken („Tag 19 hat kein Must Have“) sieht man sofort.
- **Darunter die Stufen** als aufklappbare Bänder mit Füllstand. Fotos lassen sich **per Drag & Drop zwischen den Bändern verschieben**; `⌥1`–`⌥4` funktionieren weiter.
- **Rechts im Inspektor** stehen die heutigen Assistenten-Abschnitte (Quellen, Zeitraum, Zielgrößen, Handyfotos, Regeln) als aufklappbare Felder.
  - Die Analyse läuft über die Aktivitätsanzeige in der Statusleiste, nicht mehr blockierend im Dialog.
- **Erster Start:** Ein kurzer Einstieg mit drei Schritten führt durch das Projekt: Name, Quellen, Analysieren. Danach öffnet sich direkt der Arbeitsbereich.

## 13. Dialoge, Meldungen, Leerzustände

> **Status:** umgesetzt (`DKSheet`, `DKEmptyState`, `DKBanner`, `ToastCenter`). Abweichung beim Export: statt einer Rezept-Liste links gibt es ein Auswahlmenü **Rezept** mit „Als Rezept sichern …“; die Vorschau „97 Dateien · ca. 820 MB“ ist nicht umgesetzt (nur „Titel · n Fotos“). Bestätigungen laufen als `confirmationDialog`.

- **Dialoge** (Export, Umbenennen, Neue Sammlung) folgen einem Aufbau:
  - Titel im Stil `title`, Inhalt als `Form(.grouped)`;
  - unten links der ?-Knopf (Hilfe, Kapitel 5), unten rechts „Abbrechen“ und die Hauptaktion in Akzentfarbe;
  - Radius 14.
- **Export** wird wie die Export-Dialoge der Vorbilder gestaltet: links **Rezepte** (z. B. „Fotobuch 3600 px“, „Web 2048 px“), rechts deren Einstellungen und unten eine Vorschau „97 Dateien · ca. 820 MB“.
- **Bestätigungen** gibt es nur bei Unumkehrbarem (Karte löschen, Projekt ersetzen). Alles andere ist ohne Rückfrage, aber mit ⌘Z rückgängig zu machen, plus kurzer Rückmeldung (Toast) unten: „3 Fotos nach Nice verschoben · Rückgängig“.
- **Leerzustände** statt leerer Flächen: ein großes Symbol, ein Satz und **eine** Aktion. Beispiele:
  - „Noch keine Sitzung geöffnet – Sitzung öffnen“
  - „Diese Stufe ist leer – Fotos mit ⌥1 hierher verschieben“
- **Fehler** als Hinweisleiste über dem Inhalt (orange) mit Aktion, z. B. „Laufwerk nicht verbunden – Erneut versuchen“, nicht nur in der Statuszeile.

## 14. Barrierefreiheit und Qualität

> **Status:** umgesetzt (M7: Zellen, Segment, Etikett, Histogramm, Reduce Motion, Kontrast-Test). Es gibt `#Preview`s (dunkel und hell) in 27 Dateien, aber **keine Snapshot-Tests**. `scripts/check-design.sh` prüft gegen `Design/` (nicht `Theme.swift`).

- Bedeutung nie nur über Farbe (Stufen-Symbole, Etikett-Namen im Tooltip).
- Alle Bedienelemente haben `accessibilityLabel`. VoiceOver liest die Raster-Zelle als „DSC_4711, 3 Sterne, Etikett Grün, Must Have“.
- Tastaturfokus ist immer sichtbar (Kapitel 11.1).
- **Prüfung:**
  - Für jede Ansicht gibt es eine **SwiftUI-Vorschau** (`#Preview`) mit Beispielfotos, dunkel und hell.
  - Ein Skript `scripts/check-design.sh` meldet neue feste `.system(size:)`-Angaben, `Color(red:…)` und Farbnamen außerhalb von `Theme.swift`.

---

## 15. Gesamtreihenfolge (Hilfe und UI-Design)

> **Status:** alle Phasen im Code umgesetzt (M0–M7); die Abnahme in der laufenden App und die Bildschirmfotos stehen aus. Korrektur: D7 enthält nur noch den Arbeitsbereich **Import** (kein „Entwickeln“); die Aufwandsangaben sind die ursprüngliche Schätzung.

**Wichtig:** Das UI-Design ändert Aufbau und Bedienelemente. Deshalb kommen **Design-Grundlagen vor den Tooltips**, und **Bildschirmfotos für das Handbuch erst nach dem Redesign**. Sonst entsteht doppelte Arbeit.

| Phase | Inhalt | Aufwand |
|---|---|---|
| **D1** | Tokens `DK` in `Design/DK.swift` (statt `Theme.swift`), dunkles Erscheinungsbild mit Einstellung, neue Stufen-Farben und -Symbole (Farbkonflikt lösen), Schriften vereinheitlichen | ca. 4 h |
| **D2** | Grundgerüst: `NavigationSplitView` + `.inspector`, native Werkzeugleiste, Statusleiste mit Aktivitätsanzeige | ca. 6 h |
| **D3** | Raster-Zelle neu (Auswahl/Fokus, Info-Dichte `J`), Seitenleiste mit Füllständen | ca. 4 h |
| **D4** | Inspektor-Felder: Histogramm/Info, Bewertung, Sammlungen & Stufe, Schnell-Entwicklung umziehen | ca. 6 h |
| **D5** | Lupe (Filmstreifen unten, Info-Einblendung, Vorher/Nachher) und **Vergleich 2-up / Übersicht** | ca. 8 h |
| **D6** | Arbeitsbereich **Fotobuch** (Tages-Streifen, Stufen-Bänder, Drag & Drop, Assistent als Inspektor), Motiv-Stapel im Raster | ca. 10 h |
| **D7** | Arbeitsbereich Import (kein Entwickeln), Export mit Rezepten, Dialoge und Leerzustände vereinheitlichen | ca. 8 h |
| **H1–H4** | Tooltip-Schritte 1–4 (Kapitel 6) auf dem neuen Design | ca. 6 h |
| **H5–H8** | Handbuch fertigstellen und Bildschirmfotos aufnehmen, Help Book bauen, Hilfe-Menü und ?-Knöpfe einbauen, Prüfung (Kapitel 6, Schritte 5–8) | ca. 8 h + Bildschirmfotos |
| **D8** | Barrierefreiheit, `check-design.sh`, `#Preview`s, Feinschliff | ca. 3 h |

Die neuen Einzeltasten (`J`, `C`, `N`, `S`, `F`, `I`; `O` ist nicht umgesetzt) überschneiden sich nicht mit den Standard-Belegungen. **Korrektur nach Abgleich mit `docs/UI-Spezifikation.md`:** Im Preset Capture One ist `b` bereits Etikett Blau, die Zielsammlung-Taste `B` ist dort heute wirkungslos. Deshalb laufen künftig alle Einzeltasten über einen zentralen `KeyRouter` mit Konfliktprüfung (Spezifikation Kap. 2.2 und 8); im Capture-One-Preset liegt die Zielsammlung jetzt auf **⇧B**. Für UI-Details ist die Spezifikation verbindlich, die Reihenfolge steht im Umsetzungsplan.

**Gesamt ca. 63 h.** Jede Phase ist für sich lauffähig, wird einzeln gebaut (`make-app.sh`) und in der App geprüft, bevor die nächste beginnt. Wer nur den größten Nutzen will, macht **D1, D3, D5 (Vergleich) und D6** zuerst. Das sind die Punkte, die beim Fotobuch-Aussortieren direkt Zeit sparen.
