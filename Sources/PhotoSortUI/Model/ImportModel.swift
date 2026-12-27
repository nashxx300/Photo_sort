import Foundation
import Observation
import PhotoSortCore

/// Fachlogik des Imports (Quelle, Auswahl, Plan, Lauf, Abbruch). Gehört zum Arbeitsbereich Import
/// (`browser.importer`) und zum Dialog für Host-Apps (`PhotoSortImportSheet`).
///
/// Alle Dateizugriffe (Karten suchen, Quelle scannen, Import-Protokoll lesen, Plan berechnen, Kopieren)
/// laufen im Hintergrund; das Modell selbst hält nur Zustand und lebt auf dem Main-Thread.
/// Mit `activity`/`toasts` läuft der Import sichtbar im Hintergrund weiter (Statusleiste, Toast am Ende),
/// auch wenn der Arbeitsbereich gewechselt wird.
@Observable @MainActor
public final class ImportModel {

    /// Was der Aufrufer über die aktuelle Ansicht weiß (Ordner, Auswahl, Sitzung).
    public struct Context: @unchecked Sendable {
        public var initialSource: URL?
        public var preloadedPhotos: [PhotoInfo]?
        public var initialSelection: Set<URL>
        public var preferOnlySelection: Bool
        public var activeSession: Session?
        /// Zuletzt geöffnete Sessions, neueste zuerst; sie stehen als Ziel zur Wahl.
        public var sessions: [URL]
        public var initialCardRatings: CardRatings?
        /// `true`: eine erkannte Karte hat Vorrang vor `initialSource` (dann entfallen Vorladung, Auswahl, Bewertungen).
        public var preferCard: Bool

        public init(initialSource: URL? = nil, preloadedPhotos: [PhotoInfo]? = nil,
                    initialSelection: Set<URL> = [], preferOnlySelection: Bool = false,
                    activeSession: Session? = nil, sessions: [URL] = [], initialCardRatings: CardRatings? = nil,
                    preferCard: Bool = false) {
            self.initialSource = initialSource
            self.preloadedPhotos = preloadedPhotos
            self.initialSelection = initialSelection
            self.preferOnlySelection = preferOnlySelection
            self.activeSession = activeSession
            self.sessions = sessions
            self.initialCardRatings = initialCardRatings
            self.preferCard = preferCard
        }
    }

    /// Ergebnis des Einlesens einer Quelle (im Hintergrund berechnet).
    struct SourceScan: @unchecked Sendable {
        var infos: [PhotoInfo]
        var targets: [URL: URL]
        var ratings: CardRatings?
        var readOnly: Bool
        /// Wirksame Sterne je Aufnahme (Sichten, sonst Sidecar oder Kamera).
        var stars: [URL: Int]
        /// Zielordner, in denen nach früheren Kopien gesucht wurde.
        var roots: [URL]
    }

    /// Wohin und unter welchem Namen kopiert wird. Ändert sich das, gilt „liegt schon im Ziel“ nicht mehr.
    private struct Destination: Equatable {
        var newSession: Bool
        var session: URL?
        var folder: String
        var primary: String?
        var sessionName: String
        var fileName: String
        var transliterate: Bool
        var continuesNaming: Bool
    }

    public typealias Scanner = @Sendable (URL) -> [PhotoInfo]
    public typealias CardFinder = @Sendable () -> [URL]
    /// Kopiert den Plan: `progress(erledigt, gesamt)`, `shouldStop` wird vor jeder Datei gefragt.
    /// `warning`: Aufnahme kopiert, aber Sterne/Metadaten nicht geschrieben.
    public typealias Runner = @Sendable (SessionImport, @escaping @Sendable (Int, Int) -> Void, @escaping @Sendable () -> Bool,
                                         _ warning: @escaping @Sendable (String) -> Void) throws -> [URL]

    // MARK: Zustand (beobachtet)

    public var settings: IngestSettings
    public var meta: MetadataTemplate
    public var source: URL?
    public var newSession = true {
        didSet { if oldValue != newSession { fillFromSession() } }
    }
    /// Gewählte vorhandene Session; ohne Wahl die offene.
    private var chosenSession: Session?
    /// Sessions, in die importiert werden kann, und die Aufnahmetage der Auswahl (im Hintergrund ermittelt).
    public private(set) var sessionChoices: [SessionChoice] = []
    public private(set) var selectedDays: Set<String> = []
    public var folder = ""
    /// In eine vorhandene Session: deren Namen, Nummern und Metadaten fortsetzen.
    public var continuesNaming = true
    public private(set) var plan: SessionImport?
    public private(set) var planning = false
    public private(set) var running = false
    public private(set) var cancelRequested = false
    public private(set) var progress = (0, 0)
    public var error = ""
    public private(set) var onlySelection = false
    public private(set) var cachedInfos: [PhotoInfo]?
    public var selectedURLs: Set<URL> = []
    public private(set) var alreadyImportedURLs: Set<URL> = []
    public private(set) var importedTargets: [URL: URL] = [:]
    public private(set) var availableCards: [URL] = []
    /// `true`, sobald die Kartensuche mindestens einmal durchgelaufen ist.
    public private(set) var cardsLoaded = false
    public private(set) var cardRatings: CardRatings?
    /// Sterne je Aufnahme der Quelle; Plan, Zähler, Hinweise und Raster rechnen alle damit.
    public private(set) var ratings: [URL: Int] = [:]
    /// Quelle liegt auf einem schreibgeschützten Volume (Originale lassen sich nicht löschen).
    public private(set) var sourceReadOnly = false

    // MARK: Anbindung

    @ObservationIgnored public var context: Context
    @ObservationIgnored public weak var activity: ActivityCenter?
    @ObservationIgnored public weak var toasts: ToastCenter?
    @ObservationIgnored public var onStarsChanged: ((Set<Int>) -> Void)?
    /// Nach einem Lauf, der etwas kopiert hat (auch bei Abbruch).
    @ObservationIgnored public var onFinished: ((PhotoSortImportResult) -> Void)?

    @ObservationIgnored private let persist: Bool
    @ObservationIgnored private let scanner: Scanner
    @ObservationIgnored private let cardFinder: CardFinder
    @ObservationIgnored private let runner: Runner
    @ObservationIgnored private var generation = 0
    /// Frühere Kopien laut Import-Protokoll und die dabei durchsuchten Zielordner.
    @ObservationIgnored private var loggedTargets: [URL: URL] = [:]
    @ObservationIgnored private var loggedRoots: [URL] = []
    /// Was laut Plan schon im Ziel liegt, ohne im Protokoll zu stehen.
    @ObservationIgnored private var foundTargets: (destination: Destination, targets: [URL: URL])?
    @ObservationIgnored private var choicesLoaded = false
    /// Angaben, die aus der gewählten Session stammen und mit ihr wieder verschwinden.
    @ObservationIgnored private var filled: [MetaField: String] = [:]
    /// Optionen des aktuellen Plans samt Import-Protokoll.
    @ObservationIgnored private var plannedOptions: SessionImport.Options?
    @ObservationIgnored private var cachedSource: URL?
    @ObservationIgnored private var hasInitializedSelection = false
    @ObservationIgnored private var activityID: UUID?
    /// Dialog der Host-App: ohne Zielordner die offene Session vorwählen.
    @ObservationIgnored var preferOpenSession = false
    /// Die Host-App löscht und wirft nach dem Import selbst aus: Die Schalter dafür sind bedienbar.
    @ObservationIgnored var handlesCard = false
    /// Sterne-Filter, den das Modell für eine unbewertete Quelle gesetzt hat, und die Vorgabe davor.
    private var autoStars: (preferred: Set<Int>, applied: Set<Int>)?
    @ObservationIgnored private var programmaticStars: Set<Int>?
    @ObservationIgnored private var userChoseStars = false
    /// Für Tests: wartet auf Planung bzw. Lauf.
    @ObservationIgnored public private(set) var planTask: Task<Void, Never>?
    @ObservationIgnored public private(set) var runTask: Task<Void, Never>?

    public init(context: Context = Context(),
                settings: IngestSettings? = nil, meta: MetadataTemplate? = nil,
                persist: Bool = true,
                scanner: @escaping Scanner = { SessionImport.scanSource($0) },
                cardFinder: @escaping CardFinder = { ImportModel.detectCards() },
                runner: @escaping Runner = { plan, progress, stop, warning in
                    try plan.run(progress: progress, shouldStop: stop, warning: warning)
                }) {
        self.context = context
        self.settings = settings ?? IngestSettings.load()
        var m = meta ?? MetadataTemplate.load()
        m.clearUsedSubject()
        self.meta = m
        self.persist = persist
        self.scanner = scanner
        self.cardFinder = cardFinder
        self.runner = runner
    }

    // MARK: Karten

    /// Eingehängte Volumes mit DCIM-Ordner. Greift auf das Dateisystem zu – nie auf dem Main-Thread aufrufen.
    public nonisolated static func detectCards() -> [URL] {
        let vols = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: [.skipHiddenVolumes]) ?? []
        return vols.map { $0.appendingPathComponent("DCIM") }.filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    /// Karten im Hintergrund suchen.
    public nonisolated static func detectCardsAsync() async -> [URL] {
        await Task.detached(priority: .userInitiated) { detectCards() }.value
    }

    public func refreshCards() async {
        let finder = cardFinder
        let cards = await Task.detached(priority: .userInitiated) { finder() }.value
        availableCards = cards
        cardsLoaded = true
    }

    /// „Karten neu suchen“: übernimmt eine gefundene Karte, wenn noch keine Quelle gewählt ist; sonst Hinweis.
    public func searchCards() async {
        await refreshCards()
        guard source == nil else { return }
        if let card = availableCards.first { selectSource(card) } else { toasts?.show(L("Keine Speicherkarte gefunden")) }
    }

    // MARK: Start

    /// Übernimmt Vorgaben der Sitzung, sucht Karten (im Hintergrund), wählt die Quelle und plant.
    public func begin() async {
        newSession = ImportRules.startsInNewSession(hasSession: context.activeSession != nil, primary: settings.primary,
                                                    preferOpenSession: preferOpenSession)
        folder = targetSession?.manifest.naming.importFolder ?? ""
        fillFromSession()
        await refreshCards()
        if source == nil { chooseInitialSource() }
        onlySelection = cardSelection > 0 && context.preferOnlySelection
        replan()
    }

    /// Neuer Kontext (z. B. beim Öffnen des Arbeitsbereichs); verwirft Quelle und Auswahl.
    public func reset(context: Context) {
        self.context = context
        chosenSession = nil
        choicesLoaded = false
        source = nil
        userChoseStars = false
        clearSourceState()
        planTask?.cancel()
        plan = nil
    }

    /// Wieder geöffnet, nachdem gesichtet wurde: Was jetzt markiert ist, gilt, und neue Sterne auch. Ziel und Angaben
    /// bleiben. `exactSelection`: ausdrücklich nur die Auswahl, auch wenn sie gleich geblieben ist.
    public func resume(context new: Context, exactSelection: Bool = false) async {
        guard !running, let src = source else { return }
        let there = await Task.detached(priority: .userInitiated) { FileManager.default.fileExists(atPath: src.path) }.value
        guard there else {   // Karte ausgeworfen
            reset(context: new)
            await begin()
            return
        }
        if newSession { context.activeSession = new.activeSession }
        context.sessions = new.sessions
        choicesLoaded = false
        func paths(_ s: Set<URL>) -> Set<String> { Set(s.map(\.standardizedFileURL.path)) }
        if !new.preferCard, exactSelection || paths(new.initialSelection) != paths(context.initialSelection) { takeSelection(new) }
        await refreshStars(given: new.initialCardRatings)
    }

    private func takeSelection(_ new: Context) {
        let known = Dictionary((cachedInfos ?? []).map { ($0.url.standardizedFileURL.path, $0.url) }, uniquingKeysWith: { a, _ in a })
        let marked = new.initialSelection.compactMap { known[$0.standardizedFileURL.path] }
        if marked.count == new.initialSelection.count {
            context.initialSelection = Set(marked)
            let only = new.preferOnlySelection && !marked.isEmpty
            if only || onlySelection { setOnlySelection(only) }
        } else if new.initialCardRatings != nil, let folder = new.initialSource {
            // Auf einer anderen Karte (oder die Quelle wird noch gelesen).
            context = new
            onlySelection = cardSelection > 0 && new.preferOnlySelection
            selectSource(folder)
        }
    }

    private func refreshStars(given: CardRatings?) async {
        guard let infos = cachedInfos, let src = source else { return }
        let (card, stars) = await Task.detached(priority: .userInitiated) {
            // Der Stand der Ansicht ist neuer als die Datei, die gerade erst geschrieben wird.
            let stored = CardRatings.forSource(src)
            let card = given?.id == stored?.id ? given : stored
            return (card, Self.stars(infos, card))
        }.value
        guard source == src, cachedInfos != nil, stars != ratings else { return }
        cardRatings = card
        ratings = stars
        applyStartStars()
        replan()
    }

    nonisolated private static func stars(_ infos: [PhotoInfo], _ card: CardRatings?) -> [URL: Int] {
        let lookup = card?.lookup
        return Dictionary(zip(infos, Library.ratings(for: infos)).map { ($0.url, lookup?($0) ?? $1.stars) }, uniquingKeysWith: { a, _ in a })
    }

    // MARK: Ziel-Session

    /// Vorhandene Session, in die importiert wird, wenn keine neue entsteht.
    public var targetSession: Session? { chosenSession ?? context.activeSession }

    /// In eine andere vorhandene Session importieren. `folder`: die Session oder ein Ordner darin.
    public func chooseSession(_ folder: URL) async {
        let found = await Task.detached(priority: .userInitiated) { Session.enclosing(folder) }.value
        guard let found else {
            error = L("In „\(folder.lastPathComponent)“ liegt keine Session.")
            return
        }
        error = ""
        chosenSession = found
        self.folder = found.manifest.naming.importFolder
        choicesLoaded = choicesLoaded && sessionChoices.at(found.root) != nil
        if newSession { newSession = false } else { fillFromSession() }
    }

    /// Aufnahmen und gewählte Session sind von verschiedenen Tagen.
    var dayMismatch: (own: Set<String>, better: SessionChoice?)? {
        newSession ? nil : sessionChoices.mismatch(targetSession?.root, days: selectedDays)
    }

    /// Leere Felder aus der Session ergänzen: alle, wenn die Aufnahmen dorthin kommen, für eine neue nur Fotograf und
    /// Copyright. Was von einer vorher gewählten Session stammt, verschwindet wieder.
    private func fillFromSession() {
        var m = meta
        for (f, v) in filled where m[f] == v { m[f] = "" }
        filled = [:]
        for (f, v) in targetSession?.manifest.metadata ?? [:]
        where m[f].isEmpty && (!newSession || f == .creator || f == .copyright) {
            m[f] = v
            m.enabled.insert(f)
            filled[f] = v
        }
        if m != meta { meta = m }
    }

    private func chooseInitialSource() {
        if context.preferCard, let card = availableCards.first {
            source = card
            context.initialSource = card
            context.preloadedPhotos = nil
            context.initialSelection = []
            context.initialCardRatings = nil
            context.preferOnlySelection = false
        } else {
            source = context.initialSource ?? availableCards.first
        }
    }

    public var hasSession: Bool { targetSession != nil }
    /// Neue Session ohne Zielordner: Import noch nicht möglich.
    var needsTarget: Bool { source != nil && newSession && settings.primary == nil }
    public var cardSelection: Int { context.initialSelection.count }
    /// „Nur die 9 ausgewählten“ bzw. „Nur OZ8_4029.NEF“.
    var onlySelectionTitle: String {
        guard cardSelection == 1, let one = context.initialSelection.first else { return L("Nur die \(cardSelection) ausgewählten") }
        return L("Nur \(one.lastPathComponent)")
    }

    // MARK: Quelle & Auswahl

    public func selectSource(_ url: URL) {
        source = url
        userChoseStars = false
        clearSourceState()
        replan()
    }

    private func clearSourceState() {
        cachedSource = nil
        cachedInfos = nil
        selectedURLs = []
        alreadyImportedURLs = []
        importedTargets = [:]
        loggedTargets = [:]
        foundTargets = nil
        hasInitializedSelection = false
        cardRatings = nil
        ratings = [:]
        sourceReadOnly = false
        restorePreferredStars()
    }

    private func setStars(_ stars: Set<Int>) {
        programmaticStars = stars
        settings.stars = stars
    }

    /// Sterne-Filter zu Beginn: Von Hand markierte Aufnahmen gelten alle, auch ohne Sterne.
    private func applyStartStars() {
        guard !userChoseStars else { return }
        restorePreferredStars()
        let start = onlySelection && cardSelection > 0 ? IngestSettings.allStars
            : ImportRules.startStars(preferred: settings.stars, ratings: ratings.values)
        guard start != settings.stars else { return }
        autoStars = (settings.stars, start)
        setStars(start)
    }

    private func restorePreferredStars() {
        if let auto = autoStars, settings.stars == auto.applied { setStars(auto.preferred) }
        autoStars = nil
    }

    /// Die Quelle hat keine Sterne oder es gilt die Auswahl vom Sichten, deshalb gilt gerade nicht die eigene Vorgabe.
    public var ignoresStarPreference: Bool { autoStars.map { settings.stars == $0.applied } ?? false }

    /// Einstellungen zum Sichern: Der selbst gesetzte Filter ersetzt nicht die Vorgabe.
    public var persistentSettings: IngestSettings {
        var s = settings
        if let auto = autoStars, s.stars == auto.applied { s.stars = auto.preferred }
        return s
    }

    /// Quelle neu einlesen (z. B. nach einem Import, damit „Importiert“-Markierungen stimmen).
    public func reload() {
        guard source != nil else { return }
        clearSourceState()
        replan()
    }

    public func setOnlySelection(_ only: Bool) {
        onlySelection = only
        applyStartStars()
        if only {
            selectedURLs = context.initialSelection
        } else if let infos = cachedInfos {
            let unimported = infos.map(\.url).filter { !alreadyImportedURLs.contains($0) }
            selectedURLs = Set(unimported.isEmpty ? infos.map(\.url) : unimported)
        }
        replan()
    }

    /// Gibt es Hinweise (Banner) zum aktuellen Zustand?
    public var hasBanners: Bool {
        !error.isEmpty || sourceReadOnly || (!running && (filteredCount > 0 || reimportCount > 0 || (nothingToImportReason != nil && !selectedURLs.isEmpty)))
            || (settings.useSecondary && settings.secondary == nil)
    }

    /// Ausgewählte Aufnahmen, die Sterne- oder Dateityp-Filter weglassen.
    public var filteredCount: Int { counts.filtered }

    var counts: ImportRules.Counts {
        ImportRules.counts(cachedInfos ?? [], selected: selectedURLs,
                           imported: settings.onlyNew ? alreadyImportedURLs : [], ratings: ratings,
                           stars: settings.stars, fileTypes: settings.fileTypes)
    }

    /// Ausgewählte, schon importierte Aufnahmen, die erneut kopiert würden.
    public var reimportCount: Int {
        guard !settings.onlyNew else { return 0 }
        return ImportRules.counts(cachedInfos ?? [], selected: selectedURLs.intersection(alreadyImportedURLs),
                                  imported: [], ratings: ratings, stars: settings.stars,
                                  fileTypes: settings.fileTypes).passing
    }

    /// Warum der Plan leer ist; `nil`, solange er etwas kopiert oder noch nicht feststeht.
    public var nothingToImportReason: String? {
        guard !planning, let plan, plan.toCopy == 0, cachedInfos?.isEmpty == false else { return nil }
        return ImportRules.nothingReason(counts, stars: settings.stars, fileTypes: settings.fileTypes)
    }

    /// Vorschlag für den Zielordner; angelegt wird dort erst beim Import.
    public var suggestedPrimary: String {
        FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0].path
    }

    /// Filter aufheben: alles Ausgewählte importieren.
    public func takeAll() {
        userChoseStars = true
        autoStars = nil
        settings.stars = IngestSettings.allStars
        settings.fileTypes = .all
    }

    /// Eingeschaltete „Weitere Optionen“, damit zugeklappt nichts Unbemerktes gilt.
    public var optionsSummary: String {
        var parts = [plan?.naming != nil && !newSession ? L("Namen wie in der Session")
            : settings.rename ? L("Umbenennen an") : L("Dateinamen bleiben")]
        if settings.applyMetadata, !meta.active.isEmpty { parts.append(L("Metadaten werden geschrieben")) }
        if handlesCard {
            if settings.deleteAfterImport { parts.append(L("Karte wird danach geleert")) }
            if settings.eject { parts.append(L("Karte wird ausgeworfen")) }
        }
        parts.append(settings.useSecondary ? L("Zweite Kopie an") : L("keine zweite Kopie"))
        return parts.joined(separator: " · ")
    }

    public var selectedAlreadyImported: [URL] {
        selectedURLs.filter { alreadyImportedURLs.contains($0) }
    }

    public func deselectAlreadyImported() {
        selectedURLs.subtract(selectedAlreadyImported)
    }

    /// Zielwert beim Zurücksetzen des Bildzählers `{seqn}` (Standard „0001“, Präfix und Stellenzahl bleiben erhalten).
    public var resetSeqnValue: String {
        let p = IngestSequence.parse(settings.seqn)
        return p.prefix + String(format: "%0\(max(p.width, 4))d", 1)
    }

    public func resetSeqn() {
        settings.seqn = resetSeqnValue
    }

    // MARK: Abgeleitete Werte

    public var nameTemplates: String {
        (settings.rename ? settings.fileName : "") + " " + (newSession ? settings.sessionName : "")
    }

    public var usedFields: Set<MetaField> { MetaField.used(in: nameTemplates) }

    public var emptyFields: [String] {
        if !newSession, plan?.naming != nil { return [] }
        // Alles geht als Nachzügler in vorhandene Sessions: Die Namen kommen von dort.
        if newSession, continuesNaming, let plan, !plan.joinedSessionRoots.isEmpty, plan.newSessionRoots.isEmpty { return [] }
        var v = NameTemplate.Values()
        v.metadata = meta.active
        v.original = "x"; v.seqn = "1"; v.iseq = "1"
        // Felder mit ihrem Namen nennen, z. B. „Anlass“ statt {event}.
        return NameTemplate.emptyTokens(nameTemplates, v).map { token in
            let key = token.trimmingCharacters(in: ["{", "}"]).lowercased()
            return MetaField.allCases.first { $0.tokens.contains(key) }?.title ?? token
        }
    }

    /// Grund, warum „Importieren“ gesperrt ist; `nil` = Import möglich.
    public var importBlockReason: String? {
        if running { return Tip.Import.running }
        if source == nil { return Tip.Import.needSource }
        if planning { return Tip.Import.planning }
        if !newSession && targetSession == nil { return Tip.Import.needSession }
        guard let plan else { return Tip.Import.needSource }
        if selectedURLs.isEmpty { return Tip.Import.nothingSelected }
        if plan.toCopy == 0 { return nothingToImportReason ?? Tip.Import.nothingSelected }
        if newSession && settings.primary == nil { return Tip.Import.needPrimary }
        if settings.useSecondary && settings.secondary == nil { return Tip.Import.needSecondary }
        return nil
    }

    public var importButtonTitle: String {
        if running { return L("Importieren …") }
        let count = plan?.toCopy ?? 0
        return count == 1 ? L("1 Aufnahme importieren") : L("\(count) Aufnahmen importieren")
    }

    /// Kurzfassung für die Fußzeile: „214 neu · 3,8 GB“.
    public var summaryLine: String? {
        guard let plan else { return nil }
        let gb = Double(plan.bytes) / 1_000_000_000
        let size = gb >= 0.1 ? String(format: "%.1f GB", gb).localDecimal
                             : String(format: "%.0f MB", Double(plan.bytes) / 1_000_000)
        return L("\(plan.toCopy) neu · \(size)")
    }

    public func options() -> SessionImport.Options {
        var o = optionsWithoutLog()
        o.importLog = ImportLog(roots: ImportLog.settingsRoots(settings))
        return o
    }

    /// Das Import-Protokoll liegt zum Teil im Zielordner, vielleicht auf einem Netzlaufwerk: nur im Hintergrund laden.
    private func optionsWithoutLog() -> SessionImport.Options {
        var o = SessionImport.Options()
        o.only = selectedURLs
        o.stars = settings.stars
        let known = ratings, card = cardRatings?.lookup
        o.ratingLookup = { known[$0.url] ?? card?($0) }
        o.fileTypes = settings.fileTypes
        o.name = settings.rename ? settings.fileName : "{original}"
        o.continuesNaming = continuesNaming
        o.seqn = settings.seqn
        o.iseq = settings.iseq
        o.sessionPerDay = settings.sessionPerDay
        o.metadata = settings.applyMetadata ? meta.active : [:]
        o.nameMetadata = meta.active
        o.addKeywords = meta.addKeywords
        o.transliterate = settings.transliterate
        o.skipExisting = settings.onlyNew
        o.folder = newSession ? "" : folder
        o.backup = settings.useSecondary ? settings.secondary.map { URL(fileURLWithPath: $0) } : nil
        return o
    }

    // MARK: Planen

    /// Eingaben, bei deren Änderung neu geplant wird (für `onChange`).
    public struct PlanInputs: Equatable {
        var settings: IngestSettings
        var meta: MetadataTemplate
        var newSession: Bool
        var session: URL?
        var folder: String
        var selected: Set<URL>
        var continuesNaming: Bool
    }

    public var planInputs: PlanInputs {
        PlanInputs(settings: settings, meta: meta, newSession: newSession, session: newSession ? nil : targetSession?.root,
                   folder: folder, selected: selectedURLs,
                   continuesNaming: continuesNaming)
    }

    public func starsChanged(old: Set<Int>, new: Set<Int>) {
        guard old != new else { return }
        // Vom Modell selbst gesetzt: keine Wahl des Nutzers, die Host-App erfährt nichts davon.
        if new == programmaticStars { programmaticStars = nil; return }
        programmaticStars = nil
        autoStars = nil
        userChoseStars = true
        onStarsChanged?(new)
    }

    /// Liest die Quelle (falls nötig) und berechnet den Plan – beides im Hintergrund.
    public func replan() {
        planTask?.cancel()
        guard let src = source else { plan = nil; planning = false; return }
        generation += 1
        let gen = generation
        planning = true
        let std = src.standardizedFileURL
        let cached: [PhotoInfo]? = cachedSource?.standardizedFileURL == std ? cachedInfos : nil
        let scanner = self.scanner
        let preloaded: [PhotoInfo]? = {
            if context.initialSource?.standardizedFileURL == std, let pre = context.preloadedPhotos, !pre.isEmpty { return pre }
            return nil
        }()
        let givenRatings: CardRatings? = context.initialSource?.standardizedFileURL == std ? context.initialCardRatings : nil

        let roots = ImportLog.settingsRoots(settings)
        // Beim Aufziehen eines Rahmens oder beim Tippen folgt gleich die nächste Änderung; nur die letzte zählt.
        let waits = cached != nil && plan != nil

        planTask = Task { [weak self] in
            if waits { try? await Task.sleep(for: .milliseconds(120)) }
            guard !Task.isCancelled else { return }
            var infos = cached
            if infos == nil {
                let scan = await Task.detached(priority: .userInitiated) { () -> SourceScan in
                    let infos = preloaded ?? scanner(src)
                    let targets = Self.targets(infos, ImportLog(roots: roots))
                    let ratings = givenRatings ?? CardRatings.forSource(src)
                    let readOnly = (try? src.resourceValues(forKeys: [.volumeIsReadOnlyKey]))?.volumeIsReadOnly ?? false
                    return SourceScan(infos: infos, targets: targets, ratings: ratings, readOnly: readOnly,
                                      stars: Self.stars(infos, ratings), roots: roots)
                }.value
                guard let self, gen == self.generation, !Task.isCancelled else { return }
                self.adopt(scan, for: src)
                infos = scan.infos
            }
            guard let self, gen == self.generation, let infos else { return }
            let fresh = self.newSession
            let parent = self.settings.primary.map { URL(fileURLWithPath: $0) }
                ?? FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask)[0]
            let name = self.settings.sessionName
            let session = self.targetSession
            let base = self.optionsWithoutLog()
            let searchAgain = self.loggedRoots != roots
            let selected = self.selectedURLs
            // Offene und gewählte Session stehen immer zur Wahl, auch wenn sie woanders liegen.
            let known = [self.context.activeSession?.root, session?.root].compactMap { $0 } + self.context.sessions
            let listAgain = searchAgain || !self.choicesLoaded
            let (p, o, targets, choices, days) = await Task.detached(priority: .userInitiated) {
                () -> (SessionImport?, SessionImport.Options, [URL: URL]?, [SessionChoice]?, Set<String>) in
                var o = base
                let log = ImportLog(roots: roots)
                o.importLog = log
                let p = fresh
                    ? SessionImport.plan(rawInfos: infos, newSessionIn: parent, sessionName: name, options: o)
                    : session.map { SessionImport.plan(rawInfos: infos, session: $0, options: o) }
                return (p, o, searchAgain ? Self.targets(infos, log) : nil,
                        listAgain ? SessionChoice.list(known: known, in: parent, log: log) : nil,
                        SessionChoice.days(infos.filter { selected.contains($0.url) }))
            }.value
            guard gen == self.generation, !Task.isCancelled else { return }
            if let choices { self.sessionChoices = choices; self.choicesLoaded = true }
            if self.selectedDays != days { self.selectedDays = days }
            if let targets { self.loggedTargets = targets; self.loggedRoots = roots }
            self.plan = p
            self.plannedOptions = o
            self.updateImported(p)
            self.planning = false
        }
    }

    /// Frühere Kopien der Aufnahmen, soweit es sie noch gibt.
    nonisolated private static func targets(_ infos: [PhotoInfo], _ log: ImportLog) -> [URL: URL] {
        var out: [URL: URL] = [:]
        for info in infos { if let t = log.target(info) { out[info.url] = t } }
        return out
    }

    private func adopt(_ scan: SourceScan, for src: URL) {
        cachedSource = src
        cachedInfos = scan.infos
        cardRatings = scan.ratings
        ratings = scan.stars
        applyStartStars()
        sourceReadOnly = scan.readOnly
        loggedTargets = scan.targets
        loggedRoots = scan.roots
        importedTargets = scan.targets
        alreadyImportedURLs = Set(scan.targets.keys)
        if !hasInitializedSelection {
            if onlySelection && cardSelection > 0 {
                selectedURLs = context.initialSelection
            } else {
                let unimported = scan.infos.map(\.url).filter { scan.targets[$0] == nil }
                selectedURLs = Set(unimported.isEmpty ? scan.infos.map(\.url) : unimported)
            }
            hasInitializedSelection = true
        }
    }

    /// „Importiert“ sind Aufnahmen laut Protokoll und solche, die der Plan im Ziel findet. Letztere gelten nur für dieses
    /// Ziel: Nach dem Wechsel in eine andere Session blieben sie sonst als erledigt markiert, obwohl sie dort fehlen.
    private func updateImported(_ plan: SessionImport?) {
        let here = Destination(newSession: newSession, session: newSession ? nil : targetSession?.root, folder: folder, primary: settings.primary, sessionName: settings.sessionName,
                               fileName: settings.rename ? settings.fileName : "", transliterate: settings.transliterate,
                               continuesNaming: continuesNaming)
        var found = foundTargets?.destination == here ? foundTargets?.targets ?? [:] : [:]
        for item in plan?.items ?? [] {
            if item.skip, !item.alreadyImported { found[item.source] = item.target } else if settings.onlyNew { found[item.source] = nil }
        }
        foundTargets = (here, found)
        let targets = loggedTargets.merging(found) { logged, _ in logged }
        guard targets != importedTargets else { return }
        importedTargets = targets
        alreadyImportedURLs = Set(targets.keys)
    }

    // MARK: Lauf

    /// Startet den Import im Hintergrund. Gesperrt, solange `importBlockReason` einen Grund nennt.
    public func start() {
        guard importBlockReason == nil, let plan else { return }
        running = true
        cancelRequested = false
        error = ""
        progress = (0, plan.toCopy)
        let o = plannedOptions ?? options()
        let folder = folder, source = source, session = newSession ? nil : targetSession?.root
        let runner = self.runner
        activityID = activity?.begin(title: L("Import · 0 von \(plan.toCopy)"), progress: 0) { [weak self] in
            self?.cancel()
        }
        let flag = ImportStopFlag()
        let warnings = ImportWarnings()
        stopFlag = flag
        runTask = Task { [weak self] in
            let outcome = await Task.detached(priority: .userInitiated) { () -> Result<[URL], Error> in
                // Nur Sitzungsordner, die dieser Import selbst anlegt, dürfen wieder weg, wenn nichts hineinkam.
                let fresh = Self.sessionRoots(plan).filter { !FileManager.default.fileExists(atPath: $0.path) }
                let outcome = Result {
                    try runner(plan, { n, total in
                        Task { @MainActor in self?.report(n, total) }
                    }, { flag.isSet }, { warnings.add($0) })
                }
                if ((try? outcome.get())?.count ?? 0) < plan.toCopy { for root in fresh { Session.trashIfSkeleton(root) } }
                return outcome
            }.value
            guard let self else { return }
            switch outcome {
            case .success(let done):
                self.finish(plan, o, folder, session, done, stopped: flag.isSet, source: source, warnings: warnings.all)
            case .failure(let err):
                self.fail("\(err)")
            }
        }
    }

    @ObservationIgnored private var stopFlag: ImportStopFlag?

    private func report(_ n: Int, _ total: Int) {
        // Parallele Kopien melden nicht in Reihenfolge; die Anzeige läuft nur vorwärts.
        guard running, n > progress.0 else { return }
        progress = (n, total)
        if let id = activityID {
            activity?.update(id, title: L("Import · \(n) von \(total)"), progress: total > 0 ? Double(n) / Double(total) : nil)
        }
    }

    /// Bricht den laufenden Import ab; bereits kopierte Dateien bleiben erhalten.
    public func cancel() {
        guard running else { return }
        cancelRequested = true
        stopFlag?.set()
    }

    private func fail(_ message: String) {
        running = false
        error = message
        activity?.finish(activityID); activityID = nil
        toasts?.show(L("Import fehlgeschlagen: \(message)"))
    }

    private func finish(_ plan: SessionImport, _ o: SessionImport.Options, _ folder: String, _ session: URL?, _ done: [URL],
                        stopped: Bool, source: URL?, warnings: [String]) {
        activity?.finish(activityID); activityID = nil
        let newRoots = plan.newSessionRoots.isEmpty ? [plan.newSessionRoot].compactMap({ $0 }) : plan.newSessionRoots
        if stopped && done.isEmpty {
            running = false
            error = L("Import abgebrochen, nichts kopiert.")
            toasts?.show(error)
            return
        }
        if !newRoots.isEmpty { settings.iseq = plan.nextISeq }
        if settings.rename || plan.naming != nil { settings.seqn = plan.nextSeqn }
        meta.noteUsed()
        choicesLoaded = false
        let failed = stopped ? 0 : plan.toCopy - done.count
        // Abgebrochen oder unvollständig: Event stehen lassen, der Rest gehört noch dazu.
        if !stopped, failed == 0 { meta.clearUsedSubject() }
        if persist {
            let s = persistentSettings, m = meta
            // Ohne die weitergezählten Nummern begänne der nächste Import wieder mit denselben.
            Task.detached(priority: .utility) {
                StoreFile.saveReporting(L("Import-Einstellungen")) { try s.save(); try m.save() }
            }
        }
        fillFromSession()
        running = false
        // Nicht alles sicher kopiert: Karte stecken lassen, damit sie niemand für gesichert hält und formatiert.
        let complete = !stopped && failed == 0 && warnings.isEmpty
        // Fortgesetzte Benennung: Die Session behält ihr Muster und ihre Metadaten.
        var used = o
        if let n = plan.naming { used.name = n.template; used.metadata = plan.metadata }
        let result = PhotoSortImportResult(
            plan: plan, options: used, folder: folder, session: session, copied: done, stopped: stopped,
            deleteAfterImport: settings.deleteAfterImport && complete, ejectCard: settings.eject && complete, source: source
        )
        if failed > 0 { error = L("\(failed) von \(plan.toCopy) Aufnahmen wurden nicht kopiert. Karte noch nicht löschen.") }
        else if !warnings.isEmpty {
            error = L("Alle Fotos sind kopiert, aber bei \(warnings.count) fehlen Sterne oder Metadaten: \(warnings.prefix(3).joined(separator: "; "))")
        }
        toasts?.show(stopped
            ? L("Import abgebrochen: \(done.count) von \(plan.toCopy) kopiert")
            : failed > 0 || !warnings.isEmpty ? error
            : (done.count == 1 ? L("1 Aufnahme importiert") : L("\(done.count) Aufnahmen importiert")))
        onFinished?(result)
    }

    /// Ordner der neuen Sitzungen und ihrer Sicherungen (wie in `SessionImport.run`).
    nonisolated private static func sessionRoots(_ plan: SessionImport) -> [URL] {
        let roots = plan.newSessionRoots.isEmpty ? [plan.newSessionRoot].compactMap({ $0 }) : plan.newSessionRoots
        return roots + roots.compactMap { r in plan.newSessionBackup?.appendingPathComponent(r.lastPathComponent) }
    }
}

/// Sammelt Hinweise aus den parallelen Kopien.
final class ImportWarnings: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []
    func add(_ s: String) { lock.withLock { items.append(s) } }
    var all: [String] { lock.withLock { items } }
}

/// Von mehreren Threads lesbares Abbruch-Kennzeichen.
final class ImportStopFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    func set() { lock.lock(); value = true; lock.unlock() }
    var isSet: Bool { lock.lock(); defer { lock.unlock() }; return value }
}

/// Ergebnis eines abgeschlossenen (oder abgebrochenen) Imports.
public struct PhotoSortImportResult: Sendable {
    public let plan: SessionImport
    public let options: SessionImport.Options
    public let folder: String
    /// Vorhandene Session, in die importiert wurde; `nil` bei neuen Sessions.
    public let session: URL?
    public let copied: [URL]
    public let stopped: Bool
    /// Nur true, wenn alles kopiert ist (nicht abgebrochen, nichts fehlt, keine Hinweise). Der Import prüft von
    /// der Kopie nur die Größe: Die aufrufende App muss vor dem Löschen den Inhalt vergleichen.
    public let deleteAfterImport: Bool
    public let ejectCard: Bool
    public let source: URL?

    public init(
        plan: SessionImport,
        options: SessionImport.Options,
        folder: String,
        session: URL? = nil,
        copied: [URL],
        stopped: Bool,
        deleteAfterImport: Bool,
        ejectCard: Bool,
        source: URL?
    ) {
        self.plan = plan
        self.options = options
        self.folder = folder
        self.session = session
        self.copied = copied
        self.stopped = stopped
        self.deleteAfterImport = deleteAfterImport
        self.ejectCard = ejectCard
        self.source = source
    }
}
