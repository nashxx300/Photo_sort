import Foundation

/// Aufnahmen ohne Import-Fenster in eine vorhandene Session dazulegen, z. B. von der Karte gezogen: kopiert, benannt und
/// nummeriert wie die vorhandenen. Die Quelle bleibt unverändert.
public struct SessionAddition: Sendable {
    public let copied: [URL]
    public let planned: Int
    public let skipped: Int
    public let session: String

    /// Einstellungen und Protokoll; Tests nehmen eigene.
    public struct Stores: Sendable {
        public var settings: @Sendable () -> IngestSettings = { .load() }
        public var metadata: @Sendable () -> MetadataTemplate = { .load() }
        public var log: @Sendable () -> ImportLog = { ImportLog() }
        public var save: @Sendable (IngestSettings) throws -> Void = { try $0.save() }
        public init() {}
    }

    /// `into`: Zielordner laut `Session.importTarget`. `stars`: Sterne aus dem Sichten; auf der Karte selbst stehen sie nicht.
    /// Liest und kopiert: nicht auf dem Main-Thread aufrufen.
    public static func run(_ files: [URL], to session: Session, into folder: URL?, stars: [URL: Int], stores: Stores = .init(),
                           progress: @escaping @Sendable (FileTransferProgress) -> Void = { _ in },
                           shouldStop: @escaping @Sendable () -> Bool = { false }) throws -> Self {
        let settings = stores.settings()
        var o = SessionImport.Options.adding(to: session, settings: settings, metadata: stores.metadata(), log: stores.log())
        o.ratings = stars
        let plan = SessionImport.plan(dropped: files, session: session, options: o, into: folder)
        let state = Progress()
        let copied = try plan.run(progress: { progress(state.files($0, $1)) }, byteProgress: { state.bytes($0, $1) },
                                  shouldStop: shouldStop)
        // Der allgemeine Bildzähler läuft nur mit, wenn die Session genau dort weitergeht.
        if !copied.isEmpty, plan.nextSeqn != settings.seqn {
            var now = stores.settings()
            if now.seqn == settings.seqn {
                now.seqn = plan.nextSeqn
                StoreFile.saveReporting(L("Import-Einstellungen")) { [now] in try stores.save(now) }
            }
        }
        return Self(copied: copied, planned: plan.toCopy, skipped: plan.items.count - plan.toCopy, session: session.name)
    }

    /// Es fehlt etwas: Die Karte darf noch nicht geleert werden.
    public var isIncomplete: Bool { copied.count < planned }

    /// Wie viele, unter welchen Namen, und was fehlt.
    public var summary: String {
        guard planned > 0 else { return L("Schon in „\(session)“ vorhanden, nichts kopiert") }
        var parts: [String] = []
        let names = copied.map { $0.deletingPathExtension().lastPathComponent }
        if let first = names.first, var last = names.last {
            // „Wald_2026-12-20_0030 … 0038“: Vom letzten Namen genügt die Nummer, sonst wird die Zeile zu lang.
            if let cut = first.lastIndex(of: "_"), last.hasPrefix(first[...cut]) { last = String(last.dropFirst(first[...cut].count)) }
            parts.append(copied.count == 1 ? L("1 Aufnahme in „\(session)“ importiert: \(first)")
                         : L("\(copied.count) Aufnahmen in „\(session)“ importiert: \(first) … \(last)"))
        }
        if skipped > 0 { parts.append(L("\(skipped) schon vorhanden")) }
        if isIncomplete { parts.append(L("\(planned - copied.count) NICHT kopiert, bitte noch nicht von der Karte löschen")) }
        return parts.joined(separator: " · ")
    }

    /// Dateien und Bytes melden mehrere Threads getrennt.
    private final class Progress: @unchecked Sendable {
        private let lock = NSLock()
        private var done: Int64 = 0, total: Int64 = 0
        func bytes(_ d: Int64, _ t: Int64) { lock.withLock { done = max(done, d); total = t } }
        func files(_ n: Int, _ all: Int) -> FileTransferProgress {
            lock.withLock { .init(completedFiles: n, totalFiles: all, copiedBytes: done, totalBytes: total, currentFile: "") }
        }
    }
}
