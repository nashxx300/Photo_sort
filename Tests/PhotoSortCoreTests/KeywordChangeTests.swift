import ImageIO
import XCTest
@testable import PhotoSortCore

/// Schlüsselwörter ändern, ohne dass Bewertungen oder andere Schlüsselwörter verloren gehen.
final class KeywordChangeTests: XCTestCase {
    private var dir: URL!

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("KeywordChangeTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    private func photo(_ name: String) throws -> URL {
        let u = dir.appendingPathComponent(name)
        try Data("raw".utf8).write(to: u)
        return u
    }

    private func rating(_ u: URL) throws -> Rating { Library.rating(for: try XCTUnwrap(PhotoInfo.stub(u))) }
    private func keywords(_ u: URL) -> [String] { XMPSidecar.value(.keywords, in: Library.sidecarURL(for: u)) }

    /// Die Sterne stehen nur in Capture Ones eigener Datei. Ein neues Sidecar ist jünger und überstimmte sie mit „0“.
    func testKeywordKeepsCaptureOneRating() throws {
        let raw = try photo("A.NEF"), dirC1 = dir.appendingPathComponent("CaptureOne/Settings160")
        try FileManager.default.createDirectory(at: dirC1, withIntermediateDirectories: true)
        let cos = dirC1.appendingPathComponent("A.NEF.cos")
        try Data(#"<E K="Basic_Rating" V="4"/><E K="Color_Tag_Index" V="4"/>"#.utf8).write(to: cos)
        XCTAssertEqual(try rating(raw), Rating(stars: 4, label: "Grün"))
        try Library.changeKeywords(adding: "Reise, Meer", for: raw)
        XCTAssertEqual(keywords(raw), ["Reise", "Meer"])
        XCTAssertEqual(try rating(raw), Rating(stars: 4, label: "Grün"))
    }

    /// Dasselbe mit DxO: Seine Sterne sind neuer als die im vorhandenen Sidecar.
    func testKeywordKeepsNewerDxORating() throws {
        let raw = try photo("D.NEF"), sidecar = Library.sidecarURL(for: raw)
        try Library.setRating(Rating(stars: 2), for: raw)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -600)], ofItemAtPath: sidecar.path)
        try Data("Sidecar = {\nItems = {\n{\nRating = 5,\n}\n}\n}".utf8).write(to: Library.dopURL(for: raw))
        XCTAssertEqual(try rating(raw).stars, 5)
        try Library.changeKeywords(adding: "Reise", for: raw)
        XCTAssertEqual(try rating(raw).stars, 5)
    }

    func testRemovingKeepsOthersWithComma() throws {
        let raw = try photo("K.NEF")
        try XMPSidecar.update(Library.sidecarURL(for: raw)) { XMPSidecar.set($0, "dc:subject", .bag, ["Wien, Österreich", "Reise"]) }
        try Library.changeKeywords(removing: ["Reise"], for: raw)
        XCTAssertEqual(keywords(raw), ["Wien, Österreich"])
    }

    /// Das letzte Schlüsselwort geht weg, das Sidecar bleibt lesbar und lässt sich weiter ändern.
    func testRemovingLastKeyword() throws {
        let raw = try photo("L.NEF")
        try Library.changeKeywords(adding: "Reise", for: raw)
        try Library.changeKeywords(removing: ["Reise"], for: raw)
        XCTAssertEqual(keywords(raw), [])
        try Library.setRating(Rating(stars: 3), for: raw)
        XCTAssertEqual(try rating(raw).stars, 3)
    }

    /// Leere Sidecars früherer Fassungen nehmen wieder Sterne an; beschädigte und gefüllte bleiben geschützt.
    func testEmptySidecarIsWritableAgain() throws {
        func xmp(_ inner: String) -> Data {
            Data(#"<x:xmpmeta xmlns:x="adobe:ns:meta/"><rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\#(inner)</rdf:RDF></x:xmpmeta>"#.utf8)
        }
        let empty = try photo("E.NEF"), odd = try photo("O.NEF"), broken = try photo("B.NEF")
        try xmp(#"<rdf:Description rdf:about=""/>"#).write(to: Library.sidecarURL(for: empty))
        try Library.setRating(Rating(stars: 3), for: empty)
        XCTAssertEqual(try rating(empty).stars, 3)
        try xmp(#"<rdf:Description rdf:about="" fremd="Text"/>"#).write(to: Library.sidecarURL(for: odd))
        XCTAssertThrowsError(try Library.setRating(Rating(stars: 3), for: odd))
        try Data("<x:xmpmeta".utf8).write(to: Library.sidecarURL(for: broken))
        XCTAssertThrowsError(try Library.setRating(Rating(stars: 3), for: broken))
    }

    func testNothingToChangeWritesNothing() throws {
        let raw = try photo("N.NEF")
        try Library.changeKeywords(removing: ["Reise"], for: raw)
        XCTAssertFalse(FileManager.default.fileExists(atPath: Library.sidecarURL(for: raw).path))
    }

    func testSourceFolders() {
        let c = VirtualCollection(name: "x", items: ["/a/b/1.jpg", "/a/b/2.jpg", "/a/ü c/3.jpg", "/4.jpg"])
        XCTAssertEqual(c.sourceFolders.map(\.path), ["/a/b", "/a/ü c", "/"])
    }
}
