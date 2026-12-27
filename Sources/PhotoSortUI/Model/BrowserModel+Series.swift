import CoreGraphics
import Foundation
import PhotoSortCore
import Vision

/// Merkmale und kleine Vorschau einer Aufnahme für den Bildvergleich der Serienerkennung.
struct SeriesSample: @unchecked Sendable {
    let feature: VNFeaturePrintObservation?
    let thumbnail: CGImage

    /// Höchstens halb so viele Aufgaben wie Kerne, damit Vorschaubilder und Bedienung Vorrang behalten.
    static var parallelism: Int { max(1, ProcessInfo.processInfo.activeProcessorCount / 2) }

    private final class Box { let sample: SeriesSample; init(_ s: SeriesSample) { sample = s } }
    private static let cache: NSCache<NSString, Box> = {
        let c = NSCache<NSString, Box>()
        c.totalCostLimit = 256 << 20
        return c
    }()

    /// Aus dem Speicher oder neu gerechnet; der Schlüssel ändert sich mit Änderungsdatum und Größe der Datei.
    static func load(_ url: URL) -> SeriesSample? {
        let v = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
        let key = "\(url.path)|\(v?.contentModificationDate?.timeIntervalSince1970 ?? 0)|\(v?.fileSize ?? 0)" as NSString
        if let hit = cache.object(forKey: key) { return hit.sample }
        guard let th = Thumbnail.make(url, maxPixel: 360) else { return nil }
        let s = SeriesSample(feature: SeriesDetector.featurePrint(th), thumbnail: th)
        cache.setObject(Box(s), forKey: key, cost: th.bytesPerRow * th.height)
        return s
    }

    /// Verfeinert jede nach Aufnahmedaten gebildete Gruppe mit dem Bildvergleich. Einzelbilder brauchen keine
    /// Merkmale, und die Vorschauen einer Gruppe werden danach wieder frei.
    static func refine(_ groups: [Series], load: @escaping @Sendable (URL) -> SeriesSample?,
                       progress: @escaping @Sendable (Int, Int) async -> Void) async -> [Series]? {
        let total = groups.reduce(0) { $0 + ($1.photos.count > 1 ? $1.photos.count : 0) }
        var done = 0
        var out: [Series] = []
        for group in groups {
            if Task.isCancelled { return nil }
            guard group.photos.count > 1 else { out.append(group); continue }
            let urls = group.photos.map(\.url)
            var samples: [URL: SeriesSample] = [:]
            await withTaskGroup(of: (URL, SeriesSample?).self) { tasks in
                var next = 0
                func add() {
                    guard next < urls.count, !Task.isCancelled else { return }
                    let u = urls[next]
                    next += 1
                    tasks.addTask(priority: .utility) { (u, load(u)) }
                }
                for _ in 0..<parallelism { add() }
                for await (u, s) in tasks {
                    samples[u] = s
                    add()
                }
            }
            if Task.isCancelled { return nil }
            out += SeriesGrouping.detect(group.photos, features: samples.compactMapValues(\.feature),
                                         thumbnails: samples.mapValues(\.thumbnail))
            done += urls.count
            await progress(done, total)
        }
        return out
    }
}

/// Serien im Raster („Nach Serien gruppieren“). Erkannt wird auf allen Aufnahmen der Quelle; Filter verkleinern
/// die Serien nur.
extension BrowserModel {
    static let groupBySeriesKey = "PhotoSort.groupBySeries"

    /// Ändert die Art der Serie, zu der die Aufnahme `id` gehört.
    public func setSeriesKind(_ id: Series.ID, to kind: SeriesKind) {
        guard let group = detectedSeries.first(where: { $0.photos.contains { $0.url == id } }), group.photos.count > 1
        else { return }
        seriesKindOverrides[group.id] = kind
        refreshVisible()
    }

    /// Serien aus mehreren Aufnahmen lassen sich in ihrer Art ändern, der Abschnitt „Einzelbilder“ nicht.
    func canChangeSeriesKind(_ s: Series) -> Bool {
        detectedSeries.contains { g in g.photos.count > 1 && g.photos.contains { $0.url == s.id } }
    }

    /// Aus der Auswahl eine neue Serie bilden (wenn die automatische Gruppierung nicht passt).
    public func seriesFromSelection() -> Series? {
        let chosen = photos.filter { selection.selection.contains($0.url) }
        guard !chosen.isEmpty else { return nil }
        var o = SeriesDetector.Options()
        o.maxGap = .infinity
        o.maxFeatureDistance = .infinity
        o.maxFeatureDistanceBracket = .infinity
        return SeriesDetector.detect(chosen, options: o).max { $0.photos.count < $1.photos.count }
    }

    /// Alle Aufnahmen einer Serie wählen (Klick auf die Kopfzeile).
    public func selectSeries(_ s: Series) {
        guard let first = s.photos.first?.url else { return }
        selection.selection = Set(s.photos.map(\.url))
        selection.focus = first
        selection.anchor = first
        requestGridFocus()
    }

    /// Serien werden gebraucht: fürs Raster, eingebettet auch für die Host-App.
    private var wantsSeries: Bool { groupsBySeries || isEmbedded }

    func cancelSeriesRefinement() {
        seriesTask?.cancel()
        seriesTask = nil
        activity.finish(seriesActivityID)
        seriesActivityID = nil
    }

    /// Neue Quelle: Erkanntes verwerfen.
    func resetSeries() {
        cancelSeriesRefinement()
        detectionInput = []
        detectedSeries = []
        seriesKindOverrides = [:]
    }

    /// Erkennt neu, wenn sich die Aufnahmen geändert haben (Bewerten und Filtern ändern sie nicht).
    private func detectSeriesIfNeeded() {
        let input = editVariants.links.isEmpty ? photos : photos.filter { editVariants.link(of: $0.url) == nil }
        guard input != detectionInput else { return }
        // Nur Aufnahmen weggefallen (verschoben, gelöscht): Die Serien werden kleiner, nicht neu erkannt.
        if !input.isEmpty, input.count < detectionInput.count {
            let known = Dictionary(detectionInput.map { ($0.url, $0) }, uniquingKeysWith: { a, _ in a })
            if input.allSatisfy({ known[$0.url] == $0 }) { return }
        }
        // Solange Aufnahmedaten fehlen, würde jeder Schub neu gruppieren.
        if seriesPending, input.contains(where: { $0.width == 0 && !$0.isVideo }) { return }
        detectionInput = input
        cancelSeriesRefinement()
        detectedSeries = SeriesGrouping.detect(input)
        refineSeries()
    }

    /// Zweiter Durchgang mit Bildvergleich im Hintergrund; das Ergebnis erscheint in einem Schritt. Nicht auf
    /// Speicherkarten (zu langsam); Ordner, die nur wie eine Karte gesichtet werden, zählen nicht dazu.
    private func refineSeries() {
        let groups = detectedSeries, input = detectionInput
        guard let first = groups.first(where: { $0.photos.count > 1 })?.id,
              CardRatings.cardRoot(of: first) == nil else { return }
        let load = loadSeriesSample
        let id = activity.begin(title: L("Serien prüfen"), cancel: { [weak self] in self?.cancelSeriesRefinement() })
        seriesActivityID = id
        seriesTask = Task.detached(priority: .utility) { [weak self] in
            let refined = await SeriesSample.refine(groups, load: load) { [weak self] done, total in
                await self?.activity.update(id, title: L("Serien prüfen"), progress: Double(done) / Double(max(total, 1)))
            }
            await self?.adoptRefinedSeries(refined, for: input, activityID: id)
        }
    }

    private func adoptRefinedSeries(_ refined: [Series]?, for input: [PhotoInfo], activityID: UUID) {
        activity.finish(activityID)
        guard seriesActivityID == activityID else { return }
        seriesActivityID = nil
        guard let refined, input == detectionInput else { return }
        guard refined != detectedSeries else { return }
        let previous = selection.order
        detectedSeries = refined
        refreshVisible()
        selection.reconcile(previousOrder: previous)
    }

    /// Verteilt die sichtbaren Aufnahmen auf die erkannten Serien; aufeinanderfolgende Einzelbilder ergeben einen
    /// Abschnitt. Liefert die Aufnahmen in Rasterreihenfolge (ohne Gruppierung unverändert).
    func arrangeSeries(_ shown: [PhotoInfo]) -> [PhotoInfo] {
        guard wantsSeries else {
            if !series.isEmpty { series = []; seriesRoles = [:] }
            cancelSeriesRefinement()
            detectionInput = []
            detectedSeries = []
            return shown
        }
        detectSeriesIfNeeded()
        var left = Dictionary(shown.map { ($0.url, $0) }, uniquingKeysWith: { a, _ in a })
        // Varianten stehen hinter ihrem Original.
        var variants: [String: [PhotoInfo]] = [:]
        if !editVariants.links.isEmpty {
            for p in shown {
                if let l = editVariants.link(of: p.url) { variants[l.original, default: []].append(p) }
            }
        }
        var out: [Series] = []
        var roles: [String: Role] = [:]
        var singles = false
        func append(_ photos: [PhotoInfo], _ kind: SeriesKind, _ photoRoles: [Role]) {
            if photos.count == 1, singles {
                out[out.count - 1].photos += photos
                out[out.count - 1].roles += photoRoles
            } else {
                singles = photos.count == 1
                out.append(Series(photos: photos, kind: singles ? .single : kind, roles: photoRoles))
            }
        }
        for var group in detectedSeries {
            if let kind = seriesKindOverrides[group.id] { group.setKind(kind) }
            var photos: [PhotoInfo] = [], photoRoles: [Role] = []
            for (p, role) in zip(group.photos, group.roles) {
                guard let current = left.removeValue(forKey: p.url) else { continue }
                photos.append(current)
                photoRoles.append(role)
                // Ohne Varianten kein `standardizedFileURL`: Das fragt für jedes Foto das Dateisystem.
                guard !variants.isEmpty else { continue }
                for v in variants[current.url.standardizedFileURL.path] ?? [] where left.removeValue(forKey: v.url) != nil {
                    photos.append(v)
                    photoRoles.append(.unused)
                }
            }
            guard !photos.isEmpty else { continue }
            if photos.count > 1, group.kind != .single {
                for (p, role) in zip(photos, photoRoles) where role != .unused { roles[p.url.path] = role }
            }
            append(photos, group.kind, photoRoles)
        }
        // Noch nicht erkannt (Aufnahmedaten fehlen, Varianten ohne Original): als Einzelbilder.
        if !left.isEmpty {
            for p in shown where left[p.url] != nil { append([p], .single, [.base]) }
        }
        if series != out { series = out }
        if seriesRoles != roles { seriesRoles = roles }
        return groupsBySeries ? out.flatMap(\.photos) : shown
    }
}
