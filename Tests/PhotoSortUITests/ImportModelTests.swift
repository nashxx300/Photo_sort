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

    /// In die offene Session: Namen, Nummern und Metadaten kommen von dort, nicht vom letzten Import.
    func testOpenSessionContinuesItsNames() async throws {
        var s = try Session.create(name: "Offen", in: dir)
        s.manifest.metadata = [.event: "Wald"]
        try s.save()
        let last = s.baseURL(.capture).appendingPathComponent("Wald_2026-12-20_0029.jpg")
        try Data("y".utf8).write(to: last)
        let m = makeModel()
        m.context.activeSession = s
        m.newSession = false
        m.settings.fileName = "{event}_{datesortdash}_{seqn}"
        m.settings.seqn = "0055"
        m.meta[.event] = "Letzter Import"
        m.meta.enabled = [.event]
        await ready(m)
        XCTAssertEqual(m.plan?.naming?.seqn, "0030")
        let names = (m.plan?.items ?? []).map(\.target.lastPathComponent)
        XCTAssertTrue(names.allSatisfy { $0.hasPrefix("Wald_") }, "\(names)")
        XCTAssertEqual(names.map { String($0.dropLast(4).suffix(4)) }, ["0030", "0031", "0032"])
        var result: PhotoSortImportResult?
        m.onFinished = { result = $0 }
        m.start()
        await m.runTask?.value
        XCTAssertEqual(result?.copied.count, 3)
        XCTAssertEqual(result?.options.metadata, [.event: "Wald"], "die Session behält ihr Event")
        XCTAssertEqual(result?.options.name, "{event}_{datesortdash}_{seqn}")
        XCTAssertEqual(m.settings.seqn, "0055")

        // Ausgeschaltet gelten die eigenen Einstellungen.
        XCTAssertEqual(m.meta[.event], "Wald")
        m.meta[.event] = "Letzter Import"
        m.continuesNaming = false
        m.settings.onlyNew = false
        m.reload()
        await m.planTask?.value
        XCTAssertNil(m.plan?.naming)
        XCTAssertEqual(m.plan?.items.first.map { $0.target.lastPathComponent.hasPrefix("Letzter Import_") }, true)
    }

    /// Nicht nur die offene: jede vorhandene Session lässt sich wählen, ihre Angaben kommen und gehen mit ihr.
    func testChoosesAnotherSession() async throws {
        func session(_ name: String, _ event: String, last: Int) throws -> Session {
            var s = try Session.create(name: name, in: dir)
            s.manifest.metadata = [.event: event, .creator: "G"]
            try s.save()
            try Data("y".utf8).write(to: s.baseURL(.capture).appendingPathComponent("\(event)_2026-12-20_00\(last).jpg"))
            return s
        }
        let open = try session("Abc-071_2026-12-20_Voegel", "Voegel", last: 38)
        let snow = try session("Abc-060_2026-11-26_Schnee", "Schnee", last: 11)
        let m = makeModel()
        m.context.activeSession = open
        m.context.initialSource = dir.appendingPathComponent("DCIM")
        m.settings.primary = dir.path
        m.settings.fileName = "{event}_{datesortdash}_{seqn}"
        m.settings.sessionName = "{datesortdash}_{event}"
        await m.begin()
        await m.planTask?.value
        XCTAssertTrue(m.newSession)
        XCTAssertEqual(m.meta[.event], "", "eine neue Session heißt nicht wie die offene")
        XCTAssertEqual(m.meta[.creator], "G")
        XCTAssertEqual(m.sessionChoices.map(\.name), [open.name, snow.name])

        m.newSession = false
        XCTAssertEqual(m.meta[.event], "Voegel")
        XCTAssertEqual(m.targetSession?.name, open.name)
        await m.chooseSession(snow.baseURL(.capture))
        XCTAssertEqual(m.targetSession?.name, snow.name)
        XCTAssertEqual(m.meta[.event], "Schnee")
        m.replan()
        await m.planTask?.value
        XCTAssertEqual(m.plan?.naming?.seqn, "0012")
        let targets = (m.plan?.items ?? []).map(\.target)
        XCTAssertTrue(targets.allSatisfy { $0.path.contains("/\(snow.name)/") && $0.lastPathComponent.hasPrefix("Schnee_") }, "\(targets)")

        // Zurück zu „Neue Session“: Das Event der gewählten bleibt nicht stehen.
        m.newSession = true
        XCTAssertEqual(m.meta[.event], "")
        m.newSession = false

        var result: PhotoSortImportResult?
        m.onFinished = { result = $0 }
        m.replan()
        await m.planTask?.value
        m.start()
        await m.runTask?.value
        XCTAssertEqual(result?.session?.lastPathComponent, snow.name)
        XCTAssertEqual(result?.copied.count, 3)

        await m.chooseSession(dir.appendingPathComponent("DCIM"))
        XCTAssertFalse(m.error.isEmpty)
        XCTAssertEqual(m.targetSession?.name, snow.name)
    }

    /// Das Event gehört zu einem Import; beim nächsten steht es nur noch unter „Zuletzt benutzt“.
    func testEventIsEmptyAfterImport() async throws {
        let m = makeModel()
        m.settings.primary = dir.path
        m.settings.sessionName = "{datesortdash}_{event}"
        m.meta[.event] = "Kekse"; m.meta[.creator] = "G"
        m.meta.enabled = [.event, .creator]
        await ready(m)
        var result: PhotoSortImportResult?
        m.onFinished = { result = $0 }
        m.start()
        await m.runTask?.value
        XCTAssertEqual(result?.options.metadata[.event], "Kekse")
        XCTAssertNil(result?.session)
        XCTAssertEqual(m.meta[.event], "")
        XCTAssertEqual(m.meta[.creator], "G")
        XCTAssertEqual(m.meta.recents[.event], ["Kekse"])
        // Bestand aus einer älteren Version: gespeichert ist noch das Event des letzten Imports.
        var old = MetadataTemplate()
        old[.event] = "Kekse"; old.recents[.event] = ["Kekse"]
        XCTAssertEqual(ImportModel(settings: IngestSettings(), meta: old, persist: false).meta[.event], "")
    }

    /// Genau ein Foto markiert und „Nur das ausgewählte …“: Nur dieses kommt mit, nicht alle neuen der Karte.
    func testImportsExactlyOneSelectedPhoto() async {
        for (prefer, count) in [(true, 1), (false, 3)] {
            let m = makeModel()
            m.settings.primary = dir.path
            m.context = ImportModel.Context(initialSource: dir.appendingPathComponent("DCIM"), initialSelection: [files[1]],
                                            preferOnlySelection: prefer)
            await m.begin()
            await m.planTask?.value
            XCTAssertEqual(m.onlySelection, prefer)
            XCTAssertEqual(m.plan?.toCopy, count)
            XCTAssertEqual(m.onlySelectionTitle, "Nur \(files[1].lastPathComponent)")
            if prefer { XCTAssertEqual(m.plan?.items.map(\.source.lastPathComponent), [files[1].lastPathComponent]) }
            // Im Fenster umstellbar.
            m.setOnlySelection(!prefer)
            await m.planTask?.value
            XCTAssertEqual(m.plan?.toCopy, prefer ? 3 : 1)
        }
    }

    /// Markierte Fotos kommen alle mit, auch wenn der Sterne-Filter sie sonst wegließe; die eigene Vorgabe bleibt.
    func testSelectionIgnoresStarFilter() async {
        let m = makeModel()
        m.settings.primary = dir.path
        m.settings.stars = [5]
        m.context = ImportModel.Context(initialSource: dir.appendingPathComponent("DCIM"), initialSelection: Set(files.prefix(2)),
                                        preferOnlySelection: true)
        await m.begin()
        await m.planTask?.value
        XCTAssertEqual(Set(m.plan?.items.map(\.source.lastPathComponent) ?? []), Set(files.prefix(2).map(\.lastPathComponent)))
        XCTAssertEqual(m.filteredCount, 0)
        XCTAssertEqual(m.persistentSettings.stars, [5])
    }

    // MARK: Wieder geöffnet nach dem Sichten

    private func context(_ marked: [URL], ratings: CardRatings? = nil, folder: URL? = nil) -> ImportModel.Context {
        .init(initialSource: folder ?? dir.appendingPathComponent("DCIM"), initialSelection: Set(marked), preferOnlySelection: marked.count > 1,
              initialCardRatings: ratings)
    }

    private func opened(_ c: ImportModel.Context) async -> ImportModel {
        let m = makeModel()
        m.settings.primary = dir.path
        m.context = c
        await m.begin()
        await m.planTask?.value
        return m
    }

    private func names(_ urls: some Sequence<URL>) -> Set<String> { Set(urls.map(\.lastPathComponent)) }

    func testNewSelectionAppliesWhenOpenedAgain() async {
        let m = await opened(context(Array(files.prefix(2))))
        XCTAssertEqual(names(m.selectedURLs), names(files.prefix(2)))
        await m.resume(context: context(Array(files.suffix(2))))
        await m.planTask?.value
        XCTAssertEqual(names(m.selectedURLs), names(files.suffix(2)))
        XCTAssertEqual(m.plan?.toCopy, 2)
        // Unverändert markiert: Was im Import eingestellt wurde, bleibt.
        m.setOnlySelection(false)
        await m.resume(context: context(Array(files.suffix(2))))
        XCTAssertFalse(m.onlySelection)
        // Nur noch eine: wieder alle, die eine steht zur Wahl.
        m.setOnlySelection(true)
        await m.resume(context: context([files[0]]))
        XCTAssertFalse(m.onlySelection)
        XCTAssertEqual(names(m.selectedURLs), names(files))
        XCTAssertEqual(m.cardSelection, 1)
        // Ausdrücklich nur diese eine.
        var one = context([files[0]])
        one.preferOnlySelection = true
        await m.resume(context: one, exactSelection: true)
        XCTAssertEqual(names(m.selectedURLs), names([files[0]]))
    }

    func testStarsGivenMeanwhileCount() async throws {
        setenv("LP_CARD_ANY", "1", 1)
        defer { unsetenv("LP_CARD_ANY") }
        let m = await opened(context([]))
        XCTAssertEqual(Set(m.ratings.values), [0])
        var card = try XCTUnwrap(CardRatings.forSource(dir.appendingPathComponent("DCIM")))
        card.set(4, for: try XCTUnwrap(m.cachedInfos?.first { $0.fileName == files[1].lastPathComponent }))
        await m.resume(context: context([], ratings: card))
        XCTAssertEqual(m.ratings.first { $0.key.lastPathComponent == files[1].lastPathComponent }?.value, 4)
    }

    func testOtherCardAndEjectedCard() async throws {
        setenv("LP_CARD_ANY", "1", 1)
        defer { unsetenv("LP_CARD_ANY") }
        let m = await opened(context([]))
        let other = dir.appendingPathComponent("Zwei/DCIM"), photo = other.appendingPathComponent("a.jpg"), more = other.appendingPathComponent("b.jpg")
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
        for u in [photo, more] { try Data("y".utf8).write(to: u) }
        // Im Archiv markiert: Die Karte bleibt die Quelle.
        await m.resume(context: context([photo, more], folder: other))
        XCTAssertEqual(m.source?.path, dir.appendingPathComponent("DCIM").path)
        await m.resume(context: context([photo, more], ratings: CardRatings.forCard(containing: other), folder: other))
        await m.planTask?.value
        XCTAssertEqual(m.source, other)
        XCTAssertEqual(Set(m.selectedURLs.map(\.lastPathComponent)), ["a.jpg", "b.jpg"])
        try FileManager.default.removeItem(at: other)
        await m.resume(context: context([]))
        await m.planTask?.value
        XCTAssertEqual(m.selectedURLs.count, 3)
    }

    func testPickerShowsEachSessionOnce() {
        func c(_ n: String, _ recent: Bool, _ d: [String: Int]) -> SessionChoice {
            var x = SessionChoice(root: URL(fileURLWithPath: "/s/\(n)"), isRecent: recent); x.days = d; return x
        }
        let all = [c("A", true, ["2026-12-20": 38]), c("B", true, [:]), c("C", false, ["2026-11-26": 11]), c("D", false, [:])]
        let g = SessionPickerItems.groups(all, days: ["2026-11-26"])
        XCTAssertEqual(g.matching.map(\.name), ["C"]); XCTAssertEqual(g.recent.map(\.name), ["A", "B"]); XCTAssertEqual(g.others.map(\.name), ["D"])
    }

    /// Eingeschaltetes Löschen und Auswerfen muss man sehen, auch zugeklappt.
    func testCardActionsShowInSummaryOnlyWhenHandled() {
        let m = makeModel()
        m.settings.deleteAfterImport = true
        m.settings.eject = true
        XCTAssertFalse(m.optionsSummary.contains("geleert"))
        m.handlesCard = true
        XCTAssertTrue(m.optionsSummary.contains("Karte wird danach geleert"))
        XCTAssertTrue(m.optionsSummary.contains("Karte wird ausgeworfen"))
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
