import CoreGraphics
import ImageIO
import SwiftUI
import UniformTypeIdentifiers
import Vision
import XCTest
@testable import PhotoSortCore
@testable import PhotoSortUI

private let dir = URL(filePath: "/tmp/photosort-test/serien", directoryHint: .isDirectory)

/// Aufnahme `name`, `t` Sekunden nach Beginn, mit `ev` Blendenstufen Abweichung.
private func shot(_ name: String, at t: Double, ev: Double = 0, folder: URL = dir) -> PhotoInfo {
    PhotoInfo(url: folder.appending(path: name, directoryHint: .notDirectory),
              date: Date(timeIntervalSinceReferenceDate: 700_000_000 + t), width: 6000, height: 4000, orientation: 1,
              camera: "K", lens: "L", focalLength: 20, exposureTime: pow(2, ev) / 100, fNumber: 8, iso: 100,
              exposureBias: nil, embeddedRating: nil)
}

/// Modell ohne echte Daten: leere Sammlungen und Varianten, nichts wird gesichert.
@MainActor
private func makeBrowser(_ embedding: BrowserEmbedding? = nil, initialFolder: URL? = nil) -> BrowserModel {
    let b = BrowserModel(initialFolder: initialFolder, embedding: embedding)
    b.persistCollections = { _ in }
    b.persistDevelop = { _ in }
    b.persistEditVariants = { _ in }
    b.persistGroupsBySeries = { _ in }
    b.ratings.writeRatings = { _ in }
    b.ratings.writeCardRatings = { _ in }
    b.loadSeriesSample = { _ in nil }
    b.collectionStore = VirtualCollectionStore()
    b.editVariants = EditVariantStore()
    b.developStore = QuickDevelopStore()
    return b
}

/// Von der Karte auf einen Ordner gezogen: Die Host-App importiert, und zwar die ganze Auswahl; verschoben wird nie.
@MainActor
final class CardDropTests: XCTestCase {
    func testDropFromCardAsksHostForWholeSelection() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "ps-drop-\(UUID().uuidString)", directoryHint: .isDirectory).standardizedFileURL
        let card = root.appending(path: "Karte", directoryHint: .isDirectory), target = root.appending(path: "Capture", directoryHint: .isDirectory)
        for d in [card, target] { try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true) }
        defer { try? FileManager.default.removeItem(at: root) }
        let photos = (1...3).map { shot("k\($0).nef", at: Double($0) * 900, folder: card) }
        for p in photos { try Data("x".utf8).write(to: p.url) }
        var asked: [([URL], URL)] = [], accepts = true
        var e = BrowserEmbedding()
        e.importFromCard = { asked.append(($0, $1)); return accepts }
        let b = makeBrowser(e)
        b.photos = photos
        b.cardRatings = CardRatings.forFolder(card)
        b.selection.selection = Set(photos.prefix(2).map(\.url))
        b.files.handleDrop(urls: [photos[0].url], onto: target, copy: false)
        for _ in 0..<200 where asked.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(asked.first.map { Set($0.0) }, Set(photos.prefix(2).map(\.url)))
        XCTAssertEqual(asked.first?.1, target)
        // Lehnt die Host-App ab, bleibt die Karte trotzdem unverändert.
        accepts = false
        b.files.handleDrop(urls: [photos[2].url], onto: target, copy: false)
        for _ in 0..<200 where b.status != "Die Karte bleibt beim Sichten unverändert" { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(b.status, "Die Karte bleibt beim Sichten unverändert")
        for p in photos { XCTAssertTrue(FileManager.default.fileExists(atPath: p.url.path)) }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: target.path), [])
    }
}

/// Eigenständige App: Von der Karte auf eine Session gezogen wird importiert, auf andere Ordner kopiert. Verschoben wird nie.
@MainActor
final class CardImportTests: XCTestCase {
    func testDropFromCardImportsIntoSession() async throws {
        setenv("LP_CARD_ANY", "1", 1)
        defer { unsetenv("LP_CARD_ANY") }
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appending(path: "ps-karte-\(UUID().uuidString)", directoryHint: .isDirectory).standardizedFileURL
        let card = root.appending(path: "Karte/DCIM", directoryHint: .isDirectory), plain = root.appending(path: "Ordner", directoryHint: .isDirectory)
        for d in [card, plain] { try fm.createDirectory(at: d, withIntermediateDirectories: true) }
        defer { try? fm.removeItem(at: root) }
        var s = try Session.create(name: "Wald", in: root)
        s.manifest.metadata = [.event: "Wald"]
        try s.save()
        let capture = s.url(.capture)
        try Data("alt".utf8).write(to: capture.appending(path: "Wald_0007.jpg"))
        let photos = (1...3).map { shot("k\($0).jpg", at: Double($0) * 900, folder: card) }
        for p in photos { try Data(p.fileName.utf8).write(to: p.url) }

        let b = makeBrowser()
        b.importStores.settings = { var i = IngestSettings(); i.rename = true; i.fileName = "{event}_{seqn}"; i.primary = root.path; return i }
        b.importStores.metadata = { MetadataTemplate() }
        b.importStores.log = { ImportLog(url: root.appending(path: "log.json"), roots: []) }
        b.importStores.save = { _ in }
        b.photos = photos
        b.cardRatings = CardRatings(id: "Test", directory: root)
        XCTAssertTrue(b.importsFromCard)
        func names(_ d: URL) -> [String] {
            ((try? fm.contentsOfDirectory(atPath: d.path)) ?? []).filter { $0.hasSuffix(".jpg") }.sorted()
        }
        b.selection.selection = Set(photos.prefix(2).map(\.url))
        b.files.handleDrop(urls: [photos[0].url], onto: capture, copy: false)
        for _ in 0..<300 where names(capture).count < 3 || b.isAddingFromCard { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(names(capture), ["Wald_0007.jpg", "Wald_0008.jpg", "Wald_0009.jpg"])
        XCTAssertEqual(b.status, "2 Aufnahmen in „Wald“ importiert: Wald_0008 … 0009")
        // Papierkorb der Session: nichts passiert.
        let refused = await b.importFromCard([photos[2].url], onto: s.url(.trash))
        XCTAssertTrue(refused)
        XCTAssertEqual(names(s.url(.trash)), [])
        // Keine Session: kopieren statt verschieben, auch ganze Ordner.
        b.files.handleDrop(urls: [photos[2].url], onto: plain, copy: false)
        for _ in 0..<300 where names(plain).isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(names(plain), ["k3.jpg"])
        b.files.handleDrop(urls: [card], onto: plain, copy: false)
        for _ in 0..<300 where names(plain.appending(path: "DCIM")).count < 3 { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertEqual(names(plain.appending(path: "DCIM")).count, 3)
        XCTAssertEqual(names(card), ["k1.jpg", "k2.jpg", "k3.jpg"])

        // Karte ausgeworfen: zurück zur Session.
        b.session = s
        b.folder = card
        try fm.removeItem(at: card)
        b.leaveMissingCard()
        XCTAssertEqual(b.activeSource, .folder(capture.standardizedFileURL))
    }

    func testOpenImportWithExactlyOnePhoto() {
        let b = makeBrowser()
        b.photos = shots
        b.selection.selection = Set(shots.prefix(3).map(\.url))
        b.openImport(only: [shots[4].url])
        XCTAssertEqual(b.workspace, .import)
        XCTAssertEqual(b.importContext.initialSelection, [shots[4].url])
        XCTAssertTrue(b.importContext.preferOnlySelection)
    }
}

/// Belichtungsreihe (a1–a3), zwei Einzelbilder, Fokusreihe (d1, d2); absichtlich ungeordnet, Namen gegen die Zeit.
private let shots = [
    shot("z_a1.nef", at: 0), shot("y_a2.nef", at: 1, ev: -2), shot("x_a3.nef", at: 2, ev: 2),
    shot("w_b.nef", at: 500), shot("v_c.nef", at: 1000),
    shot("u_d1.nef", at: 2000), shot("t_d2.nef", at: 2001),
]

private func names(_ urls: [URL]) -> [String] { urls.map { $0.deletingPathExtension().lastPathComponent } }

/// Zwei sehr verschiedene Bilder: Streifen oder farbige Kreise.
private func motif(_ n: Int) -> CGImage {
    let c = CGContext(data: nil, width: 360, height: 240, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(red: n == 0 ? 0.1 : 0.9, green: n == 0 ? 0.3 : 0.9, blue: n == 0 ? 0.7 : 0.85, alpha: 1))
    c.fill(CGRect(x: 0, y: 0, width: 360, height: 240))
    for i in 0..<9 {
        if n == 0 {
            c.setFillColor(CGColor(red: 0.95, green: 0.9, blue: 0.2, alpha: 1))
            c.fill(CGRect(x: i * 40 + 5, y: 0, width: 14, height: 240))
        } else {
            c.setFillColor(CGColor(red: 0.7, green: 0.1, blue: 0.1, alpha: 1))
            c.fillEllipse(in: CGRect(x: (i % 3) * 120 + 20, y: (i / 3) * 80 + 8, width: 70, height: 60))
        }
    }
    return c.makeImage()!
}

private func write(_ image: CGImage, to url: URL) throws {
    let d = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(d, image, nil)
    XCTAssertTrue(CGImageDestinationFinalize(d))
}

@MainActor
final class SeriesGridTests: XCTestCase {
    private func loaded(_ b: BrowserModel, _ photos: [PhotoInfo] = shots) -> BrowserModel {
        b.applyLoaded(scanned: photos.reversed(), ratings: [:], imported: [])
        return b
    }

    private func sections(_ b: BrowserModel) -> [[String]] { b.series.map { names($0.photos.map(\.url)) } }

    func testDefaultOffStandaloneOnEmbeddedAndSaved() {
        XCTAssertFalse(BrowserModel().groupsBySeries)
        XCTAssertTrue(BrowserModel(embedding: BrowserEmbedding()).groupsBySeries)
        let b = makeBrowser()
        var saved: [Bool] = []
        b.persistGroupsBySeries = { saved.append($0) }
        b.groupsBySeries = true
        b.groupsBySeries = false
        XCTAssertEqual(saved, [true, false])
    }

    func testStandaloneWithoutGroupingHasNoSeriesAndKeepsSortOrder() {
        let b = makeBrowser()
        b.filter.sortOrder = .name
        _ = loaded(b)
        XCTAssertTrue(b.series.isEmpty)
        XCTAssertEqual(names(b.selection.order), ["t_d2", "u_d1", "v_c", "w_b", "x_a3", "y_a2", "z_a1"])
    }

    func testSectionsMergeSinglesAndOrderFollowsThem() {
        let b = makeBrowser()
        b.filter.sortOrder = .name
        b.groupsBySeries = true
        _ = loaded(b)
        XCTAssertEqual(sections(b), [["z_a1", "y_a2", "x_a3"], ["w_b", "v_c"], ["u_d1", "t_d2"]])
        XCTAssertEqual(b.series.map(\.kind), [.exposure, .single, .focus])
        XCTAssertEqual(b.visiblePhotos.map(\.url), b.series.flatMap { $0.photos.map(\.url) })
        XCTAssertEqual(b.selection.order, b.visiblePhotos.map(\.url))
        XCTAssertEqual(b.visibleIDs, b.selection.order.map(\.path))
        XCTAssertEqual(b.selection.focus, shots[0].url, "erste Aufnahme des ersten Abschnitts")
        // Rollen nur in echten Serien.
        XCTAssertEqual(b.seriesRoles.count, 5)
        XCTAssertEqual(b.seriesRoles[shots[5].url.path], .base)
        XCTAssertNil(b.seriesRoles[shots[3].url.path])
        b.groupsBySeries = false
        XCTAssertTrue(b.series.isEmpty)
        XCTAssertTrue(b.seriesRoles.isEmpty)
        XCTAssertEqual(names(b.selection.order).first, "t_d2")
    }

    func testEmbeddedKeepsSeriesWithoutGrouping() {
        let b = makeBrowser(BrowserEmbedding())
        b.filter.sortOrder = .name
        b.groupsBySeries = false
        _ = loaded(b)
        XCTAssertEqual(b.series.count, 3)
        XCTAssertEqual(names(b.selection.order).first, "t_d2")
    }

    func testFilterShrinksSeriesWithoutDetectingAgain() {
        let b = makeBrowser()
        b.groupsBySeries = true
        _ = loaded(b)
        // Ohne die mittlere Aufnahme der Fokusreihe und zwei der Belichtungsreihe: der Rest wird „Einzelbilder“.
        b.ratings.setStars(5, for: [shots[0].url, shots[3].url, shots[5].url, shots[6].url], allowAutoAdvance: false)
        b.filter.starsFilter = [5]
        XCTAssertEqual(sections(b), [["z_a1", "w_b"], ["u_d1", "t_d2"]])
        XCTAssertEqual(b.series.map(\.kind), [.single, .focus])
        b.filter.resetFilters()
        XCTAssertEqual(sections(b).count, 3)
    }

    func testChangedKindSurvivesRatingAndFilter() {
        let b = makeBrowser()
        b.groupsBySeries = true
        _ = loaded(b)
        b.setSeriesKind(b.series[0].id, to: .panorama)
        b.ratings.setStars(3, for: [shots[1].url], allowAutoAdvance: false)
        XCTAssertEqual(b.series[0].kind, .panorama)
        XCTAssertEqual(b.seriesRoles[shots[1].url.path], .pano)
        b.filter.starsFilter = [3]
        b.filter.resetFilters()
        XCTAssertEqual(b.series[0].kind, .panorama)
        XCTAssertTrue(b.canChangeSeriesKind(b.series[0]))
        XCTAssertFalse(b.canChangeSeriesKind(b.series[1]), "Einzelbilder")
        b.setSeriesKind(b.series[1].id, to: .burst)
        XCTAssertEqual(b.series[1].kind, .single)
    }

    func testHeaderSelectsAllAndSeriesFromSelection() {
        let b = makeBrowser()
        b.groupsBySeries = true
        _ = loaded(b)
        b.selectSeries(b.series[2])
        XCTAssertEqual(b.selection.targets, [shots[5].url, shots[6].url])
        b.selection.selection = [shots[0].url, shots[5].url, shots[6].url]
        XCTAssertEqual(b.seriesFromSelection()?.photos.count, 3, "weit auseinanderliegende Aufnahmen werden eine Serie")
        b.selection.clear()
        XCTAssertNil(b.seriesFromSelection())
    }

    func testRemovingPhotosKeepsDetectedSeries() {
        let b = makeBrowser()
        b.groupsBySeries = true
        _ = loaded(b)
        b.setSeriesKind(b.series[0].id, to: .night)
        b.removePhotosFromCurrentView([shots[1].url])
        XCTAssertEqual(sections(b)[0], ["z_a1", "x_a3"])
        XCTAssertEqual(b.series[0].kind, .night)
    }

    func testVariantStaysBehindItsOriginal() {
        let b = makeBrowser()
        b.groupsBySeries = true
        let variant = shot("z_a1_DxO.jpg", at: 0, folder: dir.appending(path: "Output"))
        var store = EditVariantStore()
        store.begin(shots[0].url, editor: .dxo, folders: [variant.url.deletingLastPathComponent()], at: Date(timeIntervalSinceNow: -60))
        _ = store.adopt([.init(url: variant.url, modified: Date())], at: Date())
        XCTAssertNotNil(store.link(of: variant.url))
        b.editVariants = store
        b.expandedVariantStacks = [shots[0].url]
        _ = loaded(b, shots + [variant])
        XCTAssertEqual(sections(b)[0], ["z_a1", "z_a1_DxO", "y_a2", "x_a3"])
    }

    func testStubsAreNotGroupedUntilRead() {
        let b = makeBrowser()
        b.groupsBySeries = true
        b.seriesPending = true
        _ = loaded(b, shots.map { p in var s = Library.placeholder(for: p.url); s.url = p.url; return s })
        XCTAssertEqual(b.series.count, 1)
        XCTAssertEqual(b.series[0].kind, .single)
        b.photos = shots
        XCTAssertEqual(sections(b).count, 3)
    }

    // MARK: Verfeinern

    private final class Calls: @unchecked Sendable {
        private let lock = NSLock()
        private var seen: [String] = []
        func add(_ u: URL) { lock.withLock { seen.append(u.lastPathComponent) } }
        var all: [String] { lock.withLock { seen.sorted() } }
    }

    func testFeaturesOnlyForGroupsAndNotAgainAfterRating() async throws {
        let b = makeBrowser()
        let calls = Calls()
        b.loadSeriesSample = { calls.add($0); return nil }
        b.groupsBySeries = true
        _ = loaded(b)
        await b.seriesTask?.value
        XCTAssertEqual(calls.all, ["t_d2.nef", "u_d1.nef", "x_a3.nef", "y_a2.nef", "z_a1.nef"])
        XCTAssertTrue(b.activity.tasks.filter { $0.title == L("Serien prüfen") }.isEmpty)
        b.ratings.setStars(2, for: [shots[0].url], allowAutoAdvance: false)
        b.filter.starsFilter = [2]
        await b.seriesTask?.value
        XCTAssertEqual(calls.all.count, 5)
    }

    func testNoRefinementOnCardsOrWithoutGrouping() async {
        let calls = Calls()
        let card = makeBrowser()
        card.loadSeriesSample = { calls.add($0); return nil }
        setenv("LP_CARD_ANY", "1", 1)   // jeder Ordner „DCIM“ gilt als Karte
        defer { unsetenv("LP_CARD_ANY") }
        card.cardRatings = CardRatings(id: "Test", directory: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        card.groupsBySeries = true
        let dcim = URL(fileURLWithPath: "/tmp/karte-\(UUID().uuidString)/DCIM", isDirectory: true)
        _ = loaded(card, shots.map { var p = $0; p.url = dcim.appending(path: $0.url.lastPathComponent); return p })
        XCTAssertNil(card.seriesTask)
        let off = makeBrowser()
        off.loadSeriesSample = { calls.add($0); return nil }
        _ = loaded(off)
        XCTAssertNil(off.seriesTask)
        XCTAssertEqual(calls.all, [])
    }

    /// Ein Ordner auf der Platte, der nur wie eine Karte gesichtet wird, bekommt den Bildvergleich.
    func testRefinementInFolderCulledLikeACard() async {
        let calls = Calls()
        let b = makeBrowser()
        b.loadSeriesSample = { calls.add($0); return nil }
        b.cardRatings = CardRatings(id: "Test", directory: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        b.groupsBySeries = true
        _ = loaded(b)
        await b.seriesTask?.value
        XCTAssertEqual(calls.all.count, 5)
    }

    /// Ganzer Weg mit erzeugten Dateien: gleiche Zeit und Belichtung, aber zwei Motive.
    func testRefinementSplitsByMotif() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "ps-serien-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let photos = try ["a", "b", "c", "d"].enumerated().map { i, name in
            let p = shot("\(name).jpg", at: Double(i), folder: folder)
            try write(motif(i < 2 ? 0 : 1), to: p.url)
            return p
        }
        let b = makeBrowser()
        b.loadSeriesSample = { SeriesSample.load($0) }
        b.groupsBySeries = true
        _ = loaded(b, photos)
        XCTAssertEqual(sections(b), [["a", "b", "c", "d"]], "nach Aufnahmedaten eine Serie")
        await b.seriesTask?.value
        XCTAssertEqual(sections(b), [["a", "b"], ["c", "d"]])
        XCTAssertEqual(b.selection.order, b.visiblePhotos.map(\.url))
    }
}

@MainActor
final class EmbeddingTests: XCTestCase {
    private func url(_ name: String) -> URL { dir.appending(path: name, directoryHint: .notDirectory) }

    private func project(_ b: BrowserModel) -> [VirtualCollection] {
        var store = VirtualCollectionStore()
        _ = store.createCurationGroup(name: "Buch", tiers: [.mustHave: [url("a.jpg")], .nice: [url("b.jpg")]])
        _ = store.create(name: "Frei")
        b.saveCollections(store)
        return store.collections
    }

    func testOnlyLibraryAndNoProjects() {
        let b = makeBrowser(BrowserEmbedding())
        XCTAssertFalse(b.hasLandscapePost)
        b.switchWorkspace(.import)
        XCTAssertEqual(b.workspace, .library)
        b.workspace = .photobook
        XCTAssertEqual(b.workspace, .library)
        b.startPhotobookProject()
        b.startCalendarProject()
        XCTAssertNil(b.photobook.assistant)
        b.editPhotobookProject("Buch")
        b.startReview("Buch")
        XCTAssertNil(b.review)
        b.curation.exportPhotobook(title: "x", urls: [url("a.jpg")])
        XCTAssertNil(b.curation.photobookExportPayload)
        b.exportCalendar("Buch")
        XCTAssertNil(b.curation.calendarExport)
        for action in [ShortcutAction.tierMustHave, .tierPromote, .swapCompareTiers, .workspaceImport, .openInLandscapePost,
                       .toggleBeforeAfter] {
            XCTAssertTrue(b.isUnavailableWhenEmbedded(action), "\(action)")
            XCTAssertFalse(makeBrowser().isUnavailableWhenEmbedded(action))
        }
        XCTAssertFalse(b.isUnavailableWhenEmbedded(.stars3))
        XCTAssertFalse(b.isUnavailableWhenEmbedded(.toggleInspector))
    }

    func testTiersAreHiddenAndUnchanged() throws {
        let b = makeBrowser(BrowserEmbedding())
        let all = project(b)
        XCTAssertEqual(b.selectableCollections.map(\.name), ["Frei"])
        XCTAssertNil(b.collectionMembership[url("a.jpg").path], "Stufen geben kein Lesezeichen")
        let must = try XCTUnwrap(all.first { $0.tier == .mustHave })
        b.applyLoaded(scanned: [shot("a.jpg", at: 0)], ratings: [:], imported: [])
        b.loadSource(.collection(must.id))
        let before = b.collectionStore
        b.ratings.moveTargetsToTier(.nice, targets: [url("a.jpg")])
        b.ratings.moveTargetsBetweenTiers([url("a.jpg")], fromCollectionID: must.id, promote: false)
        XCTAssertEqual(b.ratings.moveToTier(.nice, urls: [url("a.jpg")], inGroup: "Buch"), 0)
        XCTAssertNil(b.ratings.activePhotobookGroup)
        XCTAssertEqual(b.collectionStore, before)
        // B mit einer Stufe als Zielsammlung (aus der eigenständigen App): nicht hineinlegen.
        var store = before
        store.targetCollectionID = must.id
        b.saveCollections(store)
        b.selection.select(only: url("c.jpg"))
        b.toggleTargetCollection()
        XCTAssertEqual(b.collectionStore.collections, before.collections)
        XCTAssertTrue(b.showNewCollectionFromSelectionAlert)
    }

    func testQuickDevelopIsIgnored() {
        var settings = QuickDevelopSettings()
        settings.exposure = 1
        let a = makeBrowser(), e = makeBrowser(BrowserEmbedding())
        for b in [a, e] { b.setDevelop(settings, for: [url("a.jpg")]) }
        XCTAssertFalse(a.developSettings(for: url("a.jpg")).isIdentity)
        XCTAssertTrue(e.developSettings(for: url("a.jpg")).isIdentity)
    }

    func testOpenPhotosOrLoupe() {
        var opened: [[URL]] = []
        let b = makeBrowser(BrowserEmbedding(openPhotos: { opened.append($0) }))
        let photos = [shot("a.jpg", at: 0), shot("b.jpg", at: 1), shot("c.mov", at: 2)]
        b.applyLoaded(scanned: photos, ratings: [:], imported: [])
        b.openFromGrid(photos[1].url)
        XCTAssertEqual(opened, [[photos[1].url]])
        XCTAssertFalse(b.loupe)
        b.selection.selection = Set(photos.map(\.url))
        b.openFromGrid(photos[0].url)
        XCTAssertEqual(opened.last, [photos[0].url, photos[1].url])
        b.openFromGrid(photos[2].url)
        XCTAssertTrue(b.loupe, "Video")
        b.loupe = false
        b.cardRatings = CardRatings(id: "Test", directory: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        b.openFromGrid(photos[0].url)
        XCTAssertTrue(b.loupe, "Karte")
        XCTAssertEqual(opened.count, 2)

        let own = makeBrowser()
        own.applyLoaded(scanned: photos, ratings: [:], imported: [])
        own.openFromGrid(photos[0].url)
        XCTAssertTrue(own.loupe)
    }

    func testSourceAndSessionCallbacks() throws {
        var sources: [LibrarySource?] = []
        var sessions: [String] = []
        let b = makeBrowser(BrowserEmbedding(onSessionActivated: { sessions.append($0.name) },
                                             onSourceChanged: { sources.append($0) }))
        let a = LibrarySource.folder(URL(filePath: "/tmp/photosort-test/A", directoryHint: .isDirectory))
        b.selectSource(a)
        b.loadSource(a)
        XCTAssertEqual(sources, [a])
        let parent = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: parent) }
        b.activateSession(try Session.create(name: "Probe", in: parent))
        XCTAssertEqual(sessions.count, 1)
        XCTAssertEqual(sources.count, 2)
    }

    func testStartOpensNothingByItself() async throws {
        let b = makeBrowser(BrowserEmbedding())
        b.start()
        b.start()
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertNil(b.activeSource)
        XCTAssertNil(b.session)
    }

    /// Die eingebettete Ansicht baut sich in beiden Richtungen auf und passt ins Fenster.
    func testCullViewLaysOut() async throws {
        let b = makeBrowser(BrowserEmbedding(seriesAccessory: { _ in AnyView(Text(verbatim: "+")) },
                                             inspectorExtra: { _ in AnyView(Text(verbatim: "Extra")) },
                                             sidebarExtra: { AnyView(Text(verbatim: "Extra")) }))
        let folder = FileManager.default.temporaryDirectory.appending(path: "ps-ansicht-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let photos = try shots.enumerated().map { i, p in
            var p = p
            p.url = folder.appending(path: p.url.deletingPathExtension().lastPathComponent + ".jpg", directoryHint: .notDirectory)
            try write(motif(i % 2), to: p.url)
            return p
        }
        // Quelle schon gesetzt: `start()` liest sonst die Dateien neu ein (und schriebe in den Metadaten-Speicher).
        b.activeSource = .folder(folder)
        b.folder = folder
        b.applyLoaded(scanned: photos, ratings: [:], imported: [])
        for mirrored in [false, true] {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 700),
                             styleMask: [.titled, .resizable], backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.contentViewController = NSHostingController(rootView: PhotoSortCullView(browser: b, mirrored: mirrored)
                .frame(minWidth: 1100, minHeight: 700))
            w.setContentSize(NSSize(width: 1100, height: 700))
            w.orderBack(nil)
            try await Task.sleep(for: .milliseconds(500))
            let content = try XCTUnwrap(w.contentView)
            XCTAssertLessThanOrEqual(content.fittingSize.width, 1100.5)
            if let path = ProcessInfo.processInfo.environment["CULL_BILD"],
               let rep = content.bitmapImageRepForCachingDisplay(in: content.bounds) {
                content.cacheDisplay(in: content.bounds, to: rep)
                try rep.representation(using: .png, properties: [:])?.write(to: URL(filePath: "\(path)-\(mirrored).png"))
            }
            w.close()
        }
    }
}

/// Anschlüsse für die Host-App: ausblenden, Session abfangen, Karte unverändert, Pfeile im Raster.
@MainActor
final class EmbeddingHostTests: XCTestCase {

    func testHidesPhotoWirktNachRefilter() {
        final class Rule { var names: Set<String> = [] }
        let rule = Rule()
        var e = BrowserEmbedding()
        e.hidesPhoto = { rule.names.contains($0.url.lastPathComponent) }
        let host = makeBrowser(e)
        host.applyLoaded(scanned: shots, ratings: [:], imported: [])
        XCTAssertEqual(host.visiblePhotos.count, shots.count)
        host.selection.select(only: shots[0].url)
        rule.names = [shots[0].url.lastPathComponent]
        host.refilter()
        XCTAssertEqual(host.visiblePhotos.count, shots.count - 1)
        XCTAssertNotEqual(host.selection.focus, shots[0].url)
        XCTAssertNotNil(host.selection.focus)
    }

    func testInterceptSessionVerhindertAktivieren() throws {
        let root = URL(filePath: NSTemporaryDirectory()).appending(path: "intercept-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let session = try Session.create(name: "S", in: root)
        var seen: [URL] = []
        var e = BrowserEmbedding()
        e.interceptSession = { seen.append($0.root); return true }
        let b = makeBrowser(e)
        b.activateSession(session)
        XCTAssertNil(b.session)
        XCTAssertNil(b.activeSource)
        XCTAssertEqual(seen, [session.root])
    }

    func testSterneMitFilterRueckenAufDasNaechste() {
        var e = BrowserEmbedding()
        e.keepsLoupeZoom = true
        let b = makeBrowser(e)
        b.applyLoaded(scanned: shots, ratings: [:], imported: [])
        b.filter.starsFilter = [0]
        let order = b.selection.order
        b.selection.select(only: order[2])
        b.autoAdvance = true
        b.ratings.setStars(3)
        XCTAssertEqual(b.selection.focus, order[3])
    }

    func testClearSourceLeert() {
        let b = makeBrowser(BrowserEmbedding())
        b.folder = dir
        b.activeSource = .folder(dir)
        b.applyLoaded(scanned: shots, ratings: [:], imported: [])
        b.clearSource()
        XCTAssertNil(b.activeSource)
        XCTAssertNil(b.folder)
        XCTAssertTrue(b.photos.isEmpty)
        XCTAssertNil(b.selection.focus)
    }

    func testPfeilAufAbUeberAbschnitte() {
        let s = [[1, 2, 3, 4, 5], [6, 7]]
        func go(_ from: Int, _ down: Bool) -> Int? { BrowserModel.verticalTarget(sections: s, columns: 3, from: from, down: down) }
        XCTAssertEqual(go(2, true), 5)
        XCTAssertEqual(go(3, true), 5)   // Zeile darunter ist kürzer
        XCTAssertEqual(go(5, true), 7)
        XCTAssertEqual(go(6, false), 4)
        XCTAssertNil(go(1, false))
        XCTAssertNil(go(7, true))
    }

    func testMehrereEtikettenUndNurFotos() {
        let f = FilterState()
        let list = ["a.nef", "b.nef", "c.nef", "d.mov"].map { name in
            var p = PhotoInfo(url: dir.appending(path: name), width: 1, height: 1, orientation: 1)
            p.isVideo = name == "d.mov"
            return p
        }
        let labels = ["a.nef": "Rot", "b.nef": "Gelb"]
        func shown() -> [String] {
            f.visiblePhotos(from: list) { p in
                var r = Rating()
                r.label = labels[p.url.lastPathComponent]
                return r
            }.map(\.url.lastPathComponent).sorted()
        }
        f.toggleLabel("Rot")
        XCTAssertEqual(shown(), ["a.nef"])
        f.toggleLabel("Gelb")                 // einfacher Klick ersetzt
        XCTAssertEqual(f.labelFilter, "Gelb")
        f.toggleLabel("Rot", adding: true)
        XCTAssertNil(f.labelFilter)
        XCTAssertEqual(shown(), ["a.nef", "b.nef"])
        f.toggleLabel("", adding: true)
        XCTAssertEqual(shown(), ["a.nef", "b.nef", "c.nef", "d.mov"])
        f.fileChoice = .photos
        XCTAssertEqual(shown(), ["a.nef", "b.nef", "c.nef"])
        XCTAssertTrue(f.isFiltered)
        f.fileChoice = .types(.video)
        XCTAssertFalse(f.excludeVideos)
        XCTAssertEqual(shown(), ["d.mov"])
        f.resetFilters()
        XCTAssertFalse(f.isFiltered)
    }

    func testTabBehaeltEtiketten() {
        XCTAssertEqual(BrowserTab(labelFilter: "Rot").labelFilters, ["Rot"])
        var tab = BrowserTab()
        tab.labelFilters = ["Rot", "Gelb"]
        tab.excludeVideos = true
        let f = FilterState()
        f.apply(tab: tab)
        XCTAssertEqual(f.labelFilters, ["Rot", "Gelb"])
        XCTAssertEqual(f.fileChoice, .photos)
    }

    func testOrdnerUmbenennenMeldetDateien() async throws {
        let root = URL(filePath: NSTemporaryDirectory()).appending(path: "umzug-\(UUID().uuidString)").standardizedFileURL
        let old = root.appending(path: "alt"), new = root.appending(path: "neu")
        try FileManager.default.createDirectory(at: old.appending(path: "sub"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try Data([1]).write(to: old.appending(path: "a.jpg"))
        try Data([1]).write(to: old.appending(path: "sub/b.jpg"))
        var seen: [[URL: URL]] = []
        var e = BrowserEmbedding()
        e.onFilesMoved = { seen.append($0) }
        let b = makeBrowser(e)
        b.undoManager.groupsByEvent = false
        func wait(_ count: Int) async throws {
            for _ in 0..<300 where seen.count < count { try await Task.sleep(for: .milliseconds(20)) }
        }
        b.undoManager.beginUndoGrouping()
        let renamed = await b.files.renameFolder(old, to: "neu")
        b.undoManager.endUndoGrouping()
        XCTAssertNotNil(renamed)
        try await wait(1)
        func map(_ from: URL, _ to: URL) -> [String: String] {
            Dictionary(uniqueKeysWithValues: ["a.jpg", "sub/b.jpg"].map {
                (from.appending(path: $0).path, to.appending(path: $0).path)
            })
        }
        func paths(_ m: [URL: URL]) -> [String: String] { Dictionary(uniqueKeysWithValues: m.map { ($0.key.path, $0.value.path) }) }
        XCTAssertEqual(seen.first.map(paths), map(old, new))
        b.undo()
        try await wait(2)
        XCTAssertEqual(seen.last.map(paths), map(new, old))
    }

    func testKuerzelDerHostApp() {
        var e = BrowserEmbedding()
        e.keyHint = { $0 == .stars1 ? "Q" : $0 == .stars2 ? "" : nil }
        let b = makeBrowser(e)
        defer { ShortcutHints.host = nil }
        XCTAssertEqual(b.keyHint(.stars1), " (Q)")
        XCTAssertEqual(b.keyHint(.stars2), "")
        XCTAssertEqual(b.keyHint(.viewCompare), " (C)")
    }
}
