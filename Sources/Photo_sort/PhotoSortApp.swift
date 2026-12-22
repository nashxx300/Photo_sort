import AppKit
import PhotoSortCore
import PhotoSortUI
import SwiftUI

@main
struct PhotoSortApp: App {
    init() {
        // Der frühere Schalter „Neues Layout (Vorschau)“ entfällt – gespeicherten Wert einmalig entfernen.
        UserDefaults.standard.removeObject(forKey: "PhotoSort.useNewLayout")
        NSApplication.shared.setActivationPolicy(.regular)
        DispatchQueue.main.async { NSApp.activate() }
    }

    var body: some Scene {
        WindowGroup("Photo_sort") {
            PhotoSortBrowserView(syncsOffline: true)
                .frame(minWidth: 1000, minHeight: 640)
                .dkAppearance()
        }
        .commands {
            AppCommands()
            HelpCommands()
        }

        Settings {
            PhotoSortSettingsView()
                .dkAppearance()
        }
    }
}
