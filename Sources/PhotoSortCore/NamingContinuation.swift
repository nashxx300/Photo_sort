import Foundation

/// Führt die Benennung einer Session fort, wenn später Aufnahmen dazukommen: gleiches Muster, nächste freie Nummer,
/// gleiche Werte für die Platzhalter. Abgelesen wird sie an den Namen, die in der Session schon vorkommen.
public struct NamingContinuation: Equatable, Sendable {
    /// Muster für die Dateinamen, z. B. `{event}_{datesortdash}_{seqn}`.
    public var template: String
    /// Nächste Nummer mit den Stellen der bisherigen, z. B. `0030`.
    public var seqn: String
    public var metadata: [MetaField: String]

    /// `templates`: mögliche Muster, das wahrscheinlichste zuerst. `fallback`: Werte, falls die Session keine
    /// passenden hat. `nil`, wenn kein Muster mit Nummer zu den vorhandenen Namen passt.
    public init?(session: Session, templates: [String], fallback: [MetaField: String] = [:],
                 transliterate: Bool = false, log: ImportLog? = nil) {
        let templates = templates.filter { NameTemplate.uses($0, NameTemplate.seqnKeys) }
        guard !templates.isEmpty else { return nil }
        let names = Self.names(in: session, log: log)
        guard !names.isEmpty else { return nil }
        let own = session.manifest.metadata
        for t in templates {
            for values in [own, fallback] {
                guard let last = Self.last(names, t, values, transliterate) else { continue }
                self.init(template: t, seqn: IngestSequence.advance(last.number, by: 1), metadata: values)
                return
            }
            // Event nicht (mehr) in der Session vermerkt: aus den Namen selbst lesen.
            let used = MetaField.used(in: t)
            if used.count == 1, let field = used.first,
               let last = Self.last(names, t, own, transliterate, reading: field), let value = last.value {
                self.init(template: t, seqn: IngestSequence.advance(last.number, by: 1),
                          metadata: own.merging([field: value]) { _, new in new })
                return
            }
        }
        return nil
    }

    private init(template: String, seqn: String, metadata: [MetaField: String]) {
        self.template = template
        self.seqn = seqn
        self.metadata = metadata
    }

    /// Namen (ohne Endung) aller Aufnahmen der Session, auch der nach „Selects“ und in den Papierkorb verschobenen.
    /// Mit Protokoll zählen auch gelöschte mit, damit keine Nummer zweimal vergeben wird.
    static func names(in session: Session, log: ImportLog?) -> [String] {
        var out = Set<String>()
        func add(_ name: String) { out.insert((name as NSString).deletingPathExtension.precomposedStringWithCanonicalMapping) }
        for role in [SessionFolderRole.capture, .videos, .selects, .trash] {
            for u in Session.imagesRecursive(in: session.baseURL(role)) { add(u.lastPathComponent) }
        }
        // Eine leere oder erst geplante Session beginnt von vorn, auch wenn ihr Ordner früher schon einmal so hieß.
        if let log, !out.isEmpty {
            let root = session.root
            let prefixes = Set([root.path, root.standardizedFileURL.path, root.resolvingSymlinksInPath().path].map { $0 + "/" })
            for target in log.entries.values where prefixes.contains(where: { target.hasPrefix($0) }) {
                add((target as NSString).lastPathComponent)
            }
        }
        return Array(out)
    }

    private static let dateKeys = ["datum", "date", "datesortdash"], shortDateKeys = ["datumkurz", "datesort"]

    /// Höchste Nummer unter den Namen, die zum Muster passen; `reading`: den Wert dieses Feldes mitlesen.
    private static func last(_ names: [String], _ template: String, _ values: [MetaField: String], _ transliterate: Bool,
                             reading field: MetaField? = nil) -> (number: String, value: String?)? {
        // Platzhalter durch private Zeichen ersetzen, den Rest wie beim Import schreiben lassen (auch leere Felder).
        let number = "\u{E000}", date = "\u{E001}", short = "\u{E002}", read = "\u{E003}", other = "\u{E004}"
        let known = Set(NameTemplate.values(.init()).keys)
        let metaKeys = Set(MetaField.allCases.flatMap(\.tokens))
        var text = "", rest = template[...]
        while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}") {
            text += rest[..<open]
            let key = rest[rest.index(after: open)..<close].lowercased()
            if NameTemplate.seqnKeys.contains(key) { text += number }
            else if let field, field.tokens.contains(key) { text += read }
            else if metaKeys.contains(key) || !known.contains(key) { text += rest[open...close] }
            else if dateKeys.contains(key) { text += date }
            else if shortDateKeys.contains(key) { text += short }
            else { text += other }
            rest = rest[rest.index(after: close)...]
        }
        text += rest
        var v = NameTemplate.Values()
        v.metadata = values
        var name = NameTemplate.render(text, v)
        if transliterate { name = NameTemplate.transliterate(name) }
        name = String(name.split(separator: "/").last ?? "").precomposedStringWithCanonicalMapping
        guard name.contains(number) else { return nil }
        var pattern = NSRegularExpression.escapedPattern(for: name)
        for (mark, group, expression) in [(number, "nr", "[^0-9]{0,8}?[0-9]{1,9}"), (read, "feld", ".+")] {
            // Ein zweites Mal im Muster: derselbe Wert.
            if let first = pattern.range(of: mark) { pattern.replaceSubrange(first, with: "(?<\(group)>\(expression))") }
            pattern = pattern.replacingOccurrences(of: mark, with: "\\k<\(group)>")
        }
        pattern = pattern.replacingOccurrences(of: date, with: "[0-9]{4}-[0-9]{2}-[0-9]{2}")
            .replacingOccurrences(of: short, with: "[0-9]{8}")
            .replacingOccurrences(of: other, with: ".+?")
        // `_2`, `_3` …: Zusatz bei einem Namenskonflikt.
        guard let regex = try? NSRegularExpression(pattern: "^\(pattern)(?:_[1-9][0-9]{0,2})?$") else { return nil }
        var best: (value: Int, number: String, field: String?)?
        for n in names {
            guard let m = regex.firstMatch(in: n, range: NSRange(n.startIndex..., in: n)),
                  let r = Range(m.range(withName: "nr"), in: n) else { continue }
            let nr = String(n[r]), value = IngestSequence.parse(nr).value
            guard value > best?.value ?? -1 else { continue }
            best = (value, nr, field == nil ? nil : Range(m.range(withName: "feld"), in: n).map { String(n[$0]) })
        }
        return best.map { ($0.number, $0.field) }
    }
}

extension Session {
    /// Session, in der dieser Ordner liegt (auch ihr oberster Ordner selbst).
    public static func enclosing(_ folder: URL) -> Session? {
        var dir = folder.standardizedFileURL
        while dir.path != "/" {
            let names = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
            if names.contains(where: { $0.hasSuffix("." + fileExtension) && !$0.hasPrefix(".") }) { return try? open(dir) }
            dir.deleteLastPathComponent()
        }
        return nil
    }

    /// Wohin Aufnahmen gehen, die man auf diesen Ordner der Session zieht. `into` = `nil`: Fotos in den Capture-, Videos
    /// in den Videoordner. `allowed` = `false`: Dorthin gehören keine neuen Aufnahmen (Ausgabe, Varianten, Papierkorb).
    public func importTarget(for folder: URL) -> (into: URL?, allowed: Bool) {
        func path(_ u: URL) -> String { u.resolvingSymlinksInPath().standardizedFileURL.path }
        let f = path(folder), capture = path(baseURL(.capture))
        if [path(root), capture, path(baseURL(.videos))].contains(f) { return (nil, true) }
        for role in [SessionFolderRole.capture, .videos, .selects] {
            let base = path(baseURL(role))
            if f == base || f.hasPrefix(base + "/") { return (folder, true) }
        }
        return (nil, false)
    }
}

extension SessionImport.Options {
    /// Optionen, um einzelne Aufnahmen ohne Import-Fenster in eine Session dazuzulegen: benannt, nummeriert und mit
    /// denselben Metadaten wie die vorhandenen. Hat die Session eigene Namen ohne Nummer, bleiben die Originalnamen.
    public static func adding(to session: Session, settings: IngestSettings, metadata: MetadataTemplate,
                              log: ImportLog) -> Self {
        var o = Self()
        o.importLog = log
        o.importedWithin = session.root
        o.continuesNaming = true
        o.seqn = settings.seqn
        o.iseq = settings.iseq
        o.transliterate = settings.transliterate
        o.addKeywords = metadata.addKeywords
        let own = session.manifest.metadata
        o.nameMetadata = own.isEmpty ? metadata.active : own
        o.metadata = settings.applyMetadata ? o.nameMetadata ?? [:] : [:]
        if settings.rename {
            o.name = settings.fileName
            let known = NamingContinuation(session: session, templates: [session.manifest.naming.importName, o.name],
                                      fallback: metadata.active, transliterate: o.transliterate, log: log)
            if known == nil, !NamingContinuation.names(in: session, log: nil).isEmpty { o.name = "{original}" }
        }
        return o
    }
}
