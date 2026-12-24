import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import PhotoSortCore
@testable import PhotoSortUI

/// Verschieben, Umbenennen und Rückgängig mit echten Dateien in einem temporären Ordner.
@MainActor
final class MoveUndoTests: XCTestCase {
    private var dir: URL!
    private var a: URL { dir.appending(path: "A", directoryHint: .isDirectory) }
    private var b: URL { dir.appending(path: "B", directoryHint: .isDirectory) }

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appending(path: "ps-undo-\(UUID().uuidString)", directoryHint: .isDirectory)
        for d in [a, b, dir.appending(path: "store")] { try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true) }
    }

    override func tearDown() {
        BrowserModel.persistQueue.sync {}
        try? FileManager.default.removeItem(at: dir)
    }

    private func model() -> BrowserModel {
        BrowserModel(initialFolder: nil, embedding: nil, storeDirectory: dir.appending(path: "store"))
    }

    private func photo(_ name: String, in folder: URL) throws -> URL {
        let u = folder.appending(path: name)
        let ctx = try XCTUnwrap(CGContext(data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 0,
                                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        let dst = try XCTUnwrap(CGImageDestinationCreateWithURL(u as CFURL, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(dst, try XCTUnwrap(ctx.makeImage()), nil)
        XCTAssertTrue(CGImageDestinationFinalize(dst))
        return u.standardizedFileURL
    }

    private func wait(_ what: String, _ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() { try? await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(condition(), what)
    }

    private var edited: QuickDevelopSettings {
        var s = QuickDevelopSettings()
        s.exposure = 1
        return s
    }

    func testUndoOfMoveKeepsCollectionAndDevelopment() async throws {
        let m = model(), old = try photo("1.jpg", in: a), new = b.appending(path: "1.jpg").standardizedFileURL
        let c = m.createCollection(named: "Buch")
        m.addPhotos([old], toCollection: c.id)
        m.setDevelop(edited, for: [old])
        func items() -> [String]? { m.collectionStore.collection(id: c.id)?.items }

        await m.files.movePhotos([old], to: b, copy: false)
        XCTAssertEqual(items(), [new.path])
        XCTAssertTrue(m.developStore.hasAdjustments(for: new))
        m.undo()
        await wait("Sammlung zeigt wieder auf den alten Ort") { items() == [old.path] }
        XCTAssertTrue(FileManager.default.fileExists(atPath: old.path))
        XCTAssertTrue(m.developStore.hasAdjustments(for: old))
        m.redo()
        await wait("Wiederholen führt die Sammlung nach") { items() == [new.path] }
        XCTAssertTrue(m.developStore.hasAdjustments(for: new))
    }

    func testUndoOfRenameKeepsCollectionAndDevelopment() async throws {
        let m = model(), old = try photo("1.jpg", in: a), new = a.appending(path: "Neu.jpg").standardizedFileURL
        let c = m.createCollection(named: "Buch")
        m.addPhotos([old], toCollection: c.id)
        m.setDevelop(edited, for: [old])
        m.renamePhotoTarget = old
        m.renamePhotoInput = "Neu"
        await m.files.performRenamePhoto()
        XCTAssertEqual(m.collectionStore.collection(id: c.id)?.items, [new.path])
        XCTAssertTrue(m.developStore.hasAdjustments(for: new))
        m.undo()
        await wait("Sammlung kennt wieder den alten Namen") { m.collectionStore.collection(id: c.id)?.items == [old.path] }
        XCTAssertTrue(m.developStore.hasAdjustments(for: old))
    }

    func testUndoOfFolderMoveKeepsCollectionAndDevelopment() async throws {
        let m = model(), old = try photo("1.jpg", in: a)
        let new = b.appending(path: "A/1.jpg").standardizedFileURL
        let c = m.createCollection(named: "Buch")
        m.addPhotos([old], toCollection: c.id)
        m.setDevelop(edited, for: [old])
        _ = await m.files.moveFolderWithActivity(a, to: b)
        XCTAssertEqual(m.collectionStore.collection(id: c.id)?.items, [new.path])
        XCTAssertTrue(m.developStore.hasAdjustments(for: new))
        m.undo()
        await wait("Sammlung zeigt wieder in den alten Ordner") { m.collectionStore.collection(id: c.id)?.items == [old.path] }
        XCTAssertTrue(m.developStore.hasAdjustments(for: old))
    }

    func testVariantLinkFollowsMoveAndUndo() async throws {
        let m = model(), original = try photo("1.jpg", in: a), variant = try photo("1_DxO.jpg", in: a)
        let new = b.appending(path: "1.jpg").standardizedFileURL
        var store = EditVariantStore()
        store.links[variant.path] = .init(original: original.path, editor: .dxo, added: Date(timeIntervalSince1970: 0))
        m.editVariants = store
        await m.files.movePhotos([original], to: b, copy: false)
        XCTAssertEqual(m.editVariants.original(of: variant)?.path, new.path)
        m.undo()
        await wait("Variante gehört wieder zum Original") { m.editVariants.original(of: variant)?.path == original.path }
    }

    /// Wer während des Ladens ein Foto wegräumt oder bewertet, darf die Aufnahmedaten der übrigen und seine Sterne nicht verlieren.
    func testLoadingSurvivesRemovalAndRating() async throws {
        let m = model()
        let urls = try (1...3).map { try photo("\($0).jpg", in: a) }
        let stubs = Library.fastStubs(for: urls)
        m.activeSource = .folder(a)
        m.photos = stubs
        m.ratings.writeRatings = { _ in }
        m.removePhotosFromCurrentView([urls[0]])
        m.ratings.setStars(4, for: [urls[1]], allowAutoAdvance: false)
        await m.enrichInBackground(stubs: stubs, source: .folder(a), onCard: false)
        XCTAssertEqual(m.photos.map(\.url), Array(urls.dropFirst()))
        XCTAssertEqual(m.photos.map(\.width), [8, 8])
        XCTAssertEqual(m.ratingsByURL[urls[1]]?.stars, 4)
    }

    /// Das Schreiben vieler Bewertungen (langsames Netzlaufwerk) darf das Fenster nicht blockieren.
    func testReloadDoesNotWaitForRatings() {
        let m = model(), gate = DispatchSemaphore(value: 0)
        BrowserModel.persistQueue.async { _ = gate.wait(timeout: .now() + 1.5) }
        let start = Date()
        m.reloadSharedStores()
        gate.signal()
        XCTAssertLessThan(Date().timeIntervalSince(start), 0.5)
    }

    func testRedoIntoSessionTrashLeavesCollectionAlone() async throws {
        let m = model()
        let s = try Session.create(name: "S", in: dir)
        m.session = s
        let old = try photo("1.jpg", in: s.url(.capture))
        let c = m.createCollection(named: "Buch")
        m.addPhotos([old], toCollection: c.id)
        await m.files.trashPhotos([old], preferSessionTrash: true)
        let fm = FileManager.default
        XCTAssertFalse(fm.fileExists(atPath: old.path))
        m.undo()
        await wait("zurück aus dem Papierkorb") { fm.fileExists(atPath: old.path) && m.status.contains("zurückverschoben") }
        m.status = ""
        m.redo()
        await wait("wieder im Papierkorb") { !fm.fileExists(atPath: old.path) && m.status.contains("zurückverschoben") }
        XCTAssertEqual(m.collectionStore.collection(id: c.id)?.items, [old.path])
    }

    /// Fenster während einer laufenden Kopie geschlossen: Die Arbeit läuft zu Ende, ohne abzustürzen.
    func testClosingWindowDuringWorkDoesNotCrash() async throws {
        var m: BrowserModel? = model()
        weak let gone = m
        let old = try photo("1.jpg", in: a), target = b
        let files = m!.files!, photobook = m!.photobook!
        photobook.loadSuggestedFolders()
        let work = Task { await files.movePhotos([old], to: target, copy: true) }
        await Task.yield()
        m = nil
        await work.value
        XCTAssertTrue(FileManager.default.fileExists(atPath: b.appending(path: "1.jpg").path))
        await wait("Danach wird das Fenstermodell frei") { gone == nil }
    }

    /// Bekommt ein anderes Foto den Namen eines weggelegten, darf das Raster nicht das alte Bild zeigen.
    func testReusedNameShowsNewPicture() async throws {
        let m = model(), first = try photo("1.jpg", in: a), second = try photo("2.jpg", in: a)
        let shown = await ThumbnailCache.shared.load(first, size: 400)
        XCTAssertNotNil(shown)
        await m.files.movePhotos([first], to: b, copy: false)
        m.renamePhotoTarget = second
        m.renamePhotoInput = "1"
        await m.files.performRenamePhoto()
        XCTAssertTrue(FileManager.default.fileExists(atPath: first.path))
        XCTAssertNil(ThumbnailCache.shared.cached(first, size: 400), "Bild des früheren Fotos mit diesem Namen")
    }

    func testReusedNameAfterTrashAndFolderRename() async throws {
        let m = model(), one = try photo("1.jpg", in: a), two = try photo("2.jpg", in: a)
        for u in [one, two] { _ = await ThumbnailCache.shared.load(u, size: 400) }
        m.session = try Session.create(name: "S", in: dir)
        await m.files.trashPhotos([one], preferSessionTrash: true)
        XCTAssertNil(ThumbnailCache.shared.cached(one, size: 400))
        XCTAssertNotNil(ThumbnailCache.shared.cached(two, size: 400), "Unbeteiligte bleiben im Speicher")
        _ = await m.files.renameFolder(a, to: "C")
        XCTAssertNil(ThumbnailCache.shared.cached(two, size: 400))
    }
}
