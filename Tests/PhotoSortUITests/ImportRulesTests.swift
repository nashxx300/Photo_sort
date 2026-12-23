import XCTest
@testable import PhotoSortCore
@testable import PhotoSortUI

final class ImportRulesTests: XCTestCase {
    private let preferred: Set<Int> = [2, 3, 4, 5]

    func testStartStars() {
        XCTAssertEqual(ImportRules.startStars(preferred: preferred, ratings: [0, 0]), IngestSettings.allStars)
        XCTAssertEqual(ImportRules.startStars(preferred: preferred, ratings: [0, -1]), [0, 1, 2, 3, 4, 5])
        XCTAssertEqual(ImportRules.startStars(preferred: preferred, ratings: [0, 1]), preferred, "Sterne vorhanden")
        XCTAssertEqual(ImportRules.startStars(preferred: preferred, ratings: [Int]()), preferred)
        XCTAssertEqual(ImportRules.startStars(preferred: [0, 5], ratings: [0]), [0, 5], "Unbewertete sind schon dabei")
    }

    func testStartsInNewSession() {
        XCTAssertFalse(ImportRules.startsInNewSession(hasSession: true, primary: nil, preferOpenSession: true))
        XCTAssertTrue(ImportRules.startsInNewSession(hasSession: true, primary: "/x", preferOpenSession: true))
        XCTAssertTrue(ImportRules.startsInNewSession(hasSession: true, primary: nil, preferOpenSession: false))
        XCTAssertTrue(ImportRules.startsInNewSession(hasSession: false, primary: nil, preferOpenSession: true))
    }

    private func photo(_ name: String) -> PhotoInfo {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("ImportRules-\(UUID().uuidString)-\(name)")
        try? Data("x".utf8).write(to: u)
        addTeardownBlock { try? FileManager.default.removeItem(at: u) }
        return PhotoInfo.stub(u)!
    }

    func testCountsReasonAndStatusAgree() {
        let photos = [photo("a.jpg"), photo("b.jpg"), photo("c.nef")]
        let all = Set(photos.map(\.url))
        let ratings = [photos[0].url: 3]
        var c = ImportRules.counts(photos, selected: all, imported: [], ratings: ratings, stars: preferred, fileTypes: .all)
        XCTAssertEqual(c, ImportRules.Counts(selected: 3, wrongStars: 2))
        XCTAssertEqual(c.passing, 1)
        XCTAssertEqual(ImportRules.newStatus(photos, selected: all, imported: [], ratings: ratings,
                                             stars: preferred, fileTypes: .all), .filtered(2))
        XCTAssertEqual(ImportRules.newStatus(photos, selected: [], imported: [], ratings: ratings,
                                             stars: preferred, fileTypes: .all), .open(3))
        XCTAssertEqual(ImportRules.newStatus(photos, selected: all, imported: [], ratings: ratings,
                                             stars: IngestSettings.allStars, fileTypes: .all), .allSelected)
        XCTAssertEqual(ImportRules.newStatus(photos, selected: [], imported: all, ratings: ratings,
                                             stars: preferred, fileTypes: .all), .allImported)

        c = ImportRules.counts(photos, selected: all, imported: [], ratings: [:], stars: preferred, fileTypes: .all)
        XCTAssertEqual(ImportRules.nothingReason(c, stars: preferred, fileTypes: .all),
                       "Keine ausgewählte Aufnahme passt zum Sterne-Filter (ab 2 ★).")
        c = ImportRules.counts(photos, selected: all, imported: all, ratings: [:], stars: IngestSettings.allStars,
                               fileTypes: .all)
        XCTAssertEqual(ImportRules.nothingReason(c, stars: IngestSettings.allStars, fileTypes: .all),
                       "Alle ausgewählten Aufnahmen, die zum Filter passen, sind schon importiert.")
        XCTAssertEqual(ImportRules.nothingReason(ImportRules.Counts(), stars: preferred, fileTypes: .all),
                       "Keine Aufnahmen ausgewählt")
    }

    func testStarsText() {
        XCTAssertEqual(ImportRules.starsText(IngestSettings.allStars), "alle")
        XCTAssertEqual(ImportRules.starsText([3, 4, 5]), "ab 3 ★")
        XCTAssertEqual(ImportRules.starsText([0, 5]), "ohne Sterne, 5 ★")
    }
}
