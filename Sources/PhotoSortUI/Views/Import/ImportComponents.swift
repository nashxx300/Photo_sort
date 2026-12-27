import AppKit
import PhotoSortCore
import SwiftUI

/// Bausteine des Arbeitsbereichs Import (Quelle, Optionen, Hinweise, Fortschritt, Vorgaben).
/// Alle lesen und schreiben nur das `ImportModel`.

// MARK: - Auto-Planung

/// Plant neu, sobald sich Einstellungen, Vorlage, Ziel oder Auswahl ändern.
struct ImportAutoPlan: ViewModifier {
    let model: ImportModel
    func body(content: Content) -> some View {
        content
            .onChange(of: model.planInputs) { model.replan() }
            .onChange(of: model.settings.stars) { old, new in model.starsChanged(old: old, new: new) }
    }
}

extension View {
    func importAutoPlan(_ model: ImportModel) -> some View { modifier(ImportAutoPlan(model: model)) }
}

// MARK: - Auswahldialoge (NSOpenPanel; vom Benutzer ausgelöst)

@MainActor
enum ImportPanels {
    static func chooseSource(_ model: ImportModel) {
        let p = NSOpenPanel()
        p.canChooseDirectories = true
        p.canChooseFiles = false
        p.message = L("Speicherkarte (DCIM) oder Ordner mit Aufnahmen")
        if let s = model.source { p.directoryURL = s }
        if p.runModal() == .OK, let u = p.url { model.selectSource(u) }
    }

    static func chooseFolder(_ model: ImportModel, _ key: WritableKeyPath<IngestSettings, String?>, _ message: String) {
        let p = NSOpenPanel()
        p.canChooseDirectories = true
        p.canChooseFiles = false
        p.canCreateDirectories = true
        p.message = message
        if let s = model.settings[keyPath: key] { p.directoryURL = URL(fileURLWithPath: s) }
        if p.runModal() == .OK, let u = p.url { model.settings[keyPath: key] = u.path }
    }
}

// MARK: - Quelle

/// Quelle: Pfad, erkannte Karten, „Wählen …“, optional „Erst sichten …“.
struct ImportSourceBar: View {
    @Bindable var model: ImportModel
    var onShowCard: ((URL) -> Void)?

    var body: some View {
        HStack(spacing: DK.Space.s) {
            Text("Quelle:").font(DK.Font.body).foregroundStyle(DK.Text.secondary)
            Text(model.source?.path ?? "–")
                .font(DK.Font.body).foregroundStyle(DK.Text.primary)
                .lineLimit(1).truncationMode(.head)

            if !model.availableCards.isEmpty {
                Menu("Karten") {
                    ForEach(model.availableCards, id: \.self) { card in
                        let volName = card.deletingLastPathComponent().lastPathComponent
                        Button {
                            model.selectSource(card)
                        } label: {
                            Label("\(volName) (DCIM)",
                                  systemImage: model.source?.standardizedFileURL == card.standardizedFileURL ? "checkmark" : "sdcard")
                        }
                    }
                    Divider()
                    Button("Karten neu suchen") { Task { await model.refreshCards() } }
                }
                .controlSize(.small).fixedSize()
                .help(Tip.Import.cards)
            }

            Button("Wählen …") { ImportPanels.chooseSource(model) }
                .controlSize(.small)
                .help(Tip.Import.chooseSource)

            if let source = model.source, let onShowCard {
                Button("Erst sichten …") { onShowCard(source) }
                    .controlSize(.small)
                    .help(Tip.Import.browseFirst)
            }
        }
        .padding(.horizontal, DK.Space.s).padding(.vertical, DK.Space.xs)
        .background(DK.Surface.sunken, in: RoundedRectangle(cornerRadius: DK.Radius.control))
    }
}

// MARK: - Hinweise

/// Hinweise zum aktuellen Importzustand (statt Statustext): doppelte Auswahl, fehlendes Ziel, schreibgeschützte Karte, Fehler.
struct ImportBanners: View {
    @Bindable var model: ImportModel
    /// Nur wenn das Formular ausgeblendet ist; sonst steht der fehlende Zielordner dort.
    var showsTargetWarning = false

    var body: some View {
        VStack(spacing: DK.Space.xs) {
            if !model.running, model.reimportCount > 0 {
                let n = model.reimportCount
                DKBanner(.warning,
                         n == 1 ? L("1 ausgewählte Aufnahme wurde bereits importiert und würde erneut kopiert.")
                             : L("\(n) ausgewählte Aufnahmen wurden bereits importiert und würden erneut kopiert."),
                         action: (L("Bereits importierte abwählen"), { model.deselectAlreadyImported() }),
                         actionHelp: Tip.Import.deselectImported)
            }
            if showsTargetWarning, model.needsTarget {
                DKBanner(.warning, Tip.Import.needPrimary,
                         action: (L("Wählen …"), { ImportPanels.chooseFolder(model, \.primary, L("Ordner, in dem neue Sessions entstehen")) }))
            }
            if model.settings.useSecondary, model.settings.secondary == nil {
                DKBanner(.warning, Tip.Import.needSecondary,
                         action: (L("Wählen …"), { ImportPanels.chooseFolder(model, \.secondary, L("Ordner für die Sicherungskopie")) }))
            }
            if !model.running, let reason = model.nothingToImportReason, !model.selectedURLs.isEmpty {
                if model.filteredCount > 0 {
                    DKBanner(.warning, reason,
                             action: (L("Alle zeigen"), { model.takeAll() }), actionHelp: Tip.Import.takeAll)
                } else {
                    DKBanner(.info, reason)
                }
            } else if !model.running, model.filteredCount > 0 {
                let n = model.filteredCount
                DKBanner(.info, n == 1 ? L("1 ausgewählte Aufnahme fällt durch den Filter für Sterne oder Dateityp heraus und wird nicht importiert.")
                             : L("\(n) ausgewählte Aufnahmen fallen durch den Filter für Sterne oder Dateityp heraus und werden nicht importiert."),
                         action: (L("Trotzdem importieren"), { model.takeAll() }), actionHelp: Tip.Import.takeAll)
            }
            if model.sourceReadOnly {
                DKBanner(.info, L("Die Karte ist schreibgeschützt. Importieren ist möglich; die Originale bleiben unverändert."))
            }
            if !model.error.isEmpty {
                DKBanner(.error, model.error, action: (L("Schließen"), { model.error = "" }))
            }
        }
    }
}

// MARK: - Optionen

/// Oben das Nötige: Ziel, was importiert wird, Vorschau. Alles Übrige hinter „Weitere Optionen“; zugeklappt nennt die
/// Zeile, was davon eingeschaltet ist.
struct ImportOptionsForm: View {
    @Bindable var model: ImportModel
    @Binding var showMetaSheet: Bool
    @AppStorage("import.moreOptions") private var showMore = false

    var body: some View {
        Form {
            targetSection
            filterSection
            Section("Vorschau") { ImportPreview(model: model) }
            Section {
                Button { showMore.toggle() } label: {
                    HStack(spacing: DK.Space.s) {
                        Image(systemName: showMore ? "chevron.down" : "chevron.right").frame(width: DK.Size.chevron)
                        VStack(alignment: .leading, spacing: DK.Space.xs) {
                            Text("Weitere Optionen")
                            if !showMore {
                                Text(model.optionsSummary).font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(Tip.Import.moreOptions)
            }
            if showMore {
                if model.newSession { sessionNameSection }
                if !(naming != nil && !model.newSession) {
                    fileNameSection
                    metadataSection
                }
                backupSection
                cardSection
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .disabled(model.running)
    }

    /// Benennung der offenen Session, die gerade fortgesetzt wird.
    private var naming: NamingContinuation? { model.plan?.naming }

    // MARK: Das Nötige

    private var targetSection: some View {
        Section("Wohin") {
            Picker("Importieren in", selection: $model.newSession) {
                Text("Neue Session").tag(true)
                Text("Vorhandene Session").tag(false)
            }
            .pickerStyle(.radioGroup)
            .help(Tip.Import.importInto)
            if model.newSession {
                if model.usedFields.contains(.event) {
                    eventField
                    if model.emptyFields.contains(MetaField.event.title), model.plan?.newSessionRoots.isEmpty == false {
                        Text("Noch kein Event: Session und Dateien heißen dann nur nach Datum und Nummer.")
                            .font(DK.Font.micro).foregroundStyle(DK.Feedback.warning)
                    }
                }
                if SessionImport.nameContainsDay(model.settings.sessionName) {
                    Picker("Sessions", selection: $model.settings.sessionPerDay) {
                        Text("Eine für alles").tag(false)
                        Text("Eine je Tag").tag(true)
                    }
                    .help(Tip.Import.sessionPerDay)
                }
                LabeledContent("Ablegen in") {
                    HStack {
                        Text(model.settings.primary ?? L("nicht festgelegt")).lineLimit(1).truncationMode(.head)
                            .foregroundStyle(model.settings.primary == nil ? DK.Feedback.warning : DK.Text.secondary)
                        Button("Wählen …") { ImportPanels.chooseFolder(model, \.primary, L("Ordner, in dem neue Sessions entstehen")) }
                            .help(Tip.Import.primaryTarget)
                    }
                }
                if model.settings.primary == nil {
                    LabeledContent("Vorschlag") {
                        HStack {
                            Text((model.suggestedPrimary as NSString).abbreviatingWithTildeInPath)
                                .lineLimit(1).truncationMode(.head)
                                .foregroundStyle(DK.Text.secondary)
                            Button("Übernehmen") { model.settings.primary = model.suggestedPrimary }
                                .help(Tip.Import.useSuggestion)
                        }
                    }
                }
            } else {
                LabeledContent("Session") {
                    SessionPicker(choices: model.sessionChoices, days: model.selectedDays, selected: model.targetSession?.root) { u in
                        Task { await model.chooseSession(u) }
                    }
                    .help(Tip.Import.chooseSession)
                }
                if let m = model.dayMismatch {
                    SessionDayHint(days: model.selectedDays, own: m.own, better: m.better) { u in
                        Task { await model.chooseSession(u) }
                    }
                }
                TextField("Unterordner in Capture (leer = direkt)", text: $model.folder)
                    .help(Tip.Import.subfolder)
            }
            if model.newSession, let joined = model.plan?.joinedSessionRoots, !joined.isEmpty {
                let names = joined.map(\.lastPathComponent).joined(separator: ", ")
                Text(MetaField.used(in: model.settings.sessionName).contains(.event)
                     ? L("Vom selben Tag gibt es schon „\(names)“, die Aufnahmen kommen dorthin. Für eine eigene Session ein anderes Event eintragen.")
                     : L("Vom selben Tag gibt es schon „\(names)“, die Aufnahmen kommen dorthin."))
                    .font(DK.Font.micro).foregroundStyle(DK.Feedback.warning)
            }
            if !model.newSession || model.plan?.joinedSessionRoots.isEmpty == false {
                Toggle("Namen und Nummern der Session fortsetzen", isOn: $model.continuesNaming)
                    .help(Tip.Import.continueNaming)
                if !model.newSession, model.continuesNaming, !model.planning, model.plan != nil {
                    Text(naming.map { L("Weiter mit Nummer \($0.seqn). Metadaten wie bei den vorhandenen Aufnahmen.") }
                         ?? L("In dieser Session gibt es noch keine passend nummerierten Namen. Es gelten die Einstellungen unter „Weitere Optionen“."))
                        .font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
                }
            }
        }
    }

    /// Event mit den zuletzt benutzten zur Auswahl.
    private var eventField: some View {
        LabeledContent("Event") {
            HStack(spacing: DK.Space.xs) {
                TextField("Event", text: Binding(
                    get: { model.meta[.event] },
                    set: { model.meta[.event] = $0; if !$0.isEmpty { model.meta.enabled.insert(.event) } }),
                          prompt: Text("z. B. Madeira"))
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .help(Tip.Import.occasion)
                Menu {
                    ForEach(model.meta.recents[.event] ?? [], id: \.self) { v in
                        Button(v) { model.meta[.event] = v; model.meta.enabled.insert(.event) }
                    }
                } label: { Image(systemName: "chevron.down") }
                    .menuStyle(.borderlessButton).fixedSize()
                    .menuIndicator(.hidden)
                    .disabled((model.meta.recents[.event] ?? []).isEmpty)
                    .help("Zuletzt benutzt")
                    .accessibilityLabel("Zuletzt benutzte Werte für \(MetaField.event.title)")
            }
        }
    }

    private var filterSection: some View {
        Section("Was") {
            VStack(alignment: .leading, spacing: DK.Space.s) {
                Text("Sterne")
                StarFilterPicker(stars: $model.settings.stars)
            }
            .help(Tip.Import.stars)
            if model.ignoresStarPreference {
                Text(model.onlySelection ? "Deine Auswahl gilt unabhängig von den Sternen."
                     : "Keine Sterne in der Quelle: Unbewertete werden mitimportiert.")
                    .font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
            }
            if model.cardRatings != nil {
                Text("Sterne aus dem Sichten (in der App gespeichert)").font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
            }
            Picker("Dateityp", selection: $model.settings.fileTypes) {
                ForEach(SessionImport.FileTypes.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .help(Tip.Import.fileTypes)
            Toggle("Nur neue (schon importierte überspringen)", isOn: $model.settings.onlyNew)
                .help(Tip.Import.onlyNew)
        }
    }

    // MARK: Weitere Optionen

    private var sessionNameSection: some View {
        Section("Name der Session") {
            TextField("Muster", text: $model.settings.sessionName)
                .help(Tip.Import.sessionName)
            TextField("Nächste Importnummer {iseq}", text: $model.settings.iseq)
                .help(Tip.Import.importNumber)
        }
    }

    private var fileNameSection: some View {
        Section {
            Toggle("Umbenennen", isOn: $model.settings.rename)
                .help(Tip.Import.rename)
            if model.settings.rename {
                TextField("Name", text: $model.settings.fileName)
                    .help(Tip.Import.fileName)
                LabeledContent("Nächste Nummer {seqn}") {
                    HStack(spacing: DK.Space.xs) {
                        TextField("Nächste Nummer {seqn}", text: $model.settings.seqn)
                            .labelsHidden()
                            .multilineTextAlignment(.trailing)
                        Button {
                            model.resetSeqn()
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(model.settings.seqn == model.resetSeqnValue)
                        .help("Bildzähler auf \(model.resetSeqnValue) zurücksetzen")
                        .accessibilityLabel("Bildzähler zurücksetzen")
                    }
                }
            }
            Toggle("Umlaute in Namen ersetzen (ü → ue)", isOn: $model.settings.transliterate)
                .help(Tip.Import.transliterate)
        } header: {
            HStack {
                Text("Dateiname")
                Spacer()
                ImportVariablesButton()
            }
        }
    }

    private var metadataSection: some View {
        Section {
            MetadataFields(meta: $model.meta, used: model.usedFields)
            Toggle("In die Dateien schreiben (XMP)", isOn: $model.settings.applyMetadata)
                .help(Tip.Import.writeXMP)
        } header: {
            HStack {
                Text("Metadaten (IPTC)")
                Spacer()
                Button("Vorlage …") { showMetaSheet = true }.controlSize(.small)
                    .help(Tip.Import.metaTemplate)
            }
        } footer: {
            if !model.usedFields.isEmpty {
                Text("Fett: kommt im Session- oder Dateinamen vor.").font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
            }
        }
    }

    private var backupSection: some View {
        Section("Sicherung") {
            Toggle("Zweite Kopie anlegen", isOn: $model.settings.useSecondary)
                .help(Tip.Import.secondary)
            if model.settings.useSecondary {
                LabeledContent("Speicherort") {
                    HStack {
                        Text(model.settings.secondary ?? L("nicht festgelegt")).lineLimit(1).truncationMode(.head)
                            .foregroundStyle(DK.Text.secondary)
                        Button("Wählen …") { ImportPanels.chooseFolder(model, \.secondary, L("Ordner für die Sicherungskopie")) }
                            .help(Tip.Import.secondaryFolder)
                    }
                }
            }
        }
    }

    private var cardSection: some View {
        Section("Karte") {
            // Ohne Host-App, die beides ausführt: sichtbar gesperrt, damit niemand die Karte für gelöscht oder ausgeworfen hält.
            let missing = model.handlesCard ? nil : Tip.Import.cardActionMissing
            Toggle("Importierte Dateien von der Karte löschen",
                   isOn: model.handlesCard ? $model.settings.deleteAfterImport : .constant(false))
                .help(Tip.Import.deleteAfter, disabledReason: missing)
            if model.source.flatMap(CardRatings.cardRoot(of:)) != nil {
                Toggle("Karte danach auswerfen", isOn: model.handlesCard ? $model.settings.eject : .constant(false))
                    .help(Tip.Import.eject, disabledReason: missing)
            }
            if let missing { Text(missing).font(DK.Font.micro).foregroundStyle(DK.Text.secondary) }
        }
    }
}

/// „Variablen …“: Liste der Platzhalter für Datei- und Sitzungsnamen.
struct ImportVariablesButton: View {
    @State private var shown = false

    var body: some View {
        Button("Variablen …") { shown.toggle() }
            .controlSize(.small)
            .help(Tip.Import.variables)
            .popover(isPresented: $shown, arrowEdge: .bottom) { VariablesList() }
    }
}

/// Zusammenfassung des Plans: Anzahl, Größe, Session, erstes/letztes Ziel.
struct ImportPreview: View {
    let model: ImportModel

    var body: some View {
        if model.planning {
            ProgressView().controlSize(.small)
        } else if let plan = model.plan {
            let vids = plan.videoToCopy
            let pics = plan.photoToCopy
            let mediaSummary = vids > 0
                ? L("\(plan.toCopy) Dateien (\(BrowserModel.fotos(pics)), \(vids) → Videos/)")
                : L("\(plan.toCopy) Aufnahmen")
            Text("\(mediaSummary) · \(plan.bytes.formatted(.byteCount(style: .file)))"
                 + (model.filteredCount > 0 ? " · " + L("\(model.filteredCount) weggelassen") : "")
                 + (plan.items.count > plan.toCopy ? " · " + L("\(plan.items.count - plan.toCopy) schon importiert") : ""))
            if !plan.joinedSessionRoots.isEmpty {
                let names = plan.joinedSessionRoots.map(\.lastPathComponent).joined(separator: ", ")
                let fresh = plan.newSessionRoots.count
                Text((fresh == 0 ? "" : (fresh == 1 ? L("1 neue Session") : L("\(fresh) neue Sessions")) + " · ")
                     + L("Nachzügler in die Session ihres Tages: \(names)"))
                    .font(DK.Font.section)
            } else if plan.newSessionRoots.count > 1 {
                let first = plan.newSessionRoots.first!.lastPathComponent
                let last = plan.newSessionRoots.last!.lastPathComponent
                Text("\(plan.newSessionRoots.count) Sessions (je Tag): \(first) … \(last)")
                    .font(DK.Font.section)
                if plan.sessionNameTaken {
                    Text("Mindestens ein Ordner gab es schon, deshalb mit Nummer.")
                        .font(DK.Font.micro).foregroundStyle(DK.Feedback.warning)
                }
            } else if let root = plan.newSessionRoot {
                Text("Session: \(root.lastPathComponent)").font(DK.Font.section)
                if plan.sessionNameTaken {
                    Text("Ordner gab es schon, deshalb mit Nummer.")
                        .font(DK.Font.micro).foregroundStyle(DK.Feedback.warning)
                }
            }
            let todo = plan.items.filter { !$0.skip }
            if let first = todo.first {
                Text("\(first.source.lastPathComponent) → \(first.target.lastPathComponent)")
                    .font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
            }
            if todo.count > 1, let last = todo.last {
                Text("… \(last.source.lastPathComponent) → \(last.target.lastPathComponent)")
                    .font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
            }
            let empty = model.emptyFields
            if !empty.isEmpty {
                Text("Nicht ausgefüllt: \(empty.joined(separator: ", ")). Fehlt dann im Namen.")
                    .font(DK.Font.micro).foregroundStyle(DK.Feedback.warning)
            }
        } else {
            Text("Quelle wählen").foregroundStyle(DK.Text.secondary)
        }
    }
}

// MARK: - Fortschritt, Vorgaben

/// Fortschrittsbalken des laufenden Imports (für die Dialog-Fußzeile und den Inspektor).
struct ImportProgressRow: View {
    let model: ImportModel

    var body: some View {
        VStack(alignment: .leading, spacing: DK.Space.xs) {
            ProgressView(value: Double(model.progress.0), total: Double(max(model.progress.1, 1)))
            Text(model.cancelRequested ? "Wird abgebrochen …" : "\(model.progress.0) von \(model.progress.1) kopiert")
                .font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
        }
    }
}

/// „Vorgaben“ (Import-Vorgaben sichern/laden/löschen).
struct ImportPresetTools: View {
    @Bindable var model: ImportModel
    @State private var askPreset = false
    @State private var presetName = ""

    var body: some View {
        HStack(spacing: DK.Space.s) {
            Menu("Vorgaben") {
                ForEach(IngestPreset.names(), id: \.self) { n in
                    Button(n) { IngestPreset.load(n)?.apply(to: &model.settings, &model.meta) }
                }
                if !IngestPreset.names().isEmpty { Divider() }
                Button("Sichern …") { presetName = ""; askPreset = true }
                Menu("Löschen") {
                    ForEach(IngestPreset.names(), id: \.self) { n in Button(n) { IngestPreset.delete(n) } }
                }
                .disabled(IngestPreset.names().isEmpty)
            }
            .fixedSize()
            .help(Tip.Import.presets)
        }
        .sheet(isPresented: $askPreset) {
            TextPromptSheet(
                title: L("Vorgabe sichern"), fieldLabel: L("Name"), prompt: L("z. B. Reise"),
                message: L("Ziel, Benennung, Filter und Metadatenvorlage. Die Zähler laufen unabhängig weiter."),
                confirmTitle: L("Sichern"), help: { HelpCenter.open(.importieren) },
                text: $presetName,
                onConfirm: {
                    let n = presetName.trimmingCharacters(in: .whitespaces)
                    askPreset = false
                    guard !n.isEmpty else { return }
                    do { try IngestPreset(settings: model.persistentSettings, metadata: model.meta).save(as: n) } catch { model.error = "\(error)" }
                },
                onCancel: { askPreset = false }
            )
        }
    }
}
