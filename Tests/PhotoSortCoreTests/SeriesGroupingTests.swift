import CoreGraphics
import Vision
import XCTest
@testable import PhotoSortCore

/// Belichtungsreihen im Sichten: Sonnenuntergänge mit mehreren Blendenstufen Abstand bleiben zusammen,
/// Motivwechsel trennen weiterhin.
final class SeriesGroupingTests: XCTestCase {
    /// Landschaft aus Zufallsformen: heller Himmel mit Wolken, dunkler Vordergrund. `seed` = Motiv, `ev` = Belichtung.
    private func scene(_ seed: UInt64, ev: Double, shift: Int = 0) -> CGImage {
        let w = 360, h = 240
        var s = seed &* 0x9E37_79B9_7F4A_7C15 | 1
        func rnd() -> Double { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return Double(s % 10_000) / 10_000 }
        let horizon = 80 + rnd() * 80
        let blobs = (0..<60).map { _ in (rnd() * 360, rnd() * 240, 8 + rnd() * 30, rnd() * 2 - 1) }
        var px = [UInt8](repeating: 0, count: w * h * 4)
        for y in 0..<h {
            for x in 0..<w {
                let u = Double(x + shift), v = Double(y)
                var e = v < horizon + 10 * sin(u / 40) ? -1.5 : -4.5
                for b in blobs {
                    let q = ((u - b.0) * (u - b.0) + (v - b.1) * (v - b.1) * 3) / (b.2 * b.2)
                    if q < 6 { e += b.3 * exp(-q) }
                }
                let c = UInt8(min(255, 255 * pow(min(1, pow(2, e + ev)), 1 / 2.2)))
                let i = (y * w + x) * 4
                px[i] = c; px[i + 1] = UInt8(Double(c) * 0.8); px[i + 2] = UInt8(Double(c) * 0.6); px[i + 3] = 255
            }
        }
        let c = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        return c.makeImage()!
    }

    private func similarity(_ a: CGImage, _ b: CGImage) throws -> Double {
        try XCTUnwrap(SceneStructure(a)).similarity(try XCTUnwrap(SceneStructure(b)))
    }

    private func photo(_ name: String, at t: Double, ev: Double, width: Int = 6000, seconds: Double? = nil) -> PhotoInfo {
        // `PhotoInfo` hat keinen öffentlichen Initialisierer: über seine Codable-Form.
        let j: [String: Any] = [
            "url": URL(fileURLWithPath: "/x/\(name)").absoluteString, "date": 1_000_000 + t,
            "width": width, "height": 4000, "orientation": 1, "camera": "K", "lens": "L", "focalLength": 20,
            "exposureTime": seconds ?? pow(2, ev) / 100, "fNumber": 8, "iso": 100, "isVideo": false]
        return try! JSONDecoder().decode(PhotoInfo.self, from: JSONSerialization.data(withJSONObject: j))
    }

    /// Reihe aus (Name, Sekunde, Belichtung, Motiv); alle Vorschauen bekommen echte Vision-Merkmale.
    private func names(_ shots: [(String, Double, Double, UInt64)], maxDistance: Float? = nil, seconds: Double? = nil) throws -> [[String]] {
        var f: [URL: VNFeaturePrintObservation] = [:], th: [URL: CGImage] = [:]
        let infos = shots.map { s in photo(s.0, at: s.1, ev: s.2, seconds: seconds.map { $0 * pow(2, s.2 + 2) }) }
        for (p, s) in zip(infos, shots) {
            let img = scene(s.3, ev: s.2)
            th[p.url] = img
            f[p.url] = try XCTUnwrap(SeriesDetector.featurePrint(img))
        }
        var o = SeriesDetector.Options()
        // Gezeichnete Szenen liegen für Vision näher beieinander als Fotos: Grenze so setzen, dass der Bildaufbau zählt.
        if let maxDistance { o.maxFeatureDistanceBracket = maxDistance }
        return SeriesGrouping.detect(infos, features: f, thumbnails: th, options: o).map { $0.photos.map(\.fileName) }
    }

    func testStructureIgnoresExposure() throws {
        for seed in 1...6 as ClosedRange<UInt64> {
            let base = scene(seed, ev: 0)
            XCTAssertGreaterThan(try similarity(base, scene(seed, ev: -3)), 0.7, "Motiv \(seed), −3")
            XCTAssertGreaterThan(try similarity(base, scene(seed, ev: -3, shift: 12)), 0.65, "Motiv \(seed), verwackelt")
            XCTAssertLessThan(try similarity(base, scene(seed + 20, ev: -3)), 0.5, "Motiv \(seed), anderes Motiv")
        }
    }

    func testFlatImageMatchesNothing() throws {
        let black = scene(1, ev: -30)
        XCTAssertLessThan(try similarity(black, scene(1, ev: 0)), 0.1)
        XCTAssertLessThan(try similarity(black, black), 0.1)
    }

    func testWideBracketStaysTogether() throws {
        XCTAssertEqual(try names([("a.nef", 0, 0, 1), ("b.nef", 1, -3, 1), ("c.nef", 2, 2, 1)], maxDistance: 0),
                       [["a.nef", "b.nef", "c.nef"]])
    }

    func testNewMotifWithOtherExposureStillSplits() throws {
        XCTAssertEqual(try names([("a.nef", 0, 0, 1), ("b.nef", 1, -3, 2)], maxDistance: 0), [["a.nef"], ["b.nef"]])
    }

    /// Schwenk mit anderer Belichtung: getrennt, auch wenn Vision die Bilder ähnlich findet; nachts nicht.
    func testOtherViewSplitsDespiteSimilarFeatures() throws {
        XCTAssertEqual(try names([("a.nef", 0, 0, 1), ("b.nef", 1, -2, 2)], maxDistance: 9), [["a.nef"], ["b.nef"]])
        XCTAssertEqual(try names([("a.nef", 0, 0, 1), ("b.nef", 1, -2, 2)], maxDistance: 9, seconds: 10).count, 1)
        XCTAssertEqual(try names([("a.nef", 0, 0, 1), ("b.nef", 1, -30, 1)], maxDistance: 9).count, 1, "schwarzes Bild")
    }

    /// Panorama aus Belichtungsreihen: je Schwenk eine eigene Reihe, auch wenn Vision die Ausschnitte ähnlich findet.
    func testPanoramaOfBracketsSplitsPerPosition() throws {
        let shots: [(String, Double, Double, UInt64)] = [("1.orf", 0, 0, 1), ("2.orf", 0.1, -3, 1), ("3.orf", 0.2, 0, 2), ("4.orf", 0.3, -3, 2)]
        XCTAssertEqual(try names(shots, maxDistance: 0), [["1.orf", "2.orf"], ["3.orf", "4.orf"]])
    }

    /// Wiederholte Reihe vom Stativ bleibt eine Serie.
    func testRepeatedBracketStaysTogether() throws {
        let shots: [(String, Double, Double, UInt64)] = [("1.orf", 0, 0, 1), ("2.orf", 1, -3, 1), ("3.orf", 2, 0, 1), ("4.orf", 3, -3, 1)]
        XCTAssertEqual(try names(shots, maxDistance: 0), [["1.orf", "2.orf", "3.orf", "4.orf"]])
    }

    func testFinishedHDRDoesNotInterruptBracket() {
        let p = [photo("P_1.ORF", at: 0, ev: 0), photo("P_2.ORF", at: 0, ev: -3),
                 photo("P_3_HDR.dng", at: 0, ev: 2, width: 5900), photo("P_3.ORF", at: 0, ev: 2)]
        let s = SeriesGrouping.detect(p)
        XCTAssertEqual(s.map { $0.photos.map(\.fileName) }, [["P_1.ORF", "P_2.ORF", "P_3.ORF"], ["P_3_HDR.dng"]])
        XCTAssertEqual(s[0].kind, .exposure)
        // Ohne die Aufnahme dazu ist es eine Datei wie jede andere.
        XCTAssertEqual(SeriesGrouping.derived([p[2]]), [])
        XCTAssertEqual(SeriesGrouping.derived([photo("A_HDRtest.ORF", at: 0, ev: 0), photo("A.ORF", at: 0, ev: 0)]), [])
    }

    func testWithoutFeaturesLikeDetector() {
        let times: [Double] = [0, 20, 40, 300, 320, 340, 360, 700, 720]
        let p = times.enumerated().map { photo("\($0.offset).nef", at: $0.element, ev: Double($0.offset % 3)) }
        XCTAssertEqual(SeriesGrouping.detect(p), SeriesDetector.detect(p))
    }
}
