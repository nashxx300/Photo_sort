import Accelerate
import CoreGraphics
import Foundation
import ImageIO
import Vision

/// Schneller, binärer lokaler Cache für Bildanalyse-Ergebnisse (`analysis_cache_v2.plist`).
/// Binäre PropertyLists sind bei tausenden FeaturePrint-Vektoren ~10× schneller als JSON+Base64.
public final class PhotoAnalysisCache: @unchecked Sendable {
    private var entries: [String: PhotoAnalysisMetrics]
    private let url: URL
    private let lock = NSLock()
    private var dirty = false

    public static var defaultURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Photo_sort", isDirectory: true)
            .appendingPathComponent("analysis_cache_v2.plist")
    }

    public init(url: URL = PhotoAnalysisCache.defaultURL) {
        self.url = url
        if let data = try? Data(contentsOf: url),
           let decoded = try? PropertyListDecoder().decode([String: PhotoAnalysisMetrics].self, from: data) {
            self.entries = decoded
        } else {
            self.entries = [:]
        }
    }

    public static func cacheKey(for fileURL: URL) -> String {
        let vals = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
        let size = vals?.fileSize ?? 0
        let mtime = Int(vals?.contentModificationDate?.timeIntervalSince1970 ?? 0)
        return "\(fileURL.standardizedFileURL.path)|\(size)|\(mtime)"
    }

    public func get(for fileURL: URL) -> PhotoAnalysisMetrics? {
        let k = Self.cacheKey(for: fileURL)
        lock.lock()
        defer { lock.unlock() }
        return entries[k]
    }

    public func set(_ metrics: PhotoAnalysisMetrics, for fileURL: URL) {
        let k = Self.cacheKey(for: fileURL)
        lock.lock()
        entries[k] = metrics
        dirty = true
        lock.unlock()
    }

    public func save() {
        lock.lock()
        guard dirty else { lock.unlock(); return }
        let snapshot = entries
        dirty = false
        lock.unlock()
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let enc = PropertyListEncoder()
            enc.outputFormat = .binary
            let data = try enc.encode(snapshot)
            try data.write(to: url, options: .atomic)
        } catch {
            // Cache-Fehler sind unkritisch.
        }
    }
}

/// Lokale Bildanalyse via macOS Vision (Neural Engine) + schneller Schärfe-/Belichtungs-Auswertung.
/// Optimiert für große Urlaubsarchive (3.000–4.000+ Fotos):
/// - Einziger I/O-Durchgang pro Datei (EXIF + 360px-Vorschau aus derselben `CGImageSource`)
/// - `autoreleasepool` pro Bild verhindert Speicheranstieg
/// - Optionale Requests (Gesichter/FeaturePrints nur wenn aktiviert)
/// - Rohdaten-FeaturePrints + binärer Cache + periodisches Zwischenspeichern
public enum PhotoAnalyzer {
    private static let exifDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return f
    }()

    /// Liest EXIF-Datum, Kamera und eine schnelle 360px-Vorschau in einem einzigen Dateizugriff.
    /// Liest nur das EXIF-/TIFF-Aufnahmedatum (ohne Vorschau). `nil`, wenn keines vorhanden ist.
    public static func exifDate(of url: URL) -> Date? {
        guard !MediaTypes.isVideo(url),
              let src = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] else {
            return nil
        }
        return exifDate(from: props)
    }

    private static func exifDate(from props: [CFString: Any]) -> Date? {
        let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any]
        let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        guard let s = (exif?[kCGImagePropertyExifDateTimeOriginal] as? String)
            ?? (exif?[kCGImagePropertyExifDateTimeDigitized] as? String)
            ?? (tiff?[kCGImagePropertyTIFFDateTime] as? String) else {
            return nil
        }
        return exifDateFormatter.date(from: s)
    }

    private static func imageSource(_ url: URL) -> CGImageSource? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              Thumbnail.isReasonableSize(src) else { return nil }
        return src
    }

    /// `themeImage` ist das größere Bild für die Themen-Erkennung; `cg` bleibt die Grundlage aller übrigen Werte.
    private static func loadPreviewAndEXIF(url: URL, maxPixel: Int = 360)
        -> (cg: CGImage?, themeImage: CGImage?, date: Date?, camera: String?, isEXIF: Bool) {
        if MediaTypes.isVideo(url) {
            let frame = Thumbnail.make(url, maxPixel: maxPixel)
            return (frame, frame, nil, nil, false)
        }
        guard let src = imageSource(url) else { return (nil, nil, nil, nil, false) }

        var date: Date? = nil
        var camera: String? = nil
        var isEXIF = false
        if let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] {
            let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
            date = exifDate(from: props)
            isEXIF = date != nil
            if let model = tiff?[kCGImagePropertyTIFFModel] as? String {
                camera = model.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        if date == nil {
            date = (try? url.resourceValues(forKeys: [.creationDateKey]))?.creationDate
        }

        let cg = Thumbnail.scaled(src, maxPixel: maxPixel)
        return (cg, Thumbnail.forClassification(src) ?? cg, date, camera, isEXIF)
    }

    /// Nur das Thema, für Cache-Einträge ohne aktuellen Stand. `nil`, wenn das Bild nicht lesbar ist.
    private static func detectTheme(url: URL) -> PhotoTheme? {
        autoreleasepool {
            let image: CGImage?
            if MediaTypes.isVideo(url) {
                image = Thumbnail.make(url, maxPixel: 360)
            } else {
                image = imageSource(url).flatMap { Thumbnail.forClassification($0) ?? Thumbnail.scaled($0, maxPixel: 360) }
            }
            return image.map { ThemeClassifier.theme(of: $0) }
        }
    }

    /// Analysiert eine einzelne Bilddatei anhand einer schnellen 360px-Vorschau.
    public static func analyze(
        url: URL,
        includeFaces: Bool = true,
        includeFeaturePrint: Bool = true
    ) -> PhotoAnalysisMetrics {
        autoreleasepool {
            let (cg, themeImage, date, camera, isEXIF) = loadPreviewAndEXIF(url: url, maxPixel: 360)
            guard let cg else {
                return PhotoAnalysisMetrics(
                    aestheticScore: -0.5,
                    isUtility: true,
                    sharpness: 0,
                    exposureQuality: 0,
                    cachedDate: date,
                    cachedCamera: camera,
                    cachedDateIsEXIF: isEXIF,
                    analyzedPixels: 0,
                    themeVersion: ThemeClassifier.version
                )
            }

            let (sharpness, exposure) = computeSharpnessAndExposure(cg)

            var aestheticScore: Float = 0
            var isUtility = false
            var faceCount = 0
            var faceQuality: Float = 0
            var featureData: Data? = nil

            let handler = VNImageRequestHandler(cgImage: cg, options: [:])
            let aestheticsReq = VNCalculateImageAestheticsScoresRequest()
            var requests: [VNRequest] = [aestheticsReq]

            var featureReq: VNGenerateImageFeaturePrintRequest?
            if includeFeaturePrint {
                let req = VNGenerateImageFeaturePrintRequest()
                featureReq = req
                requests.append(req)
            }

            var faceReq: VNDetectFaceCaptureQualityRequest?
            if includeFaces {
                let req = VNDetectFaceCaptureQualityRequest()
                faceReq = req
                requests.append(req)
            }

            do {
                try handler.perform(requests)
                if let obs = aestheticsReq.results?.first {
                    aestheticScore = obs.overallScore
                    isUtility = obs.isUtility
                }
                if let fp = featureReq?.results?.first, fp.elementType == .float {
                    featureData = fp.data
                }
                if let faces = faceReq?.results, !faces.isEmpty {
                    faceCount = faces.count
                    faceQuality = faces.compactMap(\.faceCaptureQuality).max() ?? 0.5
                }
            } catch {
                // Falls ein Vision-Request fehlschlägt, bleiben die Pixel-Metriken erhalten.
            }

            return PhotoAnalysisMetrics(
                aestheticScore: aestheticScore,
                isUtility: isUtility,
                sharpness: sharpness,
                exposureQuality: exposure,
                faceCount: faceCount,
                faceQuality: faceQuality,
                featurePrintData: featureData,
                cachedDate: date,
                cachedCamera: camera,
                cachedDateIsEXIF: isEXIF,
                analyzedPixels: max(cg.width, cg.height),
                theme: themeImage.map { ThemeClassifier.theme(of: $0) },
                themeVersion: ThemeClassifier.version
            )
        }
    }

    /// Analysiert eine Liste von Fotos parallel (mit binärem Cache, Zwischenspeicherung, Fortschritt und Abbruch).
    public static func analyzeBatch(
        urls: [URL],
        includeFaces: Bool = true,
        includeFeaturePrint: Bool = true,
        cache: PhotoAnalysisCache = PhotoAnalysisCache(),
        progress: @escaping @Sendable (Int, Int, Int) -> Void = { _, _, _ in }
    ) async -> [PhotoCurationRecord] {
        let total = urls.count
        guard total > 0 else { return [] }

        // 4 parallele Worker lasten Neural Engine + SSD optimal aus ohne ANE-Contention.
        let maxConcurrent = max(2, min(ProcessInfo.processInfo.activeProcessorCount, 4))
        var results = [PhotoCurationRecord?](repeating: nil, count: total)
        var completed = 0
        var cacheHits = 0
        var newlyAnalyzed = 0

        await withTaskGroup(of: (Int, PhotoCurationRecord, Bool).self) { group in
            var nextIndex = 0

            func enqueue(_ idx: Int) {
                let url = urls[idx].standardizedFileURL
                group.addTask(priority: .userInitiated) {
                    let isRAW = MediaTypes.rawExtensions.contains(url.pathExtension.lowercased())
                    let metrics: PhotoAnalysisMetrics
                    let fromCache: Bool
                    if var cached = cache.get(for: url), isRAW || cached.analyzedPixels != nil {
                        if cached.cachedDateIsEXIF == nil {
                            // Älterer Cache-Eintrag: Herkunft des Datums nachträglich bestimmen (nur EXIF-Header lesen).
                            if let exif = Self.exifDate(of: url) {
                                cached.cachedDate = exif
                                cached.cachedDateIsEXIF = true
                            } else {
                                cached.cachedDateIsEXIF = false
                            }
                            cache.set(cached, for: url)
                        }
                        // Zählt nicht als Treffer, damit Fortschritt und Zwischenspeichern stimmen.
                        let themeIsCurrent = cached.themeVersion == ThemeClassifier.version
                        if !themeIsCurrent {
                            cached.themeRaw = Self.detectTheme(url: url)?.rawValue
                            cached.themeVersion = ThemeClassifier.version
                            cache.set(cached, for: url)
                        }
                        metrics = cached
                        fromCache = themeIsCurrent
                    } else {
                        let computed = Self.analyze(
                            url: url,
                            includeFaces: includeFaces,
                            includeFeaturePrint: includeFeaturePrint
                        )
                        cache.set(computed, for: url)
                        metrics = computed
                        fromCache = false
                    }

                    // Sidecar-Bewertung schnell lesen (nur kleine XMP/COS-Datei, kein RAW-Open)
                    let stub = PhotoInfo(url: url, date: metrics.cachedDate, width: 0, height: 0, orientation: 1)
                    let rating = Library.rating(for: stub)

                    let rec = PhotoCurationRecord(
                        url: url,
                        date: metrics.cachedDate,
                        camera: metrics.cachedCamera,
                        isRAW: isRAW,
                        userStars: rating.stars,
                        metrics: metrics,
                        hasEXIFDate: metrics.cachedDateIsEXIF ?? false
                    )
                    return (idx, rec, fromCache)
                }
            }

            while nextIndex < min(maxConcurrent, total) {
                if Task.isCancelled { break }
                enqueue(nextIndex)
                nextIndex += 1
            }

            for await (idx, rec, fromCache) in group {
                results[idx] = rec
                completed += 1
                if fromCache {
                    cacheHits += 1
                } else {
                    newlyAnalyzed += 1
                    if newlyAnalyzed % 250 == 0 {
                        cache.save()
                    }
                }
                if completed % 8 == 0 || completed == total {
                    progress(completed, total, cacheHits)
                }
                if !Task.isCancelled && nextIndex < total {
                    enqueue(nextIndex)
                    nextIndex += 1
                }
            }
        }

        cache.save()
        return results.compactMap { $0 }
    }

    /// Schnelle Graustufen-Schärfe (Laplacian-Varianz) und Belichtungs-Ausgewogenheit auf 128px-Sample.
    static func computeSharpnessAndExposure(_ cg: CGImage) -> (sharpness: Float, exposure: Float) {
        let w = min(128, max(16, cg.width))
        let h = min(128, max(16, cg.height))
        var pixels = [UInt8](repeating: 0, count: w * h)
        let colorSpace = CGColorSpaceCreateDeviceGray()
        guard let ctx = CGContext(
            data: &pixels,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else {
            return (0.5, 0.7)
        }
        ctx.interpolationQuality = .low
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))

        var sumLum: Double = 0
        var clippedDark = 0
        var clippedBright = 0
        for p in pixels {
            sumLum += Double(p)
            if p < 12 { clippedDark += 1 }
            else if p > 245 { clippedBright += 1 }
        }
        let n = Double(pixels.count)
        let meanLum = (sumLum / n) / 255.0
        let clipRatio = Double(clippedDark + clippedBright) / n
        let meanPenalty = abs(meanLum - 0.48) * 1.4
        let exposure = Float(max(0, min(1, 1.0 - clipRatio * 1.5 - max(0, meanPenalty - 0.25))))

        var lapSum: Double = 0
        var lapSqSum: Double = 0
        var count: Double = 0
        if w > 2 && h > 2 {
            for y in 1..<(h - 1) {
                let row = y * w
                let up = (y - 1) * w
                let down = (y + 1) * w
                for x in 1..<(w - 1) {
                    let c = Double(pixels[row + x])
                    let lap = Double(pixels[up + x]) + Double(pixels[down + x])
                        + Double(pixels[row + x - 1]) + Double(pixels[row + x + 1]) - 4.0 * c
                    lapSum += lap
                    lapSqSum += lap * lap
                    count += 1
                }
            }
        }
        let variance = count > 0 ? max(0, (lapSqSum / count) - pow(lapSum / count, 2)) : 0
        let sharpness = Float(max(0, min(1, log10(1.0 + variance) / 3.4)))
        return (sharpness, exposure)
    }
}
