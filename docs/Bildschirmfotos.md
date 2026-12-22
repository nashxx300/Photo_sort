# Photo_sort – Bildschirmfotos für das Benutzerhandbuch

Die Bilder in `docs/bilder/` entstehen automatisch:

```
./scripts/handbuch-bilder.sh
```

- Das Skript öffnet etwa eine Minute lang Testfenster, zeigt darin gemalte Beispielfotos und nimmt nur diese Fenster auf. Es läuft mit einem eigenen, leeren Benutzerordner: Sammlungen, Einstellungen und Namen des Benutzers kommen nicht ins Bild.
- Das Terminal braucht die Erlaubnis zur Bildschirmaufnahme (*Systemeinstellungen → Datenschutz & Sicherheit*).
- Welche Bilder es gibt und was sie zeigen, steht in `Tests/PhotoSortUITests/HandbuchBilder.swift`.
- Einbinden im Handbuch als eigener Absatz: `![Beschreibung](bilder/name.png)`. `scripts/build-help.sh` bricht ab, wenn eine Datei fehlt.
- Ändert sich die Oberfläche: Skript ausführen, Bilder ansehen, danach `./scripts/build-help.sh`.

Nicht dabei ist ein Bild aufgeklappter Stapel: Die gemalten Fotos erkennt die Analyse nicht als Serie.
