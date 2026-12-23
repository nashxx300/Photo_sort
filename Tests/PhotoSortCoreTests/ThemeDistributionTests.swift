import XCTest
@testable import PhotoSortCore

/// Anteile je Thema in Fotobuch und Kalender (nur künstliche Daten, kein Dateizugriff).
final class ThemeDistributionTests: XCTestCase {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    /// Fester Zufall, damit die Datenmenge auf jedem Rechner dieselbe ist.
    private struct Generator {
        var state: UInt64
        mutating func next(_ bound: Int) -> Int {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((state >> 33) % UInt64(bound))
        }
    }

    private struct Data_ {
        var photos: [FinishedPhoto] = []
        var records: [PhotoCurationRecord] = []
    }

    private func featurePrint(_ motif: Int, _ jitter: Int) -> Data {
        var v = [Float](repeating: 0, count: 768)
        v[motif % 700] = 1
        v[700 + jitter % 68] = 0.2
        let n = sqrt(v.reduce(0) { $0 + $1 * $1 })
        return v.map { $0 / n }.withUnsafeBufferPointer { Data(buffer: $0) }
    }

    /// Gemischte Menge: Serien, Handy, Sterne, Ausschuss, mehrere Tage in allen Monaten.
    private func mixed(_ count: Int, seed: UInt64 = 7, theme: (Int) -> PhotoTheme? = { PhotoTheme.allCases[$0 % 8] }) -> Data_ {
        var g = Generator(state: seed)
        var out = Data_()
        var motif = 0, left = 0, month = 1, day = 1, second = 0
        for i in 0..<count {
            if left == 0 {
                motif += 1
                left = 1 + g.next(4)
                month = 1 + g.next(12)
                day = 1 + g.next(3)
                second = g.next(7200)
            }
            left -= 1
            second += 5
            let phone = g.next(4) == 0
            let stars = [0, 0, 3, 3, 3, 4, 2, 5, 1, 0, 3, 3][g.next(12)]
            let date = calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 9, second: second))!
            let path = "/mix/p\(i).\(phone ? "heic" : "nef")"
            out.records.append(PhotoCurationRecord(
                url: URL(filePath: path, directoryHint: .notDirectory), date: date, camera: phone ? "iPhone 15" : "Nikon",
                isRAW: !phone, userStars: stars,
                metrics: PhotoAnalysisMetrics(
                    aestheticScore: Float(g.next(1000)) / 1000 - 0.3, isUtility: g.next(30) == 0,
                    sharpness: Float(g.next(1000)) / 1000, exposureQuality: 0.8, faceCount: g.next(3) == 0 ? 1 : 0,
                    faceQuality: 0.5, featurePrintData: featurePrint(motif, g.next(68))),
                themeOverride: theme(i)))
            out.photos.append(FinishedPhoto(
                key: "p\(i)", originalPath: nil, versions: [FinishedVersion(path: path, width: 6000, height: 4000)],
                date: date, hasEXIFDate: true, stars: stars))
        }
        return out
    }

    /// FNV-1a: über Programmläufe stabil (anders als `Hasher`).
    private func digest(_ tiers: [CurationTier: [URL]]) -> String {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for tier in CurationTier.allCases {
            for byte in ((tiers[tier] ?? []).map(\.lastPathComponent).joined(separator: ",") + ";").utf8 {
                h = (h ^ UInt64(byte)) &* 0x100_0000_01b3
            }
        }
        return String(h, radix: 16)
    }

    private func options(_ must: Int, _ nice: Int, _ additional: Int, _ change: (inout CurationOptions) -> Void = { _ in }) -> CurationOptions {
        var o = CurationOptions()
        (o.mustHaveCount, o.niceCount, o.additionalCount) = (must, nice, additional)
        change(&o)
        return o
    }

    // MARK: Automatik = Ergebnis ohne Themen (Referenz aus dem Stand vor den Anteilen)

    private var bookScenarios: [CurationOptions] {
        [options(60, 100, 150), options(13, 24, 36) { $0.balanceByDay = false },
         options(80, 60, 40) { $0.phoneShareOverride = 0.5 }, options(150, 100, 50) { $0.clusterSimilarMotifs = false },
         options(200, 200, 200) { $0.respectRatings = false }]
    }

    private var calendarScenarios: [CurationOptions] {
        [options(49, 90, 150), options(13, 24, 36), options(8, 5, 5) { $0.clusterSimilarMotifs = false },
         options(73, 100, 300) { $0.respectRatings = false }]
    }

    private func bookDigests(_ data: Data_) -> [String] {
        bookScenarios.map { digest(CurationEngine.curate(records: data.records, options: $0).tiers) }
    }

    private func calendarDigests(_ data: Data_) -> [String] {
        calendarScenarios.map {
            digest(CalendarEngine.propose(photos: data.photos, records: data.records, options: $0,
                                          paper: .a3Landscape, calendar: calendar).tiers)
        }
    }

    func testAutomaticSharesGiveTheSameResultAsWithoutThemes() {
        let book = ["956a5fc07d6f71", "79681b4bfc6fed61", "10d8ac337ac1151b", "adecaef7bb6bb96b", "7310fa9f629d24c1"]
        let cal = ["88b35ba532bd2d41", "f74b81960ad17213", "ffb3434be4ab533", "2016044a05045135"]
        for theme: (Int) -> PhotoTheme? in [{ PhotoTheme.allCases[$0 % 8] }, { _ in nil }, { $0 < 100 ? .birds : .landscape }] {
            let data = mixed(400, theme: theme)
            XCTAssertEqual(bookDigests(data), book)
            XCTAssertEqual(calendarDigests(data), cal)
        }
    }

    // MARK: Hilfen für die Anteile

    private struct Shot {
        var name: String
        var theme: PhotoTheme
        var quality: Float = 0
        var stars = 3
        var month = 6
        var day = 1
        var phone = false
        var motif: Int?
    }

    /// Alle Aufnahmen eine Stunde auseinander, ohne `motif` jede ein eigenes Motiv.
    private func data(_ shots: [Shot]) -> Data_ {
        var out = Data_()
        for (i, s) in shots.enumerated() {
            let date = calendar.date(from: DateComponents(year: 2026, month: s.month, day: s.day, hour: 10, second: i % 3600))!
            let path = "/t/\(s.name).\(s.phone ? "heic" : "nef")"
            out.records.append(PhotoCurationRecord(
                url: URL(filePath: path, directoryHint: .notDirectory), date: date, camera: s.phone ? "iPhone" : "Nikon",
                isRAW: !s.phone, userStars: s.stars,
                metrics: PhotoAnalysisMetrics(aestheticScore: s.quality, featurePrintData: featurePrint(s.motif ?? i + 1, 0),
                                              theme: s.theme, themeVersion: 1)))
            out.photos.append(FinishedPhoto(
                key: s.name, originalPath: nil, versions: [FinishedVersion(path: path, width: 6000, height: 4000)],
                date: date, hasEXIFDate: true, stars: s.stars))
        }
        return out
    }

    /// `count` Fotos eines Themas; die Güte fällt mit der Nummer.
    private func shots(_ theme: PhotoTheme, _ count: Int, quality: Float = 0, _ change: (Int, inout Shot) -> Void = { _, _ in }) -> [Shot] {
        (0..<count).map { i in
            var s = Shot(name: "\(theme.rawValue)_\(i)", theme: theme, quality: quality - Float(i) * 0.001)
            change(i, &s)
            return s
        }
    }

    private func shares(_ values: [PhotoTheme: Int]) -> ThemeShares {
        var s = ThemeShares()
        for theme in PhotoTheme.selectable { s.set(values[theme], for: theme) }
        return s
    }

    private func book(_ d: Data_, _ o: CurationOptions) -> [CurationTier: [URL]] {
        CurationEngine.curate(records: d.records, options: o).tiers
    }

    private func proposal(_ d: Data_, _ o: CurationOptions) -> CalendarProposal {
        let r = CalendarEngine.propose(photos: d.photos, records: d.records, options: o, paper: .a3Landscape, calendar: calendar)
        XCTAssertEqual(r.tiers.values.flatMap { $0 }.map(\.path).sorted(), d.photos.compactMap(\.displayPath).sorted())
        return r
    }

    private func counts(_ urls: [URL]?) -> [PhotoTheme: Int] {
        var out: [PhotoTheme: Int] = [:]
        for url in urls ?? [] {
            let name = url.deletingPathExtension().lastPathComponent
            out[PhotoTheme(rawValue: String(name.prefix { $0 != "_" }))!, default: 0] += 1
        }
        return out
    }

    /// Menschen sind am besten, Landschaft und Vögel schwächer: ohne Anteile kämen nur Menschen nach vorn.
    private func plenty() -> Data_ {
        let spread: (Int, inout Shot) -> Void = { i, s in (s.month, s.day) = (1 + i % 12, 1 + i % 5) }
        return data(shots(.people, 300, quality: 0.8, spread) + shots(.landscape, 200, quality: 0.2, spread)
                    + shots(.birds, 100, quality: -0.4, spread))
    }

    // MARK: Quotenrechnung

    func testQuotaPlacesAddUp() {
        func places(_ values: [PhotoTheme: Int], size: Int) -> [PhotoTheme: Int] {
            var quota = ThemeQuota(shares(values), size: size)!
            var out: [PhotoTheme: Int] = [:]
            for theme in PhotoTheme.selectable.filter({ values[$0] != nil }) + [.other] {
                while quota.fits(theme) { quota.take(theme); out[theme, default: 0] += 1 }
            }
            return out
        }
        XCTAssertNil(ThemeQuota(ThemeShares(), size: 100))
        XCTAssertEqual(places([.landscape: 40, .birds: 15], size: 100), [.landscape: 40, .birds: 15, .other: 45])
        XCTAssertEqual(places([.people: 33, .landscape: 33, .birds: 34], size: 10), [.people: 3, .landscape: 3, .birds: 4])
        for size in 0...40 {
            XCTAssertEqual(places([.people: 33, .landscape: 33, .birds: 34], size: size).values.reduce(0, +), size)
            XCTAssertEqual(places([.birds: 15], size: size).values.reduce(0, +), size)
        }
    }

    func testQuotaExcessOfAFixedThemeComesFromTheSharedRest() {
        var quota = ThemeQuota(shares([.birds: 20, .landscape: 50]), size: 10)!
        for _ in 0..<4 { quota.take(.birds) }
        XCTAssertFalse(quota.fits(.birds))
        XCTAssertTrue(quota.fits(.landscape))
        quota.take(.people)
        XCTAssertFalse(quota.fits(.people), "3 im Rest, davon 2 für die Vögel über ihrem Anteil")
    }

    // MARK: Fotobuch

    func testSharesAreMetExactlyInEveryTier() {
        let o = options(100, 100, 60) { $0.themeShares = self.shares([.landscape: 40, .birds: 15]) }
        let r = book(plenty(), o)
        for (tier, size) in [(CurationTier.mustHave, 100), (.nice, 100), (.additional, 60)] {
            XCTAssertEqual(counts(r[tier]), [.landscape: size * 40 / 100, .birds: size * 15 / 100, .people: size * 45 / 100], "\(tier)")
        }
    }

    func testFullHundredPercentLeavesNothingForAutomaticThemes() {
        let r = book(plenty(), options(40, 20, 0) { $0.themeShares = self.shares([.landscape: 75, .birds: 25]) })
        XCTAssertEqual(counts(r[.mustHave]), [.landscape: 30, .birds: 10])
        XCTAssertEqual(counts(r[.nice]), [.landscape: 15, .birds: 5])
    }

    func testShortSupplyGoesToAutomaticThemesFirst() {
        let d = data(shots(.birds, 3) + shots(.people, 30, quality: 0.1) + shots(.landscape, 30, quality: 0.9))
        let r = book(d, options(20, 0, 0) { $0.themeShares = self.shares([.birds: 50, .landscape: 10]) })
        XCTAssertEqual(counts(r[.mustHave]), [.birds: 3, .landscape: 2, .people: 15])
        // Ohne automatische Themen: die gesetzten vor 0 %.
        let fixed = book(d, options(20, 0, 0) { $0.themeShares = self.shares([.birds: 50, .landscape: 10, .people: 0]) })
        XCTAssertEqual(counts(fixed[.mustHave]), [.birds: 3, .landscape: 17])
    }

    func testZeroPercentOnlyWhenNothingElseIsLeft() {
        let d = data(shots(.people, 10, quality: 0.9) + shots(.landscape, 10))
        let o = { (n: Int) in self.options(n, 0, 0) { $0.themeShares = self.shares([.people: 0]) } }
        XCTAssertEqual(counts(book(d, o(10))[.mustHave]), [.landscape: 10])
        XCTAssertEqual(counts(book(d, o(14))[.mustHave]), [.landscape: 10, .people: 4])
    }

    func testFiveStarsStayInMustHaveBeyondTheShare() {
        let d = data(shots(.people, 8) { _, s in s.stars = 5 } + shots(.landscape, 30) + shots(.animals, 30))
        let r = book(d, options(20, 0, 0) { $0.themeShares = self.shares([.people: 10, .landscape: 50]) })
        XCTAssertEqual(counts(r[.mustHave]), [.people: 8, .landscape: 10, .animals: 2])
        let none = book(d, options(20, 0, 0) { $0.themeShares = self.shares([.people: 0]) })
        XCTAssertEqual(counts(none[.mustHave])[.people], 8)
    }

    func testSimilarPhotosDoNotFillAShare() {
        // Zehn Vogelbilder desselben Motivs: Nur eines zählt, den Rest füllen andere Themen.
        let d = data(shots(.birds, 10, quality: 0.9) { _, s in s.motif = 500 } + shots(.people, 30))
        let o = options(10, 10, 0) { $0.themeShares = self.shares([.birds: 50]) }
        let r = book(d, o)
        XCTAssertEqual(counts(r[.mustHave]), [.birds: 1, .people: 9])
        XCTAssertEqual(counts(r[.nice]), [.birds: 1, .people: 9])
        // Auch 0 % kommt vor einem doppelten Motiv.
        let zero = book(d, options(10, 0, 0) { $0.themeShares = self.shares([.birds: 50, .people: 0]) })
        XCTAssertEqual(counts(zero[.mustHave]), [.birds: 1, .people: 9])
    }

    func testSharesGoBeforePhoneShareAndDays() {
        // Vögel gibt es nur vom Handy und nur am ersten Tag.
        let d = data(shots(.birds, 20) { _, s in (s.phone, s.day) = (true, 1) }
                     + shots(.landscape, 60, quality: 0.5) { i, s in s.day = 2 + i % 3 })
        let o = options(20, 0, 0) {
            $0.themeShares = self.shares([.birds: 60])
            $0.phoneShareOverride = 0.1
        }
        let r = book(d, o)
        XCTAssertEqual(counts(r[.mustHave]), [.birds: 12, .landscape: 8])
    }

    func testSharesKeepPhoneShareAndDaysWherePossible() {
        let mix: (Int, inout Shot) -> Void = { i, s in (s.phone, s.day) = (i % 2 == 0, 1 + i % 4) }
        let d = data(shots(.birds, 40, mix) + shots(.landscape, 40, quality: 0.5, mix))
        let o = options(20, 0, 0) {
            $0.themeShares = self.shares([.birds: 50])
            $0.phoneShareOverride = 0.5
        }
        let r = CurationEngine.curate(records: d.records, options: o)
        XCTAssertEqual(counts(r.tiers[.mustHave]), [.birds: 10, .landscape: 10])
        XCTAssertEqual(r.phoneCountsByTier[.mustHave], 10)
        XCTAssertTrue(r.dayBreakdowns.allSatisfy { $0.mustHave > 0 })
    }

    // MARK: Kalender

    func testCalendarSharesAreMetInEveryTier() {
        let o = options(49, 60, 40) { $0.themeShares = self.shares([.landscape: 40, .birds: 15]) }
        let r = proposal(plenty(), o)
        // 49 · 40 % = 19,6 → 20; 49 · 15 % = 7,35 → 7.
        XCTAssertEqual(counts(r.tiers[.mustHave]), [.landscape: 20, .birds: 7, .people: 22])
        XCTAssertEqual(counts(r.tiers[.nice]), [.landscape: 24, .birds: 9, .people: 27])
        XCTAssertEqual(counts(r.tiers[.additional]), [.landscape: 16, .birds: 6, .people: 18])
        XCTAssertEqual(r.slots.count, 13)
        XCTAssertTrue((1...12).allSatisfy { (3...6).contains(r.slots[$0]!.count) })
    }

    /// Auch mit nur einem Foto je Monat: Schon das erste Monatsfoto richtet sich nach den Anteilen.
    func testCalendarSharesHoldWithOnePhotoPerMonth() {
        let r = proposal(plenty(), options(13, 0, 0) { $0.themeShares = self.shares([.landscape: 60]) })
        XCTAssertEqual(r.slots.count, 13)
        XCTAssertGreaterThanOrEqual(counts(r.tiers[.mustHave])[.landscape] ?? 0, 7)
        let all = proposal(plenty(), options(49, 0, 0) { $0.themeShares = self.shares([.landscape: 90, .birds: 10]) })
        XCTAssertEqual(counts(all.tiers[.mustHave]), [.landscape: 44, .birds: 5])
    }

    func testCalendarSharesUseWhatTheMonthsCanHold() {
        // Nur zwei Monate: Must Have fasst 13 (zweimal sechs und das Titelbild), 40 % davon sind 5.
        let two: (Int, inout Shot) -> Void = { i, s in s.month = 1 + i % 2 }
        let d = data(shots(.people, 40, quality: 0.8, two) + shots(.landscape, 40, two))
        let r = proposal(d, options(49, 0, 0) { $0.themeShares = self.shares([.landscape: 40]) })
        XCTAssertEqual(counts(r.tiers[.mustHave]), [.landscape: 5, .people: 8])
    }

    func testNoMonthStaysEmptyBecauseOfAShare() {
        let d = data(shots(.people, 4) { _, s in s.month = 2 } + shots(.landscape, 40, quality: 0.5) { i, s in s.month = 3 + i % 4 })
        let o = { (n: Int) in self.options(n, 0, 0) { $0.themeShares = self.shares([.people: 0, .landscape: 100]) } }
        let r = proposal(d, o(20))
        XCTAssertEqual(counts((r.slots[2] ?? []).map { URL(filePath: $0) }), [.people: 3], "Mindestzahl vor Themen")
        // Bleiben Plätze frei, die sonst niemand füllt, kommt auch das vierte.
        XCTAssertEqual(proposal(d, o(49)).slots[2]?.count, 4)
        XCTAssertTrue((2...6).allSatisfy { r.slots[$0]?.isEmpty == false })
        XCTAssertEqual(counts(r.slots[0]?.map { URL(filePath: $0) }), [.landscape: 1])
    }

    func testMonthPrefersOtherThemesOverZeroPercent() {
        let d = data([Shot(name: "people_0", theme: .people, quality: 0.9, month: 1),
                      Shot(name: "landscape_0", theme: .landscape, month: 1),
                      Shot(name: "people_1", theme: .people, quality: 0.9, month: 2),
                      Shot(name: "people_2", theme: .people, quality: 0.9, stars: 5, month: 3),
                      Shot(name: "landscape_1", theme: .landscape, month: 3)])
        let r = proposal(d, options(3, 2, 0) { $0.themeShares = self.shares([.people: 0]) })
        XCTAssertEqual((1...3).map { r.slots[$0]?.map { ($0 as NSString).lastPathComponent } },
                       [["landscape_0.nef"], ["people_1.nef"], ["people_2.nef"]])
    }

    func testTitleAvoidsZeroPercentIfPossible() {
        let base = [Shot(name: "landscape_0", theme: .landscape, month: 1),
                    Shot(name: "people_0", theme: .people, quality: 0.9, month: 1),
                    Shot(name: "animals_0", theme: .animals, quality: -0.9, month: 1)]
        let o = options(2, 0, 0) { $0.themeShares = self.shares([.people: 0]) }
        XCTAssertEqual(counts(proposal(data(base), o).slots[0]?.map { URL(filePath: $0) }), [.animals: 1])
        XCTAssertEqual(counts(proposal(data(Array(base.prefix(2))), o).slots[0]?.map { URL(filePath: $0) }), [.people: 1])
    }

    func testCalendarSimilarPhotosDoNotFillAShare() {
        let d = data(shots(.birds, 10, quality: 0.9) { _, s in s.motif = 500 } + shots(.people, 30))
        let r = proposal(d, options(6, 6, 0) { $0.themeShares = self.shares([.birds: 50]) })
        XCTAssertEqual(counts(r.tiers[.mustHave]), [.birds: 1, .people: 5])
        XCTAssertEqual(counts(r.tiers[.nice]), [.birds: 1, .people: 5])
    }

    // MARK: Determinismus und Dauer

    func testSharesAreDeterministicForAnyInputOrder() {
        var d = mixed(500)
        let o = options(49, 60, 80) { $0.themeShares = self.shares([.landscape: 40, .birds: 15, .people: 0]) }
        let firstBook = book(d, o), firstCalendar = proposal(d, o)
        for _ in 0..<3 {
            d.records.shuffle()
            d.photos.shuffle()
            XCTAssertEqual(book(d, o), firstBook)
            XCTAssertEqual(proposal(d, o), firstCalendar)
        }
    }

    func testSharesStayFastWithFourThousandPhotos() {
        let d = mixed(4000)
        for (label, themeShares) in [("automatisch", ThemeShares()), ("Anteile", shares([.landscape: 40, .birds: 15, .people: 0]))] {
            let o = options(100, 180, 300) { $0.themeShares = themeShares }
            var start = Date()
            _ = book(d, o)
            let bookTime = -start.timeIntervalSinceNow
            start = Date()
            _ = proposal(d, o)
            let calendarTime = -start.timeIntervalSinceNow
            print("4000 Fotos, \(label): Fotobuch \(bookTime) s, Kalender \(calendarTime) s")
            XCTAssertLessThan(bookTime, 1)
            XCTAssertLessThan(calendarTime, 1)
        }
    }
}
