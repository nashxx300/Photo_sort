import XCTest
@testable import PhotoSortCore

final class CardMetadataCacheTests: XCTestCase {
    private var dir: URL!
    private var file: URL { dir.appendingPathComponent("DSC_0001.NEF") }
    private var store: URL { dir.appendingPathComponent("cache.plist") }

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("card-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data(count: 10).write(to: file)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    private func info(camera: String = "A") -> PhotoInfo {
        var i = Library.placeholder(for: file)
        i.camera = camera
        i.date = Date(timeIntervalSince1970: 1_000)
        return i
    }

    func testKnownPhotoIsBackAfterReopening() {
        let c = CardMetadataCache(url: store)
        XCTAssertNil(c.lookup(file))
        c.store([info()])
        c.save()
        XCTAssertEqual(CardMetadataCache(url: store).lookup(file), info())
    }

    /// Die Kamera vergibt denselben Namen für ein neues Foto.
    func testReusedNameIsNotMistaken() throws {
        let c = CardMetadataCache(url: store)
        c.store([info()])
        let modified = try XCTUnwrap(FileManager.default.attributesOfItem(atPath: file.path)[.modificationDate] as? Date)
        try Data(count: 11).write(to: file)
        try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: file.path)
        XCTAssertNil(c.lookup(file), "andere Größe")
        try Data(count: 10).write(to: file)
        try FileManager.default.setAttributes([.modificationDate: modified.addingTimeInterval(2)], ofItemAtPath: file.path)
        XCTAssertNil(c.lookup(file), "anderes Datum")
    }

    func testOldEntriesAreForgotten() {
        let c = CardMetadataCache(url: store), now = Date()
        c.store([info()], now: now)
        c.save(now: now.addingTimeInterval(CardMetadataCache.maxAge + 1))
        XCTAssertNil(CardMetadataCache(url: store).lookup(file))
    }
}
