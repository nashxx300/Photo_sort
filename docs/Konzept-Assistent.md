# Konzept: Assistent und Themen

Stand: 23.12.2026 · Status: **umgesetzt in 1.5.0** · Grundlage: Code von Photo_sort 1.4.0 und eine Messung
der Bilderkennung an von Hand sortierten Fotos (nur gelesen).

## 1. Ziel

1. Wer ein Fotobuch oder einen Jahreskalender anlegt, wird **Schritt für Schritt geführt**. Jeder Schritt stellt eine
   Frage, erklärt sie und schlägt eine Antwort vor.
2. Der Assistent ist **eingeschaltet**. Im **Expertenmodus** bleibt alles wie heute: alle Felder rechts, freie Reihenfolge.
3. Statt nur „Personen bevorzugen“ legt man **Anteile je Thema** fest: Menschen, Landschaft, Vögel, Insekten usw.

## 2. Der Assistent

### 2.1 Aufbau

Der Assistent füllt den Arbeitsbereich *Fotobuch & Kalender*. Er ist kein Dialog über dem Fenster.

```
┌───────────────────┬──────────────────────────────────────────────────────────┐
│ NEUES FOTOBUCH    │  Was soll im Buch vorkommen?                             │
│                   │                                                          │
│ ✓ Fotos           │  Ohne Vorgabe richtet sich die Mischung danach, was Sie  │
│   3 Ordner · 3527 │  fotografiert haben. Mit einem Regler legen Sie den      │
│ ✓ Zeitraum        │  Anteil eines Themas selbst fest.                        │
│   14.–24. Nov.    │                                                          │
│ ✓ Umfang          │  Menschen     auto    ──────────      ≈ 22   (410)       │
│   40 Seiten       │  Landschaft   40 %    ████──────        40   (980)       │
│ ● Themen          │  Vögel        15 %    █▌────────        15   (120)       │
│ ○ Feinheiten      │  Insekten      0 %    ──────────         0   (35)        │
│ ○ Ergebnis        │  …                                                       │
│                   │  ▸ Warum fragt Photo_sort das?                           │
│ Analyse 62 %      │                                                          │
│ [Expertenmodus]   │                                  [Zurück]  [Weiter]      │
└───────────────────┴──────────────────────────────────────────────────────────┘
```

- **Links die Schritte** mit der gewählten Antwort. Ein Klick springt zurück, ohne dass etwas verloren geht.
- **Rechts eine Frage** mit zwei Sätzen Erklärung. Mehr steht hinter „Warum fragt Photo_sort das?“.
- **Jeder Schritt hat eine Vorgabe.** Wer nur *Weiter* klickt, bekommt ein brauchbares Ergebnis. Nur der Schritt *Fotos*
  braucht eine Eingabe, nämlich mindestens einen Ordner mit Fotos.
- **Die Analyse startet nach dem Schritt *Fotos*** im Hintergrund. Während man die übrigen Fragen beantwortet, läuft sie
  weiter, und die Zahlen in den Schritten füllen sich.

### 2.2 Schritte beim Fotobuch

| Schritt | Frage | Vorgabe | Was erklärt wird |
|---|---|---|---|
| 1 Fotos | Wo liegen die Fotos? | Ordner der offenen Quelle | Kamera, Handy und Drohne dürfen getrennt liegen; Originale bleiben, wo sie sind |
| 2 Zeitraum | Welche Tage gehören ins Buch? | alle Tage (*Nur bestimmte Tage* erst wählbar, wenn die Aufnahmedaten bekannt sind) | Fotos ohne Aufnahmedatum, z. B. aus Messengern |
| 3 Umfang | Wie viele Seiten hat das Buch? | gemischt; etwa 15 % der Fotos in *Must Have*, 10 bis 40 Seiten | die vier Stufen Must Have, Nice, Additional, Rest |
| 4 Themen | Was soll vorkommen? | alles automatisch | Kapitel 3 |
| 5 Feinheiten | Worauf soll Photo_sort achten? | wie heute | Tage abdecken, Serien bündeln, Sterne, Handy-Anteil |
| 6 Ergebnis | Passt der Vorschlag? | – | Name, Vorschau, Zahlen je Thema, dann *Projekt anlegen* |

**Umfang:** Heute fragt Photo_sort nach „Must Have 100“. Einsteiger wissen eher, wie viele Seiten ihr Buch hat.

| Bilder je Seite | Rechnung | Bei 40 Seiten |
|---|---|---|
| wenige, groß | Seiten × 1,5 | 60 |
| gemischt | Seiten × 2,5 | 100 |
| viele | Seiten × 4 | 160 |

Wählbar sind 10 bis 200 Seiten in Zweierschritten. *Nice* bekommt das 1,8-Fache, *Additional* das 3-Fache. Das ergibt
bei 40 Seiten 100 / 180 / 300, also genau die heutige Vorgabe „Fotobuch“. Gibt es dafür zu wenige Fotos, passt der
Schritt die Zahlen an und sagt es.

### 2.3 Schritte beim Jahreskalender

| Schritt | Frage | Vorgabe | Was erklärt wird |
|---|---|---|---|
| 1 Jahr & Format | Welches Jahr, welche Größe? | laufendes Jahr, A3 quer | warum die Größe zählt: Web-Dateien reichen nicht für jedes Format |
| 2 Fotos | Wo liegen die fertigen Fotos? | keine | was als „bearbeitet“ gilt: Ordner `Output`, grünes Etikett |
| 3 Umfang | Wie viele Fotos je Monat? | 4 (möglich 3–6) | Titelbild und Monate |
| 4 Themen | Was soll vorkommen? | alles automatisch | Kapitel 3 |
| 5 Ergebnis | Passt der Vorschlag? | – | Monats-Streifen, leere Monate, zu kleine Dateien, Titelbild, Name |

### 2.4 Nach dem Assistenten

*Projekt anlegen* speichert die vier Stufen und öffnet das Projekt wie heute. Oben steht einmalig, wie es weitergeht:
**Durchsehen**, dann **Ausgeben**.

Erst dieser Schritt speichert. Wer vorher abbricht und schon etwas eingegeben hat, wird gefragt; bei einem bestehenden
Projekt fragt Photo_sort immer.

### 2.5 Expertenmodus

- **Umschalten** geht jederzeit links unten im Assistenten, in den *Einstellungen* („Neue Projekte mit Assistent
  anlegen“) und bei einem Entwurf im Projektmenü („Mit Assistent weiter“). Photo_sort merkt sich die Wahl.
- **Es geht nichts verloren.** Assistent und Projekt-Spalte bearbeiten dieselben Werte. Ein Wechsel mitten im Ablauf
  zeigt rechts, was schon beantwortet ist, und umgekehrt.
- **Bestehende Projekte** öffnen sich immer wie heute. Im Projektmenü kommt „Mit Assistent bearbeiten …“ dazu.

## 3. Themen statt Ein/Aus

### 3.1 Was wird Schalter, was Regler?

Ein Regler lohnt sich nur, wo „mehr“ oder „weniger“ einen Sinn ergibt. Die meisten Regeln sind echte Ja/Nein-Fragen.

| Heutige Regel | Künftig | Grund |
|---|---|---|
| Personen bevorzugen | **Regler** „Menschen“ | ist ein Thema wie jedes andere |
| Handyfotos | bleibt Regler mit „automatisch“ | gibt es schon |
| Urlaubstage gleichmäßig abdecken | bleibt Schalter | halb abgedeckte Tage ergeben keinen Sinn |
| Ähnliche Motive bündeln | bleibt Schalter | |
| Bestehende Sterne respektieren | bleibt Schalter | |
| Screenshots & Belege nach Rest | bleibt Schalter | |
| Kamera-RAW vor Handyfoto | bleibt Schalter | wirkt nur bei doppelten Motiven |

### 3.2 Die Themen

Jedes Foto bekommt **genau ein Hauptthema**, sonst ergäben die Anteile nicht 100 %. Zeigt ein Foto mehreres, gilt das
erste passende in dieser Reihenfolge, also ein Vogel vor einem See als *Vögel*:

1. Vögel
2. Insekten (auch Spinnen)
3. Andere Tiere
4. Menschen
5. Pflanzen & Blumen
6. Landschaft (auch Himmel, Sonnenuntergang, Nachthimmel)
7. Stadt & Gebäude (geht der Landschaft vor, wenn Gebäude das Bild bestimmen)
8. Sonstiges (ohne Regler)

### 3.3 So verhalten sich die Regler

- **Vorgabe ist „automatisch“.** Sind alle Themen automatisch, wählt Photo_sort genau wie heute aus.
- **Ein gesetzter Regler ist ein fester Anteil** an jeder Stufe: 40 % Landschaft bei 100 Must Have sind 40 Fotos.
- **Automatische Themen teilen sich, was übrig bleibt.** Kein Regler bewegt einen anderen. Jeder Regler geht nur so weit,
  dass die Summe 100 % nicht übersteigt.
- **0 % heißt „möglichst nicht“:** Solche Fotos kommen erst dran, wenn sonst keine mehr da sind.
- **Neben dem Regler** stehen die gewählte Zahl und wie viele es gibt. Reicht der Vorrat nicht, steht dort
  „nur 12 gefunden“, und die freien Plätze gehen an andere Themen. Doppelte Motive kommen dafür nicht ins Buch.

Widersprechen sich Vorgaben, gilt diese Reihenfolge:

1. 5★ kommen immer in Must Have, auch über einen Anteil hinaus.
2. Beim Kalender: Jeder Monat bekommt Fotos, auch wenn das Thema dann nicht passt.
3. Anteile der Themen.
4. Handy-Anteil.
5. gleichmäßige Tage.

### 3.4 Thema von Hand ändern

Die Erkennung irrt sich manchmal (Kapitel 4). Im Kontextmenü eines Fotos steht deshalb **Thema → Vögel, Insekten …**, auch
für mehrere Fotos und mit `⌘Z`. Die Änderung gilt für das Projekt und bleibt beim Neuverteilen erhalten.

## 4. Klappt die Erkennung?

Bei Menschen, Tieren und Landschaft ja, bei Blumen und Gebäuden seit der zweiten Fassung der Erkennung meistens. Photo_sort nutzt dafür die Bilderkennung
von macOS (Vision). Sie läuft nur auf dem Mac, es wird nichts hochgeladen.

**Erste Fassung (1.5.0).** Eingestellt wurde die Erkennung an von Hand sortierten Ordnern aus 2023 und 2024. Gemessen wurde danach an **318 anderen
Fotos** aus 2023, 2025 und 2026:

| Ordner | Fotos | Richtig erkannt | Anmerkung |
|---|---|---|---|
| Personen | 57 | 57 | |
| Vögel | 15 | 14 | |
| Insekten | 59 | 51 | 4 als anderes Tier |
| Landschaft | 50 | 42 | 4 als Pflanzen |
| Andere Tiere | 34 | 28 | 4 als Vogel oder Insekt |
| Blumen | 63 | 30 | 10 als Insekt, 9 als Landschaft, 13 als Sonstiges |
| Architektur | 40 | 11 | 17 als Landschaft, 12 als Sonstiges |

**Zweite Fassung (1.5.1)** für Blumen und Gebäude. Gemessen an 1021 Fotos, bei Blumen und Gebäuden von Hand
nachgesehen: Schmetterlinge im Blumenordner zählen als Insekten, Parkansichten im Architekturordner als Landschaft.

| Thema | Fotos | Vorher | Jetzt | |
|---|---|---|---|---|
| Blumen | 83 | 51 | 67 | nicht zum Einstellen benutzt |
| Blumen | 96 | 70 | 80 | zum Einstellen benutzt |
| Gebäude | 22 | 18 | 21 | nicht zum Einstellen benutzt |
| Gebäude | 61 | 15 | 50 | zum Einstellen benutzt; Innenräume und Nacht |

- Nur Fotos, die sonst *Landschaft* oder *Sonstiges* wären, können zu *Pflanzen* oder *Stadt* werden. Menschen und Tiere
  bleiben unberührt. An 249 weiteren Reise- und Museumsfotos änderten sich 10, davon 6 falsch oder strittig.
- „Blüte schlägt Insekt“ wurde verworfen: drei Blumen mehr, aber über ein Dutzend Insekten weniger.

**Für beide Fassungen gilt:**

- **Blumen und Gebäude** zeigt Photo_sort mit dem Hinweis, dass sie nicht immer erkannt werden. Die Zahl der
  gefundenen Fotos steht neben jedem Regler, und das Thema lässt sich von Hand ändern.
- **Zwei Durchgänge je Foto** sind nötig: das ganze Bild und der auffälligste Ausschnitt. Kleine Vögel im Geäst gehen
  sonst unter.
- **Dauer:** rund 15 ms je Foto für die Erkennung und 33 ms für das größere Vorschaubild, verteilt auf vier Fotos
  gleichzeitig.
- **Bereits analysierte Fotos** brauchen einmal einen neuen Durchgang, danach kommt das Thema aus dem Zwischenspeicher.
- **Vorbehalt:** Ob in den Ordnern alles richtig einsortiert war, ist nicht geprüft.

## 5. Technik

| Baustein | Heute | Nötig |
|---|---|---|
| `PhotoAnalysisMetrics` | Ästhetik, Schärfe, Gesichter … | optional `themeRaw` und `themeVersion`; fehlt das Thema, wird nur dieses nachgerechnet |
| Themen | – | neu `PhotoTheme` in `PhotoSortCore`: Themen, Zuordnung der Vision-Kategorien, Reihenfolge |
| `CurationOptions` | Zielgrößen und Schalter | optional `themeShares` (Thema → Anteil; fehlt = automatisch) |
| `CurationGroupSettings` | Ordner, Optionen, Kalender | optional `themeOverrides` (Pfad → Thema) |
| `CurationEngine.pick` | Quote je Quelle und Tag | zusätzlich Quote je Thema |
| `CalendarEngine.propose` | Monate, dann die besten | Quote je Thema, bezogen auf das, was die belegten Monate fassen |
| `PhotobookModel` | `draft` / `calendarDraft` | unverändert; der Assistent bindet an dieselben Werte |
| Ansichten | Inspektoren | neu `Views/Assistant/` (Rahmen und Schritte), gemeinsames `ThemeMixView` für Assistent und Inspektor |

- **Alte Projekte** bleiben lesbar und behalten ihr Ergebnis, solange kein Regler gesetzt ist. „Personen bevorzugen“ wirkt
  weiter wie gespeichert, solange „Menschen“ auf automatisch steht; der Schalter bleibt im Expertenmodus.
- **Gemeinsame Datei:** Schreibt eine ältere Version `collections.json`, gehen die neuen Felder verloren. Das gilt wie
  bisher auch für Landscape Post.

## 6. Umsetzung mit Subagenten

Die Subagenten laufen mit **Sonnet**, jeder in einer eigenen Arbeitskopie (Git-Worktree). Die Hauptsitzung legt die
Schnittstellen fest, prüft jedes Paket und führt zusammen. Nie bearbeiten zwei Pakete gleichzeitig dieselbe Datei.

| Paket | Inhalt | Abnahme | Braucht |
|---|---|---|---|
| **0 Grundlage** (Hauptsitzung) | `PhotoTheme`, neue Felder, leere Ansichten | baut, alle Tests grün | – |
| **A Erkennung** | Thema je Foto, Zwischenspeicher, Prüfung der Schwelle an anderen Fotos | Trefferquote wie in Kapitel 4, rund 50 ms je Foto zusätzlich | 0 |
| **B Verteilung** | Anteile in Fotobuch und Kalender | ohne Regler gleiches Ergebnis wie 1.4.0; Tests für Vorrat, 0 %, 5★, Summe 100 % | 0 |
| **C Themen-Regler** | `ThemeMixView`, beide Inspektoren, Kontextmenü „Thema“ | Modelltests, `⌘Z` | 0 |
| **D Assistent** | Rahmen, Schritte für beide Projektarten, Umschalten, Einstellung | Modelltests: nur *Weiter* ergibt ein Projekt; Wechsel behält alle Werte | 0, C |
| **E Texte** | Handbuch deutsch und englisch, Tooltips, Übersetzung | `check-l10n.sh`, `check-tooltips.sh`, `check-design.sh` | D |

A, B und C laufen gleichzeitig, danach D, dann E. Am Ende stehen alle Tests, ein Durchgang in der laufenden App mit
echten Fotos und Version 1.5.0.

## 7. Nicht in diesem Schritt

- Filter nach Thema in den Stufen-Bändern
- Themen in *Sichten* und beim Import
- Eigene Themen und einzelne Tierarten
- Nachthimmel als eigenes Thema: In Vorversuchen wurden nur 7 von 22 als Nacht erkannt.

## 8. Offene Entscheidungen

| Nr. | Frage | Vorschlag |
|---|---|---|
| 1 | Regler als fester Anteil in Prozent oder nur „weniger / normal / mehr“? | fester Anteil, Vorgabe „automatisch“ |
| 2 | Reichen die sieben Themen aus Kapitel 3.2? | ja |
| 3 | Umfang beim Fotobuch über die Seitenzahl abfragen? | ja, im Expertenmodus weiter über die Zielgrößen |
