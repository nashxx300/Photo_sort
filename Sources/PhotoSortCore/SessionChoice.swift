import Foundation

/// Vorhandene Session als mögliches Ziel für weitere Aufnahmen, mit den Tagen ihrer bisherigen Aufnahmen.
public struct SessionChoice: Identifiable, Equatable, Sendable {
    public let root: URL
    /// Zuletzt geöffnet (sonst im Ordner für neue Sessions gefunden).
    public let isRecent: Bool
    /// Aufnahmetag (`2026-12-20`) → Zahl der Aufnahmen laut Import-Protokoll; ohne Eintrag der Tag aus dem Namen.
    public internal(set) var days: [String: Int] = [:]

    public var id: String { root.path }
    public var name: String { root.lastPathComponent }

    /// Zuerst die zuletzt geöffneten (`known`), dann die Sessions direkt in `parent`, neueste Namen zuerst. Was nicht
    /// (mehr) da ist, fehlt. Liest Ordner und Protokoll: nicht auf dem Main-Thread aufrufen.
    public static func list(known: [URL], in parent: URL?, log: ImportLog?) -> [SessionChoice] {
        let fm = FileManager.default
        var out: [SessionChoice] = [], index: [String: Int] = [:]
        func add(_ url: URL, recent: Bool) {
            let root = url.standardizedFileURL
            // Im Protokoll stehen die Pfade so, wie sie beim Kopieren hießen (/private/tmp und /tmp gleichwertig).
            let paths = Set([url.path, root.path, root.resolvingSymlinksInPath().path])
            guard paths.allSatisfy({ index[$0] == nil }),
                  let names = try? fm.contentsOfDirectory(atPath: root.path),
                  names.contains(where: { $0.hasSuffix("." + Session.fileExtension) && !$0.hasPrefix(".") }) else { return }
            for p in paths { index[p] = out.count }
            out.append(SessionChoice(root: root, isRecent: recent))
        }
        for u in known { add(u, recent: true) }
        if let parent, let items = try? fm.contentsOfDirectory(at: parent, includingPropertiesForKeys: [.isDirectoryKey],
                                                               options: .skipsHiddenFiles) {
            let folders = items.filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true }
            for u in folders.sorted(by: { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedDescending }) {
                add(u, recent: false)
            }
        }
        var targets = [[String: [String]]](repeating: [:], count: out.count)
        for (key, target) in log?.entries ?? [:] {
            let parts = key.split(separator: "|")
            guard parts.count >= 3, let t = TimeInterval(parts[parts.count - 2]), t > 0 else { continue }
            var dir = (target as NSString).deletingLastPathComponent
            while dir.count > 1 {
                if let i = index[dir] { targets[i][day(Date(timeIntervalSince1970: t)), default: []].append(target); break }
                dir = (dir as NSString).deletingLastPathComponent
            }
        }
        for i in out.indices {
            for (d, files) in targets[i] {
                // Einzelne verirrte Aufnahmen machen keinen Tag aus, wenn sie nicht mehr da sind.
                let there = files.count > 3 ? files.count : files.count { fm.fileExists(atPath: $0) }
                if there > 0 { out[i].days[d] = there }
            }
            if out[i].days.isEmpty, let r = out[i].name.range(of: "[0-9]{4}-[0-9]{2}-[0-9]{2}", options: .regularExpression) {
                out[i].days[String(out[i].name[r])] = 0
            }
        }
        return out
    }

    /// Schlüssel eines Aufnahmetags.
    public static func day(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    public static func days(_ photos: [PhotoInfo]) -> Set<String> { Set(photos.compactMap(\.date).map(day)) }

    /// „20.12.2026“ in der Schreibweise des Landes; ab vier Tagen gekürzt.
    public static func label(_ days: some Collection<String>) -> String {
        let style = Date.FormatStyle(date: .numeric, time: .omitted)
        let texts = days.sorted().map { d -> String in
            let n = d.split(separator: "-").compactMap { Int($0) }
            guard n.count == 3, let date = Calendar(identifier: .gregorian).date(from: DateComponents(year: n[0], month: n[1], day: n[2]))
            else { return d }
            return date.formatted(style)
        }
        return texts.prefix(3).joined(separator: ", ") + (texts.count > 3 ? " …" : "")
    }
}

extension Collection where Element == SessionChoice {
    /// Sessions mit Aufnahmen dieser Tage, die mit den meisten zuerst.
    public func matching(_ days: Set<String>) -> [SessionChoice] {
        compactMap { c -> (SessionChoice, Int)? in
            let own = c.days.filter { days.contains($0.key) }
            return own.isEmpty ? nil : (c, own.values.reduce(0, +))
        }
        .enumerated().sorted { ($0.element.1, $1.offset) > ($1.element.1, $0.offset) }.map(\.element.0)
    }

    public func at(_ root: URL?) -> SessionChoice? {
        guard let root else { return nil }
        let paths = [root.standardizedFileURL.path, root.resolvingSymlinksInPath().path]
        return first { paths.contains($0.root.path) || paths.contains($0.root.resolvingSymlinksInPath().path) }
    }

    /// Passen die Aufnahmen vom Tag her nicht zu `root`? `better`: die Session, in der dieser Tag schon ist.
    /// `nil` = nichts zu sagen. Bei Sessions über mehrere Tage nur, wenn es eine bessere gibt.
    public func mismatch(_ root: URL?, days: Set<String>) -> (own: Set<String>, better: SessionChoice?)? {
        guard !days.isEmpty, let c = at(root), !c.days.isEmpty else { return nil }
        let own = Set(c.days.keys)
        guard own.isDisjoint(with: days) else { return nil }
        let better = matching(days).first
        return own.count == 1 || better != nil ? (own, better) : nil
    }
}

extension MetadataTemplate {
    /// Angaben, die eine einzelne Aufnahmereihe beschreiben und nicht für die nächste gelten.
    public static let subjectFields: [MetaField] = [.event, .keywords, .description, .sublocation]

    /// Leert Event, Stichwörter, Beschreibung und Ort, wenn sie noch vom letzten Import stammen: Sonst hieße die nächste
    /// Session wie die vorige. Unter „Zuletzt benutzt“ bleiben sie.
    public mutating func clearUsedSubject() {
        for f in Self.subjectFields where !self[f].isEmpty && self[f].trimmingCharacters(in: .whitespaces) == recents[f]?.first {
            self[f] = ""
        }
    }
}
