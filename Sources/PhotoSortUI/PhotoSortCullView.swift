import PhotoSortCore
import SwiftUI

/// „Sichten“ zum Einbetten in eine andere App: Seitenleiste, Raster/Lupe/Vergleich/Übersicht und Inspektor ohne
/// Fensterhülle (kein `NavigationSplitView`, keine Werkzeugleiste, kein Titel). Seitenleiste und Inspektor schaltet
/// `browser.showSidebar` bzw. `browser.showInspector`; Tastatur und Dialoge sind dieselben wie in Photo_sort.
/// Das Modell gehört der Host-App, mit `BrowserModel(initialFolder:embedding:)` angelegt.
public struct PhotoSortCullView: View {
    private let browser: BrowserModel
    /// Tauscht links und rechts.
    private let mirrored: Bool

    public init(browser: BrowserModel, mirrored: Bool = false) {
        self.browser = browser
        self.mirrored = mirrored
    }

    public var body: some View {
        CullLayout(mirrored: mirrored)
            .modifier(StorageProblemsAlert())
            .modifier(BrowserShell(browser: browser))
    }
}

private struct CullLayout: View {
    let mirrored: Bool
    @Environment(BrowserModel.self) private var browser

    var body: some View {
        VStack(spacing: 0) {
            CullBar(mirrored: mirrored)
            Divider()
            HSplitView {
                if mirrored { inspector } else { sidebar }
                content
                if mirrored { sidebar } else { inspector }
            }
        }
    }

    @ViewBuilder
    private var sidebar: some View {
        if browser.showSidebar {
            PhotoSortSidebarView()
                .frame(minWidth: DKShell.sidebarWidth.min, idealWidth: DKShell.sidebarWidth.ideal,
                       maxWidth: DKShell.sidebarWidth.max, maxHeight: .infinity)
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            Group {
                if let replacement = browser.embedding?.contentOverride?() {
                    replacement
                } else {
                    BrowserMainContent()
                }
            }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            StatusBar()
        }
        .overlay { ToastOverlay() }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .layoutPriority(1)
    }

    @ViewBuilder
    private var inspector: some View {
        if browser.showInspector && !browser.isStartScreen {
            InspectorView()
                .frame(minWidth: DKShell.inspectorWidth.min, idealWidth: DKShell.inspectorWidth.ideal,
                       maxWidth: DKShell.inspectorWidth.max, maxHeight: .infinity)
        }
    }
}

/// Schmale Leiste über der Ansicht; ersetzt die Werkzeugleiste des Fensters.
private struct CullBar: View {
    let mirrored: Bool
    @Environment(BrowserModel.self) private var browser
    @Environment(FilterState.self) private var filter
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var browser = browser
        @Bindable var filter = filter
        HStack(spacing: DK.Space.m) {
            if mirrored { inspectorButton } else { sidebarButton }
            ControlGroup {
                Button("Zurück", systemImage: "chevron.left") { browser.goBackSource() }
                    .disabled(!browser.canGoBackSource)
                    .help("Vorherige Quelle öffnen")
                Button("Vor", systemImage: "chevron.right") { browser.goForwardSource() }
                    .disabled(!browser.canGoForwardSource)
                    .help("Wieder vor zur nächsten Quelle")
            }
            .labelStyle(.iconOnly)
            .fixedSize()
            ControlGroup {
                ForEach(BrowserViewMode.allCases) { mode in
                    Toggle(isOn: Binding(get: { browser.viewMode == mode }, set: { if $0 { browser.switchView(to: mode) } })) {
                        Label(mode.title, systemImage: mode.symbol)
                    }
                    .toggleStyle(.button)
                    .help(ShellToolbar.tip(for: mode) + browser.keyHint(mode.action))
                }
            }
            .labelStyle(.iconOnly)
            .fixedSize()
            Spacer(minLength: 0)
            TextField("Dateiname", text: $filter.searchText)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: DKShell.sidebarWidth.ideal)
                .onSubmit { browser.requestGridFocus() }
                .help(Tip.Browser.searchName)
            Slider(value: $browser.thumbSize, in: DKShell.thumbRange, step: DKShell.thumbStep) {
                Text("Größe")
            }
            .labelsHidden()
            .frame(width: DKShell.thumbSliderWidth)
            .help(Tip.Browser.thumbSize)
            if mirrored { sidebarButton } else { inspectorButton }
        }
        .controlSize(.small)
        .padding(.horizontal, DK.Space.m)
        .frame(height: DKShell.filterBarHeight)
        .background(DK.Surface.panel)
    }

    private var sidebarButton: some View {
        Button("Seitenleiste", systemImage: mirrored ? "sidebar.right" : "sidebar.left") { browser.toggleSidebar() }
            .labelStyle(.iconOnly)
            .help(Tip.Browser.sidebar, action: .toggleSidebar, settings: browser.shortcutSettings)
    }

    private var inspectorButton: some View {
        Button("Inspektor", systemImage: mirrored ? "sidebar.left" : "sidebar.right") {
            withAnimation(DK.Motion.medium(reduce: reduceMotion)) { browser.showInspector.toggle() }
        }
        .labelStyle(.iconOnly)
        .disabled(browser.isStartScreen)
        .help(Tip.Browser.inspectorEmbedded, action: .toggleInspector, settings: browser.shortcutSettings)
    }
}
