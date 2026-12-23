import PhotoSortCore
import SwiftUI

/// Letzter Schritt: Name, Zahlen und Vorschau. Verschoben wird hier nichts.
struct AssistantResultStep: View {
    @Bindable var model: PhotobookModel
    let assistant: ProjectAssistant
    var nameFocused: FocusState<Bool>.Binding

    static let previewLimit = 60
    private static let thumb = 76.0

    var body: some View {
        VStack(alignment: .leading, spacing: DK.Space.m) {
            name
            if assistant.isEditing { DKBanner(.warning, Tip.Photobook.editingNote) }
            if model.isAnalyzing {
                VStack(alignment: .leading, spacing: DK.Space.s) {
                    Text("Die Fotos werden noch angesehen. Der Vorschlag erscheint dann von selbst.")
                        .fixedSize(horizontal: false, vertical: true)
                    ProgressView(value: model.progress ?? 0).frame(maxWidth: 320)
                    if let detail = model.progressDetail { AssistantNote(detail) }
                }
                PhotobookSkeleton(cellSize: Self.thumb, count: 12)
            } else if model.pendingTiers != nil {
                proposal
            } else {
                if let notice = model.calendarNotice != nil ? nothingFound : nil { DKBanner(.warning, notice) }
                Button("Erneut versuchen") { model.refreshProposal() }
                    .help(Tip.Assistant.retry)
            }
        }
    }

    private var nothingFound: String {
        L("Keine bearbeiteten Fotos gefunden. Prüfen Sie im Schritt „Fotos“ die Ordner und „Alle Fotos hier sind bearbeitet“, im Schritt „Jahr & Format“ das Jahr.")
    }

    @ViewBuilder private var name: some View {
        VStack(alignment: .leading, spacing: DK.Space.s) {
            Text("Name des Projekts")
            TextField("Projektname", text: model.isCalendar ? $model.calendarDraft.projectName : $model.projectName)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 360)
                .focused(nameFocused)
                .onSubmit { nameFocused.wrappedValue = false }
                .help(model.isCalendar ? Tip.Calendar.projectName : Tip.Photobook.projectName)
            if model.nameCollides {
                DKBanner(.warning, L("Ein anderes Projekt heißt schon so."))
                if !(model.isCalendar && assistant.isEditing) {
                    Toggle("Bestehendes Projekt ersetzen", isOn: $model.replaceExisting)
                        .help(Tip.Photobook.replaceExisting)
                }
            }
        }
    }

    @ViewBuilder private var proposal: some View {
        let tiers = model.tiers
        HStack(spacing: DK.Space.l) {
            ForEach(CurationTier.allCases, id: \.self) { tier in
                HStack(spacing: DK.Space.xs) {
                    DKTierBadge(tier: tier, style: .full)
                    Text(verbatim: "\(tiers[tier]?.count ?? 0)").font(DK.Font.meta)
                }
                .accessibilityElement(children: .combine)
            }
        }
        if let themes { AssistantNote(themes) }
        if model.isCalendar { calendar(tiers) }
        preview(tiers[.mustHave] ?? [])
        AssistantNote(L("Danach können Sie jedes Foto in eine andere Stufe ziehen. Die Originale bleiben, wo sie sind."))
    }

    /// „In Must Have: Menschen 22 · Landschaft 40“
    private var themes: String? {
        guard let summary = model.shownThemeSummary else { return nil }
        let parts = PhotoTheme.selectable.compactMap { theme -> String? in
            let n = summary.count(theme, in: .mustHave)
            return n > 0 ? "\(theme.title) \(n)" : nil
        }
        return parts.isEmpty ? nil : L("Themen in Must Have: \(parts.joined(separator: " · "))")
    }

    @ViewBuilder private func calendar(_ tiers: [CurationTier: [URL]]) -> some View {
        let strip = CalendarMonthStrip(slots: model.calendarSlots, counts: model.calendarCounts(tiers), selectedMonth: .constant(nil),
                                       onAssign: { _, _ in }, onClearTitle: {}, onOpen: { _ in })
            .allowsHitTesting(false)
        ViewThatFits(in: .horizontal) {
            strip.frame(minWidth: CalendarMonthStrip.minWidth, idealWidth: CalendarMonthStrip.minWidth, maxWidth: .infinity)
            ScrollView(.horizontal) { strip.frame(width: CalendarMonthStrip.minWidth) }
        }
        ForEach(model.calendarInspectorInfo.hints, id: \.self) { hint in
            Label {
                Text(CalendarUIText.hint(hint)).fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: hint.isInfo ? "info.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(hint.isInfo ? DK.Feedback.info : DK.Feedback.warning)
            }
        }
    }

    @ViewBuilder private func preview(_ urls: [URL]) -> some View {
        let more = urls.count - Self.previewLimit
        LazyVGrid(columns: [GridItem(.adaptive(minimum: Self.thumb), spacing: DK.Space.xs)], spacing: DK.Space.xs) {
            ForEach(urls.prefix(Self.previewLimit), id: \.self) { url in
                Color.clear
                    .aspectRatio(4.0 / 3.0, contentMode: .fit)
                    .overlay { ThumbnailImage(url: url, size: PhotoSortSizing.pixels(Self.thumb * 1.5), contentMode: .fill) }
                    .clipShape(RoundedRectangle(cornerRadius: DK.Radius.thumb))
                    .help(url.lastPathComponent)
                    .accessibilityElement()
                    .accessibilityLabel(url.lastPathComponent)
            }
        }
        if more > 0 { AssistantNote(L("+ \(more) weitere")) }
    }
}
