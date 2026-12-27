import AppKit
import PhotoSortCore
import SwiftUI

/// Filterleiste (Spez. Kap. 4, 32 pt, nur in „Sichten“): Sterne, Etikett, Dateityp, Sortierung, Unterordner.
/// Bindet direkt an `FilterState`; die Logik (Umschalten, Zurücksetzen) lebt dort.
struct FilterBar: View {
    @Environment(FilterState.self) private var filter
    @Environment(BrowserModel.self) private var browser
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Verfügbare Breite und Breite der Leiste mit beschriftetem „Filter zurücksetzen“.
    @State private var width: CGFloat = 0
    @State private var fullWidth: CGFloat = 0

    var body: some View {
        // Bei wenig Platz seitlich rollen. Sonst erzwingt die Leiste ihre volle Breite und schiebt
        // Seitenleiste und Inspektor aus dem Fenster. Kein `ViewThatFits`: Das baut alle Fassungen bei jeder
        // Größenabfrage des Fensters neu auf, beim Blättern in der Lupe also bei jedem Bild.
        ScrollView(.horizontal) {
            controls(iconOnlyReset: fullWidth > width)
                .frame(minWidth: width)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { w in
                    // Die schmale Fassung sagt nichts darüber, ob die volle wieder passt.
                    if fullWidth <= width { fullWidth = w }
                }
        }
        .scrollIndicators(.never)
        .scrollBounceBehavior(.basedOnSize)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .onChange(of: filter.isFiltered) { fullWidth = 0 }
        .frame(height: DKShell.filterBarHeight)
        .background(DK.Surface.panel)
    }

    private func controls(iconOnlyReset: Bool = false) -> some View {
        @Bindable var filter = filter
        return HStack(spacing: DK.Space.m) {
            // Vorn: bleibt auch in schmalen Fenstern sichtbar, wo die Leiste seitlich rollt.
            Toggle(isOn: Binding(get: { browser.groupsBySeries }, set: { browser.groupsBySeries = $0 })) {
                Image(systemName: "square.stack.3d.up")
            }
            .toggleStyle(.button)
            .controlSize(.small)
            .help(Tip.Browser.groupBySeries)
            .accessibilityLabel("Nach Serien gruppieren")

            StarFilterPicker(stars: $filter.starsFilter, isFilter: true)

            labelChips

            Picker("Dateityp", selection: $filter.fileChoice) {
                ForEach(ViewFileChoice.all, id: \.self) { Text($0.filterTitle).tag($0) }
            }
            .labelsHidden()
            .fixedSize()
            .controlSize(.small)
            .help(Tip.Browser.fileTypes)

            Picker("Sortierung", selection: $filter.sortOrder) {
                ForEach(PhotoSortOrder.allCases) { Text($0.title).tag($0) }
            }
            .labelsHidden()
            .fixedSize()
            .controlSize(.small)
            .help(Tip.Browser.sortOrder, disabledReason: browser.groupsBySeries ? Tip.Browser.sortOrderBySeries : nil)

            Toggle(isOn: $filter.includeSubfolders) {
                Image(systemName: "list.bullet.indent")
            }
            .toggleStyle(.button)
            .controlSize(.small)
            .help(Tip.Browser.subfolders)
            .accessibilityLabel("Unterordner einlesen")

            Toggle(isOn: Binding(get: { browser.showTimeline }, set: { on in
                withAnimation(DK.Motion.fast(reduce: reduceMotion)) { browser.showTimeline = on }
            })) {
                Label("Zeitleiste", systemImage: browser.showTimeline ? "chevron.up" : "chevron.down").labelStyle(.titleAndIcon)
            }
            .toggleStyle(.button)
            .controlSize(.small)
            .help(Tip.Browser.timeline)

            Spacer(minLength: 0)

            if filter.isFiltered {
                Button { filter.resetFilters() } label: {
                    let label = Label("Filter zurücksetzen", systemImage: "xmark.circle")
                    if iconOnlyReset { label.labelStyle(.iconOnly) } else { label.labelStyle(.titleAndIcon).fixedSize() }
                }
                    .buttonStyle(.borderless)
                    .font(DK.Font.micro)
                    .help(Tip.Browser.resetFilter)
            }
        }
        .padding(.horizontal, DK.Space.m)
        .frame(height: DKShell.filterBarHeight)
        .background(DK.Surface.panel)
    }

    private var labelChips: some View {
        HStack(spacing: DK.Space.xs) {
            ForEach(browser.isEmbedded ? DK.Label.names + [""] : DK.Label.names, id: \.self) { name in
                let active = filter.labelFilters.contains(name)
                Button {
                    filter.toggleLabel(name, adding: !NSEvent.modifierFlags.isDisjoint(with: [.command, .shift]))
                } label: {
                    Group {
                        if name.isEmpty {
                            Circle().strokeBorder(DK.Text.secondary, lineWidth: 1)
                        } else {
                            Circle().fill(DK.Label.color(named: name) ?? DK.Text.tertiary)
                        }
                    }
                    .frame(width: DKShell.labelDot, height: DKShell.labelDot)
                    .overlay(Circle().strokeBorder(DK.State.focusRing, lineWidth: active ? 2 : 0))
                    .opacity(active || filter.labelFilters.isEmpty ? 1 : DK.State.dimmed)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(name.isEmpty ? Tip.Browser.unlabeledFilter : Tip.Browser.labelFilter(name))
                .accessibilityLabel(name.isEmpty ? L("Ohne Etikett") : L("Etikett \(Rating.title(ofLabel: name))"))
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
    }
}
