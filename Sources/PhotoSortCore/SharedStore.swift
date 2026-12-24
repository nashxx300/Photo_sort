import Foundation

/// Speicherdatei, die mehrere Fenster oder Programme (Photo_sort, Landscape Post) gemeinsam benutzen.
/// Gespeichert wird nie einfach der eigene Stand, sondern der Drei-Wege-Abgleich mit dem Stand auf der Platte.
public protocol MergeableStore: Codable, Equatable, Sendable {
    init()
    /// `nil`, wenn es die Datei nicht gibt oder sie nicht lesbar ist (siehe `StoreFile`).
    static func read(from url: URL) -> Self?
    func save(to url: URL) throws
    /// `base`: gemeinsamer Vorgänger von `ours` und `theirs`. Bei Widerspruch gewinnt `ours`.
    static func merged(base: Self, ours: Self, theirs: Self) -> Self
}

/// Verbindung eines Modells zu einer gemeinsam benutzten Datei.
///
/// Grundlage des Abgleichs ist der Stand, den **dieses Modell** zuletzt geladen oder gespeichert hat, nicht das
/// Ergebnis des Zusammenführens: Fremdes, das es noch nicht übernommen hat, gilt so weiterhin als fremd.
public final class SharedStore<Store: MergeableStore>: @unchecked Sendable {
    public let url: URL
    /// Stand beim Öffnen.
    public let initial: Store
    private let lock = NSLock()
    private var base: Store
    private let lockTimeout: TimeInterval

    public init(url: URL, lockTimeout: TimeInterval = 2) {
        self.url = url
        self.lockTimeout = lockTimeout
        let s = Store.read(from: url) ?? Store()
        initial = s
        base = s
    }

    /// Führt `ours` mit dem Stand auf der Platte zusammen und schreibt das Ergebnis, unter einer Dateisperre.
    /// Ohne Sperre wird nichts geschrieben; der eigene Stand geht dann mit dem nächsten Speichern mit.
    public func save(_ ours: Store) throws {
        try lock.withLock {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try FileLock.run(for: url, timeout: lockTimeout) {
                let disk = Store.read(from: url)
                let merged = Store.merged(base: base, ours: ours, theirs: disk ?? base)
                if merged != disk { try merged.save(to: url) }
                base = ours
            }
        }
    }

    /// Stand, den das Modell übernehmen soll, oder `nil`, wenn die Platte nichts Neues hat.
    /// Noch nicht Gespeichertes in `ours` bleibt erhalten.
    public func refresh(_ ours: Store) -> Store? {
        lock.withLock {
            guard FileManager.default.fileExists(atPath: url.path), let disk = Store.read(from: url) else { return nil }
            let merged = Store.merged(base: base, ours: ours, theirs: disk)
            base = disk
            return merged == ours ? nil : merged
        }
    }
}

/// `flock` auf eine Nebendatei („NAME.lock“): gilt zwischen Programmen und zwischen Threads.
enum FileLock {
    static func run<T>(for url: URL, timeout: TimeInterval, _ body: () throws -> T) throws -> T {
        let fd = open(url.path + ".lock", O_CREAT | O_RDWR, 0o644)
        guard fd >= 0 else {
            throw PhotoSortError.message(L("\(url.lastPathComponent) lässt sich nicht sperren und wird deshalb nicht überschrieben"))
        }
        defer { close(fd) }
        let deadline = Date().addingTimeInterval(timeout)
        while flock(fd, LOCK_EX | LOCK_NB) != 0 {
            guard Date() < deadline else {
                throw PhotoSortError.message(L("\(url.lastPathComponent) wird gerade von anderer Stelle gespeichert und wird deshalb nicht überschrieben"))
            }
            usleep(10_000)
        }
        defer { flock(fd, LOCK_UN) }
        return try body()
    }
}

/// Bausteine des Drei-Wege-Abgleichs.
enum ThreeWay {
    /// Nur eine Seite geändert (auch neu oder gelöscht): diese. Gelöscht gegen geändert: geändert.
    /// Beide verschieden geändert: `both`.
    static func value<V: Equatable>(_ base: V?, _ ours: V?, _ theirs: V?, both: (V?, V, V) -> V = { _, o, _ in o }) -> V? {
        if ours == base { return theirs }
        if theirs == base || ours == theirs { return ours }
        guard let ours else { return theirs }
        guard let theirs else { return ours }
        return both(base, ours, theirs)
    }

    static func dictionary<K: Hashable, V: Equatable>(_ base: [K: V], _ ours: [K: V], _ theirs: [K: V],
                                                     both: (V?, V, V) -> V = { _, o, _ in o }) -> [K: V] {
        var out: [K: V] = [:]
        for k in Set(base.keys).union(ours.keys).union(theirs.keys) {
            out[k] = value(base[k], ours[k], theirs[k], both: both)
        }
        return out
    }

    /// Geordnete Liste ohne Doppelte, elementweise. Die Reihenfolge ist unsere, wenn wir umsortiert haben,
    /// sonst die der anderen Seite; deren Neue stehen hinter ihrem Vorgänger.
    static func list<E: Hashable>(_ base: [E], _ ours: [E], _ theirs: [E]) -> [E] {
        if ours == base { return theirs }
        if theirs == base || ours == theirs { return ours }
        let b = Set(base), o = Set(ours), t = Set(theirs)
        func kept(_ e: E) -> Bool { o.contains(e) && t.contains(e) || !b.contains(e) }
        let reordered = ours.filter(b.contains) != base.filter(o.contains)
        let (first, second) = reordered ? (ours, theirs) : (theirs, ours)
        var seen = Set<E>()
        let head = first.filter { kept($0) && seen.insert($0).inserted }
        // Neue der zweiten Liste nach Vorgänger sammeln (`nil`: am Anfang).
        var after: [E?: [E]] = [:]
        var previous: E?
        let present = Set(head)
        for e in second where kept(e) {
            if !present.contains(e), seen.insert(e).inserted { after[previous, default: []].append(e) }
            previous = e
        }
        var out: [E] = []
        out.reserveCapacity(seen.count)
        // Ketten neuer Einträge können lang sein: ohne Rekursion.
        var stack: [E] = (after[nil] ?? []) + head
        stack.reverse()
        while let e = stack.popLast() {
            out.append(e)
            if let next = after[e] { stack.append(contentsOf: next.reversed()) }
        }
        return out
    }
}

extension EditVariantStore: MergeableStore {
    public static func read(from url: URL) -> EditVariantStore? {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return StoreFile.load(EditVariantStore.self, from: url, decoder: dec)
    }

    public static func merged(base: EditVariantStore, ours: EditVariantStore, theirs: EditVariantStore) -> EditVariantStore {
        if ours == base { return theirs }
        if theirs == base { return ours }
        var out = ours
        out.links = ThreeWay.dictionary(base.links, ours.links, theirs.links)
        // Je Original und Programm gibt es eine Übergabe. Auf ganze Sekunden, wie in der Datei.
        func keyed(_ s: EditVariantStore) -> [String: Pending] {
            Dictionary(s.pending.map {
                var p = $0
                p.started = Date(timeIntervalSince1970: p.started.timeIntervalSince1970.rounded(.down))
                return ("\(p.original)\u{0}\(p.editor.rawValue)", p)
            }, uniquingKeysWith: { _, new in new })
        }
        out.pending = ThreeWay.dictionary(keyed(base), keyed(ours), keyed(theirs))
            .values.sorted { ($0.started, $0.original) < ($1.started, $1.original) }
        return out
    }
}

extension QuickDevelopStore: MergeableStore {
    public init() { self.init(adjustments: [:]) }

    public static func read(from url: URL) -> QuickDevelopStore? {
        StoreFile.load(QuickDevelopStore.self, from: url)
    }

    public static func merged(base: QuickDevelopStore, ours: QuickDevelopStore, theirs: QuickDevelopStore) -> QuickDevelopStore {
        QuickDevelopStore(adjustments: ThreeWay.dictionary(base.adjustments, ours.adjustments, theirs.adjustments))
    }
}
