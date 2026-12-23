import PhotoSortCore
import SwiftUI

/// Untermenü „Thema“ im Kontextmenü eines Fotos, in Fotobuch und Kalender.
struct ThemeMenu: View {
    let targets: [URL]
    let countLabel: String
    @Environment(BrowserModel.self) private var browser

    var body: some View {
        let model: PhotobookModel = browser.photobook
        let themes = Set(model.themes(of: targets))
        let current = themes.count == 1 ? themes.first : nil
        Menu("Thema\(countLabel)") {
            ForEach(PhotoTheme.selectable + [.other], id: \.self) { theme in
                Button((current == theme ? "✓ " : "") + theme.title) { model.setTheme(theme, for: targets) }
            }
            if targets.contains(where: model.hasThemeOverride) {
                Divider()
                Button("Automatisch erkennen") { model.setTheme(nil, for: targets) }
                    .help(Tip.Photobook.themeDetect)
            }
        }
        .help(Tip.Photobook.themeMenu)
    }
}
