import CoreImage
import XCTest
@testable import PhotoSortCore
@testable import PhotoSortUI

/// Umbenannte Quellordner im Fotobuch und Fotos, die ein anderes Programm überschreibt; mit echten Dateien.
@MainActor
final class FollowChangesTests: XCTestCase {
    private var dir: URL!
    private var a: URL { dir.appending(path: "A", directoryHint: .isDirectory) }
    private var c: URL { dir.appending(path: "C", directoryHint: .isDirectory) }

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appending(path: "ps-follow-\(UUID().uuidString)", directoryHint: .isDirectory).standardizedFileURL
        for d in ["A/Tag1", "A/Tag2", "store"] {
            try FileManager.default.createDirectory(at: dir.appending(path: d), withIntermediateDirectories: true)
        }
        try write(.red, to: a.appending(path: "Tag1/1.jpg"))
        try write(.red, to: a.appending(path: "Tag2/2.jpg"))
    }

    override func tearDown() {
        BrowserModel.persistQueue.sync {}
        try? FileManager.default.removeItem(at: dir)
    }

    private func write(_ color: CIColor, to url: URL, size: Int = 64) throws {
        try CIContext().writeJPEGRepresentation(of: CIImage(color: color).cropped(to: CGRect(x: 0, y: 0, width: size, height: size)), to: url,
                                                colorSpace: XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)))
    }

    private func model() -> BrowserModel {
        let b = BrowserModel(initialFolder: nil, embedding: nil, storeDirectory: dir.appending(path: "store"))
        b.photobook.assistantPreference = .memory(false)
        b.photobook.analyzer = { urls, _, _, _ in
            urls.map { PhotoCurationRecord(url: $0, date: .now, camera: "Canon", isRAW: false, userStars: 3,
                                           metrics: PhotoAnalysisMetrics(aestheticScore: 0.5)) }
        }
        return b
    }

    /// Neues Projekt mit Quelle A und offenem Vorschlag.
    private func proposal(_ b: BrowserModel, excluding: [String] = []) async {
        let m = b.photobook!
        m.startNewProject()
        m.projectName = "Rom"
        m.setSources([a])
        m.setExcludedFolders(excluding.map { a.appending(path: $0, directoryHint: .isDirectory) })
        m.analyze()
        await m.waitForWork()
    }

    private func paths(_ m: PhotobookModel) -> Set<String> { Set(m.tiers.values.joined().map(\.path)) }
    private func files(_ folder: URL) -> Set<String> { [folder.path + "/Tag1/1.jpg", folder.path + "/Tag2/2.jpg"] }

    // MARK: Quellordner

    func testSavedPhotobookFollowsRenamedSourceFolder() async throws {
        let b = model(), m = b.photobook!
        await proposal(b)
        m.commitCollections()
        XCTAssertEqual(paths(m), files(a))

        _ = await b.files.renameFolder(a, to: "C")
        await m.waitForWork()
        XCTAssertEqual(m.folders.map(\.path), [c.path])
        XCTAssertEqual(b.collectionStore.settings(forGroup: "Rom")?.folders, [c.path])
        XCTAssertEqual(paths(m), files(c))
        XCTAssertTrue(m.canRedistributeWithoutAnalysis, "Fotos sind dieselben")
        XCTAssertEqual(Set(m.dayKeys.keys.map(\.path)), files(c))

        m.closeProject()
        m.openProject("Rom")
        await m.waitForWork()
        XCTAssertEqual(Set(m.records.map(\.url.path)), files(c))

        b.undo()
        for _ in 0..<200 where m.folders.map(\.path) != [a.path] { try? await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(m.folders.map(\.path), [a.path])
        XCTAssertEqual(b.collectionStore.settings(forGroup: "Rom")?.folders, [a.path])
        XCTAssertEqual(paths(m), files(a))
    }

    func testOpenProposalFollowsRenames() async throws {
        let b = model(), m = b.photobook!
        await proposal(b, excluding: ["Tag2"])
        let one = a.appending(path: "Tag1/1.jpg")
        XCTAssertEqual(paths(m), [one.path])
        m.setTheme(.landscape, for: [one])
        _ = await b.files.renameFolder(a, to: "C")
        XCTAssertEqual(m.projectSources.excluded, [c.path + "/Tag2"])
        b.renamePhotoTarget = c.appending(path: "Tag1/1.jpg")
        b.renamePhotoInput = "neu"
        await b.files.performRenamePhoto()
        let new = c.path + "/Tag1/neu.jpg"
        XCTAssertEqual(paths(m), [new])
        m.commitCollections()
        XCTAssertEqual(b.collectionStore.collections(inGroup: "Rom").flatMap(\.items), [new])
        XCTAssertEqual(b.collectionStore.settings(forGroup: "Rom")?.themeOverrides, [new: .landscape])
    }

    func testRenameDuringAnalysisStartsOver() async throws {
        let b = model(), m = b.photobook!, inner = m.analyzer
        m.analyzer = { urls, f, p, progress in
            try? await Task.sleep(for: .milliseconds(150))
            return await inner(urls, f, p, progress)
        }
        m.startNewProject()
        m.setSources([a])
        m.analyze()
        _ = await b.files.renameFolder(a, to: "C")
        XCTAssertTrue(m.isAnalyzing)
        await m.waitForWork()
        XCTAssertEqual(paths(m), files(c))
    }

    func testFolderRenamedElsewhereKeepsProjectComplete() async throws {
        let b = model(), m = b.photobook!
        await proposal(b)
        m.commitCollections()
        m.closeProject()
        try FileManager.default.moveItem(at: a, to: c)
        m.openProject("Rom")
        await m.waitForWork()
        m.redistribute()
        await m.waitForWork()
        XCTAssertNil(m.pendingTiers, "kein Vorschlag, dem die Fotos fehlen")
        XCTAssertEqual(paths(m), files(a))
        XCTAssertTrue(b.status.contains("„A“"), b.status)
        m.setSources([c])
        m.redistribute()
        await m.waitForWork()
        XCTAssertEqual(paths(m), files(c))
    }

    func testNewCalendarFollowsRenamedSourceFolder() async throws {
        let b = model(), m = b.photobook!
        m.startNewCalendar()
        m.setSources([a])
        _ = await b.files.renameFolder(a, to: "C")
        XCTAssertEqual(m.calendarDraft.sources.map(\.url.path), [c.path])
    }

    // MARK: Überschriebene Fotos

    private func isBlue(_ image: CGImage?) throws -> Bool {
        var px = [UInt8](repeating: 0, count: 4)
        let ctx = try XCTUnwrap(CGContext(data: &px, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.draw(try XCTUnwrap(image), in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return px[2] > px[0]
    }

    private func check(_ cache: ThumbnailCache) async {
        await withCheckedContinuation { done in cache.checkForChanges { done.resume() } }
    }

    func testOverwrittenPhotoShowsNewPicture() async throws {
        let cache = ThumbnailCache(), one = a.appending(path: "Tag1/1.jpg"), two = a.appending(path: "Tag2/2.jpg")
        await check(cache)   // beim Programmstart ist noch nichts geladen
        for u in [one, two] {
            for size in [400, 1600] {
                let image = await cache.load(u, size: size)
                XCTAssertFalse(try isBlue(image))
            }
        }
        let before = cache.version(of: one), other = cache.version(of: two), revision = ImageRevision.shared.value
        try write(.blue, to: one, size: 80)
        await check(cache)
        XCTAssertNotEqual(cache.version(of: one), before)
        XCTAssertEqual(cache.version(of: two), other, "Unbeteiligte bleiben im Speicher")
        for size in [400, 1600] {
            let image = await cache.load(one, size: size)
            XCTAssertTrue(try isBlue(image))
        }
        for _ in 0..<100 where ImageRevision.shared.value == revision { try? await Task.sleep(for: .milliseconds(10)) }
        XCTAssertGreaterThan(ImageRevision.shared.value, revision)
    }

    /// Eine Größe wurde vor, die andere nach dem Überschreiben geladen.
    func testLoadingAnotherSizeNoticesChange() async throws {
        let cache = ThumbnailCache(), one = a.appending(path: "Tag1/1.jpg")
        _ = await cache.load(one, size: 400)
        try write(.blue, to: one, size: 80)
        let large = await cache.load(one, size: 1600), small = await cache.load(one, size: 400)
        XCTAssertTrue(try isBlue(large))
        XCTAssertTrue(try isBlue(small))
    }

    func testMissingFileKeepsPicture() async throws {
        let cache = ThumbnailCache(), one = a.appending(path: "Tag1/1.jpg")
        _ = await cache.load(one, size: 400)
        try FileManager.default.moveItem(at: a, to: c)
        await check(cache)
        XCTAssertNotNil(cache.cached(one, size: 400), "Laufwerk abgesteckt: Bild bleibt")
    }
}
