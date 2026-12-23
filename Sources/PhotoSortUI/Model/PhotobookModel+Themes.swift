import Foundation
import PhotoSortCore

// Themen je Foto (docs/Konzept-Assistent.md, Kapitel 3): erkannt von der Bildanalyse oder von Hand gewählt.
// Die festen Anteile stehen in `draft.themeShares` bzw. `calendarDraft.themeShares`.

/// Woran sich die gezeigten Zahlen je Thema ändern. Unveränderte Arrays vergleicht Swift ohne Durchlauf.
struct ThemeSummaryKey: Equatable {
    var pending: [CurationTier: [URL]]?
    var stored: [[String]]
    var overrides: [String: PhotoTheme]
    var revision: Int
}

/// Wo eine Änderung von Hand liegt; so findet ⌘Z das Projekt auch nach dem Umbenennen wieder.
private enum ThemeTarget {
    case project(Set<UUID>)
    case draft(UUID)
}

extension VirtualCollectionStore {
    /// Ein Foto liegt unter neuem Pfad im Projekt: sein von Hand gewähltes Thema geht mit. Der alte Eintrag bleibt,
    /// damit ein verworfener Vorschlag nichts verliert.
    mutating func carryThemeOverrides(_ changes: [String: String], inGroup group: String) {
        guard var s = settings(forGroup: group) else { return }
        var themes = s.themeOverrides
        for (old, new) in changes { if let t = themes[old] { themes[new] = t } }
        guard themes != s.themeOverrides else { return }
        s.themeOverrides = themes
        setSettings(s, forGroup: group)
    }
}

extension PhotobookModel {
    /// Von Hand gewählte Themen des offenen Projekts bzw. Entwurfs, je Dateipfad.
    var themeOverrides: [String: PhotoTheme] {
        guard let g = selectedGroup else { return draftThemeOverrides }
        return browser.collectionStore.settings(forGroup: g)?.themeOverrides ?? [:]
    }

    var themeShares: ThemeShares { isCalendar ? calendarDraft.themeShares : draft.themeShares }

    /// Erkannte Themen je Dateipfad.
    private var detectedThemes: [String: PhotoTheme] {
        if isCalendar { return calendarThemes }
        // Auch bei einem Treffer lesen, damit die Ansicht neue Datensätze bemerkt.
        let records = self.records
        if let recordThemes { return recordThemes }
        let themes = Self.detected(records)
        recordThemes = themes
        return themes
    }

    nonisolated static func detected(_ records: [PhotoCurationRecord]) -> [String: PhotoTheme] {
        var out: [String: PhotoTheme] = [:]
        for r in records { if let t = r.metrics.theme { out[r.url.standardizedFileURL.path] = t } }
        return out
    }

    /// Datensätze mit den von Hand gewählten Themen; vor jeder Verteilung.
    nonisolated static func applying(_ themes: [String: PhotoTheme], to records: [PhotoCurationRecord]) -> [PhotoCurationRecord] {
        guard !themes.isEmpty else { return records }
        return records.map { record in
            var r = record
            r.themeOverride = themes[r.url.standardizedFileURL.path]
            return r
        }
    }

    public func theme(of url: URL) -> PhotoTheme { themes(of: [url])[0] }

    func themes(of urls: [URL]) -> [PhotoTheme] {
        let overrides = themeOverrides, detected = detectedThemes
        return urls.map { url in
            let path = url.standardizedFileURL.path
            return overrides[path] ?? detected[path] ?? .other
        }
    }

    /// Fotos je Thema in den gezeigten Stufen. Zwischengespeichert: Beim Ziehen eines Reglers wird nichts neu gezählt.
    public var themeSummary: ThemeSummary {
        let pending = pendingTiers, overrides = themeOverrides, detected = detectedThemes
        let stored = pending != nil ? [] : selectedGroup.map { g in
            browser.collectionStore.collections.filter { $0.groupName == g && $0.tier != nil }.map(\.items)
        } ?? []
        let key = ThemeSummaryKey(pending: pending, stored: stored, overrides: overrides, revision: themeRevision)
        if let cache = themeSummaryCache, cache.key == key { return cache.summary }
        let tiers = self.tiers
        var themes: [URL: PhotoTheme] = [:]
        for url in tiers.values.joined() {
            let path = url.standardizedFileURL.path
            themes[url] = overrides[path] ?? detected[path]
        }
        let summary = ThemeSummary(tiers: tiers, themes: themes)
        themeSummaryCache = (key, summary)
        return summary
    }

    /// Für die Regler: `nil`, solange es noch nichts zu zählen gibt. Sonst stünde überall „nur 0 gefunden“.
    var shownThemeSummary: ThemeSummary? {
        guard !detectedThemes.isEmpty || !themeOverrides.isEmpty else { return nil }
        let summary = themeSummary
        return summary.found.isEmpty ? nil : summary
    }

    var hasThemeOverride: (URL) -> Bool {
        let overrides = themeOverrides
        return { overrides[$0.standardizedFileURL.path] != nil }
    }

    /// Legt das Thema von Fotos fest; `nil` = wieder automatisch erkannt. Mit ⌘Z.
    public func setTheme(_ theme: PhotoTheme?, for urls: [URL]) {
        guard hasProject, !urls.isEmpty else { return }
        let target: ThemeTarget = selectedGroup.map { g in
            .project(Set(browser.collectionStore.collections(inGroup: g).map(\.id)))
        } ?? .draft(themeDraftID)
        let values = Dictionary(urls.map { ($0.standardizedFileURL.path, theme) }, uniquingKeysWith: { a, _ in a })
        guard writeThemes(values, to: target, name: L("Thema ändern")) else { return }
        let what = theme?.title ?? L("automatisch erkannt")
        browser.announce(L("Thema für \(BrowserModel.fotos(values.count)): \(what)"), undoable: true)
    }

    /// Schreibt die Werte und registriert das Gegenstück. `false`, wenn sich nichts geändert hat.
    @discardableResult
    private func writeThemes(_ values: [String: PhotoTheme?], to target: ThemeTarget, name: String) -> Bool {
        let group: String?
        var themes: [String: PhotoTheme]
        var store = browser.collectionStore
        switch target {
        case .project(let ids):
            guard let g = store.collections.first(where: { ids.contains($0.id) })?.groupName else { return false }
            group = g
            themes = store.settings(forGroup: g)?.themeOverrides ?? [:]
        case .draft(let id):
            // Der Entwurf ist inzwischen verworfen oder angelegt.
            guard selectedGroup == nil, id == themeDraftID else { return false }
            group = nil
            themes = draftThemeOverrides
        }
        let previous = Dictionary(uniqueKeysWithValues: values.keys.map { ($0, themes[$0]) })
        let before = themes
        for (path, theme) in values { themes[path] = theme }
        guard themes != before else { return false }
        browser.registerUndo(name) { [weak self] _ in self?.writeThemes(previous, to: target, name: name) }
        if let group {
            var s = store.settings(forGroup: group) ?? newSettings(forGroup: group, in: store)
            s.themeOverrides = themes
            store.setSettings(s, forGroup: group)
            browser.saveCollections(store)
        } else {
            draftThemeOverrides = themes
        }
        if group == selectedGroup { themesDidChange() }
        return true
    }

    /// Projekte ohne gespeicherte Einstellungen (ältere Versionen) bekommen welche, die nichts an ihnen ändern.
    private func newSettings(forGroup group: String, in store: VirtualCollectionStore) -> CurationGroupSettings {
        var options = CurationOptions()
        options.mustHaveCount = store.mustHaveTarget(forGroup: group)
        var seen = Set<String>()
        let folders = store.collections(inGroup: group).flatMap(\.sourceFolders)
            .filter { seen.insert($0.standardizedFileURL.path).inserted }
        return CurationGroupSettings(folders: folders, options: options)
    }

    /// Themen wirken nur über feste Anteile auf die Verteilung.
    private func themesDidChange() {
        guard !themeShares.isAutomatic else { return }
        if !isCalendar {
            draftDidChange()
        } else if let p = pendingCalendar, !p.edited {
            redistributeCalendar(undoName: nil)
        }
    }
}
