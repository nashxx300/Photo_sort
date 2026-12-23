import PhotoSortCore
import SwiftUI
import UniformTypeIdentifiers

/// Schritt „Fotos“: Ordner des Projekts, für Fotobuch und Kalender.
struct AssistantPhotosStep: View {
    @Bindable var model: PhotobookModel
    @State private var showSources = false
    @State private var showImporter = false
    @State private var moreOpen = false
    @State private var dropTargeted = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: DK.Space.m) {
            total
            list
            HStack(spacing: DK.Space.s) {
                Button { showSources = true } label: { Label("Sessions & Ordner …", systemImage: "rectangle.stack.badge.plus") }
                    .help(Tip.Photobook.pickSessions)
                Button { showImporter = true } label: { Label("Ordner hinzufügen …", systemImage: "folder.badge.plus") }
                    .help(model.isCalendar ? Tip.Calendar.addSource : Tip.Photobook.addSource)
            }
            AssistantNote(L("Ordner lassen sich auch aus dem Finder hierher ziehen."))
            ExcludedFoldersNote(folders: model.isCalendar ? model.calendarDraft.excluded : model.photobookExcluded)
            if model.isCalendar {
                Toggle("Grün markierte Fotos ohne fertige Datei", isOn: $model.calendarDraft.includeMarked)
                    .help(Tip.Calendar.includeMarked)
            } else {
                more
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .overlay {
            if dropTargeted {
                RoundedRectangle(cornerRadius: DK.Radius.control).stroke(DK.State.accent, lineWidth: DK.Size.borderThick)
            }
        }
        .onDrop(of: FolderDrop.types, isTargeted: $dropTargeted) { providers in
            FolderDrop.load(providers) { if !$0.isEmpty { model.addSources($0) } }
        }
        .sheet(isPresented: $showSources) { ProjectSourcesSheet(model: model) { showSources = false } }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.folder], allowsMultipleSelection: true) { r in
            if case .success(let urls) = r { model.addSources(urls) }
        }
    }

    @ViewBuilder private var total: some View {
        if !model.isCalendar, !model.sourceCounts.isEmpty {
            Text(BrowserModel.fotos(model.draft.photoCount))
                .font(DK.Font.title).foregroundStyle(DK.Text.primary)
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: DK.Space.s) {
            if model.isCalendar {
                let all = model.calendarDraft.sources.map(\.url)
                ForEach($model.calendarDraft.sources) { $source in
                    let url = source.url
                    VStack(alignment: .leading, spacing: DK.Space.xs) {
                        row(name: CalendarUIText.sourceName(url, among: all), path: url.path, count: model.sourceCounts[url]) {
                            model.setSources(all.filter { $0 != url })
                        }
                        Toggle("Alle Fotos hier sind bearbeitet", isOn: $source.allFinished)
                            .controlSize(.small)
                            .padding(.leading, DK.Size.icon + DK.Space.s)
                            .help(Tip.Calendar.allFinished)
                    }
                }
            } else {
                ForEach(model.draft.sources) { source in
                    row(name: source.name, path: source.name, count: model.sourceCounts.isEmpty ? nil : source.photoCount) {
                        model.removeSource(named: source.name)
                    }
                }
            }
        }
    }

    private func row(name: String, path: String, count: Int?, remove: @escaping () -> Void) -> some View {
        HStack(spacing: DK.Space.s) {
            Image(systemName: "folder").foregroundStyle(DK.Text.secondary).frame(width: DK.Size.icon)
            Text(name).lineLimit(1).truncationMode(.middle).help(path)
            Spacer(minLength: DK.Space.s)
            if let count { Text(BrowserModel.fotos(count)).font(DK.Font.meta).foregroundStyle(DK.Text.secondary) }
            Button(action: remove) { Image(systemName: "minus.circle") }
                .buttonStyle(.borderless)
                .help(Tip.Photobook.removeSource)
                .accessibilityLabel("Quelle \(name) entfernen")
        }
        .padding(DK.Space.s)
        .background(DK.Surface.raised, in: RoundedRectangle(cornerRadius: DK.Radius.control))
    }

    private var more: some View {
        VStack(alignment: .leading, spacing: DK.Space.s) {
            Button {
                withAnimation(DK.Motion.fast(reduce: reduceMotion)) { moreOpen.toggle() }
            } label: {
                HStack(spacing: DK.Space.s) {
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(moreOpen ? 90 : 0))
                        .font(DK.Font.micro).frame(width: DK.Size.chevron)
                    Text("Mehr")
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(Tip.Assistant.more)
            .accessibilityHint(moreOpen ? "Zuklappen" : "Aufklappen")
            if moreOpen {
                VStack(alignment: .leading, spacing: DK.Space.s) {
                    Toggle("Unterordner einbeziehen", isOn: $model.draft.includeSubfolders).help(Tip.Wizard.includeSubfolders)
                    Toggle("Papierkorb & Output überspringen", isOn: Binding(
                        get: { model.skipSessionTrashAndOutput }, set: { model.setSkipSessionTrashAndOutput($0) }))
                        .help(Tip.Wizard.skipTrashOutput)
                    Toggle("Videos ausschließen", isOn: $model.draft.excludeVideos).help(Tip.Wizard.excludeVideos)
                }
                .padding(.leading, DK.Space.l)
            }
        }
    }
}
