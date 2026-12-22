# Konzept: Jahreskalender

Stand: 08.12.2026 · Status: **umgesetzt, veröffentlicht mit 1.2.0** · Grundlage: Code von Photo_sort 1.1.1 und eine
Zählung der Ordner auf der externen Platte (nur gelesen).

> **Geändert am 08.12.2026: 3 bis 6 Fotos je Monat statt eines.** Das gilt anstelle der älteren Angaben unten:
>
> - Alles in Must Have ist im Kalender und gehört zum Aufnahmemonat. Gespeichert werden nur das Titelbild und von Hand
>   umgelegte Fotos (`CalendarSettings.assignedSlots`).
> - Vorschlag: reihum drei je Monat, dann die besten übrigen bis höchstens sechs. Vorgabe für Must Have: 49.
> - Druckgröße: Titel über die ganze Seite, Monatsfotos höchstens halb so breit (Annahme). Eine Web-Datei mit 2048 Pixeln
>   hat damit auf A3 248 dpi und reicht.
> - Dateinamen: `01_Jänner_01_….jpg`, `01_Jänner_02_….jpg`.
>
> **Abweichungen bei der Umsetzung:** Das Titelbild bleibt leer, wenn nur Motive übrig sind, die einem Monatsbild ähneln.
> Must Have ohne Monat wird nicht ausgegeben, der Dialog nennt die Zahl. Bei den echten Ordnern fand die Suche 137 Fotos,
> davon 70 nur grün markiert; Suche, Analyse und Vorschlag dauerten 10 Sekunden.

## 1. Ziel

Du wählst Ordner aus, z. B. alle Sitzungen eines Jahres. Photo_sort sucht darin **alle bearbeiteten Fotos** und zeigt
sie in einem Projekt mit den vier Stufen *Must Have*, *Nice*, *Additional* und *Rest*. Am Ende stehen ein Titelbild
und 3 bis 6 Fotos je Monat fest.

Nicht Teil des Konzepts ist das Kalenderblatt selbst (Kalendarium, Feiertage, Schrift). Das macht die Software des
Druckanbieters. Photo_sort liefert die fertigen Bilder in der richtigen Reihenfolge.

## 2. Was ist ein „bearbeitetes“ Foto?

### 2.1 Was in den Ordnern liegt

Gezählt in den Sitzungen unter `Photomechanik` mit einem Datum aus 2026 im Ordnernamen:

| Monat | RAW | Fertige Dateien in `Output` | Grünes Etikett („Fertig“) | Varianten (Landscape Post) |
|---|---|---|---|---|
| Jänner–August | 5888 | 0 | 0 | 0 |
| September | 695 | 2 | 3 | 11 |
| Oktober | 464 | 25 | 19 | 122 |
| November | 2353 | 49 | 83 | 621 |
| Dezember | 12 | 5 | 5 | 5 |
| **Summe** | **9412** | **81** | **110** | **759** |

Daraus folgt:

- **Varianten taugen nicht als Merkmal.** Es gibt 759 Varianten, aber nur 110 grüne Etiketten. Eine Variante sagt nur,
  dass das Foto in Landscape Post geöffnet oder angelegt wurde, nicht, dass es fertig ist.
- **Das grüne Etikett ist ein gutes Merkmal.** Landscape Post setzt es für „Fertig“, und Photo_sort liest es schon.
- **Jänner bis August fehlen.** In diesen Sitzungen gibt es weder fertige Dateien noch grüne Etiketten. Liegen die
  fertigen Fotos woanders, muss man diesen Ordner als Quelle wählen können.
- **Die meisten fertigen Dateien sind klein.** 61 von 81 liegen in `Web`-Ordnern; die geprüften haben 2048 Pixel an der
  langen Seite (siehe Kapitel 6).

### 2.2 Regel

Ein Foto kommt ins Projekt, wenn mindestens einer dieser Punkte stimmt:

1. **Fertige Datei:** JPEG, TIFF, PNG oder HEIC in einem Ausgabeordner (`Output`) samt Unterordnern.
2. **Als fertig markiert:** Die Aufnahme hat das grüne Etikett, auch wenn es noch keine fertige Datei gibt.
3. **Ordner nur mit fertigen Fotos:** Bei einer Quelle lässt sich „Alle Fotos hier sind bearbeitet“ einschalten, z. B.
   für `Entwickelt Capture One`.

Papierkorb, Videos, Vorschau-Ablagen von Katalogen (`proxies`, `previews`, `thumbnails`) und Capture-One-Hilfsordner
zählen nie.

Bewusst nicht dabei sind Varianten, DxO-Dateien (`.dop`) und Capture-One-Einstellungen ohne fertige Datei: Sie
entstehen teils schon beim Öffnen. Auch die Schnell-Entwicklung in Photo_sort zählt zunächst nicht.

### 2.3 Jedes Foto nur einmal

Von einem Foto gibt es oft mehrere Fassungen, z. B. `Hornisse_0046 1.jpg` in `Web` und in `Druck`. Im Projekt steht
es einmal.

- **Zusammenfassen:** innerhalb einer Sitzung über den Namen der Aufnahme. Zusätze wie ` 1`, ` 1_2`, `_DxO` und
  `_DxO-1` werden nur entfernt, wenn es eine Aufnahme mit dem kürzeren Namen gibt. Sonst würden echte Nummern
  verschwinden.
- **Gezeigt wird** die Fassung mit den meisten Pixeln. Das Kontextmenü „Fassung wählen“ stellt um, z. B. auf einen
  anderen Zuschnitt.
- **Kein Original gefunden:** Die fertige Datei steht für sich allein. Das betrifft viele Dateien aus 2022 und 2023,
  weil Capture One sie beim Ausgeben umbenannt hat.
- **Sterne und Aufnahmezeit** kommen von der Aufnahme, sonst aus der fertigen Datei.
- **Grün ohne fertige Datei:** Das Foto zeigt die Aufnahme mit dem Hinweis „noch nicht ausgegeben“. Photo_sort kann die
  Bearbeitung aus Landscape Post nicht selbst berechnen, das Bild sieht hier also noch unbearbeitet aus.

## 3. Ablauf

1. **Neues Projekt → Jahreskalender** im Arbeitsbereich *Fotobuch* (`⌘3`).
2. **Jahr und Ordner wählen.** Man darf einen Überordner wie `Photomechanik` wählen. Darunter steht sofort, was
   gefunden wurde: „81 fertige Dateien, 110 als fertig markiert“.
3. **Vorschlag ansehen.** Die Fotos sind auf die vier Stufen verteilt.
4. **Umsortieren** wie im Fotobuch: ziehen, `⌥1`–`⌥4`, *Durchsehen*, Vergleich, `⌘Z`.
5. **Monate festlegen** (Kapitel 5).
6. **Ausgeben** (Kapitel 6).

Es werden keine Originale verschoben, kopiert oder verändert. Das Projekt merkt sich nur Verweise.

## 4. Stufen und Vorschlag

| Stufe | Bedeutung im Kalender | Vorgabe |
|---|---|---|
| **Must Have** | kommt in den Kalender | 49 (Titel + 12 Monate mit im Schnitt 4) |
| **Nice** | Ersatz, etwa zwei je Monat | 24 |
| **Additional** | möglich | 36 |
| **Rest** | alle übrigen bearbeiteten Fotos | ohne Grenze |

Der Vorschlag nutzt die vorhandene Bildanalyse mit anderen Regeln:

- **Nach Monaten statt nach Tagen:** zuerst je Monat das beste Foto, danach das Titelbild aus den übrigen.
- **Leere Monate bleiben leer.** Es rückt kein Foto aus einem anderen Monat nach. Must Have hat dann weniger als 13,
  und der Monat ist als Lücke sichtbar.
- **Wenig Wiederholung:** ähnliche Motive nicht zweimal in Must Have, auch nicht über Monate hinweg.
- **Sterne gelten wie bisher:** 5★ zuerst, 1★ in den Rest.
- **Querformat** wird bei gleicher Güte bevorzugt, wenn der Kalender quer ist. Hochformat bleibt möglich.

## 5. Ansicht

Der Aufbau bleibt wie beim Fotobuch. Statt des Tages-Streifens steht oben ein Monats-Streifen:

```
┌──────────────────────────────────────────────────────────────┬────────────────────┐
│ Jahreskalender 2027                             [Ausgeben …] │ PROJEKT            │
│                                                              │  Jahr      2026    │
│ Titel Jän Feb Mär Apr Mai Jun Jul Aug Sep Okt Nov Dez        │  Quellen   42      │
│ [■]   [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [■] [■] [■] [■]        │  Format    A3 quer │
│        0   0   0   0   0   0   0   0   3  21  85   5         │  Ziel 13/24/36     │
├──────────────────────────────────────────────────────────────┤                    │
│ ◆ MUST HAVE  5/13                                            │ HINWEISE           │
│ [■][■][■][■][■]                                              │  8 Monate leer     │
│ ● NICE  24/24                                                │  4 zu klein        │
│ ▲ ADDITIONAL  36/36  ▸                                       │  2 nicht ausgegeben│
│ ○ REST  49           ▸                                       │                    │
└──────────────────────────────────────────────────────────────┴────────────────────┘
```

(Die Zahlen im Bild sind Beispiele.)

- **Feld im Monats-Streifen:** zeigt das gewählte Foto und darunter, wie viele Fotos es aus diesem Monat gibt. Ein
  Klick filtert die Stufen auf den Monat.
- **Foto auf ein Feld ziehen:** legt es auf diesen Monat und verschiebt es nach Must Have. Der Monat muss nicht zur
  Aufnahme passen, so lassen sich Lücken mit Fotos aus anderen Monaten füllen.
- **Feld schon belegt:** Das bisherige Foto bleibt in Must Have, aber ohne Monat. Es geht nichts verloren.
- **Foto verlässt Must Have:** Sein Monatsfeld wird frei.
- **Durchsehen:** gleicher Ablauf, aber mit „Bleibt im Kalender“ statt „Bleibt im Buch“.

## 6. Ausgabe

- **Dateinamen:** `00_Titel_….jpg`, `01_Jänner_….jpg` bis `12_Dezember_….jpg`. Optional kommt Nice in einen eigenen
  Unterordner.
- **Quelle** ist die gezeigte fertige Fassung. Sie wird nie vergrößert.
- **Fotos ohne fertige Datei** werden nicht still als unbearbeitetes Original ausgegeben. Vor der Ausgabe erscheint eine
  Liste: „Diese 2 Fotos zuerst in Landscape Post ausgeben“.

**Druckgröße:** Sie ist die wichtigste Prüfung, weil die meisten fertigen Dateien für das Web gedacht sind.

| Kalender (quer) | Sehr gut (300 dpi) | Noch brauchbar (200 dpi) | Web-Datei mit 2048 Pixeln |
|---|---|---|---|
| A4 | 3508 Pixel | 2339 Pixel | zu klein (175 dpi) |
| A3 | 4961 Pixel | 3307 Pixel | zu klein (124 dpi) |

Fotos unter 200 dpi bekommen ein Warnzeichen mit dem Text „Für A3 zu klein, in Landscape Post mit dem Rezept ‚Druck‘
neu ausgeben“. Liegt danach eine größere Fassung in `Output`, übernimmt das Projekt sie beim **Aktualisieren**. Stufe
und Monat bleiben.

## 7. Aktualisieren

Im Lauf des Jahres kommen Fotos dazu. **Aktualisieren** sucht neu und ändert keine Entscheidung:

- Neue bearbeitete Fotos kommen in den *Rest* und sind als „neu“ markiert.
- Vorhandene Fotos behalten Stufe und Monat.
- Fehlende Dateien bleiben mit einem Hinweis stehen, z. B. wenn die externe Platte nicht angeschlossen ist.

**Ausgeschlossene Ordner** (`CalendarSettings.excludedFolders`): Liegt die Aufnahme darin, fehlt das ganze Foto; liegt nur eine
Fassung darin, fehlt diese. „Aktualisieren“ nimmt solche Fotos aus allen Stufen und Feldern. Wird der Ordner wieder
aufgenommen, kommen sie als neu in den Rest. Gewählt werden sie im Fenster „Sitzungen & Ordner“, das Fotobuch und Kalender
teilen (`ProjectSourcesSheet`); beim Fotobuch stehen sie in `CurationGroupSettings.excludedFolders`.

## 8. Technik

| Baustein | Heute | Nötig |
|---|---|---|
| Stufen, Ziehen, `⌥1`–`⌥4`, `⌘Z`, Vergleich | vorhanden | unverändert nutzen |
| Suche (`CurationModel.scanFolders`) | überspringt `Output` | eigene Suche `FinishedPhotoScanner` in `PhotoSortCore` |
| Verteilung (`CurationEngine`) | nach Tagen | Variante nach Monaten |
| `CurationGroupSettings` | Ordner und Regeln | optional: Projektart, Jahr, Format, Monat je Foto, Fassungen |
| `DayStripChart` | Tage | neuer Monats-Streifen |
| `PhotobookExporter` | nummeriert nach Aufnahmezeit | Namen nach Monat, Prüfung der Pixelzahl |

Zwei Punkte sind dabei wichtig:

- **Gemeinsame Datei:** Neue Felder in `collections.json` sind optional, alte Projekte bleiben lesbar. Schreibt aber eine
  ältere Version die Datei, gehen die neuen Felder verloren. Wenn Landscape Post dieselbe Datei nutzt, muss es deshalb
  zugleich auf die neue Photo_sort-Version umgestellt werden.
- **Vorhandener Fehler im Fotobuch-Export:** `findExternalOutput` sucht die fertige Datei nur direkt in `Output` und nur
  mit genau gleichem Namen. Dateien wie `Output/Web/… 1.jpg` findet es nicht und nimmt dann das Original. Die neue Suche
  behebt das auch für das Fotobuch. Dort darf eine kleine Web-Datei aber nicht ungefragt das große Original ersetzen.

## 9. Schritte

1. **Suche und Sammlung:** bearbeitete Fotos finden, Fassungen zusammenfassen, Projekt mit vier Stufen anlegen,
   Aktualisieren. *Damit ist dein Wunsch erfüllt und schon nutzbar.*
2. **Monate:** Vorschlag nach Monaten, Monats-Streifen, Foto auf einen Monat ziehen.
3. **Ausgabe:** Namen nach Monat, Warnung bei zu kleinen Dateien, Liste der nicht ausgegebenen Fotos.
4. **Handbuch und Tooltips** nachführen.

Tests je Schritt mit künstlichen Ordnern: Namenszusätze, mehrere Fassungen, fehlendes Original, leere Monate,
Aktualisieren ohne Verlust von Stufen. Danach ein Durchgang mit den echten Ordnern, nur lesend.

## 10. Offene Entscheidungen

| Nr. | Frage | Vorschlag |
|---|---|---|
| 1 | Wo liegen die fertigen Fotos von Jänner bis August 2026? | Beantwortet: in einem Hauptordner, einzelne in `~/Pictures` |
| 2 | Zählt das grüne Etikett ohne fertige Datei als bearbeitet? | ja, mit Hinweis „noch nicht ausgegeben“ |
| 3 | Welches Format hat der Kalender? | A3 quer, umstellbar |
| 4 | Nur Fotos eines Jahres oder auch ältere? | ein Jahr als Vorgabe, „alle Jahre“ wählbar |
