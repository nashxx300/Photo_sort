import XCTest
@testable import PhotoSortCore
@testable import PhotoSortUI

/// Themen: Anteile als Einstellung, Themen von Hand und die Regler. Ob die Engines die Anteile treffen, prüfen andere Tests.
@MainActor
final class ThemeModelTests: XCTestCase {
    private let root = URL(filePath: "/tmp/photosort-themen-test", directoryHint: .isDirectory)
    private var um: UndoManager!
    /// Das Modell hält den Browser nicht fest.
    private var browser: BrowserModel!

    private func url(_ n: Int) -> URL { URL(filePath: "\(root.path)/IMG_\(n).jpg", directoryHint: .notDirectory) }

    private func shares(_ values: [PhotoTheme: Int]) -> ThemeShares {
        var s = ThemeShares()
        for (theme, percent) in values { s.set(percent, for: theme) }
        return s
    }

    private func step(_ work: () -> Void) {
        um.beginUndoGrouping()
        work()
        um.endUndoGrouping()
    }

    /// „Aktualisieren“ speichert erst nach der Suche; der Undo-Schritt muss so lange offen sein.
    private func refresh(_ m: PhotobookModel) async {
        um.beginUndoGrouping()
        m.refreshCalendar()
        await m.waitForWork()
        um.endUndoGrouping()
    }

    private func makeBrowser() -> (BrowserModel, PhotobookModel) {
        let b = BrowserModel()
        browser = b
        b.persistCollections = { _ in }
        b.collectionStore = VirtualCollectionStore()
        um = UndoManager()
        um.groupsByEvent = false
        b.undoManager = um
        b.photobook.assistantPreference = .memory(false)
        return (b, b.photobook)
    }

    /// Fotobuch mit `n` analysierten Fotos; gerade Nummern Vögel, ungerade Landschaft.
    private func makeBook(_ n: Int = 20) async -> (BrowserModel, PhotobookModel) {
        let (b, m) = makeBrowser()
        let recs = (0..<n).map { i in
            PhotoCurationRecord(url: url(i), date: Date(timeIntervalSince1970: 1_700_000_000 + Double(i) * 3600),
                                camera: "Canon", isRAW: true, userStars: 3,
                                metrics: PhotoAnalysisMetrics(theme: i.isMultiple(of: 2) ? .birds : .landscape, themeVersion: 1))
        }
        m.scanner = { _, _, _, _ in (recs.map(\.url), [:]) }
        m.analyzer = { _, _, _, _ in recs }
        m.startNewProject()
        m.projectName = "Themenbuch"
        m.addSources([root])
        m.analyze()
        await m.waitForWork()
        return (b, m)
    }

    private func photo(_ n: Int, versions: [String] = ["Druck"]) -> FinishedPhoto {
        let year = Calendar.current.component(.year, from: .now)
        return FinishedPhoto(key: "k\(n)", originalPath: "\(root.path)/Capture/K_\(n).arw",
                             versions: versions.map { FinishedVersion(path: version(n, $0), width: 6000, height: 4000) },
                             date: Calendar.current.date(from: DateComponents(year: year, month: n, day: 10, hour: 12)),
                             hasEXIFDate: true, stars: 0)
    }

    private func version(_ n: Int, _ folder: String = "Druck") -> String { "\(root.path)/Output/\(folder)/K_\(n).jpg" }
    private func shown(_ n: Int, _ folder: String = "Druck") -> URL { URL(filePath: version(n, folder), directoryHint: .notDirectory) }

    private func makeCalendar(_ photos: [FinishedPhoto]) async -> (BrowserModel, PhotobookModel) {
        let (b, m) = makeBrowser()
        m.calendarScanner = { _, _ in .init(photos: photos, finishedFiles: photos.count) }
        m.analyzer = { urls, _, _, _ in
            urls.map { PhotoCurationRecord(url: $0, date: nil, camera: nil, isRAW: false, userStars: 0,
                                           metrics: PhotoAnalysisMetrics(theme: .city, themeVersion: 1)) }
        }
        m.startNewCalendar()
        m.addSources([root])
        m.searchCalendar()
        await m.waitForWork()
        return (b, m)
    }

    private func saved(_ b: BrowserModel, _ group: String) -> CurationGroupSettings? { b.collectionStore.settings(forGroup: group) }

    // MARK: Einstellungen

    func testSharesMapBetweenDraftAndOptions() {
        var o = CurationOptions()
        o.themeShares = shares([.birds: 15, .people: 40])
        let draft = PhotobookSettingsDraft(options: o)
        XCTAssertEqual(draft.themeShares, o.themeShares)
        XCTAssertEqual(draft.applying(to: CurationOptions()).themeShares, o.themeShares)
        XCTAssertTrue(PhotobookSettingsDraft().themeShares.isAutomatic)
        XCTAssertTrue(CalendarDraft(year: nil).themeShares.isAutomatic)
    }

    func testBookSharesAreSavedAndRestoredWithoutNewAnalysis() async {
        let (b, m) = await makeBook()
        m.draft.themeShares = shares([.birds: 30])
        await m.waitForWork()
        XCTAssertEqual(m.analysisRuns, 1, "Ein Regler löst keine neue Bildanalyse aus")
        m.commitCollections()
        XCTAssertEqual(saved(b, "Themenbuch")?.options.themeShares, shares([.birds: 30]))

        m.closeProject()
        m.openProject("Themenbuch")
        await m.waitForWork()
        XCTAssertEqual(m.draft.themeShares, shares([.birds: 30]))
    }

    func testCalendarSharesAreSavedAtOnceAndRestored() async throws {
        let (b, m) = await makeCalendar([photo(1), photo(2)])
        m.calendarDraft.themeShares = shares([.city: 20])
        await m.waitForWork()
        step { m.commitCollections() }
        let g = try XCTUnwrap(m.selectedGroup)
        XCTAssertEqual(saved(b, g)?.options.themeShares, shares([.city: 20]))

        let runs = m.analysisRuns
        m.calendarDraft.themeShares = shares([.city: 55])
        XCTAssertEqual(saved(b, g)?.options.themeShares, shares([.city: 55]))
        XCTAssertEqual(m.analysisRuns, runs)

        m.closeProject()
        m.openProject(g)
        XCTAssertEqual(m.calendarDraft.themeShares, shares([.city: 55]))
    }

    // MARK: Themen von Hand

    func testSetThemeInDraftCanBeUndoneAndIsSavedOnCreate() async {
        let (b, m) = await makeBook()
        XCTAssertEqual(m.theme(of: url(0)), .birds)
        step { m.setTheme(.people, for: [url(0), url(1)]) }
        XCTAssertEqual([m.theme(of: url(0)), m.theme(of: url(1))], [.people, .people])
        um.undo()
        XCTAssertEqual([m.theme(of: url(0)), m.theme(of: url(1))], [.birds, .landscape])
        um.redo()
        XCTAssertEqual(m.theme(of: url(1)), .people)

        m.commitCollections()
        XCTAssertEqual(saved(b, "Themenbuch")?.themeOverrides, [url(0).path: .people, url(1).path: .people])
        XCTAssertEqual(m.theme(of: url(0)), .people)
    }

    func testSetThemeInSavedBookWritesAtOnceAndKeepsTiers() async {
        let (b, m) = await makeBook()
        m.commitCollections()
        let before = b.collectionStore
        step { m.setTheme(.plants, for: [url(3)]) }
        XCTAssertEqual(saved(b, "Themenbuch")?.themeOverrides, [url(3).path: .plants])
        XCTAssertEqual(b.collectionStore.collections, before.collections)
        um.undo()
        XCTAssertEqual(saved(b, "Themenbuch")?.themeOverrides, [:])
        um.redo()
        XCTAssertEqual(m.theme(of: url(3)), .plants)
        step { m.setTheme(nil, for: [url(3)]) }
        XCTAssertEqual(m.theme(of: url(3)), .landscape)
    }

    func testThemesSurviveUpdateRenameAndReopen() async {
        let (b, m) = await makeBook()
        m.commitCollections()
        step { m.setTheme(.insects, for: [url(2)]) }
        m.redistribute()
        await m.waitForWork()
        step { m.commitCollections() }
        XCTAssertEqual(saved(b, "Themenbuch")?.themeOverrides, [url(2).path: .insects], "Aktualisieren")

        step { b.renameCollectionGroup("Themenbuch", to: "Neuer Name") }
        m.closeProject()
        m.startNewProject()
        XCTAssertTrue(m.themeOverrides.isEmpty)
        m.openProject("Neuer Name")
        await m.waitForWork()
        XCTAssertEqual(m.theme(of: url(2)), .insects)
    }

    func testThemeSummaryFollowsManualMovesAndThemes() async {
        let (_, m) = await makeBook()
        m.applyTargets(must: 4, nice: 4, additional: 4)
        await m.waitForWork()
        let first = m.themeSummary
        XCTAssertEqual(first.found, [.birds: 10, .landscape: 10])
        let inRest = m.tiers[.rest]![0], theme = m.theme(of: inRest)
        step { m.moveToTier([inRest], .mustHave) }
        XCTAssertEqual(m.themeSummary.count(theme, in: .mustHave), first.count(theme, in: .mustHave) + 1)
        step { m.setTheme(.city, for: [inRest]) }
        XCTAssertEqual(m.themeSummary.count(.city, in: .mustHave), 1)
        XCTAssertEqual(m.themeSummary.found[.city], 1)
    }

    func testCalendarThemesWithUndoInDraftAndSavedProject() async throws {
        let (b, m) = await makeCalendar([photo(1), photo(2)])
        XCTAssertEqual(m.theme(of: shown(1)), .city)
        step { m.setTheme(.animals, for: [shown(1)]) }
        um.undo()
        XCTAssertEqual(m.theme(of: shown(1)), .city)
        um.redo()
        step { m.commitCollections() }
        let g = try XCTUnwrap(m.selectedGroup)
        XCTAssertEqual(saved(b, g)?.themeOverrides, [version(1): .animals])

        step { m.setTheme(.birds, for: [shown(2)]) }
        XCTAssertEqual(saved(b, g)?.themeOverrides.count, 2)
        um.undo()
        XCTAssertEqual(saved(b, g)?.themeOverrides, [version(1): .animals])
        XCTAssertEqual(m.themeSummary.found, [.animals: 1, .city: 1])
    }

    func testCalendarThemeSurvivesChosenVersionAndRefresh() async throws {
        let both = photo(1, versions: ["Druck", "Web"])
        let (b, m) = await makeCalendar([both])
        step { m.commitCollections() }
        let g = try XCTUnwrap(m.selectedGroup)
        step { m.setTheme(.people, for: [shown(1)]) }
        step { m.chooseVersion(both.versions[1], of: shown(1)) }
        XCTAssertEqual(m.theme(of: shown(1, "Web")), .people)

        await refresh(m)
        XCTAssertEqual(m.theme(of: shown(1, "Web")), .people)
        XCTAssertEqual(saved(b, g)?.themeOverrides[version(1, "Web")], .people)
    }

    /// Ein nur markiertes Foto wird nachträglich ausgegeben: Es steht dann unter neuem Pfad im Projekt.
    func testCalendarThemeFollowsPhotoToItsExportedFile() async throws {
        let marked = photo(1, versions: [])
        let (b, m) = await makeCalendar([marked])
        step { m.commitCollections() }
        let g = try XCTUnwrap(m.selectedGroup)
        let original = URL(filePath: marked.originalPath!, directoryHint: .notDirectory)
        step { m.setTheme(.plants, for: [original]) }

        let exported = photo(1)
        m.calendarScanner = { _, _ in .init(photos: [exported], finishedFiles: 1) }
        await refresh(m)
        XCTAssertEqual(m.theme(of: shown(1)), .plants)
        XCTAssertEqual(saved(b, g)?.themeOverrides[version(1)], .plants)
    }

    // MARK: Regler

    private func summary(birds: Int, landscape: Int, restBirds: Int = 0) -> ThemeSummary {
        var tiers: [CurationTier: [URL]] = [:], themes: [URL: PhotoTheme] = [:]
        for i in 0..<(birds + landscape + restBirds) {
            tiers[i < birds + landscape ? .mustHave : .rest, default: []].append(url(i))
            themes[url(i)] = i < birds || i >= birds + landscape ? .birds : .landscape
        }
        return ThemeSummary(tiers: tiers, themes: themes)
    }

    func testSliderShowsActualShareWhileAutomatic() {
        let s = summary(birds: 1, landscape: 2)
        var sh = ThemeShares()
        XCTAssertEqual(ThemeMix.actualPercent(.birds, in: s), 33)
        XCTAssertEqual(ThemeMix.sliderValue(.birds, shares: sh, summary: s), 35)
        XCTAssertEqual(ThemeMix.sliderValue(.birds, shares: sh, summary: nil), 0)
        ThemeMix.drag(35, .birds, shares: &sh, summary: s)
        XCTAssertNil(sh.percent(.birds), "Nur die Stellung zurückgemeldet")
        ThemeMix.drag(52, .birds, shares: &sh, summary: s)
        XCTAssertEqual(sh.percent(.birds), 50)
    }

    /// Ein Thema ohne Fotos in Must Have steht schon auf 0: Anklicken legt die 0 % trotzdem fest.
    func testReleasingTheSliderFixesItsPosition() {
        let s = summary(birds: 1, landscape: 2)
        var sh = ThemeShares()
        ThemeMix.release(.people, shares: &sh, summary: s)
        XCTAssertEqual(sh.percent(.people), 0)
        ThemeMix.drag(50, .birds, shares: &sh, summary: s)
        ThemeMix.release(.birds, shares: &sh, summary: s)
        XCTAssertEqual(sh.percent(.birds), 50)
    }

    func testSliderStopsAtMaximumWithoutMovingOthers() {
        var sh = shares([.landscape: 70])
        ThemeMix.drag(80, .birds, shares: &sh, summary: nil)
        XCTAssertEqual(sh.percent(.birds), 30)
        XCTAssertEqual(sh.percent(.landscape), 70)
    }

    func testShortageOnlyForFixedSharesAboveSupply() {
        let s = summary(birds: 5, landscape: 5, restBirds: 7)
        let targets: [CurationTier: Int] = [.mustHave: 100]
        XCTAssertEqual(ThemeMix.shortage(.birds, shares: shares([.birds: 15]), summary: s, targets: targets), 12)
        XCTAssertNil(ThemeMix.shortage(.birds, shares: shares([.birds: 10]), summary: s, targets: targets))
        XCTAssertNil(ThemeMix.shortage(.birds, shares: ThemeShares(), summary: s, targets: targets))
        XCTAssertNil(ThemeMix.shortage(.birds, shares: shares([.birds: 15]), summary: nil, targets: targets))
        XCTAssertNil(ThemeMix.shortage(.city, shares: shares([.city: 0]), summary: s, targets: targets))
    }

    func testTexts() {
        XCTAssertEqual(ThemeMix.summaryText(ThemeShares()), "auto")
        XCTAssertEqual(ThemeMix.summaryText(shares([.birds: 15, .city: 0])), "2 gesetzt")
        XCTAssertEqual(ThemeMix.valueText(nil), "auto")
        XCTAssertTrue(ThemeMix.totalText(shares([.birds: 55])).contains("45"))
        let s = summary(birds: 5, landscape: 5, restBirds: 7)
        XCTAssertEqual(ThemeMix.countsText(.birds, summary: s), "5 (12)")
        let value = ThemeMix.accessibilityValue(.birds, shares: shares([.birds: 40]), summary: s, targets: [.mustHave: 100])
        XCTAssertTrue(value.contains("nur 12 gefunden"), value)
    }
}
