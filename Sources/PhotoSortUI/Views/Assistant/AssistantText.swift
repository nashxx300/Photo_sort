import Foundation
import PhotoSortCore

/// Namen, Fragen und Erklärungen der Schritte.
enum AssistantText {
    static func name(_ step: AssistantStep, calendar: Bool) -> String {
        switch step {
        case .format: L("Jahr & Format")
        case .photos: L("Fotos").capitalized
        case .range: L("Zeitraum")
        case .size: L("Umfang")
        case .themes: L("Themen")
        case .details: L("Feinheiten")
        case .result: L("Ergebnis")
        }
    }

    static func question(_ step: AssistantStep, calendar: Bool) -> String {
        switch step {
        case .format: L("Welches Jahr, welche Größe?")
        case .photos: calendar ? L("Wo liegen die fertigen Fotos?") : L("Wo liegen die Fotos?")
        case .range: L("Welche Tage gehören ins Buch?")
        case .size: calendar ? L("Wie viele Fotos je Monat?") : L("Wie viele Seiten hat das Buch?")
        case .themes: calendar ? L("Was soll im Kalender vorkommen?") : L("Was soll im Buch vorkommen?")
        case .details: L("Worauf soll Photo_sort achten?")
        case .result: L("Passt der Vorschlag?")
        }
    }

    static func explanation(_ step: AssistantStep, calendar: Bool) -> String {
        switch step {
        case .format: L("Gesucht werden Fotos aus diesem Jahr für den Kalender des nächsten. Die Größe entscheidet, ob ein Foto scharf genug gedruckt werden kann.")
        case .photos:
            calendar ? L("Wählen Sie die Ordner des Jahres, gern auch einen Überordner. Photo_sort sucht darin alle bearbeiteten Fotos.")
                : L("Wählen Sie alle Ordner mit Fotos für dieses Buch. Die Fotos bleiben, wo sie sind, und werden nicht verändert.")
        case .range: L("Normalerweise kommen alle Tage in Frage. Sie können den Zeitraum auch auf eine Reise oder ein Fest eingrenzen.")
        case .size:
            calendar ? L("Jeder Monat bekommt gleich viele Fotos, dazu kommt ein Titelbild. Vier je Monat ergeben eine lockere Seite.")
                : L("Aus Seitenzahl und Bildmenge ergibt sich, wie viele Fotos Photo_sort für das Buch heraussucht. Sie können das später jederzeit ändern.")
        case .themes: L("Ohne Vorgabe richtet sich die Mischung danach, was Sie fotografiert haben. Mit einem Regler legen Sie den Anteil eines Themas selbst fest.")
        case .details: L("Die Vorschläge passen für die meisten Bücher. Wenn Sie unsicher sind, gehen Sie einfach weiter.")
        case .result: L("Noch ist nichts gespeichert. Prüfen Sie den Namen, die Zahlen und die ausgewählten Fotos.")
        }
    }

    static func why(_ step: AssistantStep, calendar: Bool) -> String {
        switch step {
        case .format: L("Ein kleines Foto, das für das Internet ausgegeben wurde, wird auf einer großen Seite unscharf. Mit dem Format kann Photo_sort vor dem Druck davor warnen.")
        case .photos:
            calendar ? L("Als bearbeitet gilt eine fertige Datei im Ordner „Output“ oder ein Foto mit grünem Etikett. Liegen in einem Ordner nur fertige Fotos, sagen Sie das beim Ordner dazu.")
                : L("Kamera, Handy und Drohne dürfen in getrennten Ordnern liegen. Photo_sort legt nur Listen an und verschiebt oder löscht kein Original.")
        case .range: L("In einem Ordner liegen oft auch Fotos von davor oder danach. Fotos aus Nachrichten-Apps haben manchmal kein Aufnahmedatum; darum gibt es dafür einen eigenen Schalter.")
        case .size:
            calendar ? L("Photo_sort sucht je Monat die besten Fotos dieses Monats. Weitere gute Fotos liegen in den Stufen Nice und Additional bereit, falls Sie tauschen möchten.")
                : L("Photo_sort verteilt die Fotos auf vier Stufen: Must Have kommt ins Buch, Nice und Additional sind Nachschub zum Tauschen, Rest ist alles andere.")
        case .themes: L("Wer viele Vögel fotografiert hat, möchte vielleicht trotzdem vor allem Menschen sehen. Die Erkennung läuft nur auf diesem Mac.")
        case .details: L("Diese Regeln sorgen dafür, dass nicht zehn fast gleiche Fotos im Buch landen und kein Urlaubstag fehlt.")
        case .result: L("Der Vorschlag ist ein Anfang. Mit „Durchsehen“ entscheiden Sie danach Foto für Foto.")
        }
    }
}
