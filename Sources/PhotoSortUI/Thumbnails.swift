import AppKit
import PhotoSortCore
import SwiftUI

/// Hilfsfunktion für die Thumbnail-Pixelgröße passend zur Kachelgröße in Punkten.
public enum PhotoSortSizing {
    public static func pixels(_ points: Double) -> Int {
        points <= 200 ? 400 : points <= 380 ? 800 : 1400
    }
}

/// Lädt Vorschaubilder im Hintergrund (eingebettetes JPEG der RAWs) und hält sie im Speicher sowie
/// (für Raster-/Filmstreifen-Miniaturen bis 800 px) persistent auf der lokalen SSD (`ThumbnailDiskCache`).
public final class ThumbnailCache: @unchecked Sendable {
    public static let shared = ThumbnailCache()
    /// Kantenlänge des Bilds, aus dem der Inspektor das Histogramm zählt.
    static let histogramSize = 256
    /// RAM-Cache für Miniaturen und Bildschirm-Vorschauen (400 / 800 / 1600 / 2400 px).
    private let cache = NSCache<NSString, CGImage>()
    /// Eigener kleiner RAM-Cache für Vollauflösung (`size == 0`, ~180 MB je 45-MP-Bild),
    /// damit 100-%-Zooms niemals die schnellen Raster-/Filmstreifen-Miniaturen verdrängen.
    private let fullResCache = NSCache<NSString, CGImage>()
    /// Schnelle Queue für Raster, Filmstreifen und Lupe-Vorschau (mit Prioritäten).
    private let queue = OperationQueue()
    /// Eigene Queue für schwere Vollauflösungs-Dekodierungen, blockiert niemals Vorschauen.
    private let fullResQueue = OperationQueue()
    /// Laufende und wartende Ladevorgänge je Schlüssel: Wer dasselbe Bild will, hängt sich an, statt es ein zweites
    /// Mal zu dekodieren (Vorabladen und Anzeige im Einzelbild).
    private var jobs: [String: Job] = [:]
    private var nextWaiter = 0
    /// Zählt je Pfad hoch, wenn dort eine andere Datei liegen kann; `allVersion` gilt für alle Pfade.
    private var versions: [String: Int] = [:]
    private var allVersion = 0
    /// Größe und Datum der Dateien, aus denen Bilder geladen wurden (`nil` = nicht erreichbar, z. B. Offline-Vorschau).
    /// `order` steigt mit jeder Benutzung.
    private var seen: [String: (signature: FileSignature?, order: Int)] = [:]
    private static let maxSeen = 4000
    private var isChecking = false
    private let checkQueue = DispatchQueue(label: "io.github.nashxx300.PhotoSort.imageCheck", qos: .utility)
    /// Ersatz, wenn das Original nicht erreichbar ist (Tests setzen einen eigenen Ordner).
    var offline = OfflinePreviews.shared
    private let lock = NSLock()

    private final class Job: @unchecked Sendable {
        var waiters: [Int: CheckedContinuation<CGImage?, Never>] = [:]
        weak var operation: BlockOperation?
        /// Jemand zeigt das Bild; beim reinen Vorabladen auf die Platte bleibt es nicht im Speicher.
        var isShown = false
    }

    public init() {
        cache.countLimit = 4000
        let physical = ProcessInfo.processInfo.physicalMemory
        cache.totalCostLimit = Int(min(physical / 8, 4 << 30))

        fullResCache.countLimit = 4
        fullResCache.totalCostLimit = Int(min(physical / 16, 1 << 30))

        let cores = ProcessInfo.processInfo.activeProcessorCount
        queue.maxConcurrentOperationCount = min(max(cores, 6), 10)
        queue.qualityOfService = .userInitiated

        fullResQueue.maxConcurrentOperationCount = 2
        fullResQueue.qualityOfService = .utility
    }

    /// Unter diesen Pfaden liegt nicht mehr dasselbe Foto (verschoben, umbenannt, gelöscht): Bilder neu lesen.
    func forget(_ urls: some Sequence<URL>) {
        lock.withLock { for u in urls { invalidate(u.path) } }
        ImageRevision.bump()
    }

    /// Nur mit `lock` aufrufen.
    private func invalidate(_ path: String) {
        versions[path, default: 0] += 1
        seen[path] = nil
    }

    /// Ändert sich, sobald das Bild neu zu laden ist. Ansichten fragen über `ImageRevision` und laden dann nur Betroffene.
    func version(of url: URL) -> String { lock.withLock { version(url.path) } }

    private func version(_ path: String) -> String { "\(allVersion).\(versions[path] ?? 0)" }

    /// Sieht im Hintergrund nach, ob sich Dateien seit dem Laden geändert haben, zuletzt gezeigte zuerst.
    func checkForChanges(completion: (@Sendable () -> Void)? = nil) {
        let paths = lock.withLock { () -> [String] in
            guard !isChecking else { return [] }
            isChecking = !seen.isEmpty
            return seen.sorted { $0.value.order > $1.value.order }.map(\.key)
        }
        checkQueue.async { [self] in
            var changed = false
            for (i, path) in paths.enumerated() {
                // Gesammelt melden: Bei vielen Änderungen lüden die Ansichten sonst nach jeder einzelnen.
                if changed, i % 64 == 0 { ImageRevision.bump(); changed = false }
                // Nicht erreichbar (Laufwerk abgesteckt, Datei gelöscht): Das vorhandene Bild ist besser als keines.
                guard let now = FileSignature(path) else { continue }
                lock.withLock {
                    guard let old = seen[path], old.signature != now else { return }
                    invalidate(path)
                    changed = true
                }
            }
            if changed { ImageRevision.bump() }
            if !paths.isEmpty { lock.withLock { isChecking = false } }
            completion?()
        }
    }

    /// Merkt sich, aus welchem Stand der Datei gleich geladen wird. Andere Größen aus einem älteren Stand sind überholt.
    private func remember(_ path: String) {
        let now = FileSignature(path)
        let changed = lock.withLock { () -> Bool in
            nextWaiter += 1
            if let old = seen[path], let now, old.signature != now { invalidate(path); return true }
            seen[path] = (now, nextWaiter)
            if seen.count > Self.maxSeen * 3 / 2 {
                for (p, _) in seen.sorted(by: { $0.value.order < $1.value.order }).prefix(seen.count - Self.maxSeen) { seen[p] = nil }
            }
            return false
        }
        if changed { ImageRevision.bump() }
    }

    /// Wie `forget`, wenn sich ein ganzer Ordner geändert hat.
    func forgetAll() {
        lock.withLock { allVersion += 1; seen = [:] }
        cache.removeAllObjects()
        fullResCache.removeAllObjects()
        ImageRevision.bump()
    }

    public func cached(_ url: URL, size: Int) -> CGImage? {
        let k = key(url, size) as NSString
        return size == 0 ? fullResCache.object(forKey: k) : cache.object(forKey: k)
    }

    /// Lädt das Bild in voller Auflösung für die 100-%-Ansicht (gecached mit Schlüssel `size == 0`).
    public func loadFullResolution(_ url: URL) async -> CGImage? {
        await load(url, size: 0, priority: .normal)
    }

    /// Liefert nil, wenn die Aufgabe abgebrochen wurde (Zelle aus dem Bild gerollt, weitergeblättert).
    public func load(_ url: URL, size: Int, priority: Operation.QueuePriority = .normal) async -> CGImage? {
        await load(url, size: size, priority: priority, isShown: true)
    }

    /// Erzeugt Miniaturen (bis 800 px) im Voraus auf der Platte, wenige gleichzeitig und mit niedriger Priorität:
    /// Was gerade zu sehen ist, geht vor. Endet, sobald die Aufgabe abgebrochen wird.
    func prefetch(_ urls: [URL], size: Int, parallel: Int = 4) async {
        guard size > 0, size <= 800 else { return }
        await withTaskGroup(of: Void.self) { group in
            var rest = urls.makeIterator()
            func add() {
                guard !Task.isCancelled, let u = rest.next() else { return }
                group.addTask(priority: .utility) {
                    guard !Task.isCancelled, self.cached(u, size: size) == nil,
                          !ThumbnailDiskCache.shared.contains(u, maxPixel: size) else { return }
                    _ = await self.load(u, size: size, priority: .low, isShown: false)
                }
            }
            for _ in 0..<parallel { add() }
            while await group.next() != nil { add() }
        }
    }

    private func load(_ url: URL, size: Int, priority: Operation.QueuePriority, isShown: Bool) async -> CGImage? {
        if let c = cached(url, size: size) { return c }
        let k = key(url, size)
        let id = lock.withLock { nextWaiter += 1; return nextWaiter }
        return await withTaskCancellationHandler {
            await withCheckedContinuation { cont in
                lock.lock()
                if Task.isCancelled {
                    lock.unlock()
                    cont.resume(returning: nil)
                    return
                }
                if let job = jobs[k] {
                    job.waiters[id] = cont
                    job.isShown = job.isShown || isShown
                    if let op = job.operation, priority.rawValue > op.queuePriority.rawValue {
                        op.queuePriority = priority
                    }
                    lock.unlock()
                    return
                }
                let job = Job()
                job.waiters[id] = cont
                job.isShown = isShown
                let op = BlockOperation { [weak self] in
                    self?.run(job, url: url, size: size, key: k)
                }
                op.queuePriority = priority
                job.operation = op
                jobs[k] = job
                lock.unlock()
                let targetQueue = size == 0 ? fullResQueue : queue
                targetQueue.addOperation(op)
            }
        } onCancel: {
            let cont = lock.withLock { () -> CheckedContinuation<CGImage?, Never>? in
                guard let job = jobs[k] else { return nil }
                let c = job.waiters.removeValue(forKey: id)
                if job.waiters.isEmpty {
                    job.operation?.cancel()
                    jobs[k] = nil
                }
                return c
            }
            cont?.resume(returning: nil)
        }
    }

    private func run(_ job: Job, url: URL, size: Int, key k: String) {
        let wanted = lock.withLock {
            if job.waiters.isEmpty, jobs[k] === job { jobs[k] = nil }
            return !job.waiters.isEmpty
        }
        guard wanted else { return }
        remember(url.path)

        var img: CGImage?
        if size == 0 {
            img = Thumbnail.fullResolution(url)
        } else if size <= 800, let fromDisk = ThumbnailDiskCache.shared.load(for: url, maxPixel: size) {
            img = fromDisk
        } else {
            img = Thumbnail.make(url, maxPixel: size)
            if let img, size <= 800 {
                ThumbnailDiskCache.shared.store(img, for: url, maxPixel: size)
            }
        }

        // Laufwerk nicht da: Offline-Vorschau. Nicht für 100 %, dort täuschte sie eine Schärfe vor, die sie nicht zeigt.
        if img == nil, size > 0 { img = offline.image(for: url, maxPixel: size) }
        // Beim Vorabladen auf die Platte zeigt das Bild niemand, und das Histogramm zählt die Werte der Datei.
        if size != Self.histogramSize, lock.withLock({ job.isShown }) { img = img.map { DisplayImages.prepared($0) } }

        if let img, lock.withLock({ job.isShown }) {
            let cost = img.bytesPerRow * img.height
            let targetCache = size == 0 ? fullResCache : cache
            targetCache.setObject(img, forKey: k as NSString, cost: cost)
        }
        let waiters = lock.withLock {
            // Nach einem Abbruch kann unter dem Schlüssel schon ein neuer Auftrag stehen.
            if jobs[k] === job { jobs[k] = nil }
            return Array(job.waiters.values)
        }
        for w in waiters { w.resume(returning: img) }
    }

    private func key(_ url: URL, _ size: Int) -> String {
        let path = url.path
        let version = lock.withLock { () -> String in
            if seen[path] != nil { nextWaiter += 1; seen[path]?.order = nextWaiter }
            return self.version(path)
        }
        return "\(size)|\(version)|\(path)"
    }
}

/// Größe und Änderungsdatum einer Datei.
struct FileSignature: Equatable, Sendable {
    let size: Int64
    let modified: Date

    init?(_ path: String) {
        guard let a = try? FileManager.default.attributesOfItem(atPath: path),
              let size = a[.size] as? NSNumber, let modified = a[.modificationDate] as? Date else { return nil }
        self.size = size.int64Value
        self.modified = modified
    }
}

/// Sagt den Ansichten, dass unter manchen Pfaden jetzt ein anderes Bild liegt.
@Observable @MainActor
final class ImageRevision {
    static let shared = ImageRevision()
    private(set) var value = 0

    nonisolated static func bump() {
        Task { @MainActor in
            DevelopedImages.forgetAll()
            shared.value += 1
        }
    }

    /// Kennung für `.task(id:)`: ändert sich nur, wenn dieses Foto neu zu laden ist.
    static func id(_ url: URL?) -> String {
        _ = shared.value
        return url.map { "\(ThumbnailCache.shared.version(of: $0))|\($0.path)" } ?? ""
    }
}

public struct ThumbnailImage: View {
    public let url: URL
    public var size: Int
    /// `.fill` füllt die Kachel (der Aufrufer beschneidet), `.fit` zeigt das ganze Foto.
    var contentMode: ContentMode
    @State private var image: CGImage?
    @State private var shown: URL?

    public init(url: URL, size: Int = 400, contentMode: ContentMode = .fit) {
        self.url = url
        self.size = size
        self.contentMode = contentMode
    }

    public var body: some View {
        ZStack {
            if let image {
                Image(decorative: image, scale: 1).resizable().aspectRatio(contentMode: contentMode)
            } else {
                Rectangle().fill(.quaternary)
            }
        }
        .task(id: "\(size)|\(ImageRevision.id(url))") {
            let cached = ThumbnailCache.shared.cached(url, size: size)
            if cached != nil || shown != url { image = cached; shown = url }
            if cached == nil, let img = await ThumbnailCache.shared.load(url, size: size) { image = img }
        }
    }
}

public extension Rating {
    static func color(_ label: String?) -> Color? {
        DK.Label.color(named: label)
    }
}

public struct StarsView: View {
    public let stars: Int
    /// `onPanel`: folgt dem Modus, sonst weiß für Fotos und dunkle Felder.
    public let style: DKRatingControl.Style

    public init(stars: Int, style: DKRatingControl.Style = .onPhoto) {
        self.stars = stars
        self.style = style
    }

    private var filled: Color { style == .onPhoto ? DK.Rating.star : DK.Rating.starOnPanel }
    private var empty: Color { style == .onPhoto ? DK.Rating.starEmpty : DK.Rating.starEmptyOnPanel }

    public var body: some View {
        if stars < 0 {
            Image(systemName: "xmark").foregroundStyle(DK.Feedback.error)
        } else {
            HStack(spacing: 1) {
                ForEach(0..<5, id: \.self) { i in
                    Image(systemName: i < stars ? "star.fill" : "star")
                        .foregroundStyle(i < stars ? filled : empty)
                }
            }
        }
    }
}

/// Sterne zum Importieren oder Filtern einzeln ankreuzen (✕ = abgelehnt, 0 = ohne Sterne), dazu schnelle Vorgaben.
public struct StarFilterPicker: View {
    @Binding public var stars: Set<Int>
    /// Als Filter: Sind alle Stufen gewählt, ist nichts gefiltert. Die Knöpfe sind dann grau, und der erste Klick
    /// wählt nur diese Stufe. Beim Import bleiben es Häkchen („was wird kopiert“).
    private let isFilter: Bool

    public init(stars: Binding<Set<Int>>, isFilter: Bool = false) {
        self._stars = stars
        self.isFilter = isFilter
    }

    /// Filter nach einem Klick auf `n`; die letzte abgewählte Stufe hebt den Filter auf.
    static func filter(_ stars: Set<Int>, toggling n: Int) -> Set<Int> {
        if stars == IngestSettings.allStars { return [n] }
        let next = stars.symmetricDifference([n])
        return next.isEmpty ? IngestSettings.allStars : next
    }

    public var body: some View {
        HStack(spacing: 2) {
            ForEach(-1...5, id: \.self) { n in
                let on = stars.contains(n) && !(isFilter && stars == IngestSettings.allStars)
                Button {
                    if isFilter { stars = Self.filter(stars, toggling: n) } else { stars.formSymmetricDifference([n]) }
                } label: {
                    Text(n < 0 ? "✕" : n == 0 ? "0" : "\(n)★").font(DK.Font.micro).frame(minWidth: 22)
                        .padding(.horizontal, DK.Space.xs).padding(.vertical, 2)
                        .foregroundStyle(on ? DK.Text.onPhoto : DK.Text.secondary)
                        .background(on ? DK.State.accent : DK.Line.strong, in: .rect(cornerRadius: DK.Radius.thumb + 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(n < 0 ? "Abgelehnt" : n == 0 ? "Ohne Sterne" : n == 1 ? "1 Stern" : "\(n) Sterne")
            }
            Menu {
                Button("Alle") { stars = IngestSettings.allStars }
                ForEach(1...5, id: \.self) { n in Button("ab \(n) ★") { stars = Set(n...5) } }
                Button("Keine") { stars = [] }
            } label: { Image(systemName: "line.3.horizontal.decrease") }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .help(Tip.Browser.starPresets)
        }
        .fixedSize()
    }
}
