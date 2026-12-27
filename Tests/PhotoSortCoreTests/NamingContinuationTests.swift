import XCTest
@testable import PhotoSortCore

/// Aufnahmen, die später in eine Session kommen, heißen wie die vorhandenen und zählen weiter.
final class NamingContinuationTests: XCTestCase {
    private var dir: URL!
    private var session: Session!
    private let fm = FileManager.default
    private let pattern = "{event}_{datesortdash}_{seqn}"
    private var card: URL { dir.appending(path: "Karte", directoryHint: .isDirectory) }

    override func setUpWithError() throws {
        dir = fm.temporaryDirectory.appending(path: "ps-naming-\(UUID().uuidString)", directoryHint: .isDirectory).standardizedFileURL
        try fm.createDirectory(at: card, withIntermediateDirectories: true)
        session = try Session.create(name: "Voegel", in: dir)
        session.manifest.metadata = [.event: "voegel_Wald", .creator: "G"]
        try session.save()
    }

    override func tearDown() { try? fm.removeItem(at: dir) }

    private func put(_ name: String, _ role: SessionFolderRole = .capture) throws {
        try Data(name.utf8).write(to: session.baseURL(role).appending(path: name))
    }

    private func onCard(_ names: [String]) throws -> [URL] {
        try names.enumerated().map { i, n in
            let u = card.appending(path: n)
            try Data("Karte \(n)".utf8).write(to: u)
            // 20.12.2026 mittags, eine Minute Abstand
            try fm.setAttributes([.creationDate: Date(timeIntervalSince1970: 1_797_764_400 + Double(i) * 60),
                                  .modificationDate: Date(timeIntervalSince1970: 1_797_764_400 + Double(i) * 60)], ofItemAtPath: u.path)
            return u
        }
    }

    private func naming(_ templates: [String]? = nil, fallback: [MetaField: String] = [:], log: ImportLog? = nil) -> NamingContinuation? {
        NamingContinuation(session: session, templates: templates ?? [pattern], fallback: fallback, log: log)
    }

    private func log() -> ImportLog { ImportLog(url: dir.appending(path: "log.json"), roots: []) }

    // MARK: Nächste Nummer

    func testContinuesAfterHighestNumberAcrossFolders() throws {
        try put("voegel_Wald_2026-12-20_0028.NEF"); try put("voegel_Wald_2026-12-20_0009.NEF")
        XCTAssertEqual(naming()?.seqn, "0029")
        // Videos zählen mit, ebenso Verschobenes und ein anderer Tag.
        try put("voegel_Wald_2026-12-21_0031.MP4", .videos)
        XCTAssertEqual(naming()?.seqn, "0032")
        try put("voegel_Wald_2026-12-20_0040.NEF", .trash)
        XCTAssertEqual(naming()?.seqn, "0041")
        try put("voegel_Wald_2026-12-20_0040_2.NEF", .selects)
        XCTAssertEqual(naming()?.seqn, "0041", "_2 ist ein Zusatz bei Namenskonflikt, keine Nummer")
    }

    func testDeletedNumbersAreNotUsedAgain() throws {
        try put("voegel_Wald_2026-12-20_0003.NEF")
        var l = log()
        l.add(key: "A|1|2", target: session.baseURL(.capture).appending(path: "voegel_Wald_2026-12-20_0007.NEF"))
        l.add(key: "B|1|2", target: dir.appending(path: "Andere/Capture/voegel_Wald_2026-12-20_0099.NEF"))
        XCTAssertEqual(naming(log: l)?.seqn, "0008")
    }

    func testOtherNamesDoNotCount() throws {
        try put("OZ8_9999.NEF"); try put("fremd_2026-12-20_0500.NEF")
        XCTAssertNil(naming([pattern], fallback: [.event: "auch_fremd"]).flatMap { $0.metadata[.event] == "voegel_Wald" ? $0 : nil })
        try put("voegel_Wald_2026-12-20_0002.NEF")
        XCTAssertEqual(naming()?.seqn, "0003")
        XCTAssertNil(naming(["{original}"]), "ohne Nummer im Muster gibt es nichts fortzusetzen")
    }

    /// Das Event steht nicht in der Session: Es wird aus den Namen gelesen, auch mit Jahreszahl und Umlaut (HFS+ zerlegt ihn).
    func testReadsEventFromNames() throws {
        session.manifest.metadata = [:]
        try put("Fr\u{0075}\u{0308}hling_2026_2026-12-20_0104.NEF")
        let n = try XCTUnwrap(naming(fallback: [.event: "etwas_anderes"]))
        XCTAssertEqual(n.metadata[.event], "Frühling_2026")
        XCTAssertEqual(n.seqn, "0105")
    }

    func testKeepsPrefixAndWidth() throws {
        try put("PM-0999.NEF"); try put("PM-9.NEF")
        XCTAssertEqual(naming(["PM-{seqn}"])?.seqn, "1000")
        XCTAssertNil(naming(["Reise-{seqn}"]))
    }

    func testEmptySessionStartsFresh() {
        var l = log()
        l.add(key: "A|1|2", target: session.baseURL(.capture).appending(path: "voegel_Wald_2026-12-20_0007.NEF"))
        XCTAssertNil(naming(log: l))
    }

    // MARK: Import

    private func adding(_ change: (inout IngestSettings, inout MetadataTemplate) -> Void = { _, _ in }) -> SessionImport.Options {
        var s = IngestSettings(), m = MetadataTemplate()
        s.fileName = pattern
        s.seqn = "0055"
        m.values = [.event: "Letzter Import"]
        m.enabled = [.event]
        change(&s, &m)
        return .adding(to: session, settings: s, metadata: m, log: log())
    }

    func testAddingContinuesAndLeavesCounterAndCardAlone() throws {
        for i in 1...29 { try put(String(format: "voegel_Wald_2026-12-20_%04d.NEF", i)) }
        let files = try onCard(["OZ8_4111.NEF", "OZ8_4112.NEF", "OZ8_4113.MP4"])
        let plan = SessionImport.plan(dropped: files, session: session, options: adding())
        let done = try plan.run()
        XCTAssertEqual(done.map(\.lastPathComponent), ["voegel_Wald_2026-12-20_0030.NEF", "voegel_Wald_2026-12-20_0031.NEF",
                                                       "voegel_Wald_2026-12-20_0032.MP4"])
        XCTAssertEqual(done.map { $0.deletingLastPathComponent().lastPathComponent }, ["Capture", "Capture", "Videos"])
        XCTAssertEqual(plan.nextSeqn, "0055", "der allgemeine Zähler gehört nicht zu dieser Session")
        XCTAssertEqual(XMPSidecar.value(.event, in: Library.sidecarURL(for: done[0])), ["voegel_Wald"])
        for f in files { XCTAssertTrue(fm.fileExists(atPath: f.path), "die Karte bleibt unverändert") }
        // Noch einmal gezogen: nichts doppelt.
        XCTAssertEqual(SessionImport.plan(dropped: files, session: session, options: adding()).toCopy, 0)
    }

    /// Die Session war der letzte Import: Der allgemeine Zähler steht genau dort und läuft mit.
    func testSharedCounterMovesAlong() throws {
        try put("voegel_Wald_2026-12-20_0029.NEF")
        let files = try onCard(["A.NEF", "B.NEF"])
        let plan = SessionImport.plan(dropped: files, session: session, options: adding { s, _ in s.seqn = "0030" })
        XCTAssertEqual(plan.nextSeqn, "0032")
    }

    func testAddingKeepsCameraNamesInUnnumberedSession() throws {
        try put("OZ8_0001.NEF")
        let plan = SessionImport.plan(dropped: try onCard(["OZ8_4111.NEF"]), session: session, options: adding())
        XCTAssertEqual(plan.items.map(\.target.lastPathComponent), ["OZ8_4111.NEF"])
    }

    /// Nachzügler, die der Import in eine neue Session dem Tag nach in die vorhandene legt.
    func testLateShotsOfTheDayContinueTheirSession() throws {
        let files = try onCard(["A.NEF", "B.NEF"])
        var o = SessionImport.Options()
        o.name = pattern
        o.nameMetadata = [.event: "voegel_Wald"]
        o.importLog = log()
        o.only = [files[0]]
        let first = SessionImport.plan(source: card, newSessionIn: dir, sessionName: "{datesortdash}_Wald", options: o)
        let done = try first.run()
        XCTAssertEqual(done.map(\.lastPathComponent), ["voegel_Wald_2026-12-20_0001.NEF"])
        // Den Tag einer Session liest der Import aus der Aufnahmezeit im Protokoll; die Testdateien haben keine.
        var l = log()
        l.add(key: "A.NEF|1797764400|7", target: done[0])
        o.importLog = l
        o.only = [files[1]]
        o.seqn = "0055"
        o.continuesNaming = true
        let late = SessionImport.plan(source: card, newSessionIn: dir, sessionName: "{datesortdash}_Wald", options: o)
        XCTAssertEqual(late.joinedSessionRoots.count, 1)
        XCTAssertEqual(late.items.filter { !$0.skip }.map(\.target.lastPathComponent), ["voegel_Wald_2026-12-20_0002.NEF"])
        XCTAssertEqual(late.nextSeqn, "0055")
    }

    /// Dieselbe Kamera, derselbe Tag, anderer Anlass: eigene Session statt „voegel_Wald“ fortzusetzen.
    func testOtherEventOfTheDayGetsItsOwnSession() throws {
        let files = try onCard(["A.NEF", "B.NEF"])
        var o = SessionImport.Options()
        o.name = pattern
        o.nameMetadata = [.event: "voegel_Wald"]
        o.importLog = log()
        o.only = [files[0]]
        let name = "Abc_{datesortdash}_{event}"
        let done = try SessionImport.plan(source: card, newSessionIn: dir, sessionName: name, options: o).run()
        var l = log()
        l.add(key: "A.NEF|1797764400|7", target: done[0])
        o.importLog = l
        o.only = [files[1]]
        o.continuesNaming = true
        func plan(_ event: String) -> SessionImport {
            o.nameMetadata = [.event: event]
            return SessionImport.plan(source: card, newSessionIn: dir, sessionName: name, options: o)
        }
        for same in ["", "Voegel Wald", "voegel_Wald"] { XCTAssertEqual(plan(same).joinedSessionRoots.count, 1, same) }
        let other = plan("Kekse")
        XCTAssertEqual(other.joinedSessionRoots, [])
        XCTAssertEqual(other.newSessionRoot?.lastPathComponent.hasSuffix("_Kekse"), true)
        XCTAssertEqual(other.items.filter { !$0.skip }.map { String($0.target.lastPathComponent.prefix(16)) }, ["Kekse_2026-12-20"])
    }

    /// Die Session merkt sich „{original}“, ihre Aufnahmen heißen aber nach dem Import-Muster: trotzdem fortsetzen.
    func testContinuesNamesKnownOnlyFromSettings() throws {
        try put("voegel_Wald_2026-12-20_0011.NEF")
        var o = SessionImport.Options()
        o.name = "{original}"
        o.continuesNaming = true
        o.nameMetadata = session.manifest.metadata
        let files = try onCard(["_OZ8.NEF"])
        XCTAssertEqual(SessionImport.plan(dropped: files, session: session, options: o).items.map(\.target.lastPathComponent), ["_OZ8.NEF"])
        o.namingTemplates = [pattern]
        XCTAssertEqual(SessionImport.plan(dropped: files, session: session, options: o).items.map(\.target.lastPathComponent),
                       ["voegel_Wald_2026-12-20_0012.NEF"])
    }

    // MARK: Auswahl der Session

    func testChoicesKnowTheirDaysAndSuggestTheRightSession() throws {
        let snow = try Session.create(name: "Abc-060_2026-11-26_Schnee", in: dir)
        let old = try Session.create(name: "Abc-010_2026-01-05_Alt", in: dir)
        try fm.createDirectory(at: dir.appending(path: "KeineSession"), withIntermediateDirectories: true)
        var l = log()
        let dec20 = 1_797_764_400, nov26 = 1_795_690_800
        for i in 1...5 { l.add(key: "N\(i)|\(nov26 + i)|1", target: snow.baseURL(.capture).appending(path: "s\(i).NEF")) }
        for i in 1...5 { l.add(key: "V\(i)|\(dec20 + i)|1", target: session.baseURL(.capture).appending(path: "v\(i).NEF")) }
        // Einmal falsch hineinkopiert und wieder entfernt: zählt nicht als Tag dieser Session.
        l.add(key: "X|\(nov26)|1", target: session.baseURL(.capture).appending(path: "weg.NEF"))

        let all = SessionChoice.list(known: [session.root, dir.appending(path: "Weg")], in: dir, log: l)
        XCTAssertEqual(all.map(\.name), ["Voegel", "Abc-060_2026-11-26_Schnee", "Abc-010_2026-01-05_Alt"])
        XCTAssertEqual(all.map(\.isRecent), [true, false, false])
        XCTAssertEqual(all.map { Array($0.days.keys) }, [["2026-12-20"], ["2026-11-26"], ["2026-01-05"]])
        XCTAssertEqual(all.matching(["2026-11-26"]).map(\.root.path), [snow.root.path])

        let wrong = try XCTUnwrap(all.mismatch(session.root, days: ["2026-11-26"]))
        XCTAssertEqual(wrong.own, ["2026-12-20"])
        XCTAssertEqual(wrong.better?.name, snow.name)
        XCTAssertNil(all.mismatch(session.root, days: ["2026-12-20", "2026-12-21"]), "gemeinsamer Tag: passt")
        XCTAssertNil(all.mismatch(old.root, days: ["2026-12-12"])?.better)
        XCTAssertNil(all.mismatch(dir, days: ["2026-12-12"]))
    }

    func testUsedSubjectIsClearedButStaysInRecents() {
        var m = MetadataTemplate()
        m.values = [.event: "voegel_Wald", .keywords: "Vögel", .creator: "G", .sublocation: "neu"]
        m.recents = [.event: ["voegel_Wald"], .keywords: ["Vögel"], .creator: ["G"], .sublocation: ["alt"]]
        m.clearUsedSubject()
        XCTAssertEqual(m[.event], ""); XCTAssertEqual(m[.keywords], "")
        XCTAssertEqual(m[.creator], "G")
        XCTAssertEqual(m[.sublocation], "neu", "noch nicht benutzt")
        XCTAssertEqual(m.recents[.event], ["voegel_Wald"])
    }

    // MARK: Direkt dazulegen

    func testAdditionContinuesNamesAndReports() throws {
        try put("voegel_Wald_2026-12-20_0030.NEF")
        let files = try onCard(["A.NEF", "B.NEF"])
        let saved = Saved()
        var stores = SessionAddition.Stores()
        let logURL = dir.appending(path: "zugabe.json"), pattern = pattern
        stores.settings = { var s = IngestSettings(); s.rename = true; s.fileName = pattern; s.seqn = "0031"; return s }
        stores.metadata = { MetadataTemplate() }
        stores.log = { ImportLog(url: logURL, roots: []) }
        stores.save = { saved.seqn = $0.seqn }
        let done = try SessionAddition.run(files, to: session, into: nil, stars: [files[0]: 3], stores: stores)
        XCTAssertEqual(done.summary, "2 Aufnahmen in „Voegel“ importiert: voegel_Wald_2026-12-20_0031 … 0032")
        XCTAssertFalse(done.isIncomplete)
        XCTAssertEqual(saved.seqn, "0033", "Zähler läuft mit, weil die Session genau dort weitergeht")
        for f in files { XCTAssertTrue(fm.fileExists(atPath: f.path)) }
        XCTAssertEqual(Library.ratings(for: done.copied.compactMap(PhotoInfo.stub)).map(\.stars).sorted(), [0, 3])
        XCTAssertEqual(try SessionAddition.run(files, to: session, into: nil, stars: [:], stores: stores).summary,
                       "Schon in „Voegel“ vorhanden, nichts kopiert")
        let part = SessionAddition(copied: [files[0]], planned: 2, skipped: 1, session: "S")
        XCTAssertEqual(part.summary, "1 Aufnahme in „S“ importiert: A · 1 schon vorhanden · 1 NICHT kopiert, bitte noch nicht von der Karte löschen")
    }

    private final class Saved: @unchecked Sendable { var seqn = "" }

    // MARK: Ziel beim Ziehen

    func testImportTargets() throws {
        let sub = session.baseURL(.capture).appending(path: "Tag 1", directoryHint: .isDirectory)
        try fm.createDirectory(at: sub, withIntermediateDirectories: true)
        XCTAssertEqual(Session.enclosing(sub)?.root.lastPathComponent, "Voegel")
        XCTAssertNil(Session.enclosing(card))
        for f in [session.root, session.baseURL(.capture), session.baseURL(.videos)] {
            let t = session.importTarget(for: f)
            XCTAssertTrue(t.allowed); XCTAssertNil(t.into)
        }
        XCTAssertEqual(session.importTarget(for: sub).into, sub)
        XCTAssertEqual(session.importTarget(for: session.baseURL(.selects)).into?.lastPathComponent, session.baseURL(.selects).lastPathComponent)
        for r in [SessionFolderRole.output, .projects, .trash] { XCTAssertFalse(session.importTarget(for: session.baseURL(r)).allowed) }
    }
}
