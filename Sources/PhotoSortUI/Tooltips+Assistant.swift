import Foundation
import PhotoSortCore

// Tooltip-Texte des Assistenten für Fotobuch und Jahreskalender.
extension Tip {
    enum Assistant {
        static let forNewProjects = L("Neue Fotobücher und Kalender Schritt für Schritt anlegen")
        static let edit = L("Die Einstellungen dieses Projekts Schritt für Schritt durchgehen")
        static let resume = L("Diesen Entwurf Schritt für Schritt fertigstellen; alle Eingaben bleiben")
        static let expert = L("Alle Einstellungen selbst vornehmen. Es geht nichts verloren; neue Projekte beginnen dann auch so")
        static let cancelNew = L("Dieses neue Projekt verwerfen und zur Projektwahl zurückkehren")
        static let cancelEdit = L("Änderungen verwerfen; das Projekt bleibt, wie es war")
        static let step = L("Zu diesem Schritt wechseln; Ihre Antworten bleiben")
        static let back = L("Zum vorigen Schritt")
        static let next = L("Zum nächsten Schritt (Eingabetaste)")
        static let create = L("Die vier Stufen speichern und das Projekt öffnen")
        static let update = L("Die Stufen des Projekts durch diesen Vorschlag ersetzen (⌘Z macht es rückgängig)")
        static let why = L("Erklärung zu dieser Frage auf- oder zuklappen")
        static let help = L("Hilfe zu diesem Schritt öffnen")
        static let more = L("Weitere Einstellungen zu den Ordnern auf- oder zuklappen")
        static let pages = L("Wie viele Seiten das Buch haben soll, in Zweierschritten")
        static let density = L("Wie viele Bilder im Schnitt auf eine Seite kommen")
        static let perMonth = L("Wie viele Fotos jeder Monat bekommt, dazu kommt ein Titelbild")
        static let allDays = L("Alle Aufnahmetage oder nur ein Teil davon")
        static let day = L("Erster Klick wählt einen Tag, der zweite spannt den Zeitraum bis dorthin auf")
        static let retry = L("Die Fotos noch einmal suchen und ansehen")
        static let dismissNext = L("Diesen Hinweis schließen")
    }
}
