import PhotoSortCore

/// Anzeige der Tastenkürzel in Menüs und Tooltips. Eine Host-App setzt ihre Belegung ein
/// (`BrowserEmbedding.keyHint`); sie gilt für alle Fenster.
@MainActor
enum ShortcutHints {
    static var host: ((ShortcutAction) -> String?)?
}

extension ShortcutSettings {
    /// Kürzel als Text, leer ohne Taste.
    @MainActor func hint(_ action: ShortcutAction) -> String {
        if let own = ShortcutHints.host?(action) { return own }
        let s = shortcut(for: action)
        return s.isAssigned ? s.displayString : ""
    }
}
