import Foundation
import Observation
import PhotoSortCore

// Geführte Schritte für neue und bestehende Projekte (docs/Konzept-Assistent.md, Kapitel 2). Der Assistent hat keine
// eigenen Einstellungen: Er bearbeitet `draft` bzw. `calendarDraft` des Modells, wie es auch die rechte Spalte tut.

enum AssistantStep: String, Sendable, CaseIterable {
    case format, photos, range, size, themes, details, result

    static let book: [AssistantStep] = [.photos, .range, .size, .themes, .details, .result]
    static let calendar: [AssistantStep] = [.format, .photos, .size, .themes, .result]
}

/// „Neue Projekte mit Assistent anlegen“. Austauschbar, damit Tests die echten Einstellungen nicht anfassen.
struct AssistantPreference {
    static let key = "photobook.assistant.newProjects"

    var isOn: () -> Bool
    var set: (Bool) -> Void

    static let standard = AssistantPreference(
        isOn: { UserDefaults.standard.object(forKey: key) as? Bool ?? true },
        set: { UserDefaults.standard.set($0, forKey: key) })

    static func memory(_ initial: Bool) -> AssistantPreference {
        final class Box { var on: Bool; init(_ on: Bool) { self.on = on } }
        let box = Box(initial)
        return AssistantPreference(isOn: { box.on }, set: { box.on = $0 })
    }
}

/// Womit ein Vorschlag gerechnet wurde; weicht der aktuelle Stand ab, ist der Vorschlag veraltet.
struct ProposalInputs: Equatable {
    var options: CurationOptions
    var themes: [String: PhotoTheme]
    var paper: CalendarPaper?
}

@Observable @MainActor
public final class ProjectAssistant {
    /// Stand beim Start: entscheidet beim Abbrechen über Rückfrage und Wiederherstellen.
    struct Origin {
        /// Bestehendes Projekt, das bearbeitet wird.
        var editingGroup: String?
        var settings: CurationGroupSettings?
        /// Aus dem Expertenmodus weitergeführt: Dort kann schon etwas eingegeben sein.
        var resumed = false
        var folders: [URL] = []
        var skipTrashAndOutput = true
        var draft = PhotobookSettingsDraft()
        var calendarDraft = CalendarDraft(year: nil)
    }

    @ObservationIgnored unowned let model: PhotobookModel
    let steps: [AssistantStep]
    private(set) var step: AssistantStep
    private(set) var visited: Set<AssistantStep>
    @ObservationIgnored private(set) var origin: Origin
    /// Zuletzt hier gewählter Umfang: Er gilt weiter, wenn sich die Fotozahl ändert.
    private(set) var chosenSize: BookSize?
    /// Von selbst vorgeschlagener Projektname; er folgt den Ordnern, bis man ihn ändert.
    @ObservationIgnored private var automaticName: String

    init(model: PhotobookModel, origin: Origin, allVisited: Bool) {
        self.model = model
        self.origin = origin
        steps = model.isCalendar ? AssistantStep.calendar : AssistantStep.book
        step = steps[0]
        visited = allVisited ? Set(steps) : [steps[0]]
        automaticName = model.isCalendar ? model.projectName : CurationEngine.suggestedProjectName(from: model.folders)
    }

    var isEditing: Bool { origin.editingGroup != nil }

    /// „Abbrechen“ stellt den Stand vom Start wieder her, aber unter den heutigen Pfaden.
    func followMoves(_ move: PathMove) {
        origin.settings = origin.settings?.remapped(move)
        origin.folders = origin.folders.map { move($0) }
        for i in origin.calendarDraft.sources.indices { origin.calendarDraft.sources[i].url = move(origin.calendarDraft.sources[i].url) }
        origin.calendarDraft.excluded = origin.calendarDraft.excluded.map { move($0) }
    }

    private var index: Int { steps.firstIndex(of: step) ?? 0 }
    var canGoBack: Bool { index > 0 }
    var isLastStep: Bool { index == steps.count - 1 }

    // MARK: Navigation

    var canContinue: Bool { blockedReason == nil }

    /// Grund, warum „Weiter“ bzw. „Projekt anlegen“ gesperrt ist.
    var blockedReason: String? {
        if step == .result { return finishBlockedReason }
        return step == .photos ? photosBlockedReason : nil
    }

    private var photosBlockedReason: String? {
        if model.isCalendar {
            return model.calendarDraft.sources.isEmpty ? L("Fügen Sie mindestens einen Ordner mit Fotos hinzu.") : nil
        }
        if model.folders.isEmpty { return L("Fügen Sie mindestens einen Ordner mit Fotos hinzu.") }
        if !model.sourceCounts.isEmpty, model.draft.photoCount == 0 { return L("In diesen Ordnern liegen keine Fotos.") }
        return nil
    }

    private var finishBlockedReason: String? {
        if let reason = photosBlockedReason { return reason }
        if model.isAnalyzing { return L("Die Fotos werden noch angesehen.") }
        if model.pendingTiers == nil { return L("Es gibt noch keinen Vorschlag.") }
        if model.proposalIsOutdated { return L("Der Vorschlag wird gerade angepasst.") }
        if !model.isCalendar, (model.pendingTiers?.values.allSatisfy(\.isEmpty) ?? true) { return L("Es wurden keine Fotos gefunden.") }
        // Ein gespeicherter Kalender wird nur umbenannt, nie über ein anderes Projekt geschrieben.
        if model.nameCollides, !model.replaceExisting || (model.isCalendar && isEditing) {
            return L("Ein anderes Projekt heißt schon so. Wählen Sie einen anderen Namen.")
        }
        return model.isCalendar ? model.calendarCommitDisabledReason : model.createDisabledReason
    }

    func next() {
        guard canContinue, !isLastStep else { return }
        show(steps[index + 1])
    }

    func back() {
        guard canGoBack else { return }
        show(steps[index - 1])
    }

    /// Sprung aus der Liste links: nur zu schon gesehenen Schritten, und über „Fotos“ hinaus nur mit Fotos.
    func go(to target: AssistantStep) {
        guard target != step, isReachable(target) else { return }
        show(target)
    }

    func isReachable(_ target: AssistantStep) -> Bool {
        guard let t = steps.firstIndex(of: target), visited.contains(target) else { return false }
        return t <= (steps.firstIndex(of: .photos) ?? 0) || photosBlockedReason == nil
    }

    private func show(_ target: AssistantStep) {
        step = target
        visited.insert(target)
        // Nach dem Schritt mit den Fotos läuft die Analyse; hinkt der Vorschlag nach, wird er nachgezogen.
        if let t = steps.firstIndex(of: target), let p = steps.firstIndex(of: .photos), t > p {
            followFolderName()
            model.refreshProposal()
        }
    }

    private func followFolderName() {
        guard !model.isCalendar, !isEditing, model.projectName == automaticName else { return }
        automaticName = CurationEngine.suggestedProjectName(from: model.folders)
        model.projectName = automaticName
    }

    // MARK: Umfang

    /// Der Umfang, wie er zu den Zielgrößen passt; `nil` = eigene Zahlen.
    var bookSize: BookSize? {
        let n = model.draft.photoCount, targets = model.draft.targets
        if let chosenSize, chosenSize.targets(photoCount: n) == targets { return chosenSize }
        return BookSize.matching(targets, photoCount: n)
    }

    func choose(_ size: BookSize) {
        chosenSize = size
        model.draft.targets = size.targets(photoCount: model.draft.photoCount)
    }

    /// Die Fotozahl steht (neu) fest.
    func photoCountDidChange(from old: Int) {
        guard let chosenSize, chosenSize.targets(photoCount: old) == model.draft.targets else { return }
        choose(chosenSize)
    }

    // MARK: Kurzantworten

    func answer(_ s: AssistantStep) -> String {
        switch s {
        case .format:
            let year = model.calendarDraft.year.map(String.init) ?? L("alle Jahre")
            return "\(year) · \(model.calendarDraft.paper.title)"
        case .photos:
            let folders = model.isCalendar ? model.calendarDraft.sources.count : model.folders.count
            guard folders > 0 else { return L("noch keine Ordner") }
            let text = folders == 1 ? L("1 Ordner") : L("\(folders) Ordner")
            let counts = model.sourceCounts.values
            return counts.isEmpty ? text : "\(text) · \(counts.reduce(0, +))"
        case .range:
            let d = model.draft
            guard d.limitToDateRange else { return L("alle Tage") }
            let day = Date.FormatStyle.dateTime.day().month(.twoDigits)
            return "\(d.dateRangeStart.formatted(day))–\(d.dateRangeEnd.formatted(day))"
        case .size:
            if model.isCalendar {
                return CalendarSize.perMonth(mustHave: model.calendarDraft.mustHaveTarget).map { L("\($0) je Monat") } ?? L("eigene Zahl")
            }
            return bookSize.map { L("\($0.pages) Seiten") } ?? L("eigene Zahlen")
        case .themes:
            return model.themeShares.isAutomatic ? L("automatisch") : ThemeMix.summaryText(model.themeShares)
        case .details:
            let d = model.draft, standard = PhotobookSettingsDraft()
            let changed = [d.balanceByDay != standard.balanceByDay, d.clusterSimilarMotifs != standard.clusterSimilarMotifs,
                           d.respectRatings != standard.respectRatings, d.utilityToRest != standard.utilityToRest,
                           d.preferRAWOverJPEG != standard.preferRAWOverJPEG, !d.phoneShareAutomatic].filter { $0 }.count
            return changed == 0 ? L("wie vorgeschlagen") : L("\(changed) geändert")
        case .result:
            return ""
        }
    }

    // MARK: Abbrechen

    /// Gibt es etwas zu verlieren? Von selbst Vorgeschlagenes zählt nicht.
    var hasOwnInput: Bool {
        if isEditing || origin.resumed { return true }
        if model.isCalendar { return model.calendarDraft != origin.calendarDraft }
        var d = model.draft, start = origin.draft
        d.sources = []; start.sources = []
        if d.targets == model.automaticTargets { d.targets = start.targets }
        if !d.limitToDateRange { d.dateRangeStart = start.dateRangeStart; d.dateRangeEnd = start.dateRangeEnd }
        return d != start || model.folders != origin.folders || !model.photobookExcluded.isEmpty
            || model.skipSessionTrashAndOutput != origin.skipTrashAndOutput || model.projectName != automaticName
    }
}

extension PhotobookModel {
    // MARK: - Ein- und Aussteigen

    private func begin(_ origin: ProjectAssistant.Origin, allVisited: Bool) {
        var origin = origin
        origin.folders = folders
        origin.skipTrashAndOutput = skipSessionTrashAndOutput
        origin.draft = draft
        origin.calendarDraft = calendarDraft
        showsCalendarSources = false
        assistantFinishedGroup = nil
        browser.showInspector = true
        // Tasten und Menüs dürfen nicht auf Fotos wirken, die niemand sieht.
        browser.projectLoupe = nil
        browser.selection.clear()
        browser.selection.order = []
        assistant = ProjectAssistant(model: self, origin: origin, allVisited: allVisited)
    }

    /// Neues Projekt mit eingeschaltetem Assistenten.
    func beginAssistant() {
        if !isCalendar, draft.targets == automaticTargets {
            setAutomaticTargets(BookSize.suggested(photoCount: draft.photoCount).targets(photoCount: draft.photoCount))
        }
        begin(.init(), allVisited: false)
    }

    /// „Mit Assistent bearbeiten …“ für ein gespeichertes Projekt.
    public func editWithAssistant() {
        guard assistant == nil, let g = selectedGroup else { return }
        begin(.init(editingGroup: g, settings: browser.collectionStore.settings(forGroup: g)), allVisited: true)
    }

    /// „Mit Assistent weiter“ aus einem Entwurf im Expertenmodus.
    public func resumeWithAssistant() {
        guard assistant == nil, isDrafting, selectedGroup == nil else { return }
        assistantPreference.set(true)
        let hasPhotos = isCalendar ? !calendarDraft.sources.isEmpty : !folders.isEmpty
        if !isCalendar, draft.targets == automaticTargets {
            setAutomaticTargets(BookSize.suggested(photoCount: draft.photoCount).targets(photoCount: draft.photoCount))
        }
        begin(.init(resumed: true), allVisited: hasPhotos)
    }

    /// Ab jetzt ohne Führung; alle Werte bleiben.
    public func switchToExpertMode() {
        assistantPreference.set(false)
        assistant = nil
    }

    /// „Abbrechen“: Ein neues Projekt wird verworfen, ein bestehendes bleibt, wie es war.
    func cancelAssistant() {
        guard let a = assistant else { return }
        if let group = a.origin.editingGroup {
            abandonAssistant()
            resetProjectState()
            openProject(group)
        } else {
            assistant = nil
            closeProject()
        }
    }

    /// Vor jedem Projektwechsel: Ungespeichertes gilt nicht. Die Einstellungen eines Kalenders werden sofort
    /// gespeichert, darum hier zurückgeschrieben.
    func abandonAssistant() {
        guard let a = assistant else { return }
        assistant = nil
        guard a.isEditing, isCalendar, let g = selectedGroup else { return }
        cancelAnalysis()
        restoreSettings(a, toGroup: g)
        // Ein nur eingetippter neuer Name darf beim Verlassen nicht übernommen werden.
        projectName = g
    }

    private func restoreSettings(_ a: ProjectAssistant, toGroup g: String) {
        guard let old = a.origin.settings, let now = browser.collectionStore.settings(forGroup: g), now != old else { return }
        var store = browser.collectionStore
        store.setSettings(old, forGroup: g)
        browser.saveCollections(store)
    }

    /// Das bearbeitete Projekt wurde umbenannt oder gelöscht.
    func endAssistantIfProjectVanished() {
        guard let a = assistant, let group = a.origin.editingGroup,
              !browser.collectionStore.groupNames.contains(group) else { return }
        assistant = nil
        guard isCalendar else { resetProjectState(); return }
        if let name = browser.collectionStore.collections.first(where: { calendarCollectionIDs.contains($0.id) })?.groupName {
            restoreSettings(a, toGroup: name)
        }
    }

    /// „Projekt anlegen“ bzw. „Projekt aktualisieren“.
    func finishAssistant() {
        guard let a = assistant, a.step == .result, a.canContinue else { return }
        // Vorher abmelden: Beim Speichern wechselt das Projekt ggf. den Namen.
        assistant = nil
        commitCollections()
        guard pendingTiers == nil, selectedGroup != nil else { assistant = a; return }
        commitCalendarName()
        assistantFinishedGroup = selectedGroup
    }

    // MARK: - Vorschlag aktuell halten

    private var currentInputs: ProposalInputs {
        isCalendar ? ProposalInputs(options: calendarOptions, themes: themeOverrides, paper: calendarDraft.paper)
            : ProposalInputs(options: options, themes: themeOverrides)
    }

    var proposalIsOutdated: Bool { pendingTiers != nil && proposalInputs != currentInputs }

    /// Sorgt dafür, dass ein Vorschlag zu Quellen und Einstellungen entsteht. Bilder analysiert das nur, wenn sich
    /// Quellen geändert haben.
    func refreshProposal() {
        if isCalendar { refreshCalendarProposal(); return }
        guard !folders.isEmpty else { return }
        if isAnalyzing {
            if runningKey?.covers(currentKey) == true { adoptsRunningResult = true; return }
            cancelAnalysis()
        }
        if recordsKey?.covers(currentKey) == true {
            if pendingTiers == nil || proposalIsOutdated { scheduleRedistribute(adopt: true) }
        } else {
            analyze()
        }
    }

    private func refreshCalendarProposal() {
        if isAnalyzing {
            guard runningCalendarSearch != calendarSearch else { return }
            cancelAnalysis()
        }
        if let p = pendingCalendar, p.search == calendarSearch {
            if proposalIsOutdated { redistributeCalendar(undoName: p.edited ? L("Neu vorschlagen") : nil) }
            return
        }
        // Schon gesucht und nichts gefunden.
        if let scan = calendarScan, scan.search == calendarSearch, scan.result.photos.isEmpty { return }
        searchCalendar()
    }

    // MARK: - Tage

    /// Alle datierten Aufnahmen je Tag, auch außerhalb des gewählten Zeitraums.
    var assistantDays: [DayStripEntry] {
        let must = Set(tiers[.mustHave] ?? []), calendar = Calendar.current
        var days: [Date: (total: Int, must: Int)] = [:]
        for r in records where r.hasEXIFDate {
            guard let date = r.date else { continue }
            var d = days[calendar.startOfDay(for: date)] ?? (0, 0)
            d.total += 1
            if must.contains(r.url) { d.must += 1 }
            days[calendar.startOfDay(for: date)] = d
        }
        return days.sorted { $0.key < $1.key }.map { DayStripEntry(day: $0.key, total: $0.value.total, mustHave: $0.value.must) }
    }

    /// Klick auf einen Tag im Streifen: erst dieser Tag, der zweite Klick spannt den Zeitraum auf.
    static func dayRange(clicked day: Date, current: (start: Date, end: Date), calendar: Calendar = .current) -> (start: Date, end: Date) {
        guard calendar.isDate(current.start, inSameDayAs: current.end), !calendar.isDate(day, inSameDayAs: current.start) else { return (day, day) }
        return (min(day, current.start), max(day, current.start))
    }
}
