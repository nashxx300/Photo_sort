import XCTest
@testable import PhotoSortCore

final class SidecarConcurrencyTests: XCTestCase {
    /// Sterne und Schlüsselwörter werden an verschiedenen Stellen im Hintergrund geschrieben, oft in dieselbe Datei.
    func testParallelChangesToOneSidecarAllSurvive() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: "ps-xmp-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let sidecar = dir.appending(path: "1.xmp")
        DispatchQueue.concurrentPerform(iterations: 24) { i in
            try? XMPSidecar.update(sidecar) { XMPSidecar.apply([.keywords: "Wort\(i)"], addKeywords: true, to: $0) }
        }
        XCTAssertEqual(Set(XMPSidecar.value(.keywords, in: sidecar)).count, 24)
    }
}
