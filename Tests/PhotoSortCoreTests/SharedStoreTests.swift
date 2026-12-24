import XCTest
@testable import PhotoSortCore

final class SharedStoreTests: XCTestCase {
    private var dir: URL!
    private var file: URL { dir.appending(path: "collections.json") }

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appending(path: "ps-shared-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    private func url(_ name: String) -> URL { URL(filePath: "/tmp/ps/\(name)") }
    private func paths(_ names: String...) -> [String] { names.map { url($0).path } }
    private func disk() -> VirtualCollectionStore { VirtualCollectionStore.load(from: file) }

    /// Datei mit zwei Sammlungen, von zwei Seiten geöffnet.
    private func pair() throws -> (SharedStore<VirtualCollectionStore>, SharedStore<VirtualCollectionStore>, UUID, UUID) {
        var s = VirtualCollectionStore()
        let x = s.create(name: "X", initialFiles: [url("1"), url("2")]).id
        let y = s.create(name: "Y").id
        try s.save(to: file)
        return (SharedStore(url: file), SharedStore(url: file), x, y)
    }

    func testBothSidesKeepTheirNewDeletedAndRenamed() throws {
        let (a, b, x, y) = try pair()
        var mine = a.initial, theirs = b.initial
        let n = mine.create(name: "Neu A").id
        mine.rename(id: x, to: "X von A")
        theirs.delete(id: y)
        let m = theirs.create(name: "Neu B").id
        try b.save(theirs)
        try a.save(mine)
        XCTAssertEqual(Set(disk().collections.map(\.id)), [x, n, m])
        XCTAssertEqual(disk().collection(id: x)?.name, "X von A")
    }

    func testItemsOfTheSameCollectionMerge() throws {
        let (a, b, x, _) = try pair()
        var mine = a.initial, theirs = b.initial
        mine.add([url("a")], to: x)
        mine.remove([url("1")], from: x)
        theirs.add([url("b")], to: x)
        theirs.rename(id: x, to: "Umbenannt")
        try b.save(theirs)
        try a.save(mine)
        XCTAssertEqual(Set(disk().collection(id: x)!.items), Set(paths("2", "a", "b")))
        XCTAssertEqual(disk().collection(id: x)?.name, "Umbenannt", "nicht von uns geändert")
    }

    func testChangedBeatsDeletedInBothDirections() throws {
        let (a, b, x, y) = try pair()
        var mine = a.initial, theirs = b.initial
        mine.delete(id: x)
        mine.add([url("m")], to: y)
        theirs.add([url("t")], to: x)
        theirs.delete(id: y)
        try b.save(theirs)
        try a.save(mine)
        XCTAssertEqual(Set(disk().collections.map(\.id)), [x, y])
    }

    /// Nach dem Speichern kennt das Modell Fremdes noch nicht: Weiteres Speichern darf es nicht löschen.
    func testSavingAgainWithoutAdoptingKeepsForeignChanges() throws {
        let (a, b, x, _) = try pair()
        var theirs = b.initial
        let n = theirs.create(name: "Fremd").id
        theirs.add([url("f")], to: x)
        try b.save(theirs)
        var mine = a.initial
        mine.add([url("m1")], to: x)
        try a.save(mine)
        mine.add([url("m2")], to: x)
        try a.save(mine)
        XCTAssertNotNil(disk().collection(id: n))
        XCTAssertEqual(Set(disk().collection(id: x)!.items), Set(paths("1", "2", "f", "m1", "m2")))
        let adopted = try XCTUnwrap(a.refresh(mine))
        XCTAssertEqual(adopted, disk())
        XCTAssertNil(a.refresh(adopted))
    }

    func testRefreshKeepsUnsavedChanges() throws {
        let (a, b, x, _) = try pair()
        var theirs = b.initial
        theirs.add([url("f")], to: x)
        try b.save(theirs)
        var mine = a.initial
        mine.add([url("m")], to: x)
        let adopted = try XCTUnwrap(a.refresh(mine))
        XCTAssertEqual(Set(adopted.collection(id: x)!.items), Set(paths("1", "2", "f", "m")))
        try a.save(adopted)
        XCTAssertEqual(disk(), adopted)
    }

    func testTiersStayExclusiveAndOurTierWins() throws {
        var s = VirtualCollectionStore()
        s.createCurationGroup(name: "Reise", tiers: [.nice: [url("p"), url("q")]])
        try s.save(to: file)
        let a = SharedStore<VirtualCollectionStore>(url: file), b = SharedStore<VirtualCollectionStore>(url: file)
        var mine = a.initial, theirs = b.initial
        mine.place(url("p"), in: .mustHave, settled: true, inGroup: "Reise")
        theirs.place(url("p"), in: .rest, settled: true, inGroup: "Reise")
        theirs.place(url("q"), in: .additional, settled: true, inGroup: "Reise")
        try b.save(theirs)
        try a.save(mine)
        let d = disk()
        XCTAssertEqual(d.tier(of: url("p"), inGroup: "Reise"), .mustHave)
        XCTAssertEqual(d.tier(of: url("q"), inGroup: "Reise"), .additional)
        XCTAssertEqual(d.collections.flatMap(\.items).count, 2)
        XCTAssertEqual(d.groupReview?["Reise"]?[url("p").path], .mustHave)
        XCTAssertEqual(d.groupReview?["Reise"]?[url("q").path], .additional)
    }

    func testSameProjectCreatedTwiceHasEachTierOnce() throws {
        let a = SharedStore<VirtualCollectionStore>(url: file), b = SharedStore<VirtualCollectionStore>(url: file)
        var mine = a.initial, theirs = b.initial
        mine.createCurationGroup(name: "Reise", tiers: [.mustHave: [url("p")]])
        theirs.createCurationGroup(name: "Reise", tiers: [.nice: [url("p"), url("q")]])
        try b.save(theirs)
        try a.save(mine)
        let d = disk()
        XCTAssertEqual(d.collections.count, 4)
        XCTAssertEqual(d.tier(of: url("p"), inGroup: "Reise"), .mustHave)
        XCTAssertEqual(d.tier(of: url("q"), inGroup: "Reise"), .nice)
    }

    func testProjectSettingsOfflineTargetOrderAndRename() throws {
        var s = VirtualCollectionStore()
        s.createCurationGroup(name: "Alt", tiers: [:])
        s.createCurationGroup(name: "Weg", tiers: [:])
        let x = s.create(name: "X").id, y = s.create(name: "Y").id
        s.setMustHaveTarget(10, forGroup: "Alt")
        s.setMustHaveTarget(10, forGroup: "Weg")
        try s.save(to: file)
        let a = SharedStore<VirtualCollectionStore>(url: file), b = SharedStore<VirtualCollectionStore>(url: file)
        var mine = a.initial, theirs = b.initial
        mine.renameGroup("Alt", to: "Neu")
        mine.targetCollectionID = y
        theirs.setMustHaveTarget(20, forGroup: "Alt")
        theirs.setOffline(true, group: "Alt")
        theirs.deleteGroup("Weg")
        theirs.collections.swapAt(theirs.collections.count - 1, theirs.collections.count - 2)
        try b.save(theirs)
        try a.save(mine)
        let d = disk()
        XCTAssertEqual(d.groupNames, ["Neu"])
        XCTAssertEqual(d.mustHaveTarget(forGroup: "Neu"), 20, "fremde Angabe wandert unter den neuen Namen")
        XCTAssertTrue(d.isOffline(group: "Neu"))
        XCTAssertNil(d.groupSettings?["Weg"])
        XCTAssertNil(d.groupSettings?["Alt"])
        XCTAssertEqual(d.targetCollectionID, y)
        XCTAssertEqual(d.ungroupedCollections.map(\.id), [y, x], "fremde Reihenfolge")
    }

    func testListMergeKeepsOrderAndAdditions() {
        XCTAssertEqual(ThreeWay.list([1, 2, 3], [3, 1, 2], [1, 2, 3, 4]), [3, 4, 1, 2])
        XCTAssertEqual(ThreeWay.list([1, 2], [1, 2, 5, 6], [2, 1, 7]), [2, 5, 6, 1, 7])
        XCTAssertEqual(ThreeWay.list([], [1], [2]).sorted(), [1, 2])
        let many = Array(0..<50_000)
        XCTAssertEqual(ThreeWay.list([], many, [-1]).count, 50_001)
    }

    func testConcurrentWritersLoseNothing() throws {
        let (first, _, x, _) = try pair()
        let writers = (0..<8).map { _ in SharedStore<VirtualCollectionStore>(url: file, lockTimeout: 20) }
        DispatchQueue.concurrentPerform(iterations: writers.count) { i in
            var mine = writers[i].initial
            for k in 0..<10 {
                mine.add([self.url("w\(i)-\(k)")], to: x)
                mine.create(name: "S\(i)-\(k)")
                do { try writers[i].save(mine) } catch { XCTFail("\(error)") }
            }
        }
        XCTAssertEqual(disk().collection(id: x)?.items.count, 2 + 80)
        XCTAssertEqual(disk().collections.count, 2 + 80)
        _ = first
    }

    func testBusyLockReportsAndDoesNotOverwrite() throws {
        let (_, _, x, _) = try pair()
        let a = SharedStore<VirtualCollectionStore>(url: file, lockTimeout: 0.05)
        var mine = a.initial
        mine.add([url("m")], to: x)
        let before = try Data(contentsOf: file)
        try FileLock.run(for: file, timeout: 1) {
            XCTAssertThrowsError(try a.save(mine))
        }
        XCTAssertEqual(try Data(contentsOf: file), before)
        try a.save(mine)
        XCTAssertEqual(disk(), mine)
    }

    func testDefectiveFileIsKeptBeforeWriting() throws {
        let (a, _, _, _) = try pair()
        try Data("kaputt".utf8).write(to: file)
        var mine = a.initial
        mine.create(name: "Z")
        XCTAssertNil(a.refresh(mine), "Unlesbares wird nicht übernommen")
        try a.save(mine)
        XCTAssertEqual(disk(), mine)
        let copies = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.contains("defekt-") }
        XCTAssertEqual(copies.count, 1)
        _ = StorageProblems.drain()
    }

    func testUnreadableFileIsNeverOverwritten() throws {
        let (a, _, _, _) = try pair()
        let before = try Data(contentsOf: file)
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file.path)
        var mine = a.initial
        mine.create(name: "Z")
        XCTAssertThrowsError(try a.save(mine))
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.path)
        XCTAssertEqual(try Data(contentsOf: file), before)
        _ = StorageProblems.drain()
    }

    func testDevelopAndVariantsMergePerEntry() throws {
        let dev = dir.appending(path: "quick_develop.json")
        let a = SharedStore<QuickDevelopStore>(url: dev), b = SharedStore<QuickDevelopStore>(url: dev)
        var mine = a.initial, theirs = b.initial
        var s = QuickDevelopSettings()
        s.exposure = 1
        mine.set(s, for: url("a"))
        theirs.set(s, for: url("b"))
        try b.save(theirs)
        try a.save(mine)
        XCTAssertEqual(QuickDevelopStore.load(from: dev).adjustments.count, 2)
        mine.set(QuickDevelopSettings(), for: url("a"))
        try a.save(mine)
        XCTAssertEqual(Array(QuickDevelopStore.load(from: dev).adjustments.keys), paths("b"))

        let file = dir.appending(path: "edit_variants.json")
        let c = SharedStore<EditVariantStore>(url: file), d = SharedStore<EditVariantStore>(url: file)
        var one = c.initial, two = d.initial
        let now = Date()
        one.begin(url("1.arw"), editor: .dxo, folders: [dir], at: now)
        two.begin(url("2.arw"), editor: .luminar, folders: [dir], at: now)
        two.links[url("2-x.jpg").path] = .init(original: url("2.arw").path, editor: .dxo, added: Date(timeIntervalSince1970: 100))
        try d.save(two)
        try c.save(one)
        XCTAssertEqual(EditVariantStore.load(from: file).pending.count, 2)
        XCTAssertEqual(EditVariantStore.load(from: file).links.count, 1)
        one.pending = []
        try c.save(one)
        XCTAssertEqual(EditVariantStore.load(from: file).pending.map(\.original), paths("2.arw"))
    }
}
