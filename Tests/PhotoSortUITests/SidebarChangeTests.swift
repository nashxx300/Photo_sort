import XCTest
@testable import PhotoSortCore
@testable import PhotoSortUI

@MainActor
final class SidebarChangeTests: XCTestCase {
    private var dir: URL!

    override func setUp() async throws {
        dir = FileManager.default.temporaryDirectory.appending(path: "SidebarChangeTests-\(UUID().uuidString)").standardizedFileURL
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDown() async throws { try? FileManager.default.removeItem(at: dir) }

    /// Verschieben, Rückgängig und Umbenennen melden die Ordner, die der Baum neu lesen muss.
    func testMovedFolderReportsBothParents() async throws {
        let a = dir.appending(path: "A"), b = dir.appending(path: "B"), sub = a.appending(path: "Unter")
        for d in [sub, b] { try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true) }
        let browser = BrowserModel(initialFolder: nil, embedding: nil, storeDirectory: dir.appending(path: "store"))
        guard case .success = await browser.files.moveFolderWithActivity(sub, to: b) else { return XCTFail("nicht verschoben") }
        XCTAssertEqual(Set(browser.folderRevisions.keys.map(\.path)), [a.standardizedFileURL.path, b.standardizedFileURL.path])
        let before = browser.folderRevisions
        _ = await browser.files.renameFolder(b.appending(path: "Unter"), to: "Neu")
        XCTAssertNotEqual(browser.folderRevisions, before)
    }

    func testExportResultLook() {
        func r(_ n: Int, cancelled: Bool = false) -> PhotobookExportResult {
            PhotobookExportResult(exported: (0..<n).map { URL(filePath: "/tmp/\($0).jpg") }, usedExternalCount: 0, errors: [], cancelled: cancelled)
        }
        XCTAssertEqual(PhotobookExportSheet.look(r(3)).symbol, "checkmark.circle.fill")
        XCTAssertEqual(PhotobookExportSheet.look(r(3, cancelled: true)).symbol, "stop.circle.fill")
        XCTAssertEqual(PhotobookExportSheet.look(r(0)).symbol, "xmark.octagon.fill")
    }

    func testDayStripSpanCountsDaysWithoutPhotos() {
        let start = Calendar.current.date(from: DateComponents(year: 2026, month: 1, day: 1))!
        func day(_ n: Int) -> DayStripEntry { DayStripEntry(day: Calendar.current.date(byAdding: .day, value: n, to: start)!, total: 1, mustHave: 0) }
        XCTAssertEqual(DayStripChart.span([day(0), day(13)]), 14)
        XCTAssertTrue(DayStripChart.marksGaps([day(0), day(13)]))
        XCTAssertFalse(DayStripChart.marksGaps([day(0), day(364)]))
        XCTAssertEqual(DayStripChart.span([]), 0)
    }
}
