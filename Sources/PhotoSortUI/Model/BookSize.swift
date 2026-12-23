import Foundation
import PhotoSortCore

/// Umfang eines Fotobuchs, wie der Assistent ihn abfragt: Seiten und Bilder je Seite. Reine Rechnung.
struct BookSize: Equatable, Sendable {
    typealias Targets = PhotobookSettingsDraft.Targets

    enum Density: CaseIterable, Sendable {
        case few, mixed, many
        var perPage: Double {
            switch self {
            case .few: 1.5
            case .mixed: 2.5
            case .many: 4
            }
        }
    }

    static let pageRange = 10...200
    /// Vorschlag höchstens so viele Seiten; mehr wählt man selbst.
    static let suggestedPageLimit = 40

    /// Immer gerade und in `pageRange`.
    let pages: Int
    var density: Density

    init(pages: Int, density: Density = .mixed) {
        self.pages = min(max(pages + pages % 2, Self.pageRange.lowerBound), Self.pageRange.upperBound)
        self.density = density
    }

    /// Zielgrößen ohne Rücksicht auf die Zahl der Fotos: Nice das 1,8-Fache, Additional das 3-Fache von Must Have.
    var requested: Targets {
        let must = Int((Double(pages) * density.perPage).rounded())
        return Targets(must: must, nice: Int((Double(must) * 1.8).rounded()), additional: must * 3)
    }

    /// Nie mehr als Fotos da sind; die oberen Stufen gehen vor. Ohne Fotozahl (0) unverändert.
    func targets(photoCount n: Int) -> Targets {
        let r = requested
        guard n > 0 else { return r }
        let must = min(r.must, n)
        let nice = min(r.nice, n - must)
        return Targets(must: must, nice: nice, additional: min(r.additional, n - must - nice))
    }

    /// Vorschlag für ein neues Buch: Must Have rund 15 % der Fotos.
    static func suggested(photoCount n: Int) -> BookSize {
        guard n > 0 else { return BookSize(pages: suggestedPageLimit) }
        return BookSize(pages: min(Int((Double(n) * 0.15 / Density.mixed.perPage).rounded()), suggestedPageLimit))
    }

    /// Rückrechnung aus vorhandenen Zielgrößen; `nil` = eigene Zahlen. Mehrdeutiges gilt als „gemischt“.
    static func matching(_ targets: Targets, photoCount n: Int) -> BookSize? {
        let sizes = [Density.mixed, .few, .many].flatMap { d in
            stride(from: pageRange.lowerBound, through: pageRange.upperBound, by: 2).map { BookSize(pages: $0, density: d) }
        }
        if let exact = sizes.first(where: { $0.requested == targets }) { return exact }
        // Bei zu wenigen Fotos gekappt: Dann ergeben alle Stufen zusammen genau die Fotozahl.
        guard n > 0, targets.total == n else { return nil }
        let fallback = suggested(photoCount: n)
        return fallback.targets(photoCount: n) == targets ? fallback : sizes.first { $0.targets(photoCount: n) == targets }
    }
}

/// Umfang eines Jahreskalenders: Fotos je Monat, dazu das Titelbild.
enum CalendarSize {
    static let perMonthRange = 3...6

    static func mustHave(perMonth: Int) -> Int { 12 * perMonth + 1 }

    /// `nil` = eigene Zahl.
    static func perMonth(mustHave: Int) -> Int? {
        perMonthRange.first { self.mustHave(perMonth: $0) == mustHave }
    }
}
