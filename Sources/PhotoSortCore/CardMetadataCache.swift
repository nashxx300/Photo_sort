import Foundation

/// Merkt sich Aufnahmedaten von Speicherkarten, damit die Karte beim nächsten Öffnen sofort mit Datum, Kamera und
/// Reihenfolge erscheint (`card_metadata_cache.plist`). Kameras vergeben Dateinamen immer wieder neu, deshalb zählt
/// ein Eintrag nur, wenn auch Dateigröße und Änderungsdatum stimmen. Sterne stehen in `CardRatings`, nicht hier.
public final class CardMetadataCache: @unchecked Sendable {
    public static let shared = CardMetadataCache()

    private struct Entry: Codable {
        var info: PhotoInfo
        var seen: Date
    }

    private let url: URL
    private let lock = NSLock()
    /// Nacheinander schreiben: Sonst könnte ein älterer Stand einen neueren überschreiben.
    private let saveLock = NSLock()
    private var entries: [String: Entry] = [:]
    private var loaded = false
    private var dirty = false

    /// So lange bleiben Einträge ungenutzt erhalten, und so viele höchstens.
    static let maxAge: TimeInterval = 60 * 86400
    static let maxCount = 20_000

    public init(url: URL = PhotoMetadataCache.defaultURL.deletingLastPathComponent()
        .appendingPathComponent("card_metadata_cache.plist")) {
        self.url = url
    }

    /// `nil`, wenn die Datei nicht erreichbar ist.
    private static func key(_ file: URL) -> String? {
        let path = file.standardizedFileURL.path
        guard let a = try? FileManager.default.attributesOfItem(atPath: path),
              let size = a[.size] as? NSNumber, let modified = a[.modificationDate] as? Date else { return nil }
        return "\(path)|\(size.int64Value)|\(modified.timeIntervalSince1970)"
    }

    /// Nur mit `lock` aufrufen.
    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        if let data = try? Data(contentsOf: url),
           let decoded = try? PropertyListDecoder().decode([String: Entry].self, from: data) { entries = decoded }
    }

    public func lookup(_ file: URL) -> PhotoInfo? {
        guard let k = Self.key(file) else { return nil }
        return lock.withLock {
            loadIfNeeded()
            guard var info = entries[k]?.info else { return nil }
            info.url = file
            return info
        }
    }

    public func store(_ infos: [PhotoInfo], now: Date = Date()) {
        let keyed = infos.compactMap { info in Self.key(info.url).map { ($0, info) } }
        guard !keyed.isEmpty else { return }
        lock.withLock {
            loadIfNeeded()
            for (k, info) in keyed {
                // „Zuletzt gesehen“ nur einmal am Tag erneuern, sonst würde jedes Öffnen die Datei neu schreiben.
                if let e = entries[k], e.info == info, now.timeIntervalSince(e.seen) < 86400 { continue }
                entries[k] = Entry(info: info, seen: now)
                dirty = true
            }
        }
    }

    /// Schreibt Änderungen und vergisst alte Einträge.
    public func save(now: Date = Date()) {
        saveLock.lock()
        defer { saveLock.unlock() }
        let snapshot = lock.withLock { () -> [String: Entry]? in
            guard dirty else { return nil }
            dirty = false
            entries = entries.filter { now.timeIntervalSince($0.value.seen) < Self.maxAge }
            if entries.count > Self.maxCount {
                for (k, _) in entries.sorted(by: { $0.value.seen < $1.value.seen }).prefix(entries.count - Self.maxCount) { entries[k] = nil }
            }
            return entries
        }
        guard let snapshot else { return }
        let enc = PropertyListEncoder()
        enc.outputFormat = .binary
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        // Geht das Schreiben schief, wird beim nächsten Mal eben neu gelesen.
        try? enc.encode(snapshot).write(to: url, options: .atomic)
    }
}
