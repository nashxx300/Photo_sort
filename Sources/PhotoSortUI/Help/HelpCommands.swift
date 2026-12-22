import SwiftUI

/// Ersetzt das Standard-Hilfemenü. Einbinden in der App: `.commands { HelpCommands() }`.
public struct HelpCommands: Commands {
    public init() {}

    public var body: some Commands {
        CommandGroup(replacing: .help) {
            Button("Photo_sort-Hilfe") { HelpCenter.open(.start) }
                .keyboardShortcut("?", modifiers: .command)
            Divider()
            Button("Erste Schritte") { HelpCenter.open(.kurzanleitung) }
            Button("Fotobuch-Assistent") { HelpCenter.open(.assistent) }
            Button("Jahreskalender") { HelpCenter.open(.jahreskalender) }
            Button("Tastenkürzel") { HelpCenter.open(.tastenkuerzel) }
        }
    }
}
