import AppKit
import PhotoSortCore

/// Beobachter der Meldungen, nach denen ein Modell die gemeinsamen Dateien neu liest.
final class SharedStoreObserver {
    private var tokens: [NSObjectProtocol] = []

    init(_ names: [Notification.Name], _ handler: @escaping @Sendable () -> Void) {
        // Ohne Warteschlange: Gemeldet wird aus der Speicher-Warteschlange, die dabei nicht warten darf.
        tokens = names.map { NotificationCenter.default.addObserver(forName: $0, object: nil, queue: nil) { _ in handler() } }
    }

    deinit { tokens.forEach(NotificationCenter.default.removeObserver) }
}

/// Sammlungen, Varianten und Entwicklungen teilen sich alle Fenster und Programme (siehe `SharedStore`).
extension BrowserModel {
    func observeSharedStores() {
        sharedStoreObserver = SharedStoreObserver([
            NSApplication.didBecomeActiveNotification, .photoSortCollectionsChanged,
            .photoSortEditVariantsChanged, .photoSortDevelopChanged,
        ]) { [weak self] in
            Task { @MainActor in self?.reloadSharedStores() }
        }
        _ = Self.imageObserver
        terminationObserver = SharedStoreObserver([NSApplication.willTerminateNotification]) { Self.finishPendingWrites() }
    }

    /// Einmal für alle Fenster: Beim Zurückwechseln nachsehen, ob ein anderes Programm gezeigte Fotos geändert hat.
    private static let imageObserver = SharedStoreObserver([NSApplication.didBecomeActiveNotification]) {
        ThumbnailCache.shared.checkForChanges()
    }

    /// Beim Beenden: Noch nicht geschriebene Sterne und Sammlungen sichern. Höchstens `timeout` Sekunden, falls ein
    /// Netzlaufwerk nicht mehr antwortet.
    nonisolated static func finishPendingWrites(timeout: TimeInterval = 10) {
        let group = DispatchGroup()
        for q in [persistQueue, storeQueue] { q.async(group: group) {} }
        _ = group.wait(timeout: .now() + timeout)
    }

    /// Fotos liegen woanders (alt → neu): Sammlungen, Schnell-Entwicklung und Varianten nachführen.
    func followMovedFiles(_ moved: [URL: URL]) {
        guard !moved.isEmpty else { return }
        forgetImages(moved)
        followMoves { $0.remapFiles(moved) } develop: { $0.remapFiles(moved) } variants: { store in
            for (old, new) in moved { store.remap(from: old, to: new) }
        }
        photobook.followMoves(PathMove(files: moved))
    }

    /// Die alten Pfade kann gleich ein anderes Foto bekommen; sein Bild darf nicht aus dem Speicher des vorigen kommen.
    func forgetImages(_ moved: [URL: URL]) {
        ThumbnailCache.shared.forget(moved.keys)
        ThumbnailCache.shared.forget(moved.values)
        DevelopedImages.forgetAll()
    }

    /// Wie `followMovedFiles`, für einen ganzen Ordner.
    func followMovedFolder(from old: URL, to new: URL) {
        ThumbnailCache.shared.forgetAll()
        DevelopedImages.forgetAll()
        followMoves { $0.remapFolder(from: old, to: new) } develop: { $0.remapFolder(from: old, to: new) }
            variants: { $0.remapFolder(from: old, to: new) }
        photobook.followMoves(PathMove(folder: old, to: new))
        foldersChanged(in: [old.deletingLastPathComponent(), new.deletingLastPathComponent()])
    }

    private func followMoves(_ collections: (inout VirtualCollectionStore) -> Void, develop: (inout QuickDevelopStore) -> Void,
                             variants: (inout EditVariantStore) -> Void) {
        var c = collectionStore
        collections(&c)
        if c != collectionStore { saveCollections(c) }
        var v = editVariants
        variants(&v)
        if v != editVariants { editVariants = v; persistEditVariants(v) }
        // Eingebettet gehört die Datei allein Photo_sort (siehe `setDevelop`).
        guard !isEmbedded else { return }
        var d = developStore
        develop(&d)
        if d != developStore { developStore = d; persistDevelop(d) }
    }

    /// Übernimmt, was andere inzwischen gespeichert haben. Schreibt selbst nichts.
    public func reloadSharedStores() {
        // Eigene ausstehende Schreibvorgänge zuerst, sonst sähe ein älterer Stand wie eine Löschung aus.
        Self.storeQueue.sync {}
        if let store = sharedCollections.refresh(collectionStore) { adoptCollections(store) }
        if let store = sharedVariants.refresh(editVariants) {
            let previous = selection.order
            editVariants = store
            selection.reconcile(previousOrder: previous)
        }
        if !isEmbedded, let store = sharedDevelop.refresh(developStore) { developStore = store }
    }

    private func adoptCollections(_ store: VirtualCollectionStore) {
        let previous = collectionStore
        // Für ⌘Z: Rückgängig darf Fremdes nicht zurückdrehen.
        foreignChanges.append((previous, store))
        collectionStore = store
        collectionMembership = Self.membership(store, embedded: isEmbedded)
        if let r = review, !store.groupNames.contains(r.group) { endReview() }
        pruneDeletedCollectionSources()
        photobook.collectionsDidChange()
        offline.collectionsDidChange()
        refreshActiveCollection(previous: previous)
    }

    private func refreshActiveCollection(previous: VirtualCollectionStore) {
        guard case .collection(let id) = activeSource, let col = collectionStore.collection(id: id),
              let old = previous.collection(id: id), old.items != col.items else { return }
        if review != nil { return }
        guard workspace == .library else { activeCollectionStale = true; return }
        if Set(col.items).isSubset(of: Set(old.items)) {
            syncActiveCollection()
            return
        }
        // Neue Fotos: neu laden und die Auswahl wiederherstellen.
        let chosen = selection.selection, focus = selection.focus
        loadSource(.collection(id))
        let task = loadTask
        Task { @MainActor in
            await task?.value
            guard activeSource == .collection(id), !chosen.isEmpty else { return }
            let shown = Set(visiblePhotos.map(\.url))
            let still = chosen.intersection(shown)
            guard !still.isEmpty else { return }
            selection.selection = still
            selection.focus = focus.flatMap { still.contains($0) ? $0 : nil } ?? still.first
        }
    }
}
