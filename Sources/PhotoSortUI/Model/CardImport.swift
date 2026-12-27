import Foundation
import PhotoSortCore

/// Eigenständige App: beim Sichten einer Karte direkt in eine Session importieren (Ziehen, Rechtsklick). Eingebettet macht
/// das die Host-App (`BrowserEmbedding.importFromCard`).
extension BrowserModel {
    var importsFromCard: Bool { !isEmbedded && cardRatings != nil }

    /// Sessions fürs Kontextmenü im Hintergrund lesen.
    func refreshSessionChoices() {
        let known = [session?.root].compactMap { $0 } + recentSessions, stores = importStores
        Task {
            sessionChoices = await Task.detached(priority: .userInitiated) {
                SessionChoice.list(known: known, in: stores.settings().primary.map { URL(fileURLWithPath: $0, isDirectory: true) },
                                   log: stores.log())
            }.value
        }
    }

    /// Arbeitsbereich Import mit genau diesen Aufnahmen, auch wenn es nur eine ist.
    func openImport(only photos: [URL]) {
        if Set(photos) != selection.selection {
            if photos.count == 1 { selection.select(only: photos[0]) } else { selection.selection = Set(photos) }
        }
        importsExactSelection = true
        switchWorkspace(.import)
    }

    /// Kopiert Aufnahmen in die Session, zu der `folder` gehört, benannt und nummeriert wie die vorhandenen. `false`: Dort liegt
    /// keine Session.
    @discardableResult
    func importFromCard(_ urls: [URL], onto folder: URL) async -> Bool {
        guard !urls.isEmpty else { return false }
        let found = await Task.detached(priority: .userInitiated) {
            Session.enclosing(folder).map { ($0, $0.importTarget(for: folder)) }
        }.value
        guard let (target, place) = found else { return false }
        guard place.allowed else {
            fail(L("In „\(folder.lastPathComponent)“ kommen keine neuen Aufnahmen. Auf den Aufnahmeordner der Session ziehen."))
            return true
        }
        guard !isAddingFromCard, !importer.running else {
            fail(L("Es läuft noch ein Import – danach noch einmal versuchen."))
            return true
        }
        isAddingFromCard = true
        defer { isAddingFromCard = false }
        let shown = Dictionary(photos.map { ($0.url.standardizedFileURL, $0) }, uniquingKeysWith: { a, _ in a })
        let stars = Dictionary(urls.compactMap { u in shown[u.standardizedFileURL].map { (u, rating(for: $0).stars) } },
                               uniquingKeysWith: { a, _ in a })
        let stores = importStores
        let result = await files.copyWithActivity(L("In „\(target.name)“ importieren")) { progress, stop in
            try SessionAddition.run(urls, to: target, into: place.into, stars: stars, stores: stores, progress: progress, shouldStop: stop)
        }
        switch result {
        case .success(let done):
            if done.isIncomplete { fail(done.summary) } else { announce(done.summary) }
        case .failure(let error):
            fail(L("Import fehlgeschlagen: \(error.localizedDescription)"))
        }
        refreshImported()
        refreshSessionChoices()
        return true
    }

    /// Die gezeigte Karte ist ausgeworfen: zurück zur Session, sonst blieben Aufnahmen stehen, die es nicht mehr gibt.
    func leaveMissingCard() {
        guard importsFromCard, let folder, !FileManager.default.fileExists(atPath: folder.path) else { return }
        if let capture = session?.url(.capture), FileManager.default.fileExists(atPath: capture.path) {
            loadSource(.folder(capture.standardizedFileURL))
        } else {
            clearSource()
        }
        status = L("Karte ausgeworfen")
    }
}
