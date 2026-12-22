# Photo_sort – Benutzerhandbuch

> Stand 22.12.2026 · für Photo_sort ab macOS 26

---

## Inhalt

1. [Was ist Photo_sort?](#1-was-ist-photo_sort)
2. [Das Fenster im Überblick](#2-das-fenster-im-überblick)
3. [Fotos importieren](#3-fotos-importieren)
4. [Sichten und bewerten](#4-sichten-und-bewerten)
5. [Ordnen: Sitzungsordner, Alben, Sammlungen](#5-ordnen-sitzungsordner-alben-sammlungen)
6. [Fotobuch-Vorauswahl mit dem Assistenten](#6-fotobuch-vorauswahl-mit-dem-assistenten)
7. [Feinschliff: Fotos zwischen den Stufen verschieben](#7-feinschliff-fotos-zwischen-den-stufen-verschieben)
8. [Schnell-Entwicklung und Export](#8-schnell-entwicklung-und-export)
9. [Einstellungen](#9-einstellungen)
10. [Tastenkürzel](#10-tastenkürzel)
11. [Häufige Fragen und Probleme](#11-häufige-fragen-und-probleme)
12. [Wo liegen meine Daten?](#12-wo-liegen-meine-daten)

---

## 1. Was ist Photo_sort? {#start}

Photo_sort hilft, nach einer Reise oder einem Shooting aus Tausenden von Fotos schnell die guten herauszufinden. Ein typischer Ablauf:

1. **Importieren** – von der Speicherkarte in eine Sitzung (Capture-One-Aufbau).
2. **Sichten & bewerten** – mit Sternen und Farbetiketten, per Tastatur.
3. **Vorauswählen** – der Assistent verteilt alle Fotos automatisch auf vier Stufen: *Must Have*, *Nice*, *Additional* und *Rest*.
4. **Feinschliff** – Fotos per Tastenkürzel zwischen den Stufen verschieben.
5. **Exportieren** – fertige JPEGs für das Fotobuch oder einzelne Fotos für Web, Druck und Bildschirm.

**Ihre Originale sind sicher:**

- Bewertungen werden als XMP-Datei neben dem Foto gespeichert. Das RAW selbst wird nie verändert.
- Sammlungen sind nur Verweise. Fotos werden dabei weder kopiert noch verschoben.
- Gelöscht wird immer in einen Papierkorb, nie endgültig. Fast alles lässt sich mit **⌘Z** zurücknehmen.

### In 5 Schritten zum Fotobuch {#kurzanleitung}

1. **Importieren** (`⌘1`): Karte einlegen, rechts den **Anlass** eintragen und auf **Importieren** klicken. Liegen die Fotos schon auf dem Mac, lassen Sie diesen Schritt aus.
2. **Bewerten** (`⌘2`): Vergeben Sie mit `1` bis `5` Sterne. Das ist freiwillig, hilft aber beim Aussuchen.
3. **Vorschlag holen** (`⌘3`): **Neues Fotobuch** anklicken, rechts die Ordner wählen, dann **Analysieren** und **Sammlungen anlegen**.
4. **Durchsehen**: Entscheiden Sie Foto für Foto, was ins Buch kommt. `⌘Z` nimmt jeden Schritt zurück.
5. **Ausgeben**: Klicken Sie oben im Projekt auf **Ausgeben …**.

Einen Jahreskalender beginnen Sie in Schritt 3 mit **Neuer Jahreskalender**.

---

## 2. Das Fenster im Überblick {#fenster}

Ist noch nichts geöffnet, fragt die App **Womit anfangen?** und bietet drei Wege an: **Fotos importieren**, **Ordner ansehen** und **Fotobuch oder Jahreskalender**. Beim nächsten Start öffnet sie die letzte Sitzung.

![Startbild „Womit anfangen?“](bilder/start.png)

![Hauptfenster im Arbeitsbereich Sichten](bilder/hauptfenster.png)

| Bereich | Wozu |
|---|---|
| **Seitenleiste** (links, `⌥⌘S`) | Bibliothek, Sitzungsordner (*Capture*, *Selects*, *Output*, *Trash*), Alben, Favoriten, **Projekte** (Fotobücher und Jahreskalender), **Sammlungen**, Ordner, Filter und Schlüsselwörter |
| **Werkzeugleiste** | Seitenleiste, Arbeitsbereich, Ansicht (Raster, Lupe, Vergleich, Übersicht), Ordner öffnen, Landscape Post (nur wenn installiert), Exportieren, Inspektor. Importieren und Assistent blenden Sie über **Werkzeugleiste anpassen …** ein. |
| **Tab-Leiste** (nur im Arbeitsbereich *Sichten*) | Mehrere Ordner gleichzeitig offen halten (`⌘T` neuer Tab, `⌘W` schließen). Ziehen Sie einen Tab auf einen anderen, um beide Ordner gemeinsam anzuzeigen. |
| **Filterleiste** (nur im Arbeitsbereich *Sichten*) | Sterne, Etikett, Dateityp und Sortierung, siehe unten |
| **Hauptfläche** | Raster, Lupe, Vergleich oder Übersicht, je nach Arbeitsbereich |
| **Inspektor** (rechts, `⌥⌘I`) | Info, Bewertung und Schnell-Entwicklung für die Auswahl |
| **Statusleiste** | Anzahl der Fotos, Auswahl, Miniaturgröße und laufende Aufgaben |

**Tipp:** Halten Sie die Maus über ein Symbol, um eine kurze Erklärung zu sehen.

### Drei Arbeitsbereiche {#arbeitsbereiche}

Photo_sort ist in drei Arbeitsbereiche gegliedert, die den Ablauf von der Karte bis zum Fotobuch abbilden. Sie wechseln mit der Werkzeugleiste oder per Tastatur:

| Kürzel | Arbeitsbereich | Wozu |
|---|---|---|
| `⌘1` | **Import** | Karte oder Ordner ansehen, auswählen und importieren (Kapitel 3) |
| `⌘2` | **Sichten** | Raster, Lupe, Vergleich und Übersicht; bewerten und ordnen (Kapitel 4 und 5) |
| `⌘3` | **Fotobuch & Kalender** | Stufen-Bänder, Tages-Streifen und Assistent in einem Fenster (Kapitel 6 und 7) |

![Werkzeugleiste mit den drei Arbeitsbereichen](bilder/werkzeugleiste.png)

### Inspektor {#inspektor}

Der Inspektor (`⌥⌘I`) zeigt, was zur aktuellen Auswahl gehört:

- **Info** – Dateiname, Kamera, Objektiv, Belichtung und Histogramm des fokussierten Fotos.
- **Bewertung** – Sterne, Farbetikett und, in einer Fotobuch-Sammlung, die Stufe. Bei mehreren ausgewählten Fotos mit unterschiedlichen Werten steht dort „gemischt“; ein Klick setzt den Wert für alle.
- **Schnell-Entwicklung** – die Regler aus Kapitel 8.

Jeden Bereich klappen Sie per Klick auf die Überschrift zu oder auf. Mit `⇥` blenden Sie Seitenleiste und Inspektor gemeinsam aus, wenn Sie mehr Platz für die Fotos brauchen.

![Inspektor](bilder/inspektor.png)

### Filterleiste {#filterleiste}

Unter der Werkzeugleiste (im Arbeitsbereich *Sichten*) grenzen Sie die angezeigten Fotos ein: nach Sternen, Farbetikett und Dateityp (RAW, JPEG/HEIC, Video). Außerdem stellen Sie dort die Sortierung ein und schalten das Einlesen der Unterordner ein. Ein aktiver Filter ist hervorgehoben und lässt sich über das **✕** im Filter oder mit **Filter zurücksetzen** wieder aufheben. Sind die Sterne grau, werden alle Fotos gezeigt; ein Klick auf `5★` zeigt nur diese, weitere Klicks nehmen andere Stufen dazu.

![Filterleiste mit aktivem Sternfilter](bilder/filterleiste.png)

**Zeitleiste:** Der Knopf **Zeitleiste** in der Filterleiste klappt darunter eine Leiste mit kleinen Bildern auf, für Sammlungen ebenso wie für Ordner. Bis zu 31 Tage zeigt sie Tag für Tag, längere Zeiträume nach Monaten. Jedes Feld zeigt die am besten bewerteten Fotos und die Anzahl. Ein Klick zeigt nur die Fotos dieses Tages oder Monats, ein zweiter Klick wieder alle. Sterne und andere Filter wirken zusätzlich. Beim Zuklappen sehen Sie wieder den ganzen Zeitraum. Die Leiste erscheint in der Rasteransicht.

![Zeitleiste mit gewähltem Tag](bilder/zeitleiste.png)

**Bedienung ohne Maus:** Alle Bedienelemente sind per Tastatur und mit VoiceOver erreichbar. Bei eingeschalteter Systemoption *Bewegung reduzieren* entfallen Animationen, bei *Kontrast erhöhen* werden Rahmen und Fokusringe kräftiger gezeichnet.

---

## 3. Fotos importieren {#importieren}

**Ablage → Importieren …** (`⇧⌘I`) oder der Arbeitsbereich **Import** (`⌘1`). Alles geschieht in diesem Fenster. Ist keine Karte eingelegt, klicken Sie auf **Karten neu suchen** oder **Ordner wählen …**.

### Der Import-Arbeitsbereich {#import-arbeitsbereich}

Im Arbeitsbereich *Import* steht oben die Quelle und darunter das Raster der Karte. Rechts steht das Nötige: **Wohin**, **Was** und die **Vorschau**. Namen, Metadaten, Umbenennen und Sicherungskopie liegen unter **Weitere Optionen**; zugeklappt steht dort, was eingeschaltet ist; darunter fest die Zusammenfassung (z. B. Anzahl der Aufnahmen und Größe) und der Hauptknopf **Importieren**. Sie sehen also schon beim Einstellen, welche Aufnahmen betroffen sind. Der Haken an einer Miniatur nimmt die Aufnahme in den Import auf oder aus; mit **‹ ›** blättern Sie in der Großansicht. Aufnahmen, die schon importiert wurden, sind abgeblendet und mit **✓** markiert.

Der Import läuft **im Hintergrund**: Sie können den Arbeitsbereich wechseln und schon sichten. Den Fortschritt sehen Sie in der Statusleiste, am Ende erscheint eine Meldung.

![Import-Arbeitsbereich mit Raster und Optionen](bilder/import.png)

### Schritt für Schritt {#import-schritte}

1. **Quelle wählen.** Unter **Karten** stehen erkannte Speicherkarten. Mit **Wählen …** öffnen Sie einen beliebigen Ordner.
2. *(Optional)* **Erst sichten …** zeigt die Karte im Arbeitsbereich *Sichten*. Dort können Sie bewerten und auswählen, bevor Sie importieren. Bereits importierte Aufnahmen tragen ein **✓**, neue ein **NEU**.
3. **Was importieren:** alle Aufnahmen oder nur die ausgewählten, gefiltert nach Sternen und Dateityp. Voreingestellt sind 2 bis 5 Sterne: Fallen dadurch Aufnahmen heraus, meldet das ein Hinweis, und **Trotzdem importieren** nimmt sie mit.
4. **Wohin:** in eine **neue Sitzung** oder in die geöffnete Sitzung. Bei einer neuen Sitzung tragen Sie den **Anlass** ein, z. B. *Madeira*. Bei **Sitzungen** wählen Sie, ob alles in eine gemeinsame Sitzung kommt (**Eine für alles**) oder jeder Aufnahmetag eine eigene erhält (**Eine je Tag**). Mit **Zweite Kopie anlegen** (unter *Weitere Optionen*) schreiben Sie zusätzlich eine Sicherungskopie, z. B. aufs NAS.
5. **Umbenennen** (optional, unter *Weitere Optionen*) mit Platzhaltern, z. B. `{datum}_{original}`. Alle Platzhalter zeigt **Variablen …**:

   | Platzhalter | Bedeutung |
   |---|---|
   | `{original}` | Originalname ohne Endung |
   | `{datum}` / `{datumkurz}` | Aufnahmetag 2026-11-15 / 20261115 |
   | `{zeit}` | Aufnahmezeit HHMMSS |
   | `{nr}` | Bildzähler (läuft über alle Importe weiter) |
   | `{session}` | Name der Sitzung |
   | `{stadt}`, `{land}`, `{event}` | aus den IPTC-Metadaten |

6. **Metadaten** (unter *Weitere Optionen*: Urheber, Ort, Stichwörter) über **Vorlage …** setzen.
7. Häufige Einstellungen als **Vorgaben** sichern (Menü **Vorgaben**, **Sichern …**).
8. **Importieren.** Während des Imports lässt sich der Vorgang mit **Import abbrechen** beenden; bereits kopierte Dateien bleiben erhalten.

> **Karte leeren:** Photo_sort löscht nichts von der Karte und wirft sie nicht aus. Die beiden Schalter dafür sind noch gesperrt. Leeren Sie die Karte erst, wenn die Fotos auf dem Mac und in Ihrem Backup sind.

---

## 4. Sichten und bewerten {#bewerten}

### Ordner öffnen {#ordner-oeffnen}
Klicken Sie in der Seitenleiste auf eine Sitzung oder einen Ordner, oder nutzen Sie **Ordner / Karte …** in der Werkzeugleiste. Große Ordner erscheinen sofort; Aufnahmedaten und Bewertungen werden im Hintergrund nachgeladen.

### Raster und Lupe {#raster-lupe}
- **Leertaste** oder **Doppelklick** wechselt zwischen Raster und Lupe, **Esc** führt zurück ins Raster.
- In der Lupe schaltet **Z** zwischen Einpassen und 100 %. Mit `⌘+` / `⌘−` zoomen Sie, mit Ziehen verschieben Sie den Ausschnitt.
- **← →** blättern zum vorherigen bzw. nächsten Bild.
- Das **ⓘ** auf einer Miniatur zeigt Kamera, Objektiv, Belichtung und den vollständigen Pfad.

### Dichte der Miniaturen {#dichte}
Die Taste **J** schaltet die Info-Dichte im Raster durch: *Nur Bild*, *Standard* (Sterne, Etikett, Stufe auf dem Bild) und *Ausführlich* (zusätzlich Uhrzeit und Belichtung unter dem Bild). *Nur Bild* ist ideal, um viele Fotos auf einmal zu überblicken.

![Nur Bild, Standard und Ausführlich](bilder/dichten.png)

### Vergleichen: Vergleich und Übersicht {#vergleich}
Wenn zwei Aufnahmen fast gleich sind, vergleichen Sie sie direkt:

- **C** öffnet den **Vergleich**: links das fixierte Foto, rechts der Kandidat. Mit **← →** blättern Sie durch die Kandidaten, das fixierte Foto bleibt stehen. **⏎** macht den Kandidaten zum neuen fixierten Foto. Zoom und Verschieben beider Bilder sind gekoppelt (mit gedrückter `⌥`-Taste beim Ziehen kurz entkoppelt); **Z** schaltet zwischen Einpassen und 100 %.
- **N** öffnet die **Übersicht**: die ausgewählten Fotos (2 bis 12) gleich groß nebeneinander. Mit **⌫** nehmen Sie ein Foto heraus, mit **⏎** übernehmen Sie die verbleibenden in die Auswahl.
- In einer Fotobuch-Sammlung tauscht **⌥⏎** die Stufen der beiden verglichenen Fotos, z. B. wenn das rechte besser ist und das linke stattdessen in *Nice* soll. `⌘Z` macht den Tausch rückgängig.
- Sterne und Etikett vergeben Sie wie gewohnt; sie gelten für das aktive Foto. **G** bringt Sie zurück ins Raster, **E** in die Lupe.

![Vergleich mit Steuerleiste](bilder/vergleich.png)

![Übersicht mit sechs Fotos](bilder/uebersicht.png)

### Bewerten {#sterne-vergeben}
| Taste (Standard) | Wirkung |
|---|---|
| `1`–`5` | Sterne |
| `0` | Sterne entfernen |
| `X` | Ablehnen |
| `6`–`9`, `L` | Farbetikett |

Mit **„Nach Bewertung weiter“** im Inspektor (Bereich *Bewertung*) springt die App nach jeder Bewertung zum nächsten Bild. Dieselbe Option gibt es in den Einstellungen. Die Tasten lassen sich unter **Einstellungen** ändern (siehe Kapitel 9).

### Sterne-Schema {#sterne-schema}

So versteht es auch der Assistent:

| Sterne | Bedeutung |
|---|---|
| ★★★★★ | ausgezeichnet – kommt sicher ins Fotobuch |
| ★★★★ / ★★ | Bild einer **Fokus- oder Belichtungsreihe** (nicht „besser als 3“) |
| ★★★ | Standard – ein gutes, normales Foto |
| ★ | Ausschuss |
| ohne | noch nicht bewertet – zählt wie ★★★ |

Bewertungen aus **Capture One**, **Lightroom/Bridge** (XMP) und **DxO PhotoLab** werden erkannt. Es gilt jeweils die neueste.

---

## 5. Ordnen: Sitzungsordner, Alben, Sammlungen {#sammlungen}

| | Was passiert mit der Datei? | Wofür |
|---|---|---|
| **Sitzungsordner** (*Selects*, Unterordner) | wird **verschoben** | dauerhafte Ablage, `⌘J` = nach *Selects* |
| **Sitzungsalben / Favoriten** | bleibt liegen | Schnellzugriff innerhalb einer Sitzung |
| **Sammlungen** | bleibt liegen (nur Verweis) | Auswahl über **mehrere Sitzungen** hinweg, z. B. „Fotobuch Madeira“ |

**In der Seitenleiste öffnen:** Ein Klick zeigt den Ordner, das Album oder die Sammlung im aktuellen Tab. Ein **Doppelklick** öffnet einen zusätzlichen Tab, der bisherige behält seinen Inhalt. Ist der Eintrag schon in einem Tab offen, wechselt Photo_sort dorthin. Aus *Import* oder *Fotobuch* heraus wechselt die App dabei zu *Sichten*; ein offenes Projekt bleibt erhalten, zurück geht es mit `⌘3`.

**Umbenennen:** Zeile anklicken und `⏎` drücken oder Rechtsklick → **Umbenennen**. Die festen Sitzungsordner lassen sich nicht umbenennen.

**Fotos zu einer Sammlung hinzufügen** geht auf drei Wegen:

- Rechtsklick → **In Sammlung**,
- per Drag & Drop auf die Sammlung,
- mit **B** (im Capture-One-Schema **⇧B**, weil `B` dort das blaue Etikett ist), nachdem Sie die Sammlung per Rechtsklick → **Als Zielsammlung festlegen** gewählt haben.

**Aus einer Sammlung entfernen:** `⌫` entfernt nur den Verweis. Das Original bleibt erhalten.

**Löschen:** `⌘⌫` legt das Foto in den Sitzungs-Papierkorb *Trash* oder, außerhalb einer Sitzung, in den macOS-Papierkorb.

---

## 6. Fotobuch-Vorauswahl mit dem Assistenten {#assistent}

Der Assistent analysiert alle Fotos lokal auf Ihrem Mac, ohne Cloud. Er verteilt sie auf vier Sammlungen:

| Stufe | Gedacht für | Standardgröße („Fotobuch“) |
|---|---|---|
| **Must Have** | das Fotobuch selbst | 100 |
| **Nice** | Austauschkandidaten | 180 |
| **Additional** | weitere ordentliche Bilder | 300 |
| **Rest** | alles andere, inkl. Ausschuss und Screenshots | – |

Ein neues Projekt beginnt mit 80, 150 und 250 Fotos, bei weniger als 1000 Fotos in den Quellen mit entsprechend kleineren Zahlen. Die Größen der Tabelle setzt die Vorgabe **Fotobuch** unter *Zielgrößen*.

### Schritt für Schritt {#assistent-schritte}

Wechseln Sie mit `⌘3` in den Arbeitsbereich **Fotobuch & Kalender** und klicken Sie auf **Neues Fotobuch**. Dasselbe erreichen Sie über den Zauberstab (✨) im Abschnitt *Projekte* der Seitenleiste. Die Einstellungen des Assistenten stehen rechts.

![Einstellungen eines neuen Fotobuchs](bilder/assistent.png)

1. **Projekt:** Geben Sie einen Namen ein, z. B. „Madeira 2026“.
2. **Quellen:**
   - **Sitzungen & Ordner …** öffnet ein Fenster mit allem, was zum Projekt gehört (siehe unten).
   - **Handy / Ordner …** fügt beliebige Ordner hinzu, z. B. die Handyfotos von Mitreisenden.
3. **Zeitraum** (optional): Grenzt auf die Urlaubstage ein. Das ist nützlich, wenn ein Handy-Ordner auch andere Monate enthält.
4. **Zielgrößen:** Übernehmen Sie eine Vorgabe (*Kompakt*, *Fotobuch*, *Große Reise*) oder geben Sie eigene Zahlen ein. Sind die Ziele größer als die Zahl der Fotos, bietet der Knopf **Anpassen auf …** passende Zahlen an.
5. **Analysieren.** Die Analyse läuft im Hintergrund, die Oberfläche bleibt bedienbar. Beim ersten Mal dauert das einige Minuten pro tausend Fotos. Danach kommen die Werte aus dem Zwischenspeicher, und Änderungen wirken sofort.
6. **Handyfotos:** Standardmäßig bekommen sie automatisch so viel Platz, wie sie Anteil an den **unterschiedlichen Motiven** haben. Schalten Sie **Anteil automatisch (nach Motiven)** aus, erscheint ein Regler von 0 % bis 80 %.
7. **Auswahl-Regeln** (meist richtig voreingestellt):
   - **Urlaubstage gleichmäßig abdecken** – kein Tag fällt heraus.
   - **Ähnliche Motive bündeln** – von einer Serie landet nur das beste Bild in *Must Have*.
   - **Bestehende Sterne respektieren** – 5★ kommen bevorzugt in *Must Have*, 1★ landen in *Rest*.
   - **Personen bevorzugen** – Fotos mit erkannten Gesichtern bekommen einen kleinen Bonus.
   - **Screenshots & Belege nach Rest**
   - **Kamera-RAW vor Handyfoto** – beim selben Motiv.
8. **Sammlungen anlegen.** In der Seitenleiste unter *Projekte* erscheint das Projekt mit seinen vier Stufen. Bis dahin ist das Ergebnis nur ein Entwurf.

**Sitzungen und Ordner:** Das Fenster ist für Fotobuch und Jahreskalender gleich.

- **Ordner wählen …** öffnet den Finder-Dialog. Sie können dort mehrere Ordner auf einmal wählen, oder Sie ziehen Ordner aus dem Finder ins Fenster. Weitere kommen mit **Ordner hinzufügen …** dazu.
- **Links** stehen Vorschläge: Nachbar-Sitzungen, zuletzt geöffnete Sitzungen, offene Ordner und Ordner anderer Projekte. Gibt es keine, fehlt diese Spalte. Mit `⇧` oder `⌘` wählen Sie mehrere, mit `+` kommen sie ins Projekt.
- **Rechts oben** (*Im Projekt*) sehen Sie die Sitzungen und Ordner des Projekts. Der Pfeil davor klappt die Unterordner auf. Entfernen Sie das Häkchen, wenn die Fotos eines Unterordners nicht ins Projekt sollen.
- **Rechts unten** (*Ausgeschlossen*) stehen alle ausgeschlossenen Ordner. **Aufnehmen** holt einen Ordner zurück.

Die Zahlen nennen die zuletzt gefundenen Fotos. Beim Fotobuch wirkt eine Änderung erst mit **Analysieren**.

**Tipp:** Klicken Sie auf eine Abschnitts-Überschrift (*Quellen*, *Zeitraum*, *Zielgrößen*, *Handyfotos*, *Regeln*), um sie zuzuklappen. Zugeklappt zeigt sie eine Kurzinfo, bei den Quellen z. B. Anzahl der Ordner und Fotos.

### Zeitraum {#assistent-zeitraum}

Der Zeitraum ist optional und grenzt die Analyse auf die Urlaubstage ein. Das ist nützlich, wenn ein Handy-Ordner auch andere Monate enthält. Screenshots haben oft kein Aufnahmedatum: Schalten Sie **Fotos ohne EXIF-Datum behalten** ein, damit sie nicht herausfallen. Mit der Regel *Screenshots & Belege nach Rest* landen sie dann trotzdem in *Rest*.

### Handyfotos {#assistent-handyfotos}

Handyfotos bekommen standardmäßig automatisch so viel Platz, wie sie Anteil an den **unterschiedlichen Motiven** haben. Schalten Sie **Anteil automatisch** aus, erscheint ein Regler von 0 % bis 80 %. Beim selben Motiv wird das Kamera-RAW dem Handyfoto vorgezogen (Regel **Kamera-RAW vor Handyfoto**).

### Auswahl-Regeln {#assistent-regeln}

Die Regeln sind meist richtig voreingestellt: gleichmäßige Abdeckung der Urlaubstage, Bündeln ähnlicher Motive, Respektieren der Sterne sowie Screenshots, Belege und Ausschuss in *Rest*. Einzelheiten stehen in Schritt 7 der Anleitung oben.

### Projekt später ändern {#assistent-projekt-aendern}
Rechtsklick auf das Projekt in der Seitenleiste:

| Menüpunkt | Wirkung |
|---|---|
| **Projekt bearbeiten (Ordner, Zeitraum, Zielgrößen) …** | Öffnet das Projekt im Arbeitsbereich *Fotobuch & Kalender* mit den gespeicherten Einstellungen, z. B. um weitere Ordner oder einen anderen Zeitraum zu wählen. Mit **Sammlungen aktualisieren** werden die Stufen neu verteilt. |
| **Projekt umbenennen** | Ändert nur den Namen. |
| **Ganzes Projekt „…“ löschen …** | Entfernt nach einer Rückfrage alle vier Sammlungen. Die Fotos bleiben erhalten, `⌘Z` holt das Projekt zurück. |

### Ohne Laufwerk weiterarbeiten {#offline}
Liegen die Fotos auf einer externen Platte oder einem Netzlaufwerk, wählen Sie im Menü **Ablage ▸ Offline verfügbar** das Projekt aus. Denselben Schalter finden Sie im geöffneten Projekt rechts oben unter **Projekt** und per Rechtsklick auf das Projekt oder eine seiner Stufen in der Seitenleiste. Er gilt immer für das ganze Projekt. Photo_sort legt dann von jedem Foto des Projekts eine Vorschau auf dem Mac ab, rund 1 MB je Foto. Der Fortschritt steht in der Statusleiste. Kommen Fotos dazu, ergänzt die App die Vorschauen von selbst, sobald das Laufwerk angeschlossen ist.

| Ohne Laufwerk | |
|---|---|
| Ansehen, **Durchsehen**, zwischen den Stufen verschieben | geht, die Änderungen sind sofort gespeichert |
| Sterne und Etiketten | erst mit Laufwerk, denn sie stehen neben dem Foto |
| **Ausgeben**, **Analysieren**, **Neu verteilen**, Tages-Streifen | erst mit Laufwerk |
| Schärfe bei 100 % beurteilen | erst mit Laufwerk, die Vorschau ist 2400 Pixel groß |

Solange ein Laufwerk fehlt, steht das über den Stufen. Schalten Sie **Offline verfügbar** wieder aus, werden nur die Vorschauen gelöscht, nie die Fotos.

> ⚠️ Beim **Neu verteilen** gehen manuelle Verschiebungen (Kapitel 7) verloren. Mit ⌘Z holen Sie den vorherigen Stand zurück.

---

## 7. Feinschliff: Fotos zwischen den Stufen verschieben {#feinschliff}

### Fotobuch durchsehen: der einfache Weg {#fotobuch-durchsehen}

Klicken Sie in der Seitenleiste unter dem Projekt auf **Durchsehen** (oder im Arbeitsbereich Fotobuch oben auf **Durchsehen**). Sie sehen immer ein großes Foto und drei Knöpfe. Nach jeder Entscheidung kommt von selbst das nächste Foto.

![Fotobuch durchsehen](bilder/durchsehen.png)

| Schritt | Taste 1 | Taste 2 | Taste 3 |
|---|---|---|---|
| 1. *Must Have* | Bleibt im Buch | Unsicher (kommt bei *Nice* wieder) | Raus (nach *Rest*) |
| 2. *Nice* | Ins Buch | Bleibt hier | Raus |
| 3. *Additional* | Ins Buch | Bleibt hier | Raus |

Im 4. Schritt, *Rest*, sehen Sie viele kleine Bilder nach Tagen. Ein Klick holt ein Foto ins Buch, ein weiterer nimmt es wieder heraus. Die Lupe am Bild zeigt es groß.

**Ähnliche Fotos nebeneinander:** Stehen mehrere Fotos desselben Motivs an, zeigt die App sie zusammen. Klicken Sie an, was ins Buch soll (oder Tasten `1` bis `9`), dann **Weiter** (`⏎`). Unter jedem Foto steht, was damit passiert: *Ins Buch*, *Raus* oder *Bleibt in …*. Die Lupe am Bild zeigt es groß.

- Bei einem einzelnen Foto erscheint unten im Bild zum Beispiel „5 ähnliche Fotos, 1 davon im Buch“. Ein Klick darauf (Taste `V`) zeigt sie aus allen Stufen. So finden Sie ein besseres Bild, das der Assistent in *Rest* gelegt hat.
- **Einzeln ansehen** legt die Fotos dieses Motivs nacheinander vor, dann auch mit *Unsicher*.
- Die Suche nach ähnlichen Fotos läuft im Hintergrund. Sie können sofort beginnen; bis sie fertig ist, kommen alle Fotos einzeln.

**Allgemein:**

- **Zurück** (`←`) nimmt die letzte Entscheidung zurück.
- **Ziel:** Oben steht, wie viele Fotos im Buch sind und wie viele es werden sollen. Ein Klick auf **Ziel** ändert die Zahl, jederzeit. Dabei werden keine Fotos verschoben.
- **Beenden** (`Esc`): Alles ist gespeichert. Beim nächsten Mal geht es beim ersten offenen Foto weiter.
- **Buch zu voll?** Am Ende eines Schritts legt **… noch einmal ansehen** alle Fotos dieser Stufe erneut vor.

Achtung: **Neu verteilen** mit anschließendem **Sammlungen aktualisieren** ersetzt Ihre Entscheidungen durch einen neuen Vorschlag (`⌘Z` holt sie zurück).

### Der Fotobuch-Arbeitsbereich {#fotobuch-arbeitsbereich}

Der Arbeitsbereich **Fotobuch & Kalender** (`⌘3`) bringt den ganzen Ablauf in ein Fenster: Projekt anlegen, analysieren, umsortieren und exportieren. Rechts wechseln Sie zwischen **Projekt** (Quellen, Zielgrößen, Regeln) und **Foto** (Info, Bewertung, Schnell-Entwicklung des gewählten Fotos). `⌥⌘I` blendet die Spalte ein und aus. Vergleich und Übersicht gibt es nur im Arbeitsbereich *Sichten*. Solange noch kein Projekt geöffnet ist, zeigt der Arbeitsbereich die vorhandenen Projekte zur Auswahl und **Neues Fotobuch**.

![Fotobuch mit Tages-Streifen und Bändern](bilder/fotobuch.png)

- **Bänder:** Jede Stufe (*Must Have*, *Nice*, *Additional*, *Rest*) ist ein Band mit Zähler, Zielgröße und Füllanzeige. Ein Klick auf den Bandkopf klappt es zu oder auf. Wird die Zielgröße überschritten, färbt sich der Zähler und ein Warnzeichen erscheint.
- **Verschieben per Ziehen:** Ziehen Sie ein oder mehrere Fotos auf ein anderes Band, um die Stufe zu ändern. `⌘Z` macht es rückgängig.
- **Verschieben per Taste:** Die Leiste über den Bändern nennt die Kürzel. `⌥1` bis `⌥4` verschieben die ausgewählten Fotos in eine bestimmte Stufe, `⌥↑` und `⌥↓` eine Stufe höher oder tiefer. Die Taste einer Stufe steht auch rechts in ihrem Bandkopf. Das gilt genauso für den Jahreskalender.
- **Tages-Streifen:** Das Balkendiagramm über den Bändern zeigt die Aufnahmetage; der Anteil in *Must Have* ist in der Stufenfarbe eingefärbt. Ein Klick auf einen Tag filtert die Bänder auf diesen Tag, erneutes Klicken (oder der Filter-Chip über den Bändern) hebt den Filter auf. So erkennen Sie Tage, die im Fotobuch zu kurz kommen.
- **Stapel (Taste S):** Ähnliche Fotos eines Motivs klappen zu einem Stapel zusammen; der Zähler oben links an der Miniatur nennt die Anzahl. **S** klappt alle Stapel auf oder zu, ein Klick auf den Zähler nur den einen.
- **Neu verteilen:** Ändern Sie im Inspektor Zielgrößen, Zeitraum oder Regeln. Die Fotos werden ohne neue Bildanalyse in Sekunden neu verteilt; manuelle Verschiebungen gehen dabei verloren (`⌘Z` holt sie zurück).

### Jahreskalender {#jahreskalender}

Ein **Jahreskalender** ist eine eigene Projektart im Arbeitsbereich *Fotobuch & Kalender* (`⌘3`). Er nimmt nur **bearbeitete** Fotos, verteilt sie auf die vier Stufen und füllt damit den Kalender: ein Titelbild und **3 bis 6 Fotos je Monat**. Ihre Fotos bleiben dabei, wo sie sind.

Als bearbeitet gilt ein Foto, wenn

- eine fertige Datei (JPEG, TIFF, PNG, HEIC) im Ordner *Output* der Sitzung liegt, auch in Unterordnern, oder
- die Aufnahme das **grüne Etikett** trägt (in Landscape Post: *Fertig*), oder
- es in einem Ordner liegt, für den Sie **Alle Fotos hier sind bearbeitet** eingeschaltet haben.

**So gehen Sie vor:**

1. Klicken Sie auf **Neuer Jahreskalender**.
2. Das Fenster **Sitzungen & Ordner** öffnet sich. Fügen Sie mit **Ordner wählen …** oder aus den Vorschlägen links hinzu, was durchsucht werden soll, und nehmen Sie rechts das Häkchen von Unterordnern weg, die nicht zählen. Eine offene Sitzung ist schon eingetragen, ein Überordner mit vielen Sitzungen genügt auch. Mit **Übernehmen** geht es weiter. Das Fenster erreichen Sie später jederzeit über **Sitzungen & Ordner …**.
3. Wählen Sie rechts **Jahr** und **Format** und klicken Sie auf **Fotos suchen**. Sie sehen einen Vorschlag; gespeichert ist noch nichts.
4. Klicken Sie auf **Sammlungen anlegen**.

**Ordner ausschließen:** Das Fenster **Sitzungen & Ordner …** ist dasselbe wie beim Fotobuch (siehe [Sitzungen und Ordner](#assistent-schritte)). Entfernen Sie dort das Häkchen bei Sitzungen oder Unterordnern, die nicht in den Kalender sollen. Schneller geht es im Rechtsklick-Menü eines Fotos mit **Ordner „…“ ausschließen**. Die Änderung wirkt mit der nächsten Suche, bei einem gespeicherten Kalender mit **Aktualisieren**. Dabei verlassen die Fotos dieser Ordner das Projekt, auch aus *Must Have*; die Dateien bleiben unberührt. `⌘Z` holt sie zurück.

**Monats-Streifen:** Alles in *Must Have* kommt in den Kalender, und zwar in den Monat der Aufnahme. Unter jedem Monat steht z. B. *4/21*: 4 von 21 Fotos dieses Monats sind im Kalender. Ein Klick zeigt nur diese Fotos, ein weiterer Klick wieder alle.

- **Foto dazunehmen:** Verschieben Sie es nach *Must Have*, oder ziehen Sie es auf einen Monat. Es darf aus einem anderen Monat stammen. Im Rechtsklick-Menü heißt der Befehl **Auf Monat legen**.
- **Foto herausnehmen:** Verschieben Sie es in eine andere Stufe, z. B. nach *Nice*.
- **Titelbild:** Ziehen Sie ein Foto auf *Titel*. Das bisherige Titelbild geht in seinen Monat zurück.
- Fotos ohne Aufnahmedatum brauchen einen Monat von Hand, sonst fehlen sie in der Ausgabe.
- Rechts unter *Hinweise* steht, welche Monate leer sind oder weniger als 3 bzw. mehr als 6 Fotos haben.
- Wie viele Fotos der Vorschlag nimmt, bestimmt die Zielgröße von *Must Have*. Vorgabe ist 49: Titel und im Schnitt vier je Monat.
- `⌘Z` nimmt jeden Schritt zurück.

**Hinweise an den Fotos:**

| Hinweis | Bedeutung |
|---|---|
| *neu* | beim letzten Aktualisieren dazugekommen |
| *zu klein* | unter 200 dpi im Druck; geben Sie das Foto größer aus. Gerechnet wird beim Titelbild mit der ganzen Seite, bei Monatsfotos mit der halben. |
| *nicht ausgegeben* | nur grün markiert, es gibt noch keine fertige Datei. Photo_sort zeigt die unbearbeitete Aufnahme. |

Gibt es mehrere fertige Dateien eines Fotos, zeigt der Kalender die größte. Eine andere wählen Sie im Rechtsklick-Menü unter **Fassung wählen**.

**Aktualisieren** sucht noch einmal. Neue Fotos kommen in den *Rest*, größere Fassungen werden übernommen, und Ihre Entscheidungen bleiben. **Neu vorschlagen** verteilt dagegen alles neu; Sie können den Vorschlag übernehmen oder verwerfen.

### Kalender ausgeben {#kalender-ausgabe}

**Ausgeben …** schreibt die Fotos des Kalenders als JPEG in einen Ordner Ihrer Wahl: `00_Titel_…`, `01_Jänner_01_…`, `01_Jänner_02_…` bis `12_Dezember_…`. Im Monat sind sie nach Aufnahmezeit nummeriert. Das Kalenderblatt gestalten Sie danach beim Druckanbieter.

- Im Dialog steht zu jedem Foto die Größe in Pixeln und dpi. Fotos werden nie vergrößert.
- Fotos ohne fertige Datei werden ausgelassen und genannt. Geben Sie sie zuerst in Landscape Post aus und klicken Sie dann auf **Aktualisieren**.
- **„Nice“ als Ersatz mit ausgeben** legt die Fotos aus *Nice* in den Unterordner *Ersatz*.
- Der Zielordner darf nicht in einem Quellordner liegen, sonst fände die nächste Suche die ausgegebenen Bilder als neue Fotos.

### Per Tastatur {#feinschliff-tasten}

Öffnen Sie eine Stufe des Projekts, z. B. *Must Have*, und wählen Sie ein Foto. Dann:

| Taste | Wirkung |
|---|---|
| `⌥1` / `⌥2` / `⌥3` / `⌥4` | nach Must Have / Nice / Additional / Rest |
| `⌥↑` / `⌥↓` | eine Stufe hoch bzw. runter |
| `⌘Z` | rückgängig |

Nach dem Verschieben springt die Auswahl automatisch zum nächsten Foto. So gehen Sie eine Stufe zügig von oben nach unten durch. Dieselben Befehle finden Sie im Rechtsklick-Menü unter **In Stufe verschieben**.

---

## 8. Schnell-Entwicklung und Export {#entwicklung-export}

### Schnell-Entwicklung {#schnell-entwicklung}
Die Schnell-Entwicklung ist ein Bereich im **Inspektor** (`⌥⌘I`, Überschrift *Schnell-Entwicklung* mit dem Schieberegler-Symbol). Sie wirkt auf das fokussierte Foto und arbeitet **nicht destruktiv**: Das Original bleibt unverändert, die Einstellungen gelten nur in Photo_sort und beim Export.

- **Auto-Optimieren** verbessert das Bild automatisch. Danach können Sie mit den Reglern nachsteuern: *Belichtung*, *Lichter*, *Tiefen*, *Kontrast*, *Dynamik*, *Temperatur*, *Tönung* und *Gerade richten*.
- **Beschnitt** auf ein Seitenverhältnis: 3:2, 4:3, 16:9 oder 1:1.
- Ein **Doppelklick** auf einen Regler setzt ihn zurück.
- Mit **Kopieren / Einfügen** und **Auf n ausgewählte anwenden** übertragen Sie Einstellungen auf andere Fotos.
- **In Landscape Post öffnen** übergibt das Original zur ausführlichen Bearbeitung.

### Bearbeiten mit DxO PhotoLab oder Luminar Neo {#bearbeiten-mit}
Wählen Sie ein oder mehrere Fotos aus und dann **Ablage ▸ Bearbeiten mit ▸ DxO PhotoLab** oder **Luminar Neo**. Der Befehl steht auch im Kontextmenü des Rasters. Nicht installierte Programme sind abgeblendet.

1. Photo_sort öffnet das Original im gewählten Programm und legt den Pfad des Ordners **Output** in die Zwischenablage. Gehört das Foto zur geöffneten Sitzung, ist das deren Output-Ordner, sonst ein Ordner *Output* neben dem Foto.
2. Bearbeiten Sie das Foto dort und **exportieren** Sie es in diesen Ordner. Im Ordnerdialog öffnet `⇧⌘G` das Pfadfeld, `⌘V` fügt den Pfad ein.
3. Der Dateiname muss mit dem Namen des Originals beginnen. Ein Zusatz ist erlaubt, etwa `IMG_1234_DxO.jpg`. So machen es beide Programme von sich aus.
4. Sobald Sie zu Photo_sort zurückkehren, erkennt es die neue Datei und legt sie als **Variante** zum Original. Sterne und Farbetikett des Originals werden übernommen.

Im Raster liegen Original und Varianten als **Stapel** übereinander. Die Zahl am Bild zeigt, wie viele Fotos der Stapel enthält. Ein Klick darauf oder die Taste `S` klappt ihn auf oder zu. Aufgeklappt steht bei jeder Variante das Programm, mit dem sie entstanden ist.

Gut zu wissen:
- Exporte werden bis drei Tage nach dem Öffnen erkannt. Öffnen Sie eine Variante erneut mit **Bearbeiten mit**, landet auch dieses Ergebnis im Stapel des Originals.
- Exporte ins Verzeichnis des Originals oder in dessen Unterordner *DxO* erkennt Photo_sort ebenfalls.
- Zeigen Sie nur den Ordner *Output* an, erscheinen die Varianten dort als einzelne Fotos.

### Fotos exportieren {#foto-export}
Mit diesem Export schreiben Sie ausgewählte Fotos in einem oder mehreren Formaten, zum Beispiel als TIFF zum Weiterbearbeiten und zugleich als kleines JPEG fürs Web.

1. Wählen Sie die Fotos aus und dann **Ablage ▸ Exportieren …** (`⇧⌘E`). Der Befehl steht auch im Kontextmenü und in der Werkzeugleiste. Ohne Auswahl gilt das fokussierte Foto. Im Arbeitsbereich *Import* ist er nicht verfügbar.
2. Haken Sie links die **Rezepte** an, die geschrieben werden sollen. Jedes angehakte Rezept ergibt je Foto eine Datei. Ist keines angehakt, gilt das markierte Rezept.
3. Prüfen Sie den **Zielordner**. Vorgeschlagen wird *Output* der geöffneten Sitzung, sonst der geöffnete Ordner. Mit **Ordner wählen …** nehmen Sie einen anderen.
4. Klicken Sie auf **Exportieren**. Mit **Abbrechen** hören Sie nach dem laufenden Foto auf, bereits geschriebene Dateien bleiben erhalten.

![Dialog „Fotos exportieren“](bilder/export.png)

Diese Rezepte sind von Anfang an dabei:

| Rezept | Ergebnis | Unterordner |
|---|---|---|
| **TIFF 16 Bit** (angehakt) | volle Größe, Display P3 | – |
| **Druck** | JPEG in voller Größe, Adobe RGB, für Druck geschärft | *Druck* |
| **Web** | JPEG, lange Seite 2048 px, sRGB, für Bildschirm geschärft | *Web* |
| **4K Bildschirm** | JPEG, lange Seite 3840 px, Display P3, für Bildschirm geschärft | *4K* |

Rechts ändern Sie das markierte Rezept: Name, Format (TIFF, JPEG, HEIC, PNG), Farbraum, Qualität, Größe, Schärfung und Unterordner. Mit **+** legen Sie eine Kopie an, mit **−** löschen Sie das Rezept. Änderungen werden sofort gespeichert und gelten auch in Landscape Post, denn beide Programme teilen sich diese Rezepte.

Gut zu wissen:
- Vorhandene Dateien werden **nie überschrieben**. Die neue Datei bekommt stattdessen einen anderen Namen.
- Die Schnell-Entwicklung wird immer angewendet. Fotos werden nur verkleinert, nie vergrößert.
- Metadaten aus der XMP-Datei, etwa Stichwörter, und die Aufnahmezeit kommen in die exportierte Datei. Felder, die beim Foto fehlen, ergänzt Photo_sort aus den Metadaten der Sitzung.
- Für ein Fotobuch mit nummerierten Dateien nehmen Sie den Fotobuch-Export. Er hat eigene Rezepte.

### Fotobuch-Export {#export}
Im geöffneten Fotobuch oben auf **Ausgeben …** klicken. Oder: Rechtsklick auf eine Sammlung, ein Projekt oder eine Auswahl → **Als Fotobuch-JPEG exportieren …**

![Fotobuch-Export](bilder/fotobuch-export.png)

| Einstellung | Empfehlung |
|---|---|
| Größe (lange Kante) | 3600 px ≈ 300 dpi bei 30 cm Bildbreite |
| JPEG-Qualität | 0,90–0,95 |
| Chronologisch nummerieren | einschalten, damit der Fotobuch-Editor in der richtigen Reihenfolge sortiert |
| Schnell-Entwicklung anwenden | einschalten, wenn Sie Fotos angepasst haben |
| Fertige Exporte aus *Output/* (Landscape Post) vorziehen | Ist ein Foto bereits in Landscape Post entwickelt, nimmt der Export diese Fassung statt des RAWs. Kleine Web-Fassungen aus Unterordnern von *Output* ersetzen das Original nicht. |

### Rezepte für den Fotobuch-Export {#export-rezepte}
Diese Rezepte gelten nur für den Fotobuch-Export. Wenn Sie immer wieder dieselben Einstellungen brauchen, speichern Sie sie als **Rezept**: Stellen Sie Größe, Qualität und Optionen ein, klicken Sie auf **Als Rezept sichern …** und vergeben Sie einen Namen, z. B. „Fotobuch 30 cm“. Im Auswahlmenü **Rezept** laden Sie es später mit einem Klick. Das Rezept *Standard* entspricht den Vorgaben und lässt sich nicht löschen. Der Zielordner gehört nicht zum Rezept, Sie wählen ihn bei jedem Export neu.

---

## 9. Einstellungen {#einstellungen}

**Photo_sort → Einstellungen …** (`⌘,`)

- **Tastenkürzel** für Sterne, Etiketten und Stufen. Vorgaben für *Lightroom / Bridge* und *Capture One* übernehmen Sie mit einem Klick. Im Capture-One-Schema liegt die Zielsammlung auf **⇧B**.
- Um eine Taste neu zu belegen: Klicken Sie auf das Kürzel und drücken Sie die neue Taste. Doppelt belegte Tasten werden markiert.
- **Automatisch weiter** nach einer Bewertung.

### Erscheinungsbild {#erscheinungsbild}
Unter **Allgemein** wählen Sie *Dunkel (empfohlen)*, *System* oder *Hell*. Fotos beurteilen Sie auf neutralem, dunklem Grund am besten, daher ist *Dunkel* voreingestellt. Die Systemoptionen *Bewegung reduzieren*, *Transparenz reduzieren* und *Kontrast erhöhen* aus den Systemeinstellungen (Bedienungshilfen) beachtet Photo_sort.

### Sprache {#sprache}
Photo_sort gibt es auf Deutsch und Englisch. Unter **Allgemein ▸ Sprache** wählen Sie *Wie der Mac*, *Deutsch* oder *English*. Bei *Wie der Mac* richtet sich die App nach der Sprache Ihres Mac und erscheint bei jeder anderen Sprache als Deutsch auf Englisch. Eine Änderung gilt nach einem Neustart der App, dafür erscheint der Knopf **Jetzt neu starten**. Die Namen der vier Stufen und selbst vergebene Namen werden nicht übersetzt.

---

## 10. Tastenkürzel {#tastenkuerzel}

| Taste | Funktion |
|---|---|
| `⌘1` / `⌘2` / `⌘3` | Arbeitsbereich Import / Sichten / Fotobuch |
| `⇧⌘O` / `⌘O` | Sitzung öffnen / Ordner oder Karte öffnen |
| `⇧⌘I` | Importieren |
| `⌘T` / `⌘W` | Neuer Tab / Tab schließen |
| `⌥⌘S` / `⌥⌘I` | Seitenleiste / Inspektor ein- oder ausblenden |
| `⇥` | Beide Seitenleisten ein- oder ausblenden |
| `G` / `E` / `C` / `N` | Raster / Lupe / Vergleich / Übersicht |
| `Leertaste` / `Esc` | Lupe öffnen / schließen |
| `J` | Info-Dichte der Miniaturen: Nur Bild, Standard, Ausführlich |
| `S` | Stapel auf- oder zuklappen (Raster: Varianten; Fotobuch: ähnliche Fotos) |
| `F` / `I` | Filmstreifen / Info-Einblendung (Lupe) |
| `Z`, `⌘+`, `⌘−`, `⌘0` | Zoom in der Lupe |
| `← →` | Blättern |
| `⏎` | Vergleich: Kandidat fixieren · Übersicht: Auswahl übernehmen |
| `⌥⏎` | Vergleich in einer Fotobuch-Sammlung: Stufen tauschen |
| `⌫` | Übersicht: Foto entfernen · Sammlung: Verweis entfernen |
| `1`–`5`, `0`, `X` | Sterne, Sterne entfernen, Ablehnen |
| `6`–`9`, `L` | Farbetikett (Lightroom/Bridge); im Capture-One-Schema `-`, `*`, `+`, `B`, `P` |
| `B` (Capture One: `⇧B`) | zur Zielsammlung hinzufügen oder daraus entfernen |
| `⌥1`–`⌥4`, `⌥↑`, `⌥↓` | Stufe im Fotobuch-Projekt |
| `⌘J` | nach *Selects* verschieben |
| `⌘⌫` | in den Papierkorb |
| `⌘E` | In Landscape Post öffnen |
| `⇧⌘E` | Ausgewählte Fotos exportieren |
| `⌘Z` / `⇧⌘Z` | rückgängig / wiederholen |
| `⌘,` | Einstellungen |

Unter **Einstellungen** ändern Sie die Tasten für Sterne, Farbetiketten und die vier Stufen (`⌥1`–`⌥4`). Alle anderen Tasten sind fest.

---

## 11. Häufige Fragen und Probleme {#faq}

**macOS lässt Photo_sort beim ersten Start nicht öffnen.**
Das passiert bei Fassungen, die nicht von Apple geprüft (notarisiert) sind. Laden Sie die App nur von der Seite, die Ihnen der Entwickler genannt hat. Legen Sie sie in den Ordner *Programme* und versuchen Sie einmal, sie zu öffnen. Klicken Sie danach in **Systemeinstellungen ▸ Datenschutz & Sicherheit** bei Photo_sort auf **Dennoch öffnen**.

**macOS fragt, ob Photo_sort auf einen Ordner zugreifen darf.**
Das ist normal, zum Beispiel bei *Schreibtisch*, *Dokumente*, Speicherkarten und Netzlaufwerken. Ohne Erlaubnis bleibt der Ordner in Photo_sort leer. Ändern können Sie das in **Systemeinstellungen ▸ Datenschutz & Sicherheit ▸ Dateien & Ordner**.

**„… ist beschädigt und konnte nicht geladen werden“**
Eine Speicherdatei von Photo_sort ist unlesbar. Ihre Fotos sind davon nicht betroffen. Die App legt die alte Datei als `NAME.defekt-DATUM.json` in denselben Ordner und beginnt mit einer leeren. Holen Sie die Datei aus Ihrer Sicherung zurück, während Photo_sort beendet ist (siehe [Wo liegen meine Daten?](#daten)).

**Eine Sammlung zeigt beim ersten Öffnen Fotos ohne Datum.**
Bei sehr großen Sammlungen erscheinen die Fotos sofort, und die Daten werden im Hintergrund nachgeladen. Beim nächsten Öffnen kommt alles aus dem Zwischenspeicher.

**„Quellordner nicht erreichbar (Laufwerk getrennt?)“**
Die Fotos liegen auf einem NAS oder einer externen Platte, die gerade nicht verbunden ist. Verbinden Sie das Laufwerk und öffnen Sie die Sammlung erneut. Die Sammlung selbst geht dabei nicht verloren.

**Im Assistenten landen zu viele ähnliche Fotos in Must Have.**
Prüfen Sie, ob **Ähnliche Motive bündeln** eingeschaltet ist. Serien sollten mit 2★/4★ markiert sein, dann erkennt der Assistent sie zuverlässig.

**Zu viele oder zu wenige Handyfotos.**
Schalten Sie im Abschnitt *Handyfotos* **Anteil automatisch** aus und stellen Sie den Regler ein.

**Der Zeitraum-Filter wirft meine Handy-Screenshots heraus.**
Screenshots haben oft kein Aufnahmedatum. Schalten Sie **Fotos ohne EXIF-Datum behalten** ein. Mit der Regel *Screenshots & Belege nach Rest* landen sie dann trotzdem in *Rest*.

**Ich habe aus Versehen etwas gelöscht oder verschoben.**
Drücken Sie **⌘Z**. Das gilt auch für gelöschte Projekte und Sammlungen. Fotos, die im macOS-Papierkorb liegen, holen Sie im Finder zurück: Papierkorb öffnen, Rechtsklick auf das Foto, **Zurücklegen**.

---

## 12. Wo liegen meine Daten? {#daten}

| Was | Wo |
|---|---|
| Sterne und Etiketten | XMP-Datei neben dem Foto (`NAME.xmp`) – auch für Lightroom, Bridge und Capture One lesbar |
| Sammlungen und Projekte | `~/Library/Application Support/Photo_sort/collections.json` |
| Schnell-Entwicklungen | `~/Library/Application Support/Photo_sort/quick_develop.json` |
| Varianten aus DxO PhotoLab und Luminar Neo | `~/Library/Application Support/Photo_sort/edit_variants.json` |
| Rezepte für *Fotos exportieren* | `~/Library/Application Support/Landscape Post/Export-Rezepte.json` (gemeinsam mit Landscape Post) |
| Vorschaubilder | `~/Library/Caches/Photo_sort/thumbs`, höchstens rund 500 MB – darf gelöscht werden, wird neu aufgebaut |
| Offline-Vorschauen | `~/Library/Application Support/Photo_sort/Offline`, rund 1 MB je Foto der Projekte mit **Offline verfügbar** – nicht in Time Machine, wird mit Laufwerk neu aufgebaut |
| Zwischenspeicher (Analyse, Metadaten) | `~/Library/Application Support/Photo_sort/*.plist` – darf gelöscht werden, wird neu aufgebaut |
| Import-Protokoll und Vorgaben | `~/Library/Application Support/Landscape Post/` (gemeinsam mit Landscape Post) |

**Sicherung:** Sichern Sie den Ordner `~/Library/Application Support/Photo_sort/` zusammen mit Ihren Fotos, dann sind auch Sammlungen und Projekte gesichert.
