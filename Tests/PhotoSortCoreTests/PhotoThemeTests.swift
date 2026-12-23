import XCTest
@testable import PhotoSortCore

final class PhotoThemeTests: XCTestCase {
    func testSharesNeverExceedHundredPercent() {
        var s = ThemeShares()
        XCTAssertTrue(s.isAutomatic)
        s.set(70, for: .landscape)
        s.set(50, for: .birds)
        XCTAssertEqual(s.percent(.birds), 30, "Ein Regler bewegt keinen anderen, er stößt an")
        XCTAssertEqual(s.percent(.landscape), 70)
        XCTAssertEqual(s.maximumPercent(.birds), 30)
        XCTAssertEqual(s.maximumPercent(.people), 0)
        s.set(nil, for: .landscape)
        XCTAssertEqual(s.maximumPercent(.people), 70)
        s.set(-5, for: .insects)
        XCTAssertEqual(s.percent(.insects), 0, "0 % ist gesetzt, nicht automatisch")
        s.set(20, for: .other)
        XCTAssertNil(s.percent(.other))
    }

    func testSharesSurviveCodingAndIgnoreUnknownThemes() throws {
        var o = CurationOptions()
        o.themeShares.set(40, for: .landscape)
        o.themeShares.set(0, for: .insects)
        let back = try JSONDecoder().decode(CurationOptions.self, from: JSONEncoder().encode(o))
        XCTAssertEqual(back, o)
        let newer = Data(#"{"themeShares":{"birds":15,"underwater":30}}"#.utf8)
        let read = try JSONDecoder().decode(CurationOptions.self, from: newer)
        XCTAssertEqual(read.themeShares.percent(.birds), 15)
        XCTAssertEqual(read.themeShares.totalPercent, 15)
        XCTAssertTrue(try JSONDecoder().decode(CurationOptions.self, from: Data("{}".utf8)).themeShares.isAutomatic)
    }

    func testOverridesFollowMovedFiles() throws {
        var store = VirtualCollectionStore()
        let a = URL(fileURLWithPath: "/tmp/a.jpg"), b = URL(fileURLWithPath: "/tmp/b.jpg")
        store.createCurationGroup(name: "Test", tiers: [.mustHave: [a]], replaceExisting: true)
        store.setSettings(CurationGroupSettings(folders: [], options: CurationOptions(), themeOverrides: [a.path: .birds]), forGroup: "Test")
        store.remapFiles([a: b])
        XCTAssertEqual(store.settings(forGroup: "Test")?.themeOverrides, [b.path: .birds])
        let old = Data(#"{"folders":[],"options":{},"skipSessionTrashAndOutput":true}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(CurationGroupSettings.self, from: old).themeOverrides, [:])
    }

    func testRecordAndSummary() {
        let u = URL(fileURLWithPath: "/tmp/a.jpg"), v = URL(fileURLWithPath: "/tmp/b.jpg")
        var r = PhotoCurationRecord(url: u, date: nil, camera: nil, isRAW: false, userStars: 0,
                                    metrics: PhotoAnalysisMetrics(theme: .people, themeVersion: 1))
        XCTAssertEqual(r.theme, .people)
        r.themeOverride = .birds
        XCTAssertEqual(r.theme, .birds)
        let s = ThemeSummary(tiers: [.mustHave: [u], .rest: [v]], themes: [u: .birds])
        XCTAssertEqual(s.count(.birds, in: .mustHave), 1)
        XCTAssertEqual(s.found, [.birds: 1, .other: 1])
    }
}
