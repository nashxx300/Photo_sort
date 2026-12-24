import CoreGraphics
import Foundation
import Vision

/// Bildaufbau einer Vorschau, unabhängig von der Belichtung: Helligkeit und Kontrast sind örtlich herausgerechnet,
/// übrig bleiben Kanten und Flächenverlauf. So ist dieselbe Szene auch bei mehreren Blendenstufen Abstand erkennbar.
struct SceneStructure {
    let w: Int, h: Int
    /// Örtlich normierte Werte; 0, wo nichts zu sehen ist (zugelaufen, ausgefressen, glatte Fläche).
    let v: [Float]

    static let side = 96

    /// Anteil des Bilds, in dem etwas zu sehen ist (0…1). Fast schwarze oder leere Bilder liegen nahe 0.
    var detail: Double { Double(v.reduce(0) { $0 + $1 * $1 }) / Double(v.count) }

    init?(_ img: CGImage) {
        let s = Double(Self.side) / Double(max(img.width, img.height))
        let w = max(8, Int((Double(img.width) * s).rounded())), h = max(8, Int((Double(img.height) * s).rounded()))
        var px = [UInt8](repeating: 0, count: w * h)
        let ok = px.withUnsafeMutableBytes { b -> Bool in
            guard let c = CGContext(data: b.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                    space: CGColorSpaceCreateDeviceGray(),
                                    bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            c.interpolationQuality = .high
            c.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard ok else { return nil }
        let g = px.map { Float($0) }
        let r = 6
        let mean = Self.box(g, w, h, r), sq = Self.box(g.map { $0 * $0 }, w, h, r)
        self.w = w; self.h = h
        // Der Zusatz im Nenner hält Rauschen und JPEG-Stufen in glatten Flächen klein.
        v = (0..<w * h).map { (g[$0] - mean[$0]) / (max(0, sq[$0] - mean[$0] * mean[$0]) + 9).squareRoot() }
    }

    /// Mittelwert im Quadrat ±r, am Rand nur über vorhandene Punkte.
    static func box(_ a: [Float], _ w: Int, _ h: Int, _ r: Int) -> [Float] {
        var sum = [Double](repeating: 0, count: (w + 1) * (h + 1))
        for y in 0..<h {
            var row = 0.0
            for x in 0..<w {
                row += Double(a[y * w + x])
                sum[(y + 1) * (w + 1) + x + 1] = sum[y * (w + 1) + x + 1] + row
            }
        }
        var out = [Float](repeating: 0, count: w * h)
        for y in 0..<h {
            let y0 = max(0, y - r), y1 = min(h, y + r + 1)
            for x in 0..<w {
                let x0 = max(0, x - r), x1 = min(w, x + r + 1)
                let s = sum[y1 * (w + 1) + x1] - sum[y0 * (w + 1) + x1] - sum[y1 * (w + 1) + x0] + sum[y0 * (w + 1) + x0]
                out[y * w + x] = Float(s / Double((x1 - x0) * (y1 - y0)))
            }
        }
        return out
    }

    /// Größte Übereinstimmung (−1…1) über kleine Verschiebungen (aus der Hand gehalten).
    func similarity(_ o: SceneStructure, maxShift: Double = 0.1) -> Double {
        guard w == o.w, h == o.h else { return 0 }
        let m = Int((Double(max(w, h)) * maxShift).rounded())
        var best = -1.0
        v.withUnsafeBufferPointer { a in
            o.v.withUnsafeBufferPointer { b in
                for dy in -m...m {
                    for dx in -m...m {
                        var ab: Float = 0, aa: Float = 0, bb: Float = 0
                        for y in max(0, -dy)..<min(h, h - dy) {
                            let ra = y * w, rb = (y + dy) * w + dx
                            for x in max(0, -dx)..<min(w, w - dx) {
                                let p = a[ra + x], q = b[rb + x]
                                ab += p * q; aa += p * p; bb += q * q
                            }
                        }
                        if aa > 0, bb > 0 { best = max(best, Double(ab / (aa * bb).squareRoot())) }
                    }
                }
            }
        }
        return best
    }
}

/// Gruppiert Aufnahmen wie `SeriesDetector`, hält aber Belichtungsreihen mit großem Abstand zusammen.
///
/// Der Bildvergleich von Vision reagiert auf Helligkeit: Bei Sonnenuntergängen mit 3 bis 6 Blendenstufen Abstand liegt
/// dieselbe Szene bei 0,6–0,97 und wurde in Einzelbilder zerlegt. Den Grenzwert nur anzuheben hieße, bei
/// Zeitautomatik auch echte Motivwechsel zusammenzufassen (ebenfalls ab 0,6). Darum entscheidet dort der Bildaufbau.
public enum SeriesGrouping {
    /// Übereinstimmung, ab der zwei verschieden belichtete Aufnahmen dieselbe Szene zeigen. Gemessen an gut 50
    /// Landschaftsordnern: Reihen in schneller Folge ab 0,60, Motivwechsel bei gleicher Belichtung fast immer unter 0,5.
    static let minSimilarity = 0.55
    /// Nach einer längeren Pause strenger: Derselbe Horizont mit anderem Vordergrund erreicht bis 0,62.
    static let minSimilarityAfterPause = 0.70
    /// Bis zu dieser Pause (Sekunden, ohne die Belichtungszeit selbst) gilt die Folge als schnell.
    static let shortPause: TimeInterval = 5

    /// Wechselt die Belichtung, zeigt eine Übereinstimmung darunter einen anderen Ausschnitt, auch wenn Vision die
    /// Bilder ähnlich findet (Schwenk über ein Feld, Panorama aus Belichtungsreihen). In allen durchgesehenen Paaren
    /// unter 0,5 war der Ausschnitt ein anderer.
    static let otherView = 0.5
    /// Darunter (`SceneStructure.detail`) ist zu wenig zu sehen, um einen anderen Ausschnitt zu behaupten.
    static let minDetail = 0.1

    /// `features` und `thumbnails` wie bei `SeriesDetector.detect`; ohne sie zählen nur die Aufnahmedaten.
    public static func detect(_ photos: [PhotoInfo], features: [URL: VNFeaturePrintObservation] = [:],
                              thumbnails: [URL: CGImage] = [:],
                              options o: SeriesDetector.Options = .init()) -> [Series] {
        // Fertige HDR- und Panoramadateien tragen die Uhrzeit ihrer Aufnahmen und fielen mitten in deren Reihe.
        let made = derived(photos)
        guard !made.isEmpty else { return group(photos, features, thumbnails, o) }
        let all = group(photos.filter { !made.contains($0.url) }, features, thumbnails, o)
            + photos.filter { made.contains($0.url) }.map { Series(photos: [$0], kind: .single, roles: [.base]) }
        // Der Detektor sortiert nach Zeit; die fertigen Dateien an ihrer Stelle einreihen.
        return all.enumerated().sorted {
            let a = $0.element.photos[0].date, b = $1.element.photos[0].date
            if a != b { return (a ?? .distantFuture) < (b ?? .distantFuture) }
            return $0.offset < $1.offset
        }.map(\.element)
    }

    /// Dateien wie „X_HDR.dng“, „X_Panorama 1.tif“ oder „X-Pano.dng“, wenn die Aufnahme X auch da ist.
    static func derived(_ photos: [PhotoInfo]) -> Set<URL> {
        func stem(_ u: URL) -> String { u.deletingPathExtension().lastPathComponent }
        let stems = Set(photos.map { stem($0.url) })
        return Set(photos.map(\.url).filter { u in
            let s = stem(u)
            guard let m = s.range(of: "[-_ ](HDR|Pano(rama)?)([-_ (].*)?$", options: [.regularExpression, .caseInsensitive])
            else { return false }
            return stems.contains(String(s[..<m.lowerBound]))
        })
    }

    private static func group(_ photos: [PhotoInfo], _ features: [URL: VNFeaturePrintObservation],
                              _ thumbnails: [URL: CGImage], _ o: SeriesDetector.Options) -> [Series] {
        // Zeit, Kamera, Objektiv, Brennweite und Bildgröße prüft der Detektor; hier wird nur nach Motiv geteilt.
        let coarse = SeriesDetector.detect(photos, options: o)
        guard !features.isEmpty else { return coarse }
        var structures: [URL: SceneStructure] = [:]
        func structure(_ u: URL) -> SceneStructure? {
            if let s = structures[u] { return s }
            let s = thumbnails[u].flatMap(SceneStructure.init)
            structures[u] = s
            return s
        }
        var plain = o   // Einordnung einer fertigen Gruppe, ohne sie nochmals zu teilen
        plain.maxGap = .infinity
        return coarse.flatMap { c -> [Series] in
            var groups: [[PhotoInfo]] = []
            for p in c.photos {
                if let g = groups.last, sameScene(g, p, features: features, structure: structure, o) {
                    groups[groups.count - 1].append(p)
                } else {
                    groups.append([p])
                }
            }
            return groups.flatMap { SeriesDetector.detect($0, thumbnails: thumbnails, options: plain) }
        }
    }

    /// Wie im Detektor: Vergleich mit der Aufnahme der Gruppe, deren Belichtung am nächsten liegt (bei Gleichstand die
    /// jüngste). Der Bildaufbau entscheidet, wenn die Belichtung abweicht und die Merkmale zu weit auseinanderliegen,
    /// und trennt andere Ausschnitte, sobald die Belichtung wechselt.
    private static func sameScene(_ group: [PhotoInfo], _ b: PhotoInfo, features: [URL: VNFeaturePrintObservation],
                                  structure: (URL) -> SceneStructure?, _ o: SeriesDetector.Options) -> Bool {
        let ev = b.exposureValue ?? 0
        guard let last = group.last, let eb = features[b.url],
              let ref = group.reversed().filter({ features[$0.url] != nil })
                .min(by: { abs(($0.exposureValue ?? 0) - ev) < abs(($1.exposureValue ?? 0) - ev) }),
              let ea = features[ref.url] else { return true }
        var d: Float = 0
        guard (try? ea.computeDistance(&d, to: eb)) != nil else { return true }
        if abs((ref.exposureValue ?? 0) - ev) < o.exposureStep {
            guard d <= o.maxFeatureDistance else { return false }
            // Freihandserien mit gleicher Belichtung wie bisher nur nach Merkmalen.
            return abs((last.exposureValue ?? 0) - ev) < o.exposureStep || !otherView(ref, b, structure, o)
        }
        if d <= o.maxFeatureDistanceBracket { return !otherView(ref, b, structure, o) }
        guard let sa = structure(ref.url), let sb = structure(b.url) else { return false }
        var pause = TimeInterval.infinity
        if let da = last.date, let db = b.date { pause = db.timeIntervalSince(da) - (last.exposureTime ?? 0) }
        return sa.similarity(sb) >= (pause <= shortPause ? minSimilarity : minSimilarityAfterPause)
    }

    /// Zeigen die beiden sicher einen anderen Ausschnitt? Nachts wandern die Sterne und der Rest ist dunkel: dort nie.
    private static func otherView(_ a: PhotoInfo, _ b: PhotoInfo, _ structure: (URL) -> SceneStructure?,
                                  _ o: SeriesDetector.Options) -> Bool {
        guard max(a.exposureTime ?? 0, b.exposureTime ?? 0) < o.nightExposure,
              let sa = structure(a.url), let sb = structure(b.url),
              min(sa.detail, sb.detail) >= minDetail else { return false }
        return sa.similarity(sb) < otherView
    }
}
