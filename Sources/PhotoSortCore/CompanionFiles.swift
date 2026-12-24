import Foundation

/// Begleitdateien (Sterne, Capture-One- und PhotoLab-Einstellungen) beim Verschieben, Umbenennen, Kopieren und Löschen.
///
/// `NAME.xmp` gehört allen Dateien gleichen Namens, meist RAW und JPEG. Solange eine davon im Ordner bleibt, wird es
/// kopiert statt mitgenommen, sonst verlöre sie ihre Sterne. Jeder Ordner wird nur einmal gelesen (Netzlaufwerke).
struct CompanionFiles {
    private let byFile: [URL: [URL]]
    /// Dateien je Ordner und Namen ohne Endung, die noch dort liegen.
    private var present: [String: Set<String>] = [:]

    init(for files: [URL]) {
        let std = files.map(\.standardizedFileURL)
        byFile = Session.companionsByFile(for: std)
        for dir in Set(std.map { $0.deletingLastPathComponent() }) {
            for u in Library.imageFiles(in: dir) {
                present[Self.base(dir.appendingPathComponent(u.lastPathComponent)), default: []].insert(u.lastPathComponent)
            }
        }
    }

    private static func base(_ u: URL) -> String { u.deletingPathExtension().path }

    /// `src` ist weg: seine Begleitdateien, und ob eine andere Datei im Ordner sie noch braucht.
    mutating func leave(_ src: URL) -> [(url: URL, shared: Bool)] {
        let base = Self.base(src)
        present[base]?.remove(src.lastPathComponent)
        let needed = present[base]?.isEmpty == false
        let sidecar = Library.sidecarURL(for: src).lastPathComponent
        return (byFile[src] ?? []).map { ($0, needed && $0.lastPathComponent == sidecar) }
    }

    /// Nach dem Verschieben von `src` nach `dst`.
    mutating func move(of src: URL, to dst: URL) {
        let companions = leave(src)
        let shared = Set(companions.filter(\.shared).map(\.url))
        Self.transfer(companions.map(\.url), of: src, to: dst) { shared.contains($0) }
    }

    /// Ein Fehlschlag wird gemeldet; das Foto selbst ist schon am neuen Ort.
    static func transfer(_ companions: [URL], of src: URL, to dst: URL, fm: FileManager = .default, copy: (URL) -> Bool) {
        for c in companions {
            do { try transfer(c, of: src, to: dst, copy: copy(c), fm: fm) } catch {
                StorageProblems.report(L("Begleitdatei \(c.lastPathComponent) (Sterne, Einstellungen) blieb zurück: \(error.localizedDescription)"))
            }
        }
    }

    private static func transfer(_ c: URL, of src: URL, to dst: URL, copy: Bool, fm: FileManager) throws {
        let srcDir = src.deletingLastPathComponent(), dstDir = dst.deletingLastPathComponent()
        let srcBase = src.deletingPathExtension().lastPathComponent, dstBase = dst.deletingPathExtension().lastPathComponent
        var target: URL
        if c.deletingLastPathComponent().resolvingSymlinksInPath() == srcDir.resolvingSymlinksInPath() {
            // NAME.xmp, NAME.NEF.xmp oder NAME.NEF.dop: Basisnamen übernehmen (falls umbenannt).
            let n = c.lastPathComponent
            target = dstDir.appendingPathComponent(n.hasPrefix(src.lastPathComponent)
                ? dst.lastPathComponent + n.dropFirst(src.lastPathComponent.count)
                : dstBase + n.dropFirst(srcBase.count))
        } else {
            // CaptureOne/SettingsNNN/NAME.NEF.cos → gleicher Unterpfad im Ziel.
            // Pfade können über /private aufgelöst sein: die letzten drei Ebenen übernehmen.
            let rel = c.pathComponents.suffix(3).joined(separator: "/")
            target = dstDir.appendingPathComponent(rel.replacingOccurrences(of: src.lastPathComponent, with: dst.lastPathComponent))
        }
        try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fm.fileExists(atPath: target.path) {
            if isSameFile(c, target, fm) { return }
            // Die andere Datei des Paars hat es schon mitgebracht. Nur bei gleichem Inhalt ist unseres überflüssig.
            if fm.contentsEqual(atPath: c.path, andPath: target.path) {
                if !copy { try fm.removeItem(at: c) }
                return
            }
            target = Session.unique(target)
        }
        if copy { try fm.copyItem(at: c, to: target) } else { try fm.moveItem(at: c, to: target) }
    }

    private static func isSameFile(_ a: URL, _ b: URL, _ fm: FileManager) -> Bool {
        guard let x = try? fm.attributesOfItem(atPath: a.path), let y = try? fm.attributesOfItem(atPath: b.path),
              let i = x[.systemFileNumber] as? NSNumber, let j = y[.systemFileNumber] as? NSNumber else { return true }
        return i == j && x[.systemNumber] as? NSNumber == y[.systemNumber] as? NSNumber
    }
}
