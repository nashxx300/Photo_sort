import XCTest
@testable import PhotoSortCore
@testable import PhotoSortUI

@MainActor
final class ImportModelTests: XCTestCase {
    private var dir: URL!
    private var files: [URL] = []

    override func setUp() async throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("ImportModelTests-\(UUID().uuidString)")
        let src = dir.appendingPathComponent("DCIM")
        try FileManager.default.createDirectory(at: src, withIntermediateDirectories: true)
        files = try (1...3).map { i in
            let u = src.appendingPathComponent("T\(UUID().uuidString.prefix(6))_\(i).jpg")
            try Data("x".utf8).write(to: u)
            return u
        }
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: dir)
    }

    private func makeModel(runner: ImportModel.Runner? = nil, cards: [URL] = []) -> ImportModel {
        var s = IngestSettings()
        s.stars = IngestSettings.allStars
        s.sessionName = "Test"
        s.primary = nil
        let scan: ImportModel.Scanner = { src in
            Session.imagesRecursive(in: src).compactMap(PhotoInfo.stub)
        }
        let finder: ImportModel.CardFinder = { cards }
        if let runner {
            return ImportModel(settings: s, meta: MetadataTemplate(), persist: false,
                               scanner: scan, cardFinder: finder, runner: runner)
        }
        return ImportModel(settings: s, meta: MetadataTemplate(), persist: false, scanner: scan, cardFinder: finder)
    }

    private func ready(_ m: ImportModel) async {
        m.selectSource(dir.appendingPathComponent("DCIM"))
        await m.planTask?.value
    }

    func testSearchCardsPicksFoundCard() async {
        let card = dir.appendingPathComponent("DCIM")
        let m = makeModel(cards: [card])
        await m.searchCards()
        XCTAssertEqual(m.source?.standardizedFileURL, card.standardizedFileURL)
        let none = makeModel()
        await none.searchCards()
        XCTAssertNil(none.source)
        XCTAssertTrue(none.cardsLoaded)
    }

    /// Vorgabe 2–5 ★: Unbewertete fallen heraus. Das muss sichtbar sein und sich mit einem Klick aufheben lassen.
    func testUnratedPhotosFilteredByDefaultAreReported() async {
        // Eine Aufnahme hat Sterne: Die Vorgabe gilt, die beiden unbewerteten fallen heraus.
        try? Library.setRating(Rating(stars: 3), for: files[0])
        let m = makeModel()
        m.settings.stars = IngestSettings().stars
        await ready(m)
        XCTAssertEqual(m.filteredCount, 2)
        XCTAssertTrue(m.hasBanners)
        m.takeAll()
        m.replan()
        await m.planTask?.value
        XCTAssertEqual(m.filteredCount, 0)
        XCTAssertEqual(m.plan?.toCopy, 3)
    }

    /// Ohne Sterne in der Quelle zählt alles, die gesicherte Vorgabe bleibt aber „ab 2 ★“.
    func testUnratedSourceStartsWithAllWithoutChangingPreference() async {
        let m = makeModel()
        m.settings.stars = IngestSettings().stars
        var told = false
        m.onStarsChanged = { _ in told = true }
        await ready(m)
        XCTAssertEqual(m.settings.stars, IngestSettings.allStars)
        XCTAssertEqual(m.plan?.toCopy, 3)
        XCTAssertEqual(m.filteredCount, 0)
        XCTAssertEqual(m.persistentSettings.stars, IngestSettings().stars)
        m.starsChanged(old: IngestSettings().stars, new: m.settings.stars)
        XCTAssertFalse(told, "keine Wahl des Nutzers")
        m.settings.stars = [5]
        m.starsChanged(old: IngestSettings.allStars, new: [5])
        XCTAssertTrue(told)
        XCTAssertEqual(m.persistentSettings.stars, [5])
    }

    func testEmptyPlanSaysWhy() async {
        try? Library.setRating(Rating(stars: 1), for: files[0])
        let m = makeModel()
        m.settings.primary = dir.path
        m.settings.stars = IngestSettings().stars
        await ready(m)
        XCTAssertEqual(m.plan?.toCopy, 0)
        XCTAssertEqual(m.nothingToImportReason, "Keine ausgewählte Aufnahme passt zum Sterne-Filter (ab 2 ★).")
        XCTAssertEqual(m.importBlockReason, m.nothingToImportReason)
    }

    func testHostDialogPrefersOpenSessionOnlyWithoutTarget() async throws {
        let session = try Session.create(name: "Offen", in: dir)
        for (primary, expected) in [(nil, false), (dir.path, true)] as [(String?, Bool)] {
            let m = makeModel()
            m.context.activeSession = session
            m.context.initialSource = dir.appendingPathComponent("DCIM")
            m.settings.primary = primary
            m.preferOpenSession = true
            await m.begin()
            await m.planTask?.value
            XCTAssertEqual(m.newSession, expected)
        }
    }

    func testEmptyFieldIsNamedInPlainWords() {
        let m = makeModel()
        m.settings.sessionName = "{datesortdash}_{event}"
        m.meta[.event] = ""
        XCTAssertTrue(m.emptyFields.contains("Event"), "\(m.emptyFields)")
    }

    func testOptionsSummaryNamesWhatIsSwitchedOn() {
        let m = makeModel()
        m.settings.rename = true
        m.settings.useSecondary = true
        XCTAssertEqual(m.optionsSummary, "Umbenennen an · Zweite Kopie an")
        m.settings.rename = false
        m.settings.useSecondary = false
        XCTAssertEqual(m.optionsSummary, "Dateinamen bleiben · keine zweite Kopie")
    }

    // MARK: Sperr-Gründe

    func testBlockReasonsInOrder() async {
        let m = makeModel()
        XCTAssertEqual(m.importBlockReason, Tip.Import.needSource)
        await ready(m)
        XCTAssertEqual(m.plan?.toCopy, 3)
        XCTAssertEqual(m.importBlockReason, Tip.Import.needPrimary)
        m.settings.primary = dir.appendingPathComponent("Ziel").path
        m.settings.useSecondary = true
        XCTAssertEqual(m.importBlockReason, Tip.Import.needSecondary)
        m.settings.secondary = dir.appendingPathComponent("Sicherung").path
        XCTAssertNil(m.importBlockReason)
        XCTAssertEqual(m.importButtonTitle, "3 Aufnahmen importieren")
    }

    func testNothingSelectedBlocks() async {
        let m = makeModel()
        m.settings.primary = dir.path
        await ready(m)
        m.selectedURLs = []
        m.replan()
        await m.planTask?.value
        XCTAssertEqual(m.importBlockReason, Tip.Import.nothingSelected)
    }

    func testPlanningBlocksWhileScanning() async {
        let m = makeModel()
        m.settings.primary = dir.path
        m.selectSource(dir.appendingPathComponent("DCIM"))
        XCTAssertTrue(m.planning)
        XCTAssertEqual(m.importBlockReason, Tip.Import.planning)
        await m.planTask?.value
        XCTAssertFalse(m.planning)
        XCTAssertNil(m.importBlockReason)
    }

    func testCardDetectionAndInitialSource() async {
        let card = dir.appendingPathComponent("DCIM")
        let m = makeModel(cards: [card])
        await m.begin()
        XCTAssertTrue(m.cardsLoaded)
        XCTAssertEqual(m.availableCards, [card])
        XCTAssertEqual(m.source, card)
        await m.planTask?.value
        XCTAssertEqual(m.cachedInfos?.count, 3)
    }

    func testNoCardLeavesSourceEmpty() async {
        let m = makeModel(cards: [])
        await m.begin()
        XCTAssertTrue(m.cardsLoaded)
        XCTAssertNil(m.source)
        XCTAssertEqual(m.importBlockReason, Tip.Import.needSource)
    }

    // MARK: Lauf im Hintergrund

    private func waitUntil(_ timeout: Double = 3, _ condition: () -> Bool) async {
        let end = Date().addingTimeInterval(timeout)
        while !condition(), Date() < end { try? await Task.sleep(nanoseconds: 10_000_000) }
    }

    /// Karte nur auswerfen, wenn wirklich alles kopiert ist; nichts löschen, wenn Dateien oder Metadaten fehlen.
    func testIncompleteImportKeepsCardInserted() async {
        for (runner, eject, delete) in [
            ({ p, _, _, _ in p.items.map(\.target) }, true, true),
            ({ p, _, _, _ in p.items.dropLast().map(\.target) }, false, false),
            ({ p, _, _, warn in warn("XMP"); return p.items.map(\.target) }, false, false),
        ] as [(ImportModel.Runner, Bool, Bool)] {
            let m = makeModel(runner: runner)
            m.settings.primary = dir.path
            m.settings.eject = true
            m.settings.deleteAfterImport = true
            var result: PhotoSortImportResult?
            m.onFinished = { result = $0 }
            await ready(m)
            m.start()
            await m.runTask?.value
            XCTAssertEqual(result?.ejectCard, eject)
            XCTAssertEqual(result?.deleteAfterImport, delete)
            XCTAssertEqual(m.error.isEmpty, eject)
        }
    }

    func testRunReportsToActivityAndToastsAtEnd() async throws {
        let m = makeModel(runner: { plan, progress, _, _ in
            progress(1, plan.toCopy)
            return plan.items.filter { !$0.skip }.map(\.target)
        })
        let activity = ActivityCenter(), toasts = ToastCenter()
        m.activity = activity; m.toasts = toasts
        m.settings.primary = dir.path
        var result: PhotoSortImportResult?
        m.onFinished = { result = $0 }
        await ready(m)
        m.start()
        XCTAssertTrue(m.running)
        XCTAssertEqual(activity.tasks.count, 1)
        XCTAssertEqual(m.importBlockReason, Tip.Import.running)
        await m.runTask?.value
        XCTAssertFalse(m.running)
        XCTAssertTrue(activity.tasks.isEmpty)
        XCTAssertEqual(result?.copied.count, 3)
        XCTAssertEqual(result?.stopped, false)
        XCTAssertEqual(toasts.toasts.last?.message, "3 Aufnahmen importiert")
    }

    func testCancelViaActivityCenterStopsRunner() async throws {
        let m = makeModel(runner: { plan, progress, stop, _ in
            progress(1, plan.toCopy)
            var ticks = 0
            while !stop(), ticks < 500 { Thread.sleep(forTimeInterval: 0.01); ticks += 1 }
            return [plan.items[0].target]   // eine Datei war schon kopiert
        })
        let activity = ActivityCenter(), toasts = ToastCenter()
        m.activity = activity; m.toasts = toasts
        m.settings.primary = dir.path
        m.settings.eject = true
        m.settings.deleteAfterImport = true
        var result: PhotoSortImportResult?
        m.onFinished = { result = $0 }
        await ready(m)
        m.start()
        await waitUntil { m.progress.0 == 1 }
        let id = try XCTUnwrap(activity.tasks.first?.id)
        XCTAssertTrue(activity.tasks[0].isCancellable)
        activity.cancel(id)   // wie „Abbrechen“ in der Statusleiste
        await m.runTask?.value
        XCTAssertFalse(m.running)
        XCTAssertTrue(activity.tasks.isEmpty)
        XCTAssertEqual(result?.stopped, true)
        // Abgebrochen: weder auswerfen noch löschen.
        XCTAssertEqual(result?.ejectCard, false)
        XCTAssertEqual(result?.deleteAfterImport, false)
        XCTAssertEqual(result?.copied.count, 1)
        XCTAssertEqual(toasts.toasts.last?.message, "Import abgebrochen: 1 von 3 kopiert")
    }

    func testCancelWithoutCopiedFilesReportsNothingCopied() async throws {
        let m = makeModel(runner: { _, _, stop, _ in
            var ticks = 0
            while !stop(), ticks < 500 { Thread.sleep(forTimeInterval: 0.01); ticks += 1 }
            return []
        })
        m.settings.primary = dir.path
        var finished = false
        m.onFinished = { _ in finished = true }
        await ready(m)
        m.start()
        m.cancel()
        XCTAssertTrue(m.cancelRequested)
        await m.runTask?.value
        XCTAssertFalse(m.running)
        XCTAssertFalse(finished)
        XCTAssertEqual(m.error, "Import abgebrochen, nichts kopiert.")
    }

    func testRunnerErrorEndsRunWithMessage() async throws {
        struct Boom: Error {}
        let m = makeModel(runner: { _, _, _, _ in throw Boom() })
        let activity = ActivityCenter()
        m.activity = activity
        m.settings.primary = dir.path
        await ready(m)
        m.start()
        await m.runTask?.value
        XCTAssertFalse(m.running)
        XCTAssertFalse(m.error.isEmpty)
        XCTAssertTrue(activity.tasks.isEmpty)
    }

    func testStartIsIgnoredWhenBlocked() async {
        let m = makeModel(runner: { _, _, _, _ in XCTFail("darf nicht laufen"); return [] })
        await ready(m)   // Primärziel fehlt
        m.start()
        XCTAssertFalse(m.running)
        XCTAssertNil(m.runTask)
    }

    func testResetSeqn() {
        let m = makeModel()
        m.settings.seqn = "0000"
        m.resetSeqn()
        XCTAssertEqual(m.settings.seqn, "0001")

        m.settings.seqn = "PM-0453"
        m.resetSeqn()
        XCTAssertEqual(m.settings.seqn, "PM-0001")
    }

    /// Was in der offenen Session liegt, fehlt in einer neuen: Die Markierung „Importiert“ gilt nur für das Ziel.
    func testImportedMarksFollowTarget() async throws {
        let session = try Session.create(name: "Offen", in: dir)
        for f in files.prefix(2) { try FileManager.default.copyItem(at: f, to: session.url(.capture).appendingPathComponent(f.lastPathComponent)) }
        let m = makeModel()
        m.context.activeSession = session
        m.newSession = false
        m.settings.rename = false
        await ready(m)
        let two = Set(files.prefix(2).map(\.lastPathComponent))
        XCTAssertEqual(Set(m.alreadyImportedURLs.map(\.lastPathComponent)), two)
        m.deselectAlreadyImported()
        m.replan()
        await m.planTask?.value
        XCTAssertEqual(m.plan?.items.count, 1)
        XCTAssertEqual(Set(m.alreadyImportedURLs.map(\.lastPathComponent)), two, "abgewählt, aber weiter importiert")
        m.newSession = true
        m.replan()
        await m.planTask?.value
        XCTAssertEqual(m.alreadyImportedURLs, [])
    }

    /// Scheitert alles, bleibt keine leere Session zurück; sonst käme bei jedem Versuch eine weitere dazu.
    func testFailedImportLeavesNoEmptySession() async throws {
        let m = makeModel(runner: { plan, _, _, _ in
            for root in plan.newSessionRoots { _ = try Session.create(name: root.lastPathComponent, in: root.deletingLastPathComponent()) }
            throw PhotoSortError.message("voll")
        })
        m.settings.primary = dir.path
        m.settings.sessionName = "PS-Test-\(UUID().uuidString)"
        // Das leere Gerüst landet im Papierkorb des Benutzers: dort wieder wegräumen.
        let trash = try FileManager.default.url(for: .trashDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
        defer { try? FileManager.default.removeItem(at: trash.appendingPathComponent(m.settings.sessionName)) }
        await ready(m)
        let root = try XCTUnwrap(m.plan?.newSessionRoot)
        m.start()
        await m.runTask?.value
        XCTAssertFalse(m.running)
        XCTAssertFalse(m.error.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: root.path))
    }

    /// Schnelle Änderungen hintereinander: Es gilt die letzte.
    func testQuickChangesPlanLastState() async {
        let m = makeModel()
        await ready(m)
        for f in files.prefix(2) {
            m.selectedURLs = m.selectedURLs.filter { $0.lastPathComponent != f.lastPathComponent }
            m.replan()
        }
        XCTAssertNotNil(m.importBlockReason, "bis dahin gesperrt")
        await m.planTask?.value
        XCTAssertEqual(m.plan?.items.map(\.source.lastPathComponent), [files[2].lastPathComponent])
        XCTAssertFalse(m.planning)
    }

    func testShiftRangeFollowsShownOrder() {
        let p = files.compactMap(PhotoInfo.stub), shown = [p[2], p[0], p[1]]
        XCTAssertEqual(ImportRules.range(from: files[0], to: files[2], in: shown), [files[2], files[0]])
        XCTAssertNil(ImportRules.range(from: files[1], to: files[2], in: [p[2]]), "Anfang ausgeblendet")
    }
}
