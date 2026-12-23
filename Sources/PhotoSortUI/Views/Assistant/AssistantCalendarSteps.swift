import PhotoSortCore
import SwiftUI

struct AssistantFormatStep: View {
    @Bindable var model: PhotobookModel

    var body: some View {
        let year = Calendar.current.component(.year, from: .now)
        Grid(alignment: .leading, horizontalSpacing: DK.Space.m, verticalSpacing: DK.Space.m) {
            GridRow {
                Text("Fotos aus dem Jahr")
                Picker("Jahr", selection: $model.calendarDraft.year) {
                    Text("Alle Jahre").tag(Int?.none)
                    Divider()
                    ForEach(CalendarInspector.years(available: Array((year - 9)...year), selected: model.calendarDraft.year), id: \.self) { y in
                        Text(verbatim: String(y)).tag(Int?.some(y))
                    }
                }
                .labelsHidden().fixedSize()
                .help(Tip.Calendar.year)
            }
            GridRow {
                Text("Format")
                Picker("Format", selection: $model.calendarDraft.paper) {
                    ForEach(CalendarPaper.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .labelsHidden().fixedSize()
                .help(Tip.Calendar.paper)
            }
        }
        AssistantNote(L("Für eine ganze Seite in diesem Format sollte ein Foto an der langen Seite etwa \(CalendarUIText.printPixels(model.calendarDraft.paper)) Bildpunkte haben."))
    }
}

struct AssistantCalendarSizeStep: View {
    @Bindable var model: PhotobookModel

    var body: some View {
        let perMonth = CalendarSize.perMonth(mustHave: model.calendarDraft.mustHaveTarget)
        VStack(alignment: .leading, spacing: DK.Space.m) {
            if perMonth == nil {
                DKBanner(.info, L("Eigene Zahl: \(model.calendarDraft.mustHaveTarget) Fotos. Sie bleibt, bis Sie hier etwas ändern."))
            }
            HStack(spacing: DK.Space.m) {
                Text("Fotos je Monat")
                Picker("Fotos je Monat", selection: Binding<Int?>(
                    get: { perMonth },
                    set: { if let n = $0 { model.calendarDraft.mustHaveTarget = CalendarSize.mustHave(perMonth: n) } }
                )) {
                    ForEach(Array(CalendarSize.perMonthRange), id: \.self) { Text(verbatim: "\($0)").tag(Int?.some($0)) }
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
                .help(Tip.Assistant.perMonth)
            }
            Divider().overlay(DK.Line.separator)
            VStack(alignment: .leading, spacing: DK.Space.s) {
                AssistantTierRow(tier: .mustHave, count: "\(model.calendarDraft.mustHaveTarget)",
                                 note: perMonth.map { L("Kommen in den Kalender: 12 Monate zu je \($0) und das Titelbild.") } ?? L("Kommen in den Kalender."))
                AssistantTierRow(tier: .nice, count: "\(model.calendarDraft.niceTarget)", note: L("Gute Fotos zum Tauschen."))
                AssistantTierRow(tier: .additional, count: "\(model.calendarDraft.additionalTarget)", note: L("Weitere Reserve."))
                AssistantTierRow(tier: .rest, count: "–", note: L("Alles andere. Es wird nichts gelöscht."))
            }
        }
    }
}
