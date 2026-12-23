import Foundation

/// Plätze je Thema in einer Stufe (docs/Konzept-Assistent.md, Kapitel 3.3): Jedes gesetzte Thema hat eigene, alle
/// automatischen samt „Sonstiges“ teilen sich den Rest.
struct ThemeQuota {
    /// Stufen beim Aufgeben der Quote: erst automatische Themen, dann gesetzte über ihren Anteil, zuletzt 0 %.
    static let fallbackRanks = 0...2

    private let shares: ThemeShares
    /// Freie Plätze je gesetztem Thema.
    private var open: [PhotoTheme: Int] = [:]
    /// Freie Plätze für alle übrigen Themen.
    private var shared = 0

    /// `size` ist die Größe der ganzen Stufe. `nil`, wenn alle Themen automatisch sind.
    init?(_ shares: ThemeShares, size: Int) {
        guard !shares.isAutomatic else { return nil }
        self.shares = shares
        // Größte Reste: Die Plätze ergeben zusammen genau `size`. Bei Gleichstand gewinnt die Reihenfolge der Anzeige.
        let themes = shares.fixedThemes
        let percents = themes.map { shares.percent($0) ?? 0 } + [100 - shares.totalPercent]
        var places = percents.map { size * $0 / 100 }
        let byRemainder = percents.indices.sorted { a, b in
            let x = size * percents[a] % 100, y = size * percents[b] % 100
            return x != y ? x > y : a < b
        }
        for i in byRemainder.prefix(size - places.reduce(0, +)) { places[i] += 1 }
        for (theme, count) in zip(themes, places) { open[theme] = count }
        shared = places[themes.count]
    }

    /// Passt das Thema noch in seinen Anteil?
    func fits(_ theme: PhotoTheme) -> Bool { (open[theme] ?? shared) > 0 }

    /// Gesetztes Thema mit freiem Platz (also nicht nur im gemeinsamen Rest).
    func hasOwnPlace(_ theme: PhotoTheme) -> Bool { (open[theme] ?? 0) > 0 }

    /// Belegt einen Platz. Was ein gesetztes Thema darüber hinaus bekommt (5★, Monate), geht vom gemeinsamen Rest ab.
    mutating func take(_ theme: PhotoTheme) {
        if let free = open[theme], free > 0 { open[theme] = free - 1 } else { shared = max(0, shared - 1) }
    }

    /// Rang in `fallbackRanks`.
    func fallbackRank(_ theme: PhotoTheme) -> Int {
        guard let percent = shares.percent(theme) else { return 0 }
        return percent > 0 ? 1 : 2
    }
}
