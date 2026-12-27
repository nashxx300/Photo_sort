import CoreImage
import PhotoSortCore
import XCTest
@testable import PhotoSortUI

final class PrefetchTests: XCTestCase {
    func testPrefetchFillsDiskButNotMemory() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("prefetch-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        let urls = try (0..<9).map { i -> URL in
            let u = dir.appendingPathComponent("\(i).jpg")
            try CIContext().writeJPEGRepresentation(of: CIImage(color: .red).cropped(to: CGRect(x: 0, y: 0, width: 640, height: 480)), to: u, colorSpace: space)
            return u
        }
        let cache = ThumbnailCache()
        await cache.prefetch(urls, size: 400, parallel: 2)
        for u in urls { XCTAssertNil(cache.cached(u, size: 400)) }
        // Geschrieben wird verzögert.
        for _ in 0..<50 where !urls.allSatisfy({ ThumbnailDiskCache.shared.contains($0, maxPixel: 400) }) {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertTrue(urls.allSatisfy { ThumbnailDiskCache.shared.contains($0, maxPixel: 400) })
        let shown = await cache.load(urls[0], size: 400)
        XCTAssertEqual(shown?.width, 400)
        XCTAssertNotNil(cache.cached(urls[0], size: 400))
    }
}
