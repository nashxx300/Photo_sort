import Foundation

/// Hauptthema eines Fotos (docs/Konzept-Assistent.md, Kapitel 3.2). Jedes Foto hat genau eines.
public enum PhotoTheme: String, Codable, CaseIterable, Sendable {
    // Reihenfolge = Vorrang der Erkennung: Ein Vogel vor einem See zählt zu den Vögeln.
    case birds, insects, animals, people, plants, landscape, city
    /// Nichts davon erkannt; hat keinen Regler.
    case other

    /// Themen mit Regler, in der Reihenfolge der Anzeige.
    public static let selectable: [PhotoTheme] = [.people, .landscape, .birds, .insects, .animals, .plants, .city]

    public var title: String {
        switch self {
        case .birds: L("Vögel")
        case .insects: L("Insekten")
        case .animals: L("Andere Tiere")
        case .people: L("Menschen")
        case .plants: L("Pflanzen & Blumen")
        case .landscape: L("Landschaft")
        case .city: L("Stadt & Gebäude")
        case .other: L("Sonstiges")
        }
    }

    /// SF Symbol.
    public var symbol: String {
        switch self {
        case .birds: "bird"
        case .insects: "ladybug"
        case .animals: "pawprint"
        case .people: "person.2"
        case .plants: "camera.macro"
        case .landscape: "mountain.2"
        case .city: "building.2"
        case .other: "questionmark.square.dashed"
        }
    }
}

/// Fester Anteil je Thema an jeder Stufe. Ein Thema ohne Eintrag ist „automatisch“ und teilt sich mit den übrigen, was bleibt.
/// Die Summe übersteigt nie 100 %. Gerechnet wird in ganzen Prozent, damit sich keine Rundungsfehler ansammeln.
public struct ThemeShares: Equatable, Sendable {
    private var percents: [PhotoTheme: Int] = [:]

    public init() {}

    /// Alle Themen automatisch: Die Auswahl verhält sich wie ohne Themen.
    public var isAutomatic: Bool { percents.isEmpty }
    /// Summe der gesetzten Anteile in Prozent (0…100).
    public var totalPercent: Int { percents.values.reduce(0, +) }
    /// Themen mit festem Anteil.
    public var fixedThemes: [PhotoTheme] { PhotoTheme.selectable.filter { percents[$0] != nil } }

    /// Anteil in Prozent; `nil` = automatisch.
    public func percent(_ theme: PhotoTheme) -> Int? { percents[theme] }
    /// Höchster Wert, den dieser Regler annehmen darf, ohne einen anderen zu bewegen.
    public func maximumPercent(_ theme: PhotoTheme) -> Int { 100 - totalPercent + (percents[theme] ?? 0) }

    /// Setzt einen Anteil (begrenzt auf 0…`maximumPercent`); `nil` = automatisch. „Sonstiges“ hat keinen Regler.
    public mutating func set(_ percent: Int?, for theme: PhotoTheme) {
        guard theme != .other else { return }
        percents[theme] = percent.map { min(max($0, 0), maximumPercent(theme)) }
    }
}

extension ThemeShares: Codable {
    /// Gespeichert als `{"birds": 15}`. Unbekannte Themen (neuere Version) werden übergangen.
    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode([String: Int].self)
        for theme in PhotoTheme.selectable { set(raw[theme.rawValue], for: theme) }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(Dictionary(uniqueKeysWithValues: percents.map { ($0.key.rawValue, $0.value) }))
    }
}

/// Fotos je Thema, gesamt und je Stufe; Grundlage der Zahlen neben den Reglern.
public struct ThemeSummary: Equatable, Sendable {
    /// Alle Fotos des Projekts je Thema.
    public private(set) var found: [PhotoTheme: Int] = [:]
    public private(set) var byTier: [CurationTier: [PhotoTheme: Int]] = [:]

    public init() {}

    /// `tiers` ist die gezeigte Verteilung, also samt Verschiebungen von Hand. Fotos ohne Eintrag in `themes` zählen als Sonstiges.
    public init(tiers: [CurationTier: [URL]], themes: [URL: PhotoTheme]) {
        for (tier, urls) in tiers {
            for url in urls {
                let theme = themes[url] ?? .other
                found[theme, default: 0] += 1
                byTier[tier, default: [:]][theme, default: 0] += 1
            }
        }
    }

    public func count(_ theme: PhotoTheme, in tier: CurationTier) -> Int { byTier[tier]?[theme] ?? 0 }
}
