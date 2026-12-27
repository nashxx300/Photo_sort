import AppKit
import PhotoSortCore
import SwiftUI

/// Vorhandene Session wählen: vom selben Aufnahmetag, zuletzt geöffnete, alle übrigen oder eine beliebige.
public struct SessionPicker: View {
    private let choices: [SessionChoice]
    private let days: Set<String>
    private let selected: URL?
    private let pick: (URL) -> Void

    /// `days`: Aufnahmetage der Fotos (`SessionChoice.days`), passende Sessions stehen oben.
    public init(choices: [SessionChoice], days: Set<String>, selected: URL?, pick: @escaping (URL) -> Void) {
        self.choices = choices
        self.days = days
        self.selected = selected
        self.pick = pick
    }

    public var body: some View {
        Menu {
            SessionPickerItems(choices: choices, days: days, selected: selected, pick: pick)
        } label: {
            Text(selected?.lastPathComponent ?? L("Session wählen …")).lineLimit(1).truncationMode(.middle)
        }
    }
}

/// Einträge von `SessionPicker`, auch für Kontextmenüs.
public struct SessionPickerItems: View {
    private let choices: [SessionChoice]
    private let days: Set<String>
    private let selected: URL?
    private let pick: (URL) -> Void

    public init(choices: [SessionChoice], days: Set<String>, selected: URL? = nil, pick: @escaping (URL) -> Void) {
        self.choices = choices
        self.days = days
        self.selected = selected
        self.pick = pick
    }

    public var body: some View {
        let groups = Self.groups(choices, days: days)
        if !groups.matching.isEmpty {
            Section("Vom selben Aufnahmetag") { items(groups.matching) }
        }
        if !groups.recent.isEmpty {
            Section("Zuletzt geöffnet") { items(groups.recent) }
        }
        if !groups.others.isEmpty {
            Menu("Weitere Sessions") { items(groups.others) }
        }
        Divider()
        Button("Andere Session wählen …") { choose() }
    }

    private func items(_ list: [SessionChoice]) -> some View {
        ForEach(list) { c in
            Button { pick(c.root) } label: {
                if c.root.standardizedFileURL == selected?.standardizedFileURL { Label(c.name, systemImage: "checkmark") } else { Text(c.name) }
            }
        }
    }

    private func choose() {
        let p = NSOpenPanel()
        p.canChooseDirectories = true
        p.canChooseFiles = false
        p.message = L("Ordner der Session, zu der die Aufnahmen kommen")
        p.directoryURL = (selected ?? choices.first?.root)?.deletingLastPathComponent()
        if p.runModal() == .OK, let u = p.url { pick(u) }
    }

    /// Jede Session nur einmal, in der ersten Gruppe, zu der sie passt.
    static func groups(_ all: [SessionChoice], days: Set<String>)
        -> (matching: [SessionChoice], recent: [SessionChoice], others: [SessionChoice]) {
        let matching = Array(all.matching(days).prefix(6))
        let rest = all.filter { c in !matching.contains { $0.id == c.id } }
        let recent = Array(rest.filter(\.isRecent).prefix(8))
        return (matching, recent, rest.filter { c in !recent.contains { $0.id == c.id } })
    }
}

/// Hinweis: Die Aufnahmen sind von einem anderen Tag als die gewählte Session, mit der passenden als Vorschlag.
public struct SessionDayHint: View {
    private let days: Set<String>
    private let own: Set<String>
    private let better: SessionChoice?
    private let pick: (URL) -> Void

    public init(days: Set<String>, own: Set<String>, better: SessionChoice?, pick: @escaping (URL) -> Void) {
        self.days = days
        self.own = own
        self.better = better
        self.pick = pick
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: DK.Space.xs) {
            Text("Die Aufnahmen sind vom \(SessionChoice.label(days)), die in dieser Session vom \(SessionChoice.label(own)).")
                .font(DK.Font.micro).foregroundStyle(DK.Feedback.warning)
                .fixedSize(horizontal: false, vertical: true)
            if let better {
                Button("Stattdessen „\(better.name)“") { pick(better.root) }
                    .controlSize(.small)
                    .help("Diese Session hat schon Aufnahmen vom selben Tag")
            }
        }
    }
}
