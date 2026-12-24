import CoreImage
import XCTest
@testable import PhotoExport
@testable import PhotoSortCore

/// Export: sieht aus wie die Vorschau, verschweigt nichts und zeigt nach einem Dateiwechsel nicht das alte Bild.
final class ExportFidelityTests: XCTestCase {
    private var dir: URL!
    private let area = CGRect(x: 0, y: 0, width: 200, height: 100)

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appending(path: "ps-export-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    private func jpeg(_ name: String, _ color: CIColor = .red) throws -> URL {
        let u = dir.appending(path: name)
        try CIContext().writeJPEGRepresentation(of: CIImage(color: color).cropped(to: area), to: u,
                                                colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
        return u
    }

    private func pixel(_ image: CGImage, x: Double, y: Double = 0.5) -> [Int] {
        var px = [UInt8](repeating: 0, count: 4)
        let i = CIImage(cgImage: image)
        CIContext().render(i, toBitmap: &px, rowBytes: 4,
                           bounds: CGRect(x: (i.extent.width * x).rounded(), y: (i.extent.height * y).rounded(), width: 1, height: 1),
                           format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        return px.prefix(3).map(Int.init)
    }

    /// HDR-Foto (iPhone): Der Lichter-Regler holt Zeichnung über Weiß zurück, im Export wie in der Vorschau.
    func testHighlightsMatchPreviewInAllExports() throws {
        let u = dir.appending(path: "hdr.heic"), linear = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
        func gray(_ v: CGFloat) -> CIColor { CIColor(red: v, green: v, blue: v, colorSpace: linear)! }
        let image = CIImage(color: gray(3)).cropped(to: CGRect(x: 100, y: 0, width: 100, height: 100))
            .composited(over: CIImage(color: gray(1.2)).cropped(to: area))
        try CIContext().writeHEIF10Representation(of: image, to: u, colorSpace: CGColorSpace(name: CGColorSpace.itur_2100_PQ)!)
        var s = QuickDevelopSettings()
        s.highlights = -1

        let preview = try XCTUnwrap(QuickDevelopRenderer.renderPreview(url: u, maxLongEdge: 0, settings: s))
        let book = try XCTUnwrap(QuickDevelopRenderer.renderForExport(url: u, settings: s, maxLongEdge: 0))
        let ci = try ImageExporter.loadCIImage(from: u, develop: s)
        let export = try XCTUnwrap(CIContext().createCGImage(ci, from: ci.extent.integral))
        for x in [0.25, 0.75] {
            XCTAssertEqual(Double(pixel(book, x: x)[0]), Double(pixel(preview, x: x)[0]), accuracy: 3, "Fotobuch bei \(x)")
            XCTAssertEqual(Double(pixel(export, x: x)[0]), Double(pixel(preview, x: x)[0]), accuracy: 3, "Exportieren bei \(x)")
        }
    }

    func testMissingPhotosAreReported() async throws {
        let there = try jpeg("1.jpg"), gone = dir.appending(path: "2.jpg")
        for numbered in [true, false] {
            var o = PhotobookExportOptions(destinationFolder: dir.appending(path: "Buch \(numbered)"))
            o.chronologicalNumbering = numbered
            let r = await PhotobookExporter.export(urls: [there, gone], developStore: QuickDevelopStore(), options: o)
            XCTAssertEqual(r.exported.count, 1)
            XCTAssertEqual(r.errors.count, 1)
            XCTAssertTrue(r.errors.first?.contains("2.jpg") == true)
        }
    }

    /// Scheitert ein Rezept, zählen die Dateien der anderen trotzdem.
    func testOneFailingRecipeKeepsTheOthers() throws {
        let photo = try jpeg("1.jpg"), out = dir.appending(path: "Ziel")
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        try Data().write(to: out.appending(path: "Belegt"))   // Datei statt Ordner
        var blocked = ExportRecipe(name: "B", format: .jpeg, colorSpace: .sRGB)
        blocked.folder = "Belegt"
        let good = ExportRecipe(name: "A", format: .jpeg, colorSpace: .sRGB)
        let r = ImageExporter.batchExport(photos: [photo], recipes: [good, blocked, good], destinationFolder: out)
        XCTAssertEqual(r.written.count, 2)
        XCTAssertEqual(r.failed.count, 1)
    }

    func testPreviewFollowsReplacedFile() throws {
        let u = try jpeg("1.jpg", .red)
        var s = QuickDevelopSettings()
        s.contrast = 0.1
        XCTAssertGreaterThan(pixel(try XCTUnwrap(QuickDevelopRenderer.renderPreview(url: u, maxLongEdge: 100, settings: s)), x: 0.5)[0], 200)
        try FileManager.default.removeItem(at: u)
        _ = try jpeg("1.jpg", .blue)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: 60)], ofItemAtPath: u.path)
        let after = pixel(try XCTUnwrap(QuickDevelopRenderer.renderPreview(url: u, maxLongEdge: 100, settings: s)), x: 0.5)
        XCTAssertLessThan(after[0], 60)
        XCTAssertGreaterThan(after[2], 200)
    }
}
