import SwiftUI
import XCTest
@testable import PhotoSortCore
@testable import PhotoSortUI

/// Die Sterne sitzen klein auf dem Foto selbst und sind auch auf Weiß zu lesen.
@MainActor
final class ThumbCellRatingTests: XCTestCase {
    private func white(_ w: Int, _ h: Int) -> CGImage {
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.setFillColor(.white); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
        return c.makeImage()!
    }

    /// Dunkle Stelle in der gerenderten Zelle (200 × 154 Punkte), in Punkten mit Ursprung oben links.
    private func dark(_ image: CGImage, width: CGFloat = 200, _ change: (inout ThumbCellModel) -> Void) throws -> CGRect {
        var m = ThumbCellModel(id: "a", title: "a", image: .image(image))
        change(&m)
        let size = CGSize(width: width, height: ThumbCell.height(forWidth: width, density: .standard))
        let r = ImageRenderer(content: ThumbCell(model: m).frame(width: size.width, height: size.height)
            .background(.white).environment(\.colorScheme, .light))
        let cg = try XCTUnwrap(r.cgImage)
        let w = Int(size.width), h = Int(size.height)
        var px = [UInt8](repeating: 255, count: w * h * 4)
        let c = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var box = CGRect.null
        for y in 0..<h { for x in 0..<w where px[(y * w + x) * 4] < 110 { box = box.union(CGRect(x: x, y: y, width: 1, height: 1)) } }
        return box
    }

    func testBadgeSitsOnThePhoto() throws {
        // Querformat 3:2 in der Fläche 184 × 138: Foto von x 8 bis 192, y ≈ 15,7 bis 138,3.
        let wide = try dark(white(300, 200)) { $0.rating = 3 }
        XCTAssertGreaterThanOrEqual(wide.minX, 8); XCTAssertLessThan(wide.maxX, 70, "klein, nicht über die ganze Breite")
        XCTAssertLessThanOrEqual(wide.maxY, 139); XCTAssertGreaterThan(wide.minY, 110)
        // Hochformat 2:3: Foto von x 54 bis 146.
        let tall = try dark(white(200, 300)) { $0.rating = 3 }
        XCTAssertGreaterThanOrEqual(tall.minX, 54); XCTAssertLessThan(tall.maxX, 146)
        let five = try dark(white(200, 300)) { $0.rating = 5 }
        XCTAssertGreaterThan(five.width, tall.width)
        XCTAssertLessThan(five.maxX, 146)
    }

    func testNarrowPhotoShowsNumberInstead() throws {
        // Kachel 90 breit: Hochformat nur 37 Punkte breit, fünf Sterne passen nicht.
        let b = try dark(white(200, 300), width: 90) { $0.rating = 5 }
        XCTAssertFalse(b.isNull)
        XCTAssertLessThanOrEqual(b.maxX, 65)
    }

    func testNothingWithoutRating() throws {
        XCTAssertTrue(try dark(white(300, 200)) { _ in }.isNull)
        XCTAssertTrue(try dark(white(300, 200)) { $0.rating = 3; $0.density = .imageOnly }.isNull)
    }
}
