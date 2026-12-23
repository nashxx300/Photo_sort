import PhotoSortCore
import SwiftUI

/// Der Assistent füllt den Arbeitsbereich: links die Schritte, rechts eine Frage, unten „Zurück“ und „Weiter“.
struct AssistantView: View {
    @Bindable var model: PhotobookModel
    let assistant: ProjectAssistant

    @State private var confirmsCancel = false
    @State private var whyOpen = false
    @FocusState private var nameFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let listWidth = 200.0
    private static let textWidth = 640.0

    var body: some View {
        HStack(spacing: 0) {
            stepList
                .frame(width: Self.listWidth)
            Divider().overlay(DK.Line.separator)
            VStack(spacing: 0) {
                page
                Divider().overlay(DK.Line.separator)
                bottomBar
            }
        }
        .background(DK.Surface.panel)
        .confirmationDialog(assistant.isEditing ? "Änderungen verwerfen?" : "Neues Projekt verwerfen?", isPresented: $confirmsCancel) {
            Button("Verwerfen", role: .destructive) { model.cancelAssistant() }
            Button("Weiterarbeiten", role: .cancel) {}
        } message: {
            Text(assistant.isEditing ? "Das Projekt bleibt, wie es vor dem Assistenten war." : "Ihre Eingaben gehen verloren. Die Fotos bleiben unverändert.")
        }
    }

    // MARK: Schritte links

    private var heading: String {
        switch (model.isCalendar, assistant.isEditing) {
        case (false, false): L("Neues Fotobuch")
        case (false, true): L("Fotobuch bearbeiten")
        case (true, false): L("Neuer Kalender")
        case (true, true): L("Kalender bearbeiten")
        }
    }

    private var stepList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: DK.Space.xs) {
                    DKSectionHeader(heading)
                    ForEach(assistant.steps, id: \.self) { stepRow($0) }
                }
                .padding(DK.Space.m)
            }
            VStack(alignment: .leading, spacing: DK.Space.s) {
                analysis
                Button { model.switchToExpertMode() } label: { Text("Expertenmodus").frame(maxWidth: .infinity) }
                    .help(Tip.Assistant.expert)
                Button {
                    if assistant.hasOwnInput { confirmsCancel = true } else { model.cancelAssistant() }
                } label: { Text("Abbrechen").frame(maxWidth: .infinity) }
                    .help(assistant.isEditing ? Tip.Assistant.cancelEdit : Tip.Assistant.cancelNew)
            }
            .padding(DK.Space.m)
        }
    }

    private func stepRow(_ step: AssistantStep) -> some View {
        let current = step == assistant.step
        let done = !current && assistant.visited.contains(step)
        let answer = done ? assistant.answer(step) : ""
        return Button { assistant.go(to: step) } label: {
            HStack(alignment: .firstTextBaseline, spacing: DK.Space.s) {
                Image(systemName: current ? "circle.inset.filled" : done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(current ? DK.State.accent : done ? DK.Feedback.success : DK.Text.tertiary)
                    .frame(width: DK.Size.icon)
                VStack(alignment: .leading, spacing: 0) {
                    Text(AssistantText.name(step, calendar: model.isCalendar))
                        .font(DK.Font.body.weight(current ? .semibold : .regular))
                        .foregroundStyle(current || done ? DK.Text.primary : DK.Text.secondary)
                    if !answer.isEmpty {
                        Text(answer).font(DK.Font.micro).foregroundStyle(DK.Text.secondary).lineLimit(2)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, DK.Space.s).padding(.vertical, DK.Space.xs)
            .background(current ? DK.State.selectedFill : .clear, in: RoundedRectangle(cornerRadius: DK.Radius.control))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!current && !assistant.isReachable(step))
        .help(Tip.Assistant.step)
        .accessibilityLabel(AssistantText.name(step, calendar: model.isCalendar))
        .accessibilityValue(current ? L("aktueller Schritt") : done ? L("erledigt: \(answer)") : L("offen"))
    }

    @ViewBuilder private var analysis: some View {
        if let progress = model.progress {
            VStack(alignment: .leading, spacing: DK.Space.xs) {
                Text("Fotos werden angesehen: \(progress.formatted(.percent.precision(.fractionLength(0))))")
                    .font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ProgressView(value: progress)
                if let detail = model.progressDetail {
                    Text(detail).font(DK.Font.micro).foregroundStyle(DK.Text.secondary).lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: Frage

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DK.Space.l) {
                VStack(alignment: .leading, spacing: DK.Space.s) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(AssistantText.question(assistant.step, calendar: model.isCalendar))
                            .font(DK.Font.title).foregroundStyle(DK.Text.primary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: DK.Space.s)
                        Button { HelpCenter.open(assistant.step == .themes ? .themen : model.isCalendar ? .jahreskalender : .assistent) } label: {
                            Image(systemName: "questionmark.circle")
                        }
                        .buttonStyle(.borderless)
                        .help(Tip.Assistant.help)
                        .accessibilityLabel("Hilfe")
                    }
                    Text(AssistantText.explanation(assistant.step, calendar: model.isCalendar))
                        .foregroundStyle(DK.Text.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                content
                why
            }
            .font(DK.Font.body)
            .frame(maxWidth: Self.textWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DK.Space.xl)
        }
        // Jeder Schritt beginnt oben.
        .id(assistant.step)
        .transition(.opacity)
        .animation(DK.Motion.fast(reduce: reduceMotion), value: assistant.step)
        .onChange(of: assistant.step) { _, _ in whyOpen = false }
    }

    @ViewBuilder private var content: some View {
        switch assistant.step {
        case .format: AssistantFormatStep(model: model)
        case .photos: AssistantPhotosStep(model: model)
        case .range: AssistantRangeStep(model: model)
        case .size:
            if model.isCalendar { AssistantCalendarSizeStep(model: model) } else { AssistantBookSizeStep(model: model, assistant: assistant) }
        case .themes: AssistantThemesStep(model: model)
        case .details: AssistantDetailsStep(model: model)
        case .result: AssistantResultStep(model: model, assistant: assistant, nameFocused: $nameFocused)
        }
    }

    private var why: some View {
        VStack(alignment: .leading, spacing: DK.Space.s) {
            Button {
                withAnimation(DK.Motion.fast(reduce: reduceMotion)) { whyOpen.toggle() }
            } label: {
                HStack(spacing: DK.Space.s) {
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(whyOpen ? 90 : 0))
                        .font(DK.Font.micro).frame(width: DK.Size.chevron)
                    Text("Warum fragt Photo_sort das?")
                }
                .foregroundStyle(DK.Text.secondary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(Tip.Assistant.why)
            .accessibilityHint(whyOpen ? "Zuklappen" : "Aufklappen")
            if whyOpen {
                Text(AssistantText.why(assistant.step, calendar: model.isCalendar))
                    .foregroundStyle(DK.Text.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, DK.Space.l)
            }
        }
    }

    // MARK: Knöpfe

    private var bottomBar: some View {
        let reason = assistant.blockedReason
        let finishes = assistant.isLastStep
        let title = !finishes ? L("Weiter") : assistant.isEditing ? L("Projekt aktualisieren") : L("Projekt anlegen")
        let tip = !finishes ? Tip.Assistant.next : assistant.isEditing ? Tip.Assistant.update : Tip.Assistant.create
        return HStack(spacing: DK.Space.m) {
            if let reason {
                Label(reason, systemImage: "info.circle")
                    .font(DK.Font.micro).foregroundStyle(DK.Text.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if assistant.canGoBack {
                Button("Zurück") { assistant.back() }
                    .help(Tip.Assistant.back)
            }
            Button(title) { if finishes { model.finishAssistant() } else { assistant.next() } }
                .buttonStyle(.borderedProminent)
                // In einem Textfeld schließt die Eingabetaste nur die Eingabe ab.
                .keyboardShortcut(nameFocused ? nil : .defaultAction)
                .help(tip, disabledReason: reason)
        }
        .controlSize(.large)
        .padding(.horizontal, DK.Space.xl).padding(.vertical, DK.Space.m)
    }
}

/// Einmaliger Hinweis über dem frisch gespeicherten Projekt.
struct AssistantNextStepsBanner: View {
    let model: PhotobookModel

    var body: some View {
        DKBanner(.info, L("So geht es weiter: Durchsehen, dann Ausgeben"),
                 action: (L("Schließen"), { model.assistantFinishedGroup = nil }), actionHelp: Tip.Assistant.dismissNext)
    }
}
