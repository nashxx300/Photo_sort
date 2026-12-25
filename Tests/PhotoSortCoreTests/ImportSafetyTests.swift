import XCTest
@testable import PhotoSortCore

/// Import in eine Session, in der schon etwas liegt: Vergebene Sterne bleiben, und kein Foto gilt zu Unrecht als importiert.
final class ImportSafetyTests: XCTestCase {
    private var dir: URL!
    private var session: Session!
    private let fm = FileManager.default
    private var card: URL { dir.appending(path: "Karte") }

    override func setUpWithError() throws {
        dir = fm.temporaryDirectory.appending(path: "ps-import-\(UUID().uuidString)", directoryHint: .isDirectory).standardizedFileURL
        try fm.createDirectory(at: card, withIntermediateDirectories: true)
        session = try Session.create(name: "S", in: dir)
    }

    override func tearDown() { try? fm.removeItem(at: dir) }

    @discardableResult
    private func onCard(_ name: String, _ content: UInt8 = 1, modified: TimeInterval = 1_790_000_000) throws -> URL {
        let u = card.appending(path: name)
        try fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: content, count: 500_000).write(to: u)
        try fm.setAttributes([.modificationDate: Date(timeIntervalSince1970: modified)], ofItemAtPath: u.path)
        return u
    }

    private func options(_ change: (inout SessionImport.Options) -> Void = { _ in }) -> SessionImport.Options {
        var o = SessionImport.Options()
        change(&o)
        return o
    }

    private func copy(_ name: String) -> URL { session.url(.capture).appending(path: name) }
    private func stars(_ name: String) -> Int { PhotoInfo.stub(copy(name)).map { Library.rating(for: $0).stars } ?? -9 }

    // MARK: Sterne

    /// Zuerst nur die RAWs importiert und bewertet, später die JPEGs mit Metadaten dazu.
    func testLaterJPEGKeepsStarsOfRaw() throws {
        try onCard("A.NEF"); try onCard("A.JPG", 2)
        _ = try SessionImport.plan(source: card, session: session, options: options { $0.fileTypes = .raw }).run()
        try Library.setRating(Rating(stars: 5), for: copy("A.NEF"))
        let later = SessionImport.plan(source: card, session: session, options: options {
            $0.fileTypes = .nonRaw
            $0.metadata = [.event: "Madeira"]
            $0.ratingLookup = { _ in 0 }
        })
        XCTAssertEqual(try later.run().map(\.lastPathComponent), ["A.JPG"])
        XCTAssertEqual(stars("A.NEF"), 5)
        XCTAssertEqual(XMPSidecar.value(.event, in: Library.sidecarURL(for: copy("A.JPG"))), ["Madeira"])
    }

    /// Ein anderer Import bringt Sterne von der Kamera mit; die selbst vergebenen gelten weiter.
    func testCameraStarsDoNotReplaceOwn() throws {
        try onCard("A.NEF"); try onCard("A.JPG", 2)
        _ = try SessionImport.plan(source: card, session: session, options: options { $0.fileTypes = .raw }).run()
        try Library.setRating(Rating(stars: 5), for: copy("A.NEF"))
        _ = try SessionImport.plan(source: card, session: session, options: options { $0.fileTypes = .nonRaw; $0.ratingLookup = { _ in 2 } }).run()
        XCTAssertEqual(stars("A.NEF"), 5)
    }

    func testPairInOneImportKeepsStars() throws {
        for i in 0..<12 { try onCard("P\(i).NEF"); try onCard("P\(i).JPG", 2) }
        let p = SessionImport.plan(source: card, session: session, options: options {
            $0.metadata = [.event: "Madeira"]
            $0.ratingLookup = { $0.url.pathExtension == "NEF" ? 4 : 0 }
        })
        XCTAssertEqual(try p.run().count, 24)
        XCTAssertEqual((0..<12).map { stars("P\($0).NEF") }, Array(repeating: 4, count: 12))
    }

    /// Beim Sichten weggenommene Sterne gelten vor denen im Sidecar der Karte.
    func testRemovedStarsStayRemoved() throws {
        let a = try onCard("A.NEF")
        try Library.setRating(Rating(stars: 3), for: a)
        _ = try SessionImport.plan(source: card, session: session, options: options { $0.ratingLookup = { _ in 0 } }).run()
        XCTAssertEqual(stars("A.NEF"), 0)
    }

    // MARK: Schon importiert?

    /// Zweite Kamera oder übergelaufener Zähler: gleicher Name, gleiche Größe, anderes Foto.
    func testSameNameAndSizeIsNotSkipped() throws {
        try onCard("A.ARW", 1)
        _ = try SessionImport.plan(source: card, session: session, options: options()).run()
        try onCard("A.ARW", 9, modified: 1_790_500_000)
        let p = SessionImport.plan(source: card, session: session, options: options())
        XCTAssertEqual(p.toCopy, 1)
        XCTAssertEqual(try p.run().map(\.lastPathComponent), ["A_2.ARW"])
        XCTAssertEqual(try Data(contentsOf: copy("A.ARW")).first, 1)
        XCTAssertEqual(try Data(contentsOf: copy("A_2.ARW")).first, 9)
        XCTAssertEqual(SessionImport.plan(source: card, session: session, options: options()).toCopy, 0, "jetzt schon da")
    }

    /// Dasselbe Foto zählt auch dann als importiert, wenn die Kopie ein anderes Dateidatum hat.
    func testSamePhotoWithOtherFileDateIsSkipped() throws {
        try onCard("A.ARW", 1)
        _ = try SessionImport.plan(source: card, session: session, options: options()).run()
        try fm.setAttributes([.modificationDate: Date()], ofItemAtPath: copy("A.ARW").path)
        XCTAssertEqual(SessionImport.plan(source: card, session: session, options: options()).toCopy, 0)
    }

    // MARK: Protokoll

    /// Zwei Fenster importieren gleichzeitig: Beide Einträge bleiben.
    func testLogKeepsEntriesSavedMeanwhile() throws {
        let url = dir.appending(path: "Importe.json")
        var a = ImportLog(url: url, roots: []), b = ImportLog(url: url, roots: [])
        a.add(key: "A.NEF|1|10", target: dir.appending(path: "a.nef"))
        b.add(key: "B.NEF|2|20", target: dir.appending(path: "b.nef"))
        try a.save(); try b.save()
        XCTAssertEqual(Set(ImportLog(url: url, roots: []).entries.keys), ["A.NEF|1|10", "B.NEF|2|20"])
    }
}
