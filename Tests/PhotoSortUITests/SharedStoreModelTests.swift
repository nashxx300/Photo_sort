import XCTest
@testable import PhotoSortCore
@testable import PhotoSortUI

/// Zwei Modelle (zwei Fenster oder Programme) auf denselben Speicherdateien in einem temporären Ordner.
@MainActor
final class SharedStoreModelTests: XCTestCase {
    private var dir: URL!
    private var file: URL { dir.appending(path: "collections.json") }

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appending(path: "ps-modelle-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    private func model(embedded: Bool = false) -> BrowserModel {
        BrowserModel(initialFolder: nil, embedding: embedded ? BrowserEmbedding() : nil, storeDirectory: dir)
    }

    private func flush() { BrowserModel.persistQueue.sync {} }
    private func disk() -> VirtualCollectionStore { flush(); return VirtualCollectionStore.load(from: file) }
    private func url(_ name: String) -> URL { URL(filePath: "/tmp/ps/\(name)") }

    func testTwoModelsKeepEachOthersCollections() {
        let a = model(), b = model()
        let x = a.createCollection(named: "A")
        let y = b.createCollection(named: "B")
        XCTAssertEqual(Set(disk().collections.map(\.id)), [x.id, y.id])
        a.reloadSharedStores()
        b.reloadSharedStores()
        XCTAssertEqual(a.collectionStore, b.collectionStore)
        XCTAssertEqual(a.collectionStore.collections.count, 2)
    }

    func testNotificationBringsForeignChanges() async throws {
        let a = model(), b = model()
        _ = a.createCollection(named: "A")
        flush()
        for _ in 0..<100 where b.collectionStore.collections.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(b.collectionStore.collections.map(\.name), ["A"])
    }

    func testReloadWritesNothingAndKeepsSelection() throws {
        let a = model(), b = model()
        a.photos = ["1.jpg", "2.jpg"].map {
            PhotoInfo(url: self.url($0), date: nil, width: 1, height: 1, orientation: 1, camera: nil, lens: nil, focalLength: nil,
                      exposureTime: nil, fNumber: nil, iso: nil, exposureBias: nil, embeddedRating: nil)
        }
        a.selection.select(only: url("2.jpg"))
        _ = b.createCollection(named: "B")
        flush()
        let stamp = try FileManager.default.attributesOfItem(atPath: file.path)[.modificationDate] as? Date
        a.reloadSharedStores()
        a.reloadSharedStores()
        flush()
        XCTAssertEqual(try FileManager.default.attributesOfItem(atPath: file.path)[.modificationDate] as? Date, stamp)
        XCTAssertEqual(a.selection.selection, [url("2.jpg")])
        XCTAssertEqual(a.collectionStore.collections.count, 1)
    }

    func testUndoAndRedoKeepForeignChanges() {
        let a = model()
        let x = a.createCollection(named: "A")
        flush()
        let b = model()
        a.undoManager.removeAllActions()
        a.addPhotos([url("mine")], toCollection: x.id)
        flush()
        b.reloadSharedStores()
        b.addPhotos([url("theirs")], toCollection: x.id)
        _ = b.createCollection(named: "B")
        flush()
        a.reloadSharedStores()
        a.undo()
        XCTAssertEqual(disk().collection(id: x.id)?.items, [url("theirs").path])
        XCTAssertEqual(disk().collections.count, 2)
        a.redo()
        XCTAssertEqual(Set(disk().collection(id: x.id)!.items), [url("mine").path, url("theirs").path])
        XCTAssertEqual(disk().collections.count, 2)
    }

    /// Fremdes, das noch nicht übernommen ist, übersteht ⌘Z ebenso.
    func testUndoBeforeAdoptingKeepsForeignChanges() {
        let a = model()
        let x = a.createCollection(named: "A")
        flush()
        a.undoManager.removeAllActions()
        a.addPhotos([url("mine")], toCollection: x.id)
        flush()
        let b = model()
        b.addPhotos([url("theirs")], toCollection: x.id)
        flush()
        a.undo()
        XCTAssertEqual(disk().collection(id: x.id)?.items, [url("theirs").path])
    }

    func testEmbeddedNeverWritesDevelopSettings() {
        let a = model(embedded: true)
        var s = QuickDevelopSettings()
        s.exposure = 1
        a.setDevelop(s, for: [url("a.jpg")])
        flush()
        XCTAssertFalse(FileManager.default.fileExists(atPath: dir.appending(path: "quick_develop.json").path))
    }

    func testDevelopSettingsOfTwoModelsSurvive() {
        let a = model(), b = model()
        var s = QuickDevelopSettings()
        s.exposure = 1
        a.setDevelop(s, for: [url("a.jpg")])
        b.setDevelop(s, for: [url("b.jpg")])
        flush()
        XCTAssertEqual(QuickDevelopStore.load(from: dir.appending(path: "quick_develop.json")).adjustments.count, 2)
        a.reloadSharedStores()
        XCTAssertEqual(a.developStore.adjustments.count, 2)
    }
}
