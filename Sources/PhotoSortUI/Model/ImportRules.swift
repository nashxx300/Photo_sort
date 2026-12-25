import Foundation
import PhotoSortCore

/// Reine Regeln des Imports: Startfilter, Zählung und Meldungen. Knopf, Hinweise und Raster nutzen dieselben.
enum ImportRules {
    /// Sterne-Filter, mit dem eine Quelle startet. Hat keine Aufnahme Sterne, fielen mit der Vorgabe alle heraus:
    /// dann gelten auch die ohne Sterne (abgelehnte bleiben draußen, sofern es welche gibt).
    static func startStars(preferred: Set<Int>, ratings: some Collection<Int>) -> Set<Int> {
        guard !ratings.isEmpty, !ratings.contains(where: { $0 > 0 }), !preferred.contains(0) else { return preferred }
        return ratings.contains(-1) ? IngestSettings.allStars.subtracting([-1]) : IngestSettings.allStars
    }

    /// Neue Session als Ziel? Nur der Dialog der Host-App wählt die offene Session vor, solange noch kein
    /// Zielordner festgelegt ist.
    static func startsInNewSession(hasSession: Bool, primary: String?, preferOpenSession: Bool) -> Bool {
        !(preferOpenSession && hasSession && primary == nil)
    }

    /// Lässt der Sterne-Filter die Aufnahme durch? Wie in `SessionImport` kommen unbewertete Videos mit.
    static func passesStars(isVideo: Bool, rating: Int, stars: Set<Int>) -> Bool {
        stars.contains(rating) || (isVideo && rating == 0 && !stars.isEmpty)
    }

    /// ⇧-Klick: alles zwischen dem letzten und diesem Klick, in der angezeigten Reihenfolge. `nil`, wenn der letzte
    /// inzwischen ausgeblendet ist.
    static func range(from last: URL, to url: URL, in shown: [PhotoInfo]) -> [URL]? {
        guard last != url, let a = shown.firstIndex(where: { $0.url == last }),
              let b = shown.firstIndex(where: { $0.url == url }) else { return nil }
        return shown[min(a, b)...max(a, b)].map(\.url)
    }

    /// Was aus der Auswahl wird.
    struct Counts: Equatable {
        var selected = 0
        var wrongType = 0
        var wrongStars = 0
        /// Passen zum Filter, wurden aber schon importiert.
        var imported = 0

        var filtered: Int { wrongType + wrongStars }
        var passing: Int { selected - filtered }
    }

    static func counts(_ photos: [PhotoInfo], selected: Set<URL>, imported: Set<URL>, ratings: [URL: Int],
                       stars: Set<Int>, fileTypes: SessionImport.FileTypes) -> Counts {
        var c = Counts()
        for p in photos where selected.contains(p.url) {
            c.selected += 1
            if !fileTypes.accepts(p.url) {
                c.wrongType += 1
            } else if !passesStars(isVideo: p.isVideo, rating: ratings[p.url] ?? 0, stars: stars) {
                c.wrongStars += 1
            } else if imported.contains(p.url) {
                c.imported += 1
            }
        }
        return c
    }

    /// Stand der neuen Aufnahmen für die Zeile über dem Raster.
    enum NewStatus: Equatable {
        case none
        case allImported
        /// Neue, die nicht ausgewählt sind.
        case open(Int)
        /// Ausgewählte neue, die der Filter weglässt.
        case filtered(Int)
        case allSelected
    }

    static func newStatus(_ photos: [PhotoInfo], selected: Set<URL>, imported: Set<URL>, ratings: [URL: Int],
                          stars: Set<Int>, fileTypes: SessionImport.FileTypes) -> NewStatus {
        guard !photos.isEmpty else { return .none }
        let new = photos.filter { !imported.contains($0.url) }
        if new.isEmpty { return .allImported }
        let open = new.filter { !selected.contains($0.url) }.count
        if open > 0 { return .open(open) }
        let out = counts(new, selected: selected, imported: [], ratings: ratings, stars: stars, fileTypes: fileTypes).filtered
        return out > 0 ? .filtered(out) : .allSelected
    }

    /// Sterne-Filter in Worten: „ab 2 ★“.
    static func starsText(_ stars: Set<Int>) -> String {
        if stars == IngestSettings.allStars { return L("alle") }
        if let low = stars.min(), low >= 1, stars == Set(low...5) { return L("ab \(low) ★") }
        return stars.sorted().map { $0 < 0 ? L("abgelehnt") : $0 == 0 ? L("ohne Sterne") : "\($0) ★" }
            .joined(separator: ", ")
    }

    /// Warum nichts importiert würde.
    static func nothingReason(_ c: Counts, stars: Set<Int>, fileTypes: SessionImport.FileTypes) -> String {
        if c.selected == 0 { return L("Keine Aufnahmen ausgewählt") }
        if c.passing > 0 { return L("Alle ausgewählten Aufnahmen, die zum Filter passen, sind schon importiert.") }
        if c.wrongStars == 0 { return L("Keine ausgewählte Aufnahme passt zum Dateityp „\(fileTypes.title)“.") }
        if stars.isEmpty { return L("Bei den Sternen ist nichts gewählt.") }
        return L("Keine ausgewählte Aufnahme passt zum Sterne-Filter (\(starsText(stars))).")
    }
}
