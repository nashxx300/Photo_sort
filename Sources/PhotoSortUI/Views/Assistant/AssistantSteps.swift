import PhotoSortCore
import SwiftUI

/// Schalter oder Auswahl mit einem Satz Erklärung darunter.
struct AssistantOption<Control: View>: View {
    let note: String
    @ViewBuilder let control: Control

    var body: some View {
        VStack(alignment: .leading, spacing: DK.Space.xs) {
            control
            Text(note).font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct AssistantNote: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text).font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Zeitraum

struct AssistantRangeStep: View {
    @Bindable var model: PhotobookModel

    var body: some View {
        let bounds = model.photoDateBounds
        let limited = model.draft.limitToDateRange
        VStack(alignment: .leading, spacing: DK.Space.m) {
            Picker("Zeitraum", selection: $model.draft.limitToDateRange) {
                Text("Alle Tage").tag(false)
                // Vor den ersten Daten gäbe es nichts zu wählen, und „heute bis heute“ ließe alles weg.
                Text("Nur bestimmte Tage").tag(true).selectionDisabled(bounds == nil && !limited)
            }
            .pickerStyle(.radioGroup).labelsHidden()
            .help(Tip.Assistant.allDays)
            if bounds == nil {
                AssistantNote(model.isAnalyzing ? L("Die Tage erscheinen, sobald die Fotos gelesen sind. Sie können schon weitergehen.")
                              : L("Noch sind keine Aufnahmedaten bekannt."))
            }
            if limited {
                HStack(spacing: DK.Space.l) {
                    DatePicker("Von", selection: Binding(
                        get: { model.draft.dateRangeStart },
                        set: { model.draft.dateRangeStart = $0; if model.draft.dateRangeEnd < $0 { model.draft.dateRangeEnd = $0 } }
                    ), displayedComponents: .date)
                    DatePicker("Bis", selection: Binding(
                        get: { model.draft.dateRangeEnd },
                        set: { model.draft.dateRangeEnd = $0; if model.draft.dateRangeStart > $0 { model.draft.dateRangeStart = $0 } }
                    ), displayedComponents: .date)
                }
                .fixedSize()
                .help(Tip.Wizard.dateRange)
            }
            let days = model.assistantDays
            if !days.isEmpty {
                DayStripChart(days: days, selectedDay: Binding(get: { nil }, set: { day in
                    guard let day, limited else { return }
                    let range = PhotobookModel.dayRange(clicked: day, current: (model.draft.dateRangeStart, model.draft.dateRangeEnd))
                    var d = model.draft
                    (d.dateRangeStart, d.dateRangeEnd) = (range.start, range.end)
                    model.draft = d
                }))
                .help(limited ? Tip.Assistant.day : "")
                AssistantNote(DayStripChart.marksGaps(days)
                              ? L("Balken: Fotos je Tag, farbig die für „Must Have“ gewählten. Ein Warnzeichen heißt: von diesem Tag ist keines dabei.")
                              : L("Balken: Fotos je Tag, farbig die für „Must Have“ gewählten."))
            }
            let n = model.photosWithoutDate
            AssistantOption(note: n == 1 ? L("Ein Foto hat kein Aufnahmedatum, zum Beispiel aus Nachrichten-Apps.")
                            : n > 0 ? L("\(n) Fotos haben kein Aufnahmedatum, zum Beispiel aus Nachrichten-Apps.")
                            : L("Zum Beispiel Fotos aus Nachrichten-Apps.")) {
                Toggle("Fotos ohne Aufnahmedatum behalten", isOn: $model.draft.keepPhotosWithoutDate)
                    .help(Tip.Wizard.keepUndated)
                    .disabled(!limited)
            }
        }
    }
}

// MARK: - Umfang

struct AssistantBookSizeStep: View {
    let model: PhotobookModel
    let assistant: ProjectAssistant

    var body: some View {
        let count = model.draft.photoCount
        let matching = assistant.bookSize
        let size = matching ?? BookSize.suggested(photoCount: count)
        let targets = model.draft.targets
        VStack(alignment: .leading, spacing: DK.Space.m) {
            if matching == nil {
                DKBanner(.info, L("Eigene Zahlen: \(targets.must) / \(targets.nice) / \(targets.additional). Sie bleiben, bis Sie hier etwas ändern."))
            }
            HStack(spacing: DK.Space.m) {
                Text("Seiten")
                Slider(value: Binding(
                    get: { Double(size.pages) },
                    set: { v in
                        let pages = Int((v / 2).rounded()) * 2
                        if pages != size.pages { assistant.choose(BookSize(pages: pages, density: size.density)) }
                    }
                ), in: Double(BookSize.pageRange.lowerBound)...Double(BookSize.pageRange.upperBound))
                .frame(maxWidth: 260)
                .help(Tip.Assistant.pages)
                .accessibilityLabel("Seitenzahl")
                .accessibilityValue("\(size.pages)")
                Stepper(value: Binding(get: { size.pages }, set: { assistant.choose(BookSize(pages: $0, density: size.density)) }),
                        in: BookSize.pageRange, step: 2) {
                    Text(verbatim: "\(size.pages)").font(DK.Font.meta)
                }
                .help(Tip.Assistant.pages)
                .accessibilityLabel("Seitenzahl")
            }
            HStack(spacing: DK.Space.m) {
                Text("Bilder je Seite")
                Picker("Bilder je Seite", selection: Binding<BookSize.Density?>(
                    get: { matching?.density },
                    set: { if let d = $0 { assistant.choose(BookSize(pages: size.pages, density: d)) } }
                )) {
                    Text("wenige, groß").tag(BookSize.Density?.some(.few))
                    Text("gemischt").tag(BookSize.Density?.some(.mixed))
                    Text("viele").tag(BookSize.Density?.some(.many))
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
                .help(Tip.Assistant.density)
            }
            if let matching, count > 0, matching.requested != targets {
                if targets.must < matching.requested.must {
                    DKBanner(.warning, L("Gefunden: \(BrowserModel.fotos(count)). Für \(matching.pages) Seiten wären \(matching.requested.must) nötig."))
                } else {
                    DKBanner(.info, L("Ihre \(count) Fotos reichen für \(matching.pages) Seiten, zum Tauschen bleiben aber nur wenige."))
                }
            }
            Divider().overlay(DK.Line.separator)
            VStack(alignment: .leading, spacing: DK.Space.s) {
                AssistantTierRow(tier: .mustHave, count: "\(targets.must)", note: L("Diese Fotos kommen ins Buch."))
                AssistantTierRow(tier: .nice, count: "\(targets.nice)", note: L("Gute Fotos als Nachschub, wenn noch Platz ist."))
                AssistantTierRow(tier: .additional, count: "\(targets.additional)", note: L("Reserve zum Nachsehen und Tauschen."))
                AssistantTierRow(tier: .rest, count: count > 0 ? "\(max(0, count - targets.total))" : "–",
                                 note: L("Alles andere. Es wird nichts gelöscht."))
            }
        }
    }
}

/// Stufe mit Zahl und einem Satz, was sie bedeutet.
struct AssistantTierRow: View {
    let tier: CurationTier
    let count: String
    let note: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: DK.Space.m) {
            DKTierBadge(tier: tier, style: .full).frame(width: 110, alignment: .leading)
            Text(verbatim: count).font(DK.Font.meta).frame(width: 48, alignment: .trailing)
            Text(note).font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(tier.title): \(count). \(note)")
    }
}

// MARK: - Themen

struct AssistantThemesStep: View {
    @Bindable var model: PhotobookModel
    /// Ab dieser Breite passt eine Zeile je Thema.
    private static let wide = 560.0

    var body: some View {
        ViewThatFits(in: .horizontal) {
            mix(.comfortable).frame(minWidth: Self.wide, idealWidth: Self.wide, maxWidth: .infinity)
            mix(.compact)
        }
        if model.shownThemeSummary == nil {
            AssistantNote(model.isAnalyzing ? L("Wie viele Fotos es je Thema gibt, erscheint, sobald die Fotos angesehen sind.")
                          : L("Noch ist nicht bekannt, wie viele Fotos es je Thema gibt."))
        }
    }

    private func mix(_ style: ThemeMixView.Style) -> some View {
        let shares = model.isCalendar ? $model.calendarDraft.themeShares : $model.draft.themeShares
        return ThemeMixView(shares: shares, summary: model.shownThemeSummary, targets: model.targets, style: style)
    }
}

// MARK: - Feinheiten

struct AssistantDetailsStep: View {
    @Bindable var model: PhotobookModel

    var body: some View {
        VStack(alignment: .leading, spacing: DK.Space.m) {
            AssistantOption(note: L("Von jedem Tag kommen Fotos ins Buch, nicht nur vom fotoreichsten.")) {
                Toggle("Urlaubstage gleichmäßig abdecken", isOn: $model.draft.balanceByDay).help(Tip.Wizard.coverDays)
            }
            AssistantOption(note: L("Von mehreren fast gleichen Aufnahmen wird die beste gewählt.")) {
                Toggle("Ähnliche Motive bündeln", isOn: $model.draft.clusterSimilarMotifs).help(Tip.Wizard.bundleSimilar)
            }
            AssistantOption(note: L("Fotos, die Sie selbst gut bewertet haben, gehen vor.")) {
                Toggle("Bestehende Sterne respektieren", isOn: $model.draft.respectRatings).help(Tip.Wizard.respectStars)
            }
            AssistantOption(note: L("Bildschirmfotos und abfotografierte Zettel kommen nicht ins Buch.")) {
                Toggle("Screenshots & Belege nach Rest", isOn: $model.draft.utilityToRest).help(Tip.Wizard.excludeJunk)
            }
            AssistantOption(note: L("Gibt es ein Motiv von Kamera und Handy, gewinnt die unbearbeitete Kameradatei (RAW).")) {
                Toggle("Kamera-RAW vor Handyfoto", isOn: $model.draft.preferRAWOverJPEG).help(Tip.Photobook.preferRAW)
            }
            if (model.result?.phonePhotoCount ?? 1) > 0 { phone }
        }
    }

    private var phone: some View {
        AssistantOption(note: L("Automatisch richtet sich der Anteil danach, welche Motive nur das Handy aufgenommen hat.")) {
            Toggle("Anteil der Handyfotos automatisch", isOn: Binding(
                get: { model.draft.phoneShareAutomatic },
                set: { auto in
                    var d = model.draft
                    d.phoneShareAutomatic = auto
                    if !auto, let a = model.result?.automaticPhoneShare { d.phoneShare = (a * 20).rounded() / 20 }
                    model.draft = d
                }
            ))
            .help(Tip.Photobook.phoneAuto)
            if !model.draft.phoneShareAutomatic {
                HStack(spacing: DK.Space.s) {
                    Slider(value: $model.draft.phoneShare, in: 0...0.8, step: 0.05)
                        .frame(maxWidth: 260)
                        .help(Tip.Wizard.phoneShare)
                        .accessibilityLabel("Handyfoto-Anteil")
                    Text(model.draft.phoneShare.formatted(.percent.precision(.fractionLength(0)))).font(DK.Font.meta)
                }
            }
        }
    }
}
