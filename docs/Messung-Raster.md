# Messung Raster (Entscheidung E3): LazyVGrid vs. NSCollectionView

Stand: 4. 12. 2026 · Werkzeug: `Sources/GridBench` · Raster: `Sources/PhotoSortUI/Views/Grid/ThumbGrid.swift`

## Methode

- `GridBench` öffnet ein Fenster (1400 × 900) mit `ThumbGrid` (Variante A = `LazyVGrid` in `ScrollView`), 4.000 Zellen, Zellbreite 160 pt, Zellen komplett mit Overlays (Sterne, Etikett-Streifen, Stufen-Abzeichen, Statussymbole, Stapel, abgelehnt, jede 37. Zelle ausgewählt).
- Bilder: 64 vorab erzeugte synthetische Bitmaps (400 × 300), reihum verteilt. Das misst das **Raster** (Layout, Zellerzeugung, Rendering), nicht die Dekodierung. Mit `--folder PFAD` werden stattdessen echte Dateien über `ThumbnailCache` geladen (Wiederholung, bis 4.000 Zellen voll sind).
- 2 s Anlaufzeit, dann scrollt ein `CADisplayLink` (am Fenster-View) mit konstanter Geschwindigkeit von oben nach unten und zurück (`--passes` Hin-/Rückläufe). Pro Tick wird `ScrollPosition.scrollTo(y:)` gesetzt.
- Gemessen wird der Abstand zwischen zwei Display-Link-Ticks auf dem Hauptthread (die ersten 5 Ticks werden verworfen). Ein blockierter Hauptthread verlängert den Abstand direkt.
- Ausgabe: Mittel, p50/p95/p99, Maximum, effektive fps, Anzahl Frames > 16 / 20 / 33 / 50 ms und „relative Hänger“ (> 1,5 × Soll-Intervall des Displays). Zusätzlich `os_signpost` (Subsystem `PhotoSort.GridBench`, Kategorie `scroll`, Intervall „Scroll“, Ereignis „Haenger“ je Frame > 16 ms) für Instruments.
- Ein Wachhund bricht nach 8 s ohne Display-Link-Tick mit Teilergebnis und Exit-Code 2 ab (Fenster verdeckt, Display aus, kein Window-Server).

## Messwerte

Testgerät: MacBook, integriertes Retina-Display, das macOS in dieser Sitzung mit **48 Hz** meldete (nicht 60/120). Release-Build.

| Lauf | Zellbreite | Geschwindigkeit | Frames | Mittel | p99 | max | rel. Hänger (> 1,5 × 20,8 ms) |
|---|---|---|---|---|---|---|---|
| synthetisch | 160 pt | 4.000 pt/s | 2.149 | 20,8 ms | 20,9 ms | 20,9 ms | **0** |
| synthetisch | 160 pt | 8.000 pt/s | 1.073 | 20,8 ms | 20,9 ms | 20,9 ms | **0** |
| synthetisch | 160 pt | 25.000 pt/s | – | 20,8 ms | 20,9 ms | 20,9 ms | **0** |
| synthetisch | 120 pt (~9 Spalten) | 8.000 pt/s | – | 20,8 ms | 20,9 ms | 20,9 ms | **0** |
| synthetisch, Extremfall | 120 pt | 25.000 pt/s | 173 | 60,5 ms | 70,3 ms | 73,6 ms | 170 (fällt durch) |

Lesehilfe: Das Display läuft mit 48 Hz, ein Frame ist daher 20,8 ms; „Hänger > 16 ms“ ist hier trivial 100 % und nicht aussagekräftig. Maßgeblich ist die relative Zählung: Bei Zellbreite 160 hält `LazyVGrid` die volle Display-Rate ohne einen einzigen ausgelassenen Frame, auch bei 25.000 pt/s (das entspricht einem sehr harten Trackpad-Schwung; normales Scrollen liegt bei 1.000–6.000 pt/s). Erst bei kleinerer Zellbreite (120 pt) **und** 25.000 pt/s bricht die Rate auf rund 16 fps ein.

## Nicht gemessen (ehrlich)

- **Echte Fotos / Dekodierung** (`--folder`): Der Lauf wurde versucht, aber der Display-Link blieb danach aus (Fenster nicht mehr sichtbar bzw. Display aus; alle späteren Läufe in dieser Sitzung brachen per Wachhund ab). Ergebnis daher offen. Ebenfalls offen: 60-Hz- und 120-Hz-Display (ProMotion) und Instruments „Animation Hitches“.
- **Variante B (`NSCollectionView`)**: nicht implementiert, weil A die Vorgabe (kein Ruckeln bei 4.000 / 160 pt) in der Messung erfüllt. `ThumbGridKind.collectionView` ist vorhanden und fällt derzeit auf A zurück, damit der Umschalter im Bench schon existiert.
- Speicherverbrauch und Zeit bis zum ersten Raster wurden nicht gemessen.

## Empfehlung E3

**`LazyVGrid` zunächst behalten**, solange die Messung mit echten Fotos auf dem Produktgerät (Befehl unten) ebenfalls ohne relative Hänger bleibt. Begründung: Das Raster allein (Layout + Zellrendering mit allen Overlays) trägt 4.000 Zellen bei 160 pt flüssig; es gibt keinen Messbeleg für `NSCollectionView`-Bedarf aus Leistungsgründen. Die Schnittstelle `ThumbGridConfig` ist implementierungsneutral; ein späterer Wechsel (Gummiband-Auswahl, Drag-Session, Tastaturnavigation als eigentliche Gründe für `NSCollectionView`) bleibt ohne Änderung der Aufrufer möglich. Fällt der Lauf mit echten Fotos oder auf 120 Hz durch, dann Variante B hinter derselben Schnittstelle nachziehen.

## Anleitung für den Product Owner (ein Befehl)

```bash
swift run -c release GridBench --folder ~/Pictures/EinOrdnerMitFotos
```

Fenster dabei sichtbar und im Vordergrund lassen, Display nicht ruhen lassen. Ohne `--folder` laufen synthetische Zellen. Optionen: `--count 4000 --width 160 --speed 8000 --passes 2`. Das Ergebnis erscheint als Text im Terminal. Relevante Zeilen: `Frame-Zeit` und `relative Hänger` (Ziel: 0 bzw. nahe 0; p99 ≤ Soll-Intervall × 1,5). Für Instruments: `xctrace record --template 'Animation Hitches' --launch -- .build/release/GridBench`.
