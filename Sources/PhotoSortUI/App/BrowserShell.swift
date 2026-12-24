import AppKit
import PhotoExportUI
import PhotoSortCore
import SwiftUI

/// Was Fenster (`PhotoSortBrowserView`) und eingebettete Ansicht (`PhotoSortCullView`) teilen: Fokus und Tastatur,
/// Dialoge, Start und die Modelle im Environment.
struct BrowserShell: ViewModifier {
    let browser: BrowserModel
    var syncsOffline = false
    @FocusState private var gridFocused: Bool
    @Environment(\.undoManager) private var windowUndoManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        withSheets(withAlerts(input(content)))
            .onAppear {
                adopt(windowUndoManager)
                browser.start()
                if syncsOffline { browser.offline.start() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .photoSortShortcutsChanged)) { _ in
                // Systemweite Einstellungs-Benachrichtigung (kein Menübefehl).
                browser.reloadShortcutSettings()
            }
            .focusedSceneValue(\.browser, browser)
            .environment(browser)
            .environment(browser.selection)
            .environment(browser.filter)
            .environment(browser.activity)
            .environment(browser.toasts)
            .environment(browser.ratings)
            .environment(browser.files)
            .environment(browser.curation)
    }

    /// Eingebettet bleibt der eigene `UndoManager`: Der des Fensters gehört der Host-App, sie ruft `undo()`/`redo()`.
    private func adopt(_ undoManager: UndoManager?) {
        if let undoManager, !browser.isEmbedded { browser.undoManager = undoManager }
    }

    /// Tastatur und Fokus gelten für die ganze Ansicht.
    private func input(_ content: Content) -> some View {
        content
        .focusable()
        .focused($gridFocused)
        // Sonst zeichnet macOS einen blauen Rahmen um das ganze Fenster, der beim Ziehen stehen bleibt.
        .focusEffectDisabled()
        .onKeyPress(phases: [.down, .repeat, .up]) { BrowserKeyboard(browser: browser, reduceMotion: reduceMotion).handleKey($0) }
        .onChange(of: browser.gridFocusToken) { _, _ in gridFocused = true }
        .onChange(of: browser.loupe) { _, isLoupe in
            withAnimation(DK.Motion.fast(reduce: reduceMotion)) {
                if isLoupe {
                    browser.sidebarWasVisibleBeforeLoupe = browser.showSidebar
                    browser.showSidebar = false
                } else {
                    browser.showSidebar = browser.sidebarWasVisibleBeforeLoupe
                }
            }
        }
        .onChange(of: windowUndoManager) { _, um in adopt(um) }
    }

    private func withAlerts(_ content: some View) -> some View {
        content
        .sheet(isPresented: Binding(get: { browser.showRenamePhotoAlert }, set: { browser.showRenamePhotoAlert = $0 })) {
            TextPromptSheet(
                title: L("Foto umbenennen"), fieldLabel: L("Neuer Dateiname"), prompt: L("Neuer Dateiname"),
                confirmTitle: L("Umbenennen"), help: browser.isEmbedded ? nil : { HelpCenter.open(.bewerten) },
                text: Binding(get: { browser.renamePhotoInput }, set: { browser.renamePhotoInput = $0 }),
                onConfirm: {
                    browser.showRenamePhotoAlert = false
                    Task { await browser.files.performRenamePhoto() }
                },
                onCancel: { browser.showRenamePhotoAlert = false }
            )
        }
        .sheet(isPresented: Binding(get: { browser.showNewCollectionFromSelectionAlert }, set: { browser.showNewCollectionFromSelectionAlert = $0 })) {
            TextPromptSheet(
                title: L("Neue Sammlung anlegen"), fieldLabel: L("Name"), prompt: browser.isEmbedded ? L("z. B. Madeira") : L("z. B. Fotobuch Madeira"),
                confirmTitle: L("Anlegen & hinzufügen"), help: browser.isEmbedded ? nil : { HelpCenter.open(.sammlungen) },
                text: Binding(get: { browser.newCollectionFromSelectionName }, set: { browser.newCollectionFromSelectionName = $0 }),
                onConfirm: {
                    browser.showNewCollectionFromSelectionAlert = false
                    browser.createCollectionFromSelection()
                },
                onCancel: { browser.showNewCollectionFromSelectionAlert = false }
            )
        }
    }

    private func withSheets(_ content: some View) -> some View {
        content
        .sheet(item: Binding(get: { browser.curation.photobookExportPayload }, set: { browser.curation.photobookExportPayload = $0 })) { payload in
            PhotobookExportSheet(
                title: payload.title,
                urls: payload.urls,
                developStore: browser.developStore,
                onFinished: { res in
                    browser.status = res.cancelled
                        ? L("Fotobuch-Export abgebrochen (\(res.exported.count) exportiert)")
                        : L("\(res.exported.count) Fotobuch-JPEGs exportiert")
                }
            )
        }
        .sheet(item: Binding(get: { browser.curation.calendarExport }, set: { browser.curation.calendarExport = $0 })) { plan in
            CalendarExportHost(plan: plan)
        }
        .sheet(item: Binding(get: { browser.photoExportPayload }, set: { browser.photoExportPayload = $0 })) { payload in
            let developMap = Dictionary(uniqueKeysWithValues: payload.urls.compactMap { url -> (URL, QuickDevelopSettings)? in
                let s = browser.developSettings(for: url)
                return s.isIdentity ? nil : (url, s)
            })
            PhotoExportSheet(
                photoURLs: payload.urls,
                defaultDestination: browser.session?.url(.output) ?? browser.folder,
                sessionMetadata: browser.session?.manifest.metadata ?? [:],
                developFor: { url in developMap[url] },
                onFinished: { res in
                    browser.status = res.cancelled
                        ? L("Export abgebrochen (\(res.written.count) Dateien geschrieben)")
                        : L("\(res.written.count) \(res.written.count == 1 ? L("Datei") : L("Dateien")) exportiert")
                }
            )
        }
    }
}

/// Zentrale Tastatur (über den KeyRouter) und Ausführung der Aktionen.
@MainActor
struct BrowserKeyboard {
    let browser: BrowserModel
    let reduceMotion: Bool

    // MARK: - Tastatur (zentral über KeyRouter, Spez. Kap. 2.2 Regel 4)

    private func keyToken(_ press: KeyPress) -> String {
        switch press.key {
        case .leftArrow: KeyToken.left
        case .rightArrow: KeyToken.right
        case .upArrow: KeyToken.up
        case .downArrow: KeyToken.down
        case .space: KeyToken.space
        case .delete: KeyToken.delete
        case .return: KeyToken.return
        case .escape: KeyToken.escape
        case .tab: KeyToken.tab
        default: press.characters
        }
    }

    private func keyModifiers(_ m: EventModifiers) -> KeyModifiers {
        var r: KeyModifiers = []
        if m.contains(.shift) { r.insert(.shift) }
        if m.contains(.option) { r.insert(.option) }
        if m.contains(.control) { r.insert(.control) }
        if m.contains(.command) { r.insert(.command) }
        return r
    }

    private var keyContext: KeyContext {
        var isCollection = false
        var isPhotobook = false
        if case .collection(let id) = browser.activeSource {
            isCollection = true
            if !browser.isEmbedded, let c = browser.collectionStore.collection(id: id), c.groupName != nil, c.tier != nil { isPhotobook = true }
        }
        // Arbeitsbereich Fotobuch: Stufen-Kürzel wirken auf das geöffnete Projekt, nicht auf eine Sammlungs-Quelle.
        if isPhotobookWorkspace, browser.photobook.hasProject { isPhotobook = true }
        let textFocused = NSApp.keyWindow?.firstResponder is NSText
        return KeyContext(
            workspace: browser.workspace.keyWorkspace,
            view: browser.effectiveViewMode.keyView,
            isTextFieldFocused: textFocused,
            isPhotobookCollection: isPhotobook,
            isCollection: isCollection
        )
    }

    /// Fotobuch-Arbeitsbereich: Lupe mit den Fotos des Projekts am fokussierten Foto öffnen.
    private func openProjectLoupeAtFocus() -> Bool {
        let order = browser.selection.order
        guard let url = browser.selection.focus.flatMap({ order.contains($0) ? $0 : nil }) ?? order.first else { return false }
        browser.openProjectLoupe(at: url, in: order)
        return true
    }

    /// Arbeitsbereich Fotobuch.
    private var isPhotobookWorkspace: Bool { browser.workspace == .photobook }

    func handleKey(_ press: KeyPress) -> KeyPress.Result {
        let mods = keyModifiers(press.modifiers)
        // Eingebettet liegt das Suchfeld in der Ansicht selbst: Tippen gehört dem Feld.
        if browser.isEmbedded, keyContext.isTextFieldFocused { return .ignored }
        // Geführter Durchgang: nur seine wenigen Tasten. Sonst träfe z. B. ⌘⌫ die unsichtbare Auswahl dahinter.
        if let review = browser.review {
            if keyContext.isTextFieldFocused { return .ignored }
            if mods.contains(.command) {
                let action = KeyRouter(settings: browser.shortcutSettings).route(key: keyToken(press), modifiers: mods, context: keyContext)
                guard let action, [.workspaceImport, .workspaceBrowse, .workspacePhotobook].contains(action), press.phase == .down
                else { return .ignored }
                return perform(action) ? .handled : .ignored
            }
            // Gehaltene Taste darf nicht viele Fotos auf einmal entscheiden.
            if press.phase == .down { review.handleKey(KeyToken.normalize(keyToken(press))) }
            return .handled
        }
        // Assistent: Fotos sind nicht zu sehen. Nur der Wechsel des Arbeitsbereichs gilt, alles andere bleibt den Bedienelementen.
        if isPhotobookWorkspace, browser.photobook.assistant != nil {
            guard press.phase == .down, mods.contains(.command),
                  let action = KeyRouter(settings: browser.shortcutSettings).route(key: keyToken(press), modifiers: mods, context: keyContext),
                  [.workspaceImport, .workspaceBrowse, .workspacePhotobook].contains(action) else { return .ignored }
            return perform(action) ? .handled : .ignored
        }
        // Leertaste loslassen: Antippen schaltet um (Aktion bis jetzt aufgeschoben), Halten/Ziehen war das Hand-Werkzeug.
        if press.phase == .up {
            guard press.key == .space, let outcome = browser.spaceHand.release(at: ProcessInfo.processInfo.systemUptime)
            else { return .ignored }
            if outcome == .tap { _ = perform(.toggleLoupe) }
            return .handled
        }
        // Belegung der Host-App.
        if let route = browser.embedding?.routeKey {
            switch route(press, browser.effectiveViewMode.keyView) {
            case .action(let action): return run(action, press)
            case .handled: return .handled
            case .unhandled: return .ignored
            case .standard: break
            }
        }
        // Eingebettet: ↑ / ↓ im Raster zeilenweise, mit ⇧ als Bereich.
        if browser.isEmbedded, browser.effectiveViewMode == .grid, press.key == .upArrow || press.key == .downArrow,
           mods.isEmpty || mods == .shift {
            browser.moveInGrid(down: press.key == .downArrow, extend: mods == .shift)
            return .handled
        }
        // Eingebettet: ↑ / ↓ blättern in der Lupe wie ← / →.
        if browser.isEmbedded, browser.effectiveViewMode == .loupe, press.key == .upArrow || press.key == .downArrow, mods.isEmpty {
            return perform(press.key == .downArrow ? .nextPhoto : .previousPhoto) ? .handled : .ignored
        }
        // ⇧← / ⇧→ erweitern die Auswahl (Spez. 2.3), nur im Raster.
        if mods == .shift, browser.viewMode == .grid {
            if press.key == .leftArrow { browser.selection.extend(-1); return .handled }
            if press.key == .rightArrow { browser.selection.extend(1); return .handled }
        }
        // Mit ⌥ liefert macOS Sonderzeichen (⌥1 → „¡“) – Grundtaste zusätzlich übergeben.
        let base = mods.contains(.option) ? (NSApp.currentEvent?.charactersIgnoringModifiers ?? "") : ""
        guard let action = KeyRouter(settings: browser.shortcutSettings)
            .route(key: keyToken(press), baseCharacters: base, modifiers: mods, context: keyContext)
        else {
            // ⏎ im Raster der Host-App öffnet wie der Doppelklick.
            if browser.embedding?.openPhotos != nil, press.key == .return, mods.isEmpty, press.phase == .down,
               browser.effectiveViewMode == .grid, !keyContext.isTextFieldFocused, let focus = browser.selection.focus {
                browser.openFromGrid(focus)
                return .handled
            }
            return .ignored
        }
        return run(action, press)
    }

    private func run(_ action: ShortcutAction, _ press: KeyPress) -> KeyPress.Result {
        // Hand-Werkzeug: Bei Zoom > 1 wird „Lupe/Raster umschalten“ auf der Leertaste erst beim Loslassen entschieden
        // (kurzes Antippen = umschalten, Halten oder Ziehen = Ausschnitt verschieben). Der KeyRouter bleibt unverändert.
        if action == .toggleLoupe, press.key == .space, browser.effectiveViewMode == .loupe, browser.loupeZoom > 1.01 {
            browser.spaceHand.press(at: ProcessInfo.processInfo.systemUptime)
            return .handled
        }
        return perform(action) ? .handled : .ignored
    }

    /// Führt eine Aktion aus; `false` = nicht anwendbar, Taste geht an das System weiter.
    private func perform(_ action: ShortcutAction) -> Bool {
        if browser.isUnavailableWhenEmbedded(action) { return false }
        let selection = browser.selection
        let ratings = browser.ratings!
        let files = browser.files!
        // Im Vergleich wirkt Bewerten auf das aktive Foto, in der Übersicht auf die fokussierte Kachel.
        let viewTargets: [URL]? = switch browser.effectiveViewMode {
        case .compare, .survey: browser.viewTarget.map { [$0] }
        case .loupe where browser.projectLoupe != nil: selection.focus.map { [$0] }
        default: nil
        }
        if let stars = action.starValue {
            ratings.setStars(stars, for: viewTargets, allowAutoAdvance: viewTargets == nil)
            return true
        }
        if let label = action.labelValue {
            ratings.setColorLabel(label, for: viewTargets, allowAutoAdvance: viewTargets == nil)
            return true
        }
        if isPhotobookWorkspace, browser.photobook.hasProject {
            // Fotobuch-Arbeitsbereich: Stufen und Stapel wirken auf das Projekt der Bänder.
            if let tier = action.tierValue { browser.photobook.moveSelection(to: tier); return true }
            if action == .tierPromote || action == .tierDemote {
                browser.photobook.shiftSelection(promote: action == .tierPromote)
                return true
            }
            if action == .toggleStacks {
                guard browser.photobook.result?.clustersByURL.isEmpty == false else {
                    browser.status = browser.photobook.isCalendar ? Tip.Calendar.noStacks : Tip.Photobook.noClusters
                    return true
                }
                browser.photobook.stacksCollapsed.toggle()
                return true
            }
        }
        if action == .toggleStacks, browser.workspace == .library, let focus = selection.focus,
           browser.variantStackCounts[browser.stackOriginal(of: focus)] != nil {
            browser.toggleVariantStack(focus)
            return true
        }
        if let tier = action.tierValue { ratings.moveTargetsToTier(tier, targets: viewTargets); return true }
        switch action {
        case .tierPromote, .tierDemote:
            guard case .collection(let colID) = browser.activeSource else { return false }
            let targets = selection.targets
            guard !targets.isEmpty else { return false }
            ratings.moveTargetsBetweenTiers(targets, fromCollectionID: colID, promote: action == .tierPromote)
            return true
        case .toggleTargetCollection:
            browser.toggleTargetCollection()
            return true
        case .removeFromCollection:
            guard case .collection(let colID) = browser.activeSource else { return false }
            let targets = selection.targets
            guard !targets.isEmpty else { return false }
            browser.removePhotos(targets, fromCollection: colID)
            return true
        case .trashSelection:
            let targets = selection.targets
            guard !targets.isEmpty else { return false }
            let preferSession = browser.session != nil && !browser.isViewingSessionTrash
            Task { await files.trashPhotos(targets, preferSessionTrash: preferSession) }
            return true
        case .moveToSelects:
            guard let s = browser.session, !browser.isViewingSessionTrash else { return false }
            let targets = selection.targets
            guard !targets.isEmpty else { return false }
            Task { await files.movePhotos(targets, to: s.url(.selects), copy: false) }
            return true
        case .previousPhoto, .nextPhoto:
            let step = action == .previousPhoto ? -1 : 1
            switch browser.effectiveViewMode {
            case .compare: browser.stepCandidate(step)
            case .survey: browser.stepSurveyFocus(step)
            case .grid, .loupe: selection.move(step)
            }
            return true
        case .toggleLoupe:
            if browser.projectLoupe != nil { browser.closeProjectLoupe(); return true }
            if isPhotobookWorkspace, browser.photobook.hasProject { return openProjectLoupeAtFocus() }
            if browser.viewMode == .grid { browser.showLoupe() } else { browser.showGrid() }
            return true
        case .viewLoupe:
            if isPhotobookWorkspace, browser.photobook.hasProject, browser.projectLoupe == nil { return openProjectLoupeAtFocus() }
            browser.showLoupe()
            return true
        case .viewGrid, .closeLoupe:
            if browser.projectLoupe != nil { browser.closeProjectLoupe(); return true }
            guard browser.viewMode != .grid else { return false }
            browser.showGrid()
            return true
        case .viewCompare where isPhotobookWorkspace, .viewOverview where isPhotobookWorkspace:
            // Sonst wechselte unsichtbar die Ansicht dahinter.
            browser.status = L("Vergleich und Übersicht gibt es im Arbeitsbereich „Sichten“ (⌘2)")
            return true
        case .viewCompare:
            // C ein zweites Mal: zurück ins Raster.
            if browser.viewMode == .compare { browser.showGrid() } else { browser.showCompare() }
            return true
        case .viewOverview:
            if browser.viewMode == .survey { browser.showGrid() } else { browser.showSurvey() }
            return true
        case .promoteCandidate:
            guard browser.viewMode == .compare else { return false }
            browser.promoteCandidate()
            return true
        case .swapCompareTiers:
            if isPhotobookWorkspace, browser.viewMode != .compare {
                // Im Arbeitsbereich Fotobuch: genau zwei ausgewählte Fotos tauschen ihre Stufen.
                return browser.swapSelectedTiers()
            }
            guard browser.viewMode == .compare else { return false }
            browser.swapCompareTiers()
            return true
        case .cycleDensity:
            guard browser.viewMode == .grid else { return false }
            browser.cycleDensity()
            return true
        case .removeFromSurvey:
            guard browser.viewMode == .survey else { return false }
            browser.removeFromSurvey()
            return true
        case .adoptSurvey:
            guard browser.viewMode == .survey else { return false }
            browser.adoptSurvey()
            return true
        case .toggleZoom:
            switch browser.effectiveViewMode {
            case .loupe: browser.loupeZoomToggleToken += 1
            case .compare: browser.compareZoom.toggleFitHundred(side: browser.compareActiveSide)
            default: return false
            }
            return true
        case .toggleFilmstrip:
            guard browser.effectiveViewMode == .loupe || browser.effectiveViewMode == .compare else { return false }
            withAnimation(DK.Motion.fast(reduce: reduceMotion)) { browser.showLoupeFilmstrip.toggle() }
            return true
        case .toggleBeforeAfter:
            guard browser.effectiveViewMode == .loupe, let url = browser.selection.focus else { return false }
            guard browser.loupeShowOriginal || browser.developStore.hasAdjustments(for: url) else {
                browser.status = L("Vorher/Nachher: Dieses Foto hat keine Schnell-Entwicklung")
                return true
            }
            browser.loupeShowOriginal.toggle()
            return true
        case .toggleInfo:
            guard browser.effectiveViewMode == .loupe else { return false }
            browser.loupeInfoLevel = (browser.loupeInfoLevel + 1) % 3
            return true
        case .zoomIn, .zoomOut, .zoomReset:
            guard browser.effectiveViewMode == .loupe else { return false }
            // Die Lupe zoomt um die Mausposition (Mitte, wenn die Maus nicht über dem Bild ist).
            browser.loupeZoomCommand.send(action == .zoomIn ? .zoomIn : action == .zoomOut ? .zoomOut : .reset)
            return true
        case .toggleSidebar:
            withAnimation(DK.Motion.fast(reduce: reduceMotion)) { browser.showSidebar.toggle() }
            return true
        case .workspaceImport, .workspaceBrowse, .workspacePhotobook:
            browser.switchWorkspace(action == .workspaceImport ? .import : action == .workspaceBrowse ? .library : .photobook)
            return true
        case .toggleInspector:
            withAnimation(DK.Motion.medium(reduce: reduceMotion)) { browser.showInspector.toggle() }
            return true
        case .toggleBothSidebars:
            withAnimation(DK.Motion.medium(reduce: reduceMotion)) { browser.toggleBothSidebars() }
            return true
        case .openInLandscapePost:
            browser.openSelectionInLandscapePost()
            return true
        default:
            // Stapel kommen später. Undo/Redo laufen über das Menü.
            return false
        }
    }
}

/// Meldungen zu beschädigten oder nicht gespeicherten Daten.
struct StorageProblemsAlert: ViewModifier {
    @Environment(BrowserModel.self) private var browser
    @State private var storageAlert: String?

    func body(content: Content) -> some View {
        content
            .task { showStorageProblems() }
            .onReceive(NotificationCenter.default.publisher(for: StorageProblems.didChange).receive(on: DispatchQueue.main)) { _ in
                showStorageProblems()
            }
            .alert("Hinweis zu Ihren Daten", isPresented: Binding(get: { storageAlert != nil }, set: { if !$0 { storageAlert = nil } })) {
                Button("OK") {}
            } message: {
                Text(storageAlert ?? "")
            }
    }

    private func showStorageProblems() {
        let problems = StorageProblems.drain()
        for p in problems where !p.important { browser.fail(p.message) }
        let important = problems.filter(\.important).map(\.message)
        if !important.isEmpty { storageAlert = ([storageAlert].compactMap { $0 } + important).joined(separator: "\n\n") }
    }
}
