# Photo_sort

[English](README.md) · **Deutsch**

Schnelle macOS-App (SwiftUI, macOS 26+) zum **Importieren, Sichten, Bewerten, Organisieren, intelligenten Vorauswählen und Fotobuch-Exportieren** großer Fotoarchive – ausgelegt für Capture One–Sessions, RAW-Archive (z. B. Nikon NEF) und Handyfotos sowie das Zusammenspiel mit **Landscape Post**.

**Voraussetzungen:** Mac mit Apple-Chip (M1 oder neuer) und macOS 26 oder neuer. Capture One, DxO PhotoLab, Luminar Neo und Landscape Post sind nicht nötig. Alle Fotos und Analysen bleiben auf dem Mac.

**Sprachen:** Deutsch und Englisch. Die App folgt der Sprache des Macs; jede andere Sprache bekommt Englisch.

**Installation:** ZIP öffnen, `Photo_sort.app` in den Ordner *Programme* ziehen und starten. Blockiert macOS den ersten Start: *Systemeinstellungen ▸ Datenschutz & Sicherheit ▸ Dennoch öffnen*.

![Photo_sort im Arbeitsbereich Sichten](docs/bilder/hauptfenster.png)

---

## Bedienung in Kürze

- **Drei Arbeitsbereiche:** *Import* (`⌘1`), *Sichten* (`⌘2`) und *Fotobuch* (`⌘3`), umschaltbar in der Werkzeugleiste.
- **Inspektor** rechts (`⌥⌘I`) mit Info, Bewertung und Schnell-Entwicklung; **Filterleiste** unter der Werkzeugleiste; **Statusleiste** unten.
- **Ansichten:** Raster (`G`), Lupe (`E`), **Vergleich** (`C`; `⏎` fixiert den Kandidaten, `⌥⏎` tauscht die Stufen) und **Übersicht** (`N`). Mit `J` wechselt die Info-Dichte der Miniaturen, mit `S` klappen Stapel ähnlicher Fotos auf und zu.
- **Fotobuch-Arbeitsbereich:** Stufen-Bänder mit Drag & Drop, Tages-Streifen als Filter. Ein Assistent führt Schritt für Schritt durch Fotobuch und Jahreskalender; im Expertenmodus stehen alle Einstellungen rechts.
- **Themen:** Regler für den Anteil von Menschen, Landschaft, Vögeln, Insekten, anderen Tieren, Pflanzen und Gebäuden.
- **Export mit Rezepten** (`⇧⌘E`): ausgewählte Fotos in mehreren Formaten in einem Durchgang. Der Fotobuch-Export hat eigene Rezepte; das **Erscheinungsbild** (Dunkel/System/Hell) stellen Sie in den Einstellungen ein.
- Hilfe: Handbuch in `docs/Benutzerhandbuch.md` und auf Englisch in `docs/UserGuide.en.md` (erscheint in der App unter *Hilfe*); Tooltips an allen Symbol-Knöpfen.
- Barrierefreiheit: VoiceOver-Beschriftungen, Bedienung per Tastatur, *Bewegung reduzieren* und *Kontrast erhöhen* werden beachtet.

---

## Funktionsumfang

### 1. Bibliothek, Sessions & Ordnerverwaltung
- **Capture One–ähnliche Seitenleiste:** *Bibliothek*, *Session-Ordner* (`Capture`, `Selects`, `Output`, `Trash`), *Session-Alben* (manuell & intelligent), *Session-Favoriten*, *Sammlungen*, *Systemordner*, *Filter* und *Schlüsselwörter*.
- **Datei- & Ordner-Operationen:** Umbenennen, Verschieben, Kopieren, Duplizieren, neuer Unterordner und sicheres Löschen (immer in den Session- oder macOS-Papierkorb, niemals destruktiv) – inkl. Mitnahme von XMP- und Capture One–Sidecars sowie **`⌘Z` Rückgängig**.
- **Tab-Leiste & Multi-Ordner-Ansicht:**
  - **Doppelklick in der Seitenleiste** öffnet Ordner, Alben und Sammlungen in einem zusätzlichen Tab; Umbenennen mit `⏎` oder Rechtsklick.
  - Eindeutige Ordner-/Tab-Namen (z. B. `2026-05-15_Madeira › Capture` statt nur `Capture`).
  - **Drag & Drop Tab-auf-Tab** zum Zusammenführen mehrerer Ordner in einen gemeinsamen Tab; Rechtsklick zum Aufteilen (*„In N einzelne Tabs aufteilen“*) oder Zusammenführen aller Ordner-Tabs.
  - **Tab-Übersicht per Klick:** zeigt Anzahl der Fotos, Gesamtgröße (MB/GB, asynchron berechnet) und alle enthaltenen Ordner.

### 2. Sichten, Vollbild-Lupe & Bewertungen
- **Rasteransicht:** schnelle 2-Phasen-Ladung (sofortige Stubs + asynchrones EXIF/Rating-Nachladen), `i`-Info-Popover mit Metadaten & vollständigem Dateipfad, Badges für Importstatus, Sammlung (`🔖`), Farbmarkierung und Schnell-Entwicklung.
- **Vollbild-Lupe:**
  - Doppelklick auf ein Bild (oder `Leertaste`) öffnet die Lupe und blendet die linke Navigationsleiste automatisch ein/aus; erneuter Doppelklick (oder `Esc`) kehrt ins Raster zurück.
  - **Filmstreifen** zum schnellen Blättern.
  - **100-%-Zoom (`Z`, `⌘+`/`⌘-`/`⌘0`, Trackpad-Pinch)** mit 2-stufigem Nachladen in voller Auflösung und Panning per Drag.
- **Sterne & Farbmarkierungen:** per Rechtsklick-Kontextmenü oder frei konfigurierbare Tastenkürzel in den **Einstellungen (`⌘,`)** inkl. Presets für **Lightroom / Adobe Bridge** und **Capture One** sowie Konflikterkennung.

### 3. Virtuelle Sammlungen & Projekte
- Session-unabhängige Sammlungen (gespeichert in `collections.json`), die nur auf die Originale verweisen – Dateien werden nicht verschoben oder dupliziert.
- Hinzufügen per Rechtsklick, Drag & Drop oder Taste **`B`** (Zielsammlung; im Capture-One-Schema **`⇧B`**).
- **Quellordner öffnen:** Alle Quellordner einer Sammlung lassen sich mit einem Klick in einem gemeinsamen Tab oder als separate Tabs öffnen.
- Pfade werden beim Umbenennen/Verschieben von Fotos oder Ordnern automatisch aktualisiert.

### 4. Vorauswahl- & Fotobuch-Assistent (Arbeitsbereich *Fotobuch & Kalender*, `⌘3`)
Ein neues Projekt beginnt mit dem Assistenten (Fotos, Zeitraum, Umfang, Themen, Feinheiten, Ergebnis). Im Expertenmodus stehen die Einstellungen rechts (`Analysieren`, `Sammlungen anlegen`). Automatische Vorsortierung großer Urlaubsarchive (3.000–4.000+ Kamera- und Handyfotos) in **4 Stufen**: **Must Have**, **Nice**, **Additional** und **Rest**.
- **100 % lokal auf dem Mac (Vision Neural Engine + Accelerate):**
  - Ästhetik-Score & automatische Ausschuss-Erkennung (`isUtility`: Screenshots, Belege, Verwackler → *Rest*).
  - Motiv-Clustering über Vision-FeaturePrints (`vDSP`-Distanz) – bündelt Serien und gleiche Motive auch über Kamera + Handy hinweg, sodass pro Motiv das beste Bild in *Must Have* landet.
  - **Sterne-Schema:** 5★ ausgezeichnet (immer *Must Have*, pro Motiv das beste) · 3★ Standard · 4★/2★ Fokus- bzw. Belichtungsreihe (Bilder im Abstand ≤ 30 s zählen als **ein** Motiv – nur das beste Bild je Stufe) · 1★ Ausschuss (immer *Rest*).
  - **Unbewertete & Handyfotos:** Unbewertet zählt wie 3★ (Standard). Handyfotos (alle Geräte gleich) erhalten automatisch einen fairen Anteil je Stufe – entsprechend ihrem Anteil an den *unterschiedlichen Motiven*. Zeigen Kamera und Handy dasselbe Motiv, gewinnt meist das Kamera-RAW.
  - **Vielfalt:** je Motiv höchstens 1 Bild in *Must Have* und *Nice*, 2 in *Additional*; sehr ähnliche Bilder innerhalb von 15 min landen nicht in derselben Stufe.
  - Optionale Gesichtsqualitäts-Prüfung, Schärfe-/Belichtungsanalyse, Respektieren bestehender Sterne/Ablehnungen und **gleichmäßige Abdeckung aller Urlaubstage**.
- **Mehrere Sessions & Handyfotos kombinieren:**
  - Zweispaltiges Auswahlfenster (*„Sessions …“*) mit Suchfeld, **`⇧`-/`⌘`-Mehrfachauswahl**, `+`/`−`, Doppelklick, `⌫` und Drag & Drop aus dem Finder.
  - Überspringt optional automatisch `Trash/` und `Output/` in Session-Ordnern.
  - **Nachträglich erweiterbar:** Rechtsklick auf eine Projekt → *„Projekt bearbeiten (Ordner, Zeitraum, Zielgrößen) …“*.
- **Zeitraum-Filter (EXIF-Aufnahmedatum):** Vorauswahl auf einen Zeitraum (Von/Bis, tagesgenau) eingrenzen, z. B. nur die Urlaubstage aus einem gemischten Handy-Ordner. Fotos außerhalb landen in keiner Stufe; Fotos ohne EXIF-Datum (Screenshots, Messenger-Bilder) wahlweise behalten. Wirkt nach der Analyse live ohne Neu-Analyse.
- **Schneller binärer Cache (`analysis_cache_v2.plist`):** bereits analysierte Fotos werden sofort aus dem Cache geladen; Änderungen an Zielzahlen berechnen die 4 Stufen in wenigen Millisekunden neu.
- **Aufklappbare Projekt-Gruppe & schnelle Triage:** Die 4 Stufen erscheinen gruppiert unter *Projekte* (automatischer Namensvorschlag aus den Quellordnern). Mit **`⌥1`–`⌥4`** verschiebst du Fotos direkt nach *Must Have / Nice / Additional / Rest* (anpassbar in `⌘,`), mit **`⌥↑`** / **`⌥↓`** eine Stufe hoch bzw. runter – jeweils mit `⌘Z` rückgängig. Der Fokus springt danach zum nächsten Foto.
- **Projekt bearbeiten & umbenennen:** Rechtsklick auf das Projekt → *„Projekt bearbeiten (Ordner, Zeitraum, Zielgrößen) …“* öffnet das Projekt im Arbeitsbereich *Fotobuch & Kalender* mit den gespeicherten Ordnern, Zielgrößen und dem Zeitraum (*„Sammlungen aktualisieren“* ersetzt die Stufen); *„Projekt umbenennen …“* ändert nur den Namen.

### 5. Schnell-Entwicklung, Export & *Landscape Post*
- **Non-destruktive Schnell-Entwicklung** (Bereich *Schnell-Entwicklung* im Inspektor, `⌥⌘I`): *Auto-Optimieren*, *Belichtung*, *Lichter*, *Tiefen*, *Kontrast*, *Dynamik*, *Temperatur*, *Tönung*, *Gerade richten* und *Beschnitt* (`3:2`, `4:3`, `16:9`, `1:1`) – mit Live-Vorschau in der Lupe sowie Kopieren/Einfügen auf mehrere Fotos.
- **Fotobuch-JPEG-Export** (auf Sammlungen, Projekt-Gruppen oder Auswahlen): entwickelt RAWs (`CIRAWFilter`) & JPEGs nach sRGB, wählbare lange Kante (z. B. `3600 px` für 300 DPI), JPEG-Qualität, chronologische Nummerierung (`001_…`, `002_…`) und automatisches Vorziehen bereits fertig entwickelter Dateien aus dem Session-`Output/`-Ordner.
- **Export mit Rezepten** (`⇧⌘E`, Kontextmenü, Werkzeugleiste): TIFF 16 Bit, JPEG, HEIC oder PNG 16 Bit mit Farbraum, langer Seite, Ausgabeschärfung und Unterordner je Rezept. Alle angehakten Rezepte laufen in einem Durchgang, Schnell-Entwicklung und Metadaten werden übernommen, vorhandene Dateien nie überschrieben. Die Rezepte teilt sich Photo_sort mit *Landscape Post*.
- **Übergabe an *Landscape Post*:** `⌘E`, Rechtsklick oder Werkzeugleisten-Knopf *„Landscape Post“* übergibt ausgewählte Originale direkt an *Landscape Post*.

### 6. Importieren (Arbeitsbereich *Import*, `⌘1` bzw. `⇧⌘I`)
- **Eigener Arbeitsbereich statt Dialog:** Quelle oben, Raster in der Mitte, Optionen (Ziel, Umbenennen, Metadaten, Sekundärziel, Vorgaben) im Inspektor. Der Import läuft im Hintergrund weiter; Fortschritt in der Statusleiste.
- **Erkennung bereits eingespielter Aufnahmen:** kombiniert das Import-Protokoll (`Importe.json`) mit dem Zielordner-Abgleich; klare `NEU`- und `✓ Importiert`-Badges (inkl. Zielpfad im Tooltip) und Warnleiste bei drohendem Doppel-Import.
- **Kombinierbare Filter & Selektionen:** Status (`Alle`, `Nur neue`, `Importiert`, `Ausgewählt`, `Offene neue`), Dateityp, Aufnahmetage (Mehrfachauswahl), Kameras, Sterne, Suche, Tages-Gruppierung sowie Selektions-Werkzeuge (`Gefilterte`, `+ Hinzufügen`, `− Abziehen`, `Nur neue`, `Umkehren`, `Keine`), `⇧`-Bereichsauswahl und Doppelklick-Großvorschau.

---

## Wichtige Tastenkürzel

| Taste | Funktion |
|---|---|
| `Leertaste` / Doppelklick | Zwischen Raster und Vollbild-Lupe wechseln |
| `Esc` | Vollbild-Lupe verlassen |
| `Z` | In der Lupe zwischen Einpassen und **100 %** umschalten |
| `⌘+` / `⌘-` / `⌘0` | In der Lupe vergrößern / verkleinern / einpassen |
| `←` `→` (und `↑` `↓` in Lupe) | Zum vorherigen / nächsten Bild blättern |
| `1`–`5`, `0`, `X` | Sterne / Ablehnen (Standard Lightroom/Bridge; anpassbar in `⌘,`) |
| `6`–`9`, `L` | Farbmarkierungen (anpassbar in `⌘,`) |
| `B` (Capture One: `⇧B`) | Auswahl zur Zielsammlung hinzufügen / entfernen |
| `⌘1` / `⌘2` / `⌘3` | Arbeitsbereich Import / Sichten / Fotobuch |
| `G` / `E` / `C` / `N` | Raster / Lupe / Vergleich / Übersicht |
| `J` / `S` | Info-Dichte der Miniaturen / Stapel auf- und zuklappen |
| `⏎` / `⌥⏎` (Vergleich) | Kandidat fixieren / Stufen tauschen |
| `⌥1` / `⌥2` / `⌥3` / `⌥4` | In einer Vorauswahl-Gruppe nach Must Have / Nice / Additional / Rest verschieben (anpassbar in `⌘,`) |
| `⌥↑` / `⌥↓` | In einer Vorauswahl-Gruppe eine Stufe hoch- / abstufen |
| `⌫` (in Sammlung) | Verweis aus Sammlung entfernen (Original bleibt erhalten) |
| `⌘⌫` | In Session-Papierkorb bzw. macOS-Papierkorb legen |
| `⇧⌘E` | Ausgewählte Fotos exportieren |
| `⌘J` | In den Session-Auswahlordner (`Selects`) verschieben |
| `⌘Z` | Letzte Datei- oder Sammlungs-Aktion rückgängig machen |
| `⇧⌘I` | Arbeitsbereich Import öffnen |
| `⌥⌘S` / `⌥⌘I` | Seitenleiste / Inspektor ein-/ausblenden |
| `⌘,` | Einstellungen (Tastenkürzel & Presets) öffnen |

---

## Lokale Speicherorte

| Datei / Ordner | Inhalt |
|---|---|
| `~/Library/Application Support/Photo_sort/collections.json` | Virtuelle Sammlungen & Vorauswahl-Projektgruppen |
| `~/Library/Application Support/Photo_sort/quick_develop.json` | Non-destruktive Schnell-Entwicklungen |
| `~/Library/Application Support/Photo_sort/analysis_cache_v2.plist` | Binärer Cache der lokalen Vision-Bildanalyse |
| `~/Library/Application Support/Photo_sort/photo_metadata_cache.plist` | Cache für EXIF-Daten & Bewertungen (sofortiges Öffnen großer Sammlungen) |
| `~/Library/Caches/Photo_sort/thumbs` | Vorschaubilder bis 800 px (höchstens rund 500 MB) |
| `~/Library/Application Support/Landscape Post/Export-Rezepte.json` | Gemeinsame Export-Rezepte (mit *Landscape Post*) |
| `~/Library/Application Support/Landscape Post/Importe.json` | Gemeinsames Import-Protokoll (mit *Landscape Post*) |
| `~/Library/Application Support/Landscape Post/Import-Vorgaben/` | Gespeicherte Import-Vorgaben |

---

## Projektstruktur

- `Sources/PhotoSortCore/` — Plattformunabhängige Kernlogik (Sessions, XMP/Capture One, Dateioperationen, Import-Planer, `ShortcutSettings`, `VirtualCollections`, `PhotoCuration`, `QuickDevelop` & `PhotobookExporter`).
- `Sources/PhotoSortUI/` — SwiftUI-Oberfläche: `Design/` (Design-Tokens und Komponenten `DK…`), `Views/` (Shell, Seitenleiste, Raster, Lupe, Vergleich, Inspektor, Fotobuch, Import), `Model/`, `Help/` (Hilfefenster), Einstellungen, Vorauswahl-Assistent, Schnell-Entwicklung, Fotobuch-Export.
- `Sources/PhotoExport/`, `Sources/PhotoExportUI/` — Export-Modul (Rezepte, Formate, Farbräume, Schärfung, IPTC) und sein Dialog, auch für *Landscape Post* nutzbar.
- `Sources/Photo_sort/` — App-Einstiegspunkt (`PhotoSortApp.swift`).
- `Sources/GridBench/` — Messprogramm für das Raster (`docs/Messung-Raster.md`).
- `Tests/PhotoSortCoreTests/`, `Tests/PhotoSortUITests/` — Unit-Tests für Kernmodule, `KeyRouter`, Modelle (Sichten, Vergleich, Fotobuch, Import, Export-Rezepte) und den Kontrast der Design-Tokens.
- `scripts/make-app.sh` — Baut das fertige macOS-Bundle `build/Photo_sort.app`.
- `scripts/build-help.sh` — Erzeugt die Hilfeseiten aus `docs/Benutzerhandbuch.md` und `docs/UserGuide.en.md` (Konverter `scripts/md2help.swift`; prüft die Kennungen aus `scripts/help-anchors.txt` gegen `{#…}` im Handbuch).
- `Localization/` — Texte der Oberfläche auf Deutsch und Englisch; `scripts/check-l10n.sh` findet fehlende Übersetzungen.
- `docs/` — `Benutzerhandbuch.md`, `UserGuide.en.md`, `UI-Spezifikation.md`, `Konzept.md`, `Messung-Raster.md`, `Bildschirmfotos.md` (Arbeitsanleitung), `UI-Mockup.html`.
- `scripts/check-design.sh`, `scripts/check-tooltips.sh` — Qualitätsprüfungen (Design-Tokens, Tooltips an Symbol-Knöpfen); `--strict` liefert Exit 1.

---

## Build & Tests

```bash
# Unit-Tests ausführen
swift test

# Release-App bauen (erzeugt build/Photo_sort.app)
./scripts/make-app.sh

# Archiv für die Weitergabe (build/Photo_sort-VERSION.zip mit SHA-256); Signatur siehe Kopf des Skripts
./scripts/make-release.sh

# App starten
open build/Photo_sort.app

# Hilfeseiten allein bauen (make-app.sh ruft es auf)
./scripts/build-help.sh

# Rasterleistung messen (docs/Messung-Raster.md)
swift run -c release GridBench --folder ~/Pictures/EinOrdnerMitFotos
```

---

## Sicherheit und Datenschutz

Eine App, die Fotos verschieben und löschen kann, muss besonders sorgfältig sein. Darauf achte ich:

- **Alles bleibt auf deinem Mac.** Die Bildanalyse läuft mit Apples Vision auf dem Mac. Die App lädt nichts hoch, sammelt keine Daten, braucht kein Konto und baut selbst keine Verbindung ins Internet auf.
- **Löschen heißt Papierkorb.** Gelöschte Fotos und Ordner kommen in den Papierkorb der Session oder von macOS, nie sofort ganz weg. RAW-Dateien werden nie verändert.
- **Vorbereitet auf fremde Dateien.** Dateien und Dateinamen aus fremden Ordnern können keine Programme starten und keine Befehle einschleusen. Der Quelltext wird gezielt auf solche Lücken durchgesehen, Funde werden behoben und mit Tests abgesichert.
- **Offen und nachprüfbar.** Der ganze Quelltext steht hier. Wer der fertigen App nicht vertraut, kann sie selbst bauen.

**Download prüfen (freiwillig):** So siehst du, ob dein ZIP genau die Datei von hier ist und unterwegs nicht beschädigt oder ausgetauscht wurde.

1. Im Terminal eingeben: `shasum -a 256 ~/Downloads/Photo_sort-<Version>.zip`
2. Die lange Zeichenfolge mit der vergleichen, die unter [Releases](https://github.com/nashxx300/Photo_sort/releases/latest) neben der Datei steht (`sha256:…`). Stimmen beide überein, ist alles in Ordnung. Vor einem übernommenen GitHub-Konto schützt das nicht.

**Sicherheitslücke gefunden?** Bitte nicht öffentlich als Issue melden, sondern vertraulich, wie in [SECURITY.md](SECURITY.md) beschrieben.

---

## Unterstützen

Photo_sort ist kostenlos und bleibt es. Wer sich bedanken möchte, kann mir gerne einen
[Kaffee spendieren](https://ko-fi.com/nashxx300) ☕. Genauso freue ich mich über Wünsche und Fehlermeldungen.

---

## Lizenz

MIT, siehe [LICENSE](LICENSE).
