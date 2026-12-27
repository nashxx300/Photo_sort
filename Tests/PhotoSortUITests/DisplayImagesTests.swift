import CoreGraphics
import XCTest
@testable import PhotoSortUI

final class DisplayImagesTests: XCTestCase {
    private let adobe = CGColorSpace(name: CGColorSpace.adobeRGB1998)!
    private let p3 = CGColorSpace(name: CGColorSpace.displayP3)!

    /// Farbverlauf mit 64 × 48 Punkten; `alpha`: linke Hälfte halb durchsichtig.
    private func image(_ space: CGColorSpace, bits: Int = 8, alpha: Bool = false) throws -> CGImage {
        let info = alpha ? CGImageAlphaInfo.premultipliedLast : .noneSkipLast
        let c = try XCTUnwrap(CGContext(data: nil, width: 64, height: 48, bitsPerComponent: bits, bytesPerRow: 0, space: space,
                                        bitmapInfo: info.rawValue | (bits == 16 ? CGBitmapInfo.byteOrder16Little.rawValue : 0)))
        for x in 0..<64 {
            let t = CGFloat(x) / 63
            c.setFillColor(CGColor(colorSpace: space, components: [t, 0.5, 1 - t, alpha && x < 32 ? 0.5 : 1])!)
            c.fill(CGRect(x: x, y: 0, width: 1, height: 48))
        }
        return try XCTUnwrap(c.makeImage())
    }

    /// Bildpunkte in einem gemeinsamen Farbraum.
    private func pixels(_ i: CGImage) throws -> [UInt8] {
        var data = [UInt8](repeating: 0, count: 64 * 48 * 4)
        let c = try XCTUnwrap(CGContext(data: &data, width: 64, height: 48, bitsPerComponent: 8, bytesPerRow: 256, space: p3,
                                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        c.draw(i, in: CGRect(x: 0, y: 0, width: 64, height: 48))
        return data
    }

    func testConvertsToScreenSpaceWithSameColors() throws {
        for alpha in [false, true] {
            let original = try image(adobe, alpha: alpha)
            let ready = DisplayImages.prepared(original, for: p3)
            XCTAssertEqual(ready.colorSpace, p3)
            XCTAssertEqual([ready.width, ready.height], [64, 48])
            let worst = try zip(pixels(original), pixels(ready)).map { abs(Int($0) - Int($1)) }.max()
            XCTAssertLessThanOrEqual(worst ?? 99, 2)
        }
    }

    func testLeavesFittingAndDeepImagesAlone() throws {
        let fitting = try image(p3), deep = try image(adobe, bits: 16), other = try image(adobe)
        XCTAssertTrue(DisplayImages.prepared(fitting, for: p3) === fitting)
        XCTAssertTrue(DisplayImages.prepared(deep, for: p3) === deep)
        XCTAssertTrue(DisplayImages.prepared(other, for: nil) === other)
    }
}
