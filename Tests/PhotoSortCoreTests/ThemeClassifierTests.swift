import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import Vision
import XCTest
@testable import PhotoSortCore

final class ThemeClassifierTests: XCTestCase {
    private var dir: URL!

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("Thema-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws { try FileManager.default.removeItem(at: dir) }

    private func makeJPEG() throws -> URL {
        let ctx = try XCTUnwrap(CGContext(data: nil, width: 1200, height: 800, bitsPerComponent: 8, bytesPerRow: 0,
                                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        ctx.setFillColor(CGColor(red: 0.2, green: 0.5, blue: 0.8, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 1200, height: 800))
        ctx.setFillColor(CGColor(red: 0.9, green: 0.7, blue: 0.1, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: 500, y: 300, width: 200, height: 200))
        let url = dir.appendingPathComponent("bild.jpg")
        let dst = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(dst, try XCTUnwrap(ctx.makeImage()), nil)
        XCTAssertTrue(CGImageDestinationFinalize(dst))
        return url
    }

    /// Lauf über den Stapel; liefert die Zahl der Cache-Treffer.
    private func run(_ url: URL, _ cache: PhotoAnalysisCache) async -> (records: [PhotoCurationRecord], hits: Int) {
        let hits = Hits()
        let records = await PhotoAnalyzer.analyzeBatch(urls: [url], includeFaces: false, includeFeaturePrint: false,
                                                       cache: cache) { _, _, n in hits.value = n }
        return (records, hits.value)
    }

    private final class Hits: @unchecked Sendable { var value = 0 }

    func testPrecedence() {
        XCTAssertEqual(ThemeClassifier.theme(of: ["lake", "bird", "animal"]), .birds)
        XCTAssertEqual(ThemeClassifier.theme(of: ["animal", "insect"]), .insects)
        XCTAssertEqual(ThemeClassifier.theme(of: ["building", "mountain"]), .landscape)
        XCTAssertEqual(ThemeClassifier.theme(of: ["building"]), .city)
        XCTAssertEqual(ThemeClassifier.theme(of: ["structure", "outdoor"]), .other)
        XCTAssertEqual(ThemeClassifier.theme(of: [] as Set<String>), .other)
    }

    private func subject(_ full: [String: Float], crops: [String: Float] = [:]) -> PhotoTheme? {
        ThemeClassifier.mainSubject(full: full, highest: full.merging(crops, uniquingKeysWith: max))
    }

    func testBuildingsGoBeforeLandscapeOnlyWhenTheyDominate() {
        // Haus unter blauem Himmel: Vision nennt es „structure“ mit Fenstern, nicht „building“.
        XCTAssertEqual(subject(["structure": 0.7, "window": 0.5, "blue_sky": 0.9, "sky": 0.9, "land": 0.2]), .city)
        // Beleuchtetes Schloss bei Nacht, Treppe in einem Innenraum.
        XCTAssertEqual(subject(["structure": 0.35, "building": 0.15, "night_sky": 0.9, "sky": 0.9]), .city)
        XCTAssertEqual(subject(["structure": 0.4, "stairs": 0.2]), .city)
        // Hütte in den Bergen, Zaun ohne Gebäudeteile, bewachsenes Haus.
        XCTAssertNil(subject(["structure": 0.5, "roof": 0.4, "mountain": 0.8]))
        XCTAssertNil(subject(["structure": 0.9, "fence": 0.8]))
        XCTAssertNotEqual(subject(["structure": 0.4, "window": 0.2, "plant": 0.8]), .city)
    }

    func testPlantsWithoutKnownFlower() {
        XCTAssertEqual(subject(["plant": 0.4, "foliage": 0.3, "branch": 0.2]), .plants)
        // Kleine Blüte: erst im Ausschnitt sicher genug.
        XCTAssertNil(subject(["plant": 0.1]))
        XCTAssertEqual(subject(["plant": 0.1], crops: ["flower": 0.3]), .plants)
        // Wald, Wiese unter Himmel, Holzstapel mit etwas Grün.
        XCTAssertNil(subject(["plant": 0.8, "forest": 0.7]))
        XCTAssertNil(subject(["plant": 0.6, "sky": 0.9]))
        XCTAssertNil(subject(["plant": 0.3, "structure": 0.8]))
    }

    func testMainSubjectReplacesOnlyLandscapeAndOther() {
        XCTAssertEqual(ThemeClassifier.theme(of: ["structure", "blue_sky"], mainSubject: .city), .city)
        XCTAssertEqual(ThemeClassifier.theme(of: [] as Set<String>, mainSubject: .plants), .plants)
        XCTAssertEqual(ThemeClassifier.theme(of: ["bird", "structure"], mainSubject: .city), .birds)
        XCTAssertEqual(ThemeClassifier.theme(of: ["people", "structure"], mainSubject: .city), .people)
        XCTAssertEqual(ThemeClassifier.theme(of: ["insect"], mainSubject: .plants), .insects)
    }

    func testIdentifiersExistAndAreUnique() throws {
        let supported = Set(try VNClassifyImageRequest().supportedIdentifiers())
        let used = ThemeClassifier.identifiers.values.flatMap { $0 }
        XCTAssertEqual(ThemeClassifier.buildingParts.filter { !supported.contains($0) }, [])
        XCTAssertEqual((ThemeClassifier.greenery + ThemeClassifier.nature).filter { !supported.contains($0) }, [])
        XCTAssertEqual(used.filter { !supported.contains($0) }, [])
        XCTAssertEqual(used.count, Set(used).count)
        XCTAssertEqual(Set(ThemeClassifier.identifiers.keys), Set(PhotoTheme.selectable))
    }

    func testOldEntryGetsThemeAndKeepsValues() async throws {
        let url = try makeJPEG()
        let cache = PhotoAnalysisCache(url: dir.appendingPathComponent("cache.plist"))
        let old = PhotoAnalysisMetrics(aestheticScore: 0.42, isUtility: true, sharpness: 0.123, exposureQuality: 0.456,
                                       faceCount: 3, faceQuality: 0.9, featurePrintData: Data([1, 2, 3, 4]),
                                       cachedDate: Date(timeIntervalSince1970: 1_000), cachedCamera: "Testkamera",
                                       cachedDateIsEXIF: true, analyzedPixels: 360)
        cache.set(old, for: url)

        let first = await run(url, cache)
        XCTAssertEqual(first.hits, 0)
        var updated = try XCTUnwrap(cache.get(for: url))
        XCTAssertNotNil(updated.theme)
        XCTAssertEqual(updated.themeVersion, ThemeClassifier.version)
        XCTAssertEqual(first.records.first?.metrics, updated)
        updated.themeRaw = nil
        updated.themeVersion = nil
        XCTAssertEqual(updated, old)

        let second = await run(url, cache)
        XCTAssertEqual(second.hits, 1)
    }

    func testNewAnalysisHasTheme() throws {
        let metrics = PhotoAnalyzer.analyze(url: try makeJPEG(), includeFaces: false, includeFeaturePrint: false)
        XCTAssertNotNil(metrics.theme)
        // Bei zu niedriger Präzision gilt jedes Bild als Tier.
        XCTAssertNotEqual(metrics.theme, .animals)
        XCTAssertEqual(metrics.themeVersion, ThemeClassifier.version)
        XCTAssertEqual(metrics.analyzedPixels, 360)
    }

    func testUnreadableFileIsNotRetried() async throws {
        let url = dir.appendingPathComponent("kaputt.jpg")
        try Data("kein Bild".utf8).write(to: url)
        let cache = PhotoAnalysisCache(url: dir.appendingPathComponent("cache.plist"))
        cache.set(PhotoAnalysisMetrics(cachedDateIsEXIF: false, analyzedPixels: 0), for: url)

        let first = await run(url, cache)
        XCTAssertEqual(first.hits, 0)
        XCTAssertNil(cache.get(for: url)?.theme)
        XCTAssertEqual(first.records.first?.theme, .other)
        let second = await run(url, cache)
        XCTAssertEqual(second.hits, 1)
    }
}
