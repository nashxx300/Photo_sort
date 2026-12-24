import XCTest
@testable import PhotoSortCore

/// RAW und JPEG derselben Aufnahme teilen sich `NAME.xmp`. Wird nur eine der beiden Dateien bewegt, braucht es die andere noch.
final class SharedSidecarTests: XCTestCase {
    private var dir: URL!
    private var raw: URL { dir.appending(path: "A/1.NEF").standardizedFileURL }
    private var jpg: URL { dir.appending(path: "A/1.JPG").standardizedFileURL }
    private var target: URL { dir.appending(path: "B", directoryHint: .isDirectory) }
    private let fm = FileManager.default

    override func setUpWithError() throws {
        dir = fm.temporaryDirectory.appending(path: "ps-paar-\(UUID().uuidString)", directoryHint: .isDirectory)
        for d in ["A", "B"] { try fm.createDirectory(at: dir.appending(path: d), withIntermediateDirectories: true) }
        try Data("raw".utf8).write(to: raw)
        try Data("jpg".utf8).write(to: jpg)
        try Library.setRating(Rating(stars: 4, label: "Rot"), for: raw)
    }

    override func tearDown() { try? fm.removeItem(at: dir) }

    private func stars(_ u: URL) -> Int { Library.rating(for: Library.placeholder(for: u)).stars }
    private func names(_ folder: String) -> [String] { ((try? fm.contentsOfDirectory(atPath: dir.appending(path: folder).path)) ?? []).sorted() }

    func testMovingOneOfThePairKeepsStarsOfBoth() throws {
        var none: Session?
        let moved = try PhotoFileOperations.movePhotos([jpg], to: target, session: &none)
        XCTAssertEqual(stars(raw), 4)
        XCTAssertEqual(stars(try XCTUnwrap(moved[jpg])), 4)
        // Zurück: keine verwaiste zweite Begleitdatei.
        _ = try PhotoFileOperations.movePhotos(Array(moved.values), to: jpg.deletingLastPathComponent(), session: &none)
        XCTAssertEqual(names("A"), ["1.JPG", "1.NEF", "1.xmp"])
        XCTAssertEqual(names("B"), [])
    }

    func testMovingThePairTakesTheSidecarAlong() throws {
        var none: Session?
        _ = try PhotoFileOperations.movePhotos([raw, jpg], to: target, session: &none)
        XCTAssertEqual(names("A"), [])
        XCTAssertEqual(names("B"), ["1.JPG", "1.NEF", "1.xmp"])
    }

    func testSessionTrashOfOneKeepsStarsOfTheOther() throws {
        var s: Session? = try Session.create(name: "S", in: dir)
        let folder = s!.url(.capture)
        for u in [raw, jpg, Library.sidecarURL(for: raw)] {
            try fm.moveItem(at: u, to: folder.appending(path: u.lastPathComponent))
        }
        let r = folder.appending(path: "1.NEF").standardizedFileURL, j = folder.appending(path: "1.JPG").standardizedFileURL
        let moved = try PhotoFileOperations.trashPhotos([j], session: &s)
        XCTAssertEqual(stars(r), 4)
        _ = try s!.restore(Array(moved.values))
        XCTAssertEqual(stars(r), 4)
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".xmp") }, ["1.xmp"])
    }

    func testRenamingOneKeepsStarsOfBoth() throws {
        var none: Session?
        let new = try PhotoFileOperations.renamePhoto(jpg, to: "2", session: &none)
        XCTAssertEqual(stars(raw), 4)
        XCTAssertEqual(stars(new), 4)
    }

    /// Hat sich die Bewertung inzwischen geändert, geht keine der beiden Fassungen verloren.
    func testDifferentSidecarIsNeverDiscarded() throws {
        var none: Session?
        let moved = try PhotoFileOperations.movePhotos([jpg], to: target, session: &none)
        try Library.setRating(Rating(stars: 1), for: raw)
        _ = try PhotoFileOperations.movePhotos(Array(moved.values), to: jpg.deletingLastPathComponent(), session: &none)
        XCTAssertEqual(stars(raw), 1)
        XCTAssertEqual(names("A").filter { $0.hasSuffix(".xmp") }.count, 2)
    }

    func testCopyingThePairMakesOneSidecar() throws {
        _ = try PhotoFileOperations.copyPhotos([raw, jpg], to: target)
        XCTAssertEqual(names("B"), ["1.JPG", "1.NEF", "1.xmp"])
        XCTAssertEqual(names("A"), ["1.JPG", "1.NEF", "1.xmp"])
    }

    func testPhotoLabSettingsMoveAlong() throws {
        try Data("dop".utf8).write(to: Library.dopURL(for: raw))
        var none: Session?
        _ = try PhotoFileOperations.movePhotos([raw], to: target, session: &none)
        XCTAssertEqual(names("B"), ["1.NEF", "1.NEF.dop", "1.xmp"])
        XCTAssertEqual(names("A"), ["1.JPG", "1.xmp"])
    }

    func testVariantsFollowFolder() {
        var s = EditVariantStore()
        s.links["/a/x/1_DxO.jpg"] = .init(original: "/a/x/1.NEF", editor: .dxo, added: .distantPast)
        s.links["/a/xy/2_DxO.jpg"] = .init(original: "/a/xy/2.NEF", editor: .dxo, added: .distantPast)
        s.remapFolder(from: URL(filePath: "/a/x"), to: URL(filePath: "/b/z"))
        XCTAssertEqual(s.links["/b/z/1_DxO.jpg"]?.original, "/b/z/1.NEF")
        XCTAssertEqual(s.links["/a/xy/2_DxO.jpg"]?.original, "/a/xy/2.NEF")
    }

    /// Zwei Kartenordner mit gleichem Namen in anderer Schreibweise, und `_2` ist im Ziel schon vergeben.
    func testImportFindsFreeNames() throws {
        let card = dir.appending(path: "Karte")
        var files: [URL] = []
        for (folder, name) in [("100", "IMG_1.JPG"), ("101", "img_1.jpg")] {
            let u = card.appending(path: "\(folder)/\(name)")
            try fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data("Foto \(folder)".utf8).write(to: u)
            files.append(u)
        }
        let session = try Session.create(name: "S", in: dir)
        try Data("anderes".utf8).write(to: target.appending(path: "IMG_1_2.JPG"))
        var o = SessionImport.Options()
        o.name = "{original}"
        o.folder = ""
        o.skipExisting = false
        let plan = SessionImport.plan(files: files, session: session, options: o, into: target)
        XCTAssertEqual(try plan.run().count, 2)
        XCTAssertEqual(names("B").filter { $0.lowercased().hasSuffix(".jpg") }.count, 3)
    }
}
