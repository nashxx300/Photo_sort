import XCTest
@testable import PhotoSortCore
@testable import PhotoSortUI

/// Umfang-Rechnung des Assistenten.
final class BookSizeTests: XCTestCase {
    private typealias T = PhotobookSettingsDraft.Targets

    func testPagesAndDensityGiveTargets() {
        XCTAssertEqual(BookSize(pages: 40).requested, T(must: 100, nice: 180, additional: 300))
        XCTAssertEqual(BookSize(pages: 40, density: .few).requested.must, 60)
        XCTAssertEqual(BookSize(pages: 40, density: .many).requested.must, 160)
        XCTAssertEqual(BookSize(pages: 3).pages, 10, "mindestens 10")
        XCTAssertEqual(BookSize(pages: 25).pages, 26, "immer gerade")
        XCTAssertEqual(BookSize(pages: 999).pages, 200)
    }

    func testNeverMoreThanThePhotosThereAre() {
        XCTAssertEqual(BookSize(pages: 40).targets(photoCount: 200), T(must: 100, nice: 100, additional: 0))
        XCTAssertEqual(BookSize(pages: 40).targets(photoCount: 30), T(must: 30, nice: 0, additional: 0))
        XCTAssertEqual(BookSize(pages: 40).targets(photoCount: 0), BookSize(pages: 40).requested)
    }

    func testSuggestionFollowsPhotoCount() {
        XCTAssertEqual(BookSize.suggested(photoCount: 3527).pages, 40)
        XCTAssertEqual(BookSize.suggested(photoCount: 300).pages, 18)
        XCTAssertEqual(BookSize.suggested(photoCount: 32).pages, 10)
    }

    func testMatchingExistingTargets() {
        XCTAssertEqual(BookSize.matching(T(must: 100, nice: 180, additional: 300), photoCount: 3000), BookSize(pages: 40))
        XCTAssertEqual(BookSize.matching(T(must: 160, nice: 288, additional: 480), photoCount: 0)?.requested.must, 160)
        XCTAssertNil(BookSize.matching(T(must: 80, nice: 150, additional: 250), photoCount: 3000))
        let clamped = BookSize(pages: 60).targets(photoCount: 200)
        XCTAssertEqual(BookSize.matching(clamped, photoCount: 200)?.targets(photoCount: 200), clamped)
    }

    func testCalendarSize() {
        XCTAssertEqual(CalendarSize.mustHave(perMonth: 4), CalendarSlot.defaultPhotoCount)
        XCTAssertEqual(CalendarSize.perMonth(mustHave: 73), 6)
        XCTAssertNil(CalendarSize.perMonth(mustHave: 30))
    }
}

/// Führung durch die Schritte, mit Attrappen statt Dateien.
@MainActor
final class AssistantTests: XCTestCase {
    private let root = URL(filePath: "/tmp/photosort-assistent-test", directoryHint: .isDirectory)
    private let other = URL(filePath: "/tmp/photosort-assistent-test2", directoryHint: .isDirectory)
    private var um: UndoManager!
    /// Das Modell hält den Browser nicht fest.
    private var browser: BrowserModel!
    private var preference: AssistantPreference!

    /// Analyse, die erst mit `open()` endet.
    private actor Gate {
        private var isOpen = false
        private var waiting: [CheckedContinuation<Void, Never>] = []
        func wait() async {
            if !isOpen { await withCheckedContinuation { waiting.append($0) } }
        }
        func open() {
            isOpen = true
            waiting.forEach { $0.resume() }
            waiting = []
        }
    }

    private func url(_ n: Int) -> URL { URL(filePath: "\(root.path)/IMG_\(n).jpg", directoryHint: .notDirectory) }

    private func makeModel(photos n: Int = 300, assistant: Bool = true, gate: Gate? = nil) -> (BrowserModel, PhotobookModel) {
        let b = BrowserModel()
        browser = b
        b.persistCollections = { _ in }
        b.collectionStore = VirtualCollectionStore()
        um = UndoManager()
        um.groupsByEvent = false
        b.undoManager = um
        let m: PhotobookModel = b.photobook
        preference = .memory(assistant)
        m.assistantPreference = preference
        let start = Calendar.current.date(from: DateComponents(year: 2026, month: 9, day: 12, hour: 9))!
        let recs = (0..<n).map { i in
            PhotoCurationRecord(url: url(i), date: start.addingTimeInterval(Double(i) * 3600), camera: "Canon", isRAW: true,
                                userStars: 3, metrics: PhotoAnalysisMetrics(aestheticScore: Float((i * 37) % 100) / 100))
        }
        m.scanner = { dirs, _, _, _ in (recs.map(\.url), Dictionary(uniqueKeysWithValues: dirs.map { ($0, n / max(dirs.count, 1)) })) }
        m.analyzer = { _, _, _, _ in
            await gate?.wait()
            return recs
        }
        let year = Calendar.current.component(.year, from: .now)
        let finished = (1...14).map { i in
            FinishedPhoto(key: "k\(i)", originalPath: "\(root.path)/Capture/K_\(i).arw",
                          versions: [FinishedVersion(path: "\(root.path)/Output/K_\(i).jpg", width: 6000, height: 4000)],
                          date: Calendar.current.date(from: DateComponents(year: year, month: (i - 1) % 12 + 1, day: 10)),
                          hasEXIFDate: true, stars: 0)
        }
        m.calendarScanner = { _, _ in .init(photos: finished, finishedFiles: finished.count) }
        return (b, m)
    }

    private func step(_ work: () -> Void) {
        um.beginUndoGrouping()
        work()
        um.endUndoGrouping()
    }

    private func counted(_ m: PhotobookModel) async {
        for _ in 0..<200 where m.sourceCounts.isEmpty { try? await Task.sleep(for: .milliseconds(5)) }
    }

    /// Klickt bis zum letzten Schritt nur auf „Weiter“.
    private func walkToResult(_ m: PhotobookModel) async throws {
        let a = try XCTUnwrap(m.assistant)
        while !a.isLastStep {
            XCTAssertTrue(a.canContinue, "\(a.step): \(a.blockedReason ?? "")")
            a.next()
        }
        await m.waitForWork()
    }

    private func startBook(_ m: PhotobookModel) async {
        m.startNewProject()
        m.addSources([root])
        await counted(m)
    }

    private func makeSavedBook() async throws -> (BrowserModel, PhotobookModel, String) {
        let (b, m) = makeModel()
        await startBook(m)
        try await walkToResult(m)
        m.finishAssistant()
        return (b, m, try XCTUnwrap(m.selectedGroup))
    }

    private func makeSavedCalendar() async throws -> (BrowserModel, PhotobookModel, String) {
        let (b, m) = makeModel()
        m.startNewCalendar()
        m.addSources([root])
        try await walkToResult(m)
        m.finishAssistant()
        return (b, m, try XCTUnwrap(m.selectedGroup))
    }

    // MARK: Nur „Weiter“

    func testBookWithOnlyNext() async throws {
        let (b, m) = makeModel()
        m.startNewProject()
        let a = try XCTUnwrap(m.assistant)
        XCTAssertEqual(a.steps, AssistantStep.book)
        XCTAssertFalse(a.canContinue, "ohne Ordner")
        XCTAssertNotNil(a.blockedReason)
        a.next()
        XCTAssertEqual(a.step, .photos)
        a.go(to: .result)
        XCTAssertEqual(a.step, .photos)

        m.addSources([root])
        await counted(m)
        XCTAssertEqual(a.answer(.photos), "1 Ordner · 300")
        XCTAssertEqual(m.draft.targets, BookSize(pages: 18).targets(photoCount: 300))
        XCTAssertEqual(a.bookSize, BookSize(pages: 18))
        try await walkToResult(m)
        XCTAssertNil(a.blockedReason)
        m.finishAssistant()
        XCTAssertNil(m.assistant)
        let g = try XCTUnwrap(m.selectedGroup)
        XCTAssertEqual(b.collectionStore.groupNames, [g])
        XCTAssertEqual(b.collectionStore.mustHaveTarget(forGroup: g), 45)
        XCTAssertEqual(m.assistantFinishedGroup, g)
        m.closeProject()
        XCTAssertNil(m.assistantFinishedGroup)
    }

    func testCalendarWithOnlyNext() async throws {
        let (b, m) = makeModel()
        m.startNewCalendar()
        XCTAssertFalse(m.showsCalendarSources, "Das Fenster öffnet sich im Assistenten nicht von selbst")
        let a = try XCTUnwrap(m.assistant)
        XCTAssertEqual(a.steps, AssistantStep.calendar)
        a.next()
        XCTAssertFalse(a.canContinue, "ohne Ordner")
        m.addSources([root])
        XCTAssertFalse(m.isAnalyzing)
        a.next()
        XCTAssertTrue(m.isAnalyzing, "Nach den Fotos läuft die Suche von selbst")
        try await walkToResult(m)
        XCTAssertEqual(m.analysisRuns, 1)
        XCTAssertNil(a.blockedReason)
        m.finishAssistant()
        let g = try XCTUnwrap(m.selectedGroup)
        XCTAssertNil(m.assistant)
        XCTAssertTrue(b.collectionStore.isCalendar(group: g))
        XCTAssertEqual(m.calendarSlots.count, 13)
    }

    // MARK: Einstellung und Expertenmodus

    func testPreferenceDecidesAndExpertModeRemembers() async throws {
        let (_, m) = makeModel(assistant: false)
        m.startNewProject()
        XCTAssertNil(m.assistant)
        XCTAssertEqual(m.draft.targets, .standard)
        m.startNewCalendar()
        XCTAssertNil(m.assistant)
        XCTAssertTrue(m.showsCalendarSources)

        preference.set(true)
        m.startNewProject()
        XCTAssertNotNil(m.assistant)
        m.switchToExpertMode()
        XCTAssertNil(m.assistant)
        XCTAssertFalse(preference.isOn())
        m.resumeWithAssistant()
        XCTAssertNotNil(m.assistant)
        XCTAssertTrue(preference.isOn())
    }

    func testSwitchingBetweenAssistantAndExpertKeepsValues() async throws {
        let (_, m) = makeModel()
        await startBook(m)
        let a = try XCTUnwrap(m.assistant)
        a.choose(BookSize(pages: 30, density: .few))
        m.draft.balanceByDay = false
        var shares = ThemeShares()
        shares.set(40, for: .landscape)
        m.draft.themeShares = shares
        m.projectName = "Sommer"
        let draft = m.draft, folders = m.folders

        m.switchToExpertMode()
        XCTAssertEqual(m.draft, draft)
        m.draft.niceTarget = 70
        m.resumeWithAssistant()
        XCTAssertEqual(m.draft.niceTarget, 70)
        XCTAssertEqual(m.draft.themeShares, shares)
        XCTAssertEqual(m.folders, folders)
        XCTAssertEqual(m.projectName, "Sommer")
        XCTAssertNil(m.assistant?.bookSize, "eigene Zahlen")
    }

    // MARK: Analyse

    func testAnalysisStartsOnceAndAgainAfterSourceChange() async throws {
        let (_, m) = makeModel()
        await startBook(m)
        let a = try XCTUnwrap(m.assistant)
        XCTAssertFalse(m.isAnalyzing)
        a.next()
        await m.waitForWork()
        XCTAssertEqual(m.analysisRuns, 1)
        a.next()
        m.draft.clusterSimilarMotifs = false
        m.draft.balanceByDay = false
        a.next()
        a.back()
        m.draft.clusterSimilarMotifs = true
        await m.waitForWork()
        XCTAssertEqual(m.analysisRuns, 1, "Schalter analysieren nichts neu")

        a.go(to: .photos)
        m.addSources([other])
        a.go(to: .themes)
        await m.waitForWork()
        XCTAssertEqual(m.analysisRuns, 2)
    }

    func testChangeDuringAnalysisReachesResult() async throws {
        let gate = Gate()
        let (_, m) = makeModel(gate: gate)
        await startBook(m)
        let a = try XCTUnwrap(m.assistant)
        a.next()
        XCTAssertTrue(m.isAnalyzing)
        a.next()
        a.choose(BookSize(pages: 10))
        while !a.isLastStep { a.next() }
        XCTAssertFalse(a.canContinue, "Analyse läuft noch")
        await gate.open()
        await m.waitForWork()
        XCTAssertEqual(m.pendingTiers?[.mustHave]?.count, 25)
        XCTAssertNil(a.blockedReason)
    }

    // MARK: Abbrechen

    /// Fertig geladene Fotos von „Sichten“ sieht man im Assistenten nicht; Menübefehle dürfen keines treffen.
    func testLoadedPhotosAreNotSelectedBehindTheAssistant() throws {
        let (b, m) = makeModel()
        let photo = Library.placeholder(for: URL(filePath: "/Beispiel/a.jpg", directoryHint: .notDirectory))
        m.startNewProject()
        b.applyLoaded(scanned: [photo], ratings: [:], imported: [])
        XCTAssertTrue(b.selection.selection.isEmpty)
        m.cancelAssistant()
        b.applyLoaded(scanned: [photo], ratings: [:], imported: [])
        XCTAssertEqual(b.selection.selection, [photo.url])
    }

    func testCancelNewProject() async throws {
        let (b, m) = makeModel()
        m.startNewProject()
        XCTAssertFalse(try XCTUnwrap(m.assistant).hasOwnInput)
        m.cancelAssistant()
        XCTAssertFalse(m.hasProject)

        await startBook(m)
        XCTAssertTrue(try XCTUnwrap(m.assistant).hasOwnInput)
        m.cancelAssistant()
        XCTAssertFalse(m.hasProject)
        XCTAssertTrue(b.collectionStore.groupNames.isEmpty)

        m.startNewCalendar()
        XCTAssertFalse(try XCTUnwrap(m.assistant).hasOwnInput)
        m.calendarDraft.paper = .a4Portrait
        XCTAssertTrue(try XCTUnwrap(m.assistant).hasOwnInput)
    }

    func testCancelLeavesSavedBookUnchanged() async throws {
        let (b, m, g) = try await makeSavedBook()
        let before = b.collectionStore
        step { m.editWithAssistant() }
        await m.waitForWork()
        m.assistant?.choose(BookSize(pages: 10))
        m.projectName = "Anders"
        m.cancelAssistant()
        XCTAssertNil(m.assistant)
        XCTAssertEqual(m.selectedGroup, g)
        XCTAssertEqual(m.projectName, g)
        XCTAssertEqual(b.collectionStore, before)
    }

    func testCancelLeavesSavedCalendarUnchanged() async throws {
        let (b, m, g) = try await makeSavedCalendar()
        let before = b.collectionStore
        m.editWithAssistant()
        m.calendarDraft.paper = .a4Portrait
        m.calendarDraft.mustHaveTarget = CalendarSize.mustHave(perMonth: 6)
        m.calendarDraft.projectName = "Anders"
        XCTAssertNotEqual(b.collectionStore, before, "Ein Kalender speichert Einstellungen sofort")
        m.cancelAssistant()
        XCTAssertEqual(b.collectionStore, before)
        XCTAssertEqual(m.selectedGroup, g)
        XCTAssertEqual(m.calendarDraft.paper, .a3Landscape)
        XCTAssertEqual(m.projectName, g)
    }

    func testUpdatingSavedProjects() async throws {
        let (b, m, g) = try await makeSavedBook()
        m.editWithAssistant()
        let a = try XCTUnwrap(m.assistant)
        a.go(to: .size)
        a.choose(BookSize(pages: 10))
        a.go(to: .result)
        await m.waitForWork()
        XCTAssertNil(a.blockedReason)
        step { m.finishAssistant() }
        XCTAssertEqual(b.collectionStore.mustHaveTarget(forGroup: g), 25)

        let (b2, m2, c) = try await makeSavedCalendar()
        m2.editWithAssistant()
        m2.calendarDraft.projectName = "Für Oma"
        let a2 = try XCTUnwrap(m2.assistant)
        a2.go(to: .result)
        await m2.waitForWork()
        XCTAssertNil(a2.blockedReason)
        step { m2.finishAssistant() }
        XCTAssertNil(m2.assistant)
        XCTAssertEqual(b2.collectionStore.groupNames, ["Für Oma"])
        XCTAssertNotEqual(c, "Für Oma")
    }

    // MARK: Aufräumen

    func testOtherProjectActionsEndTheAssistant() async throws {
        let (b, m, g) = try await makeSavedCalendar()
        let before = b.collectionStore
        for leave in [{ m.closeProject() }, { m.startNewProject() }, { m.openProject(g) }] {
            m.openProject(g)
            m.editWithAssistant()
            m.calendarDraft.paper = .a4Portrait
            preference.set(false)
            leave()
            XCTAssertNil(m.assistant)
            XCTAssertEqual(b.collectionStore, before)
        }

        m.openProject(g)
        m.editWithAssistant()
        m.calendarDraft.paper = .a4Portrait
        step { b.renameCollectionGroup(g, to: "Neu") }
        XCTAssertNil(m.assistant)
        XCTAssertEqual(m.selectedGroup, "Neu")
        XCTAssertEqual(b.collectionStore.settings(forGroup: "Neu")?.calendar?.paper, .a3Landscape)

        m.editWithAssistant()
        step { b.deleteProject("Neu") }
        XCTAssertNil(m.assistant)
        XCTAssertFalse(m.hasProject)
    }

    func testRenamingSavedBookEndsTheAssistant() async throws {
        let (b, m, g) = try await makeSavedBook()
        m.editWithAssistant()
        step { b.renameCollectionGroup(g, to: "Neu") }
        XCTAssertNil(m.assistant)
        XCTAssertFalse(m.hasProject)
    }

    func testDayClicksSpanARange() {
        let cal = Calendar.current
        let day = { (d: Int) in cal.date(from: DateComponents(year: 2026, month: 9, day: d))! }
        var range = PhotobookModel.dayRange(clicked: day(14), current: (day(12), day(20)))
        XCTAssertEqual([range.start, range.end], [day(14), day(14)])
        range = PhotobookModel.dayRange(clicked: day(13), current: range)
        XCTAssertEqual([range.start, range.end], [day(13), day(14)])
    }
}
