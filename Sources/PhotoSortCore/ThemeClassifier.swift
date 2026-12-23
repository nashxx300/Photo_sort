import CoreGraphics
import Foundation
import Vision

/// Bestimmt das Hauptthema eines Fotos mit der Bildklassifikation von Vision, nur auf dem Mac.
public enum ThemeClassifier {
    /// Bei jeder Änderung an Kategorien oder Verfahren erhöhen: Zwischengespeicherte Themen werden dann neu bestimmt.
    public static let version = 1

    /// Kennungen von `VNClassifyImageRequest` je Thema. Sehr allgemeine wie `structure`, `plant` oder `outdoor` fehlen
    /// bewusst, sie zögen fast jedes Foto an sich.
    static let identifiers: [PhotoTheme: [String]] = [
        .birds: ["bird", "sparrow", "heron", "gull", "eagle", "owl", "swan", "stork", "pelican", "penguin",
                 "parrot", "woodpecker", "hummingbird", "raptor", "pigeon", "raven", "vulture", "peacock", "toucan",
                 "ostrich", "flamingo", "peregrine", "dove", "poultry", "sandpiper", "cockatoo", "parakeet", "puffin"],
        .insects: ["insect", "arthropods", "arachnid", "bee", "butterfly", "dragonfly", "moth", "ant", "ladybug",
                   "caterpillar", "spider", "scarab", "scorpion", "centipede"],
        .animals: ["animal", "mammal", "reptile", "fish", "frog", "lizard", "snake", "turtle", "snail", "cat", "dog",
                   "horse", "deer", "squirrel", "sheep", "cow", "goat"],
        .people: ["people", "adult", "child", "baby", "teen"],
        .plants: ["flower", "blossom", "mushroom", "bouquet", "rose", "lily", "tulip", "orchid", "carnation", "daisy",
                  "sunflower", "dandelion", "dahlia", "daffodil", "chrysanthemum", "cornflower"],
        .landscape: ["mountain", "hill", "lake", "ocean", "beach", "shore", "sunset_sunrise", "waterfall", "forest",
                     "desert", "canyon", "cliff", "glacier", "land", "water_body", "cloudy", "blue_sky", "river",
                     "night_sky", "aurora", "moon", "celestial_body", "lightning"],
        .city: ["building", "skyscraper", "cityscape", "house_single", "bridge", "castle", "dome", "tower",
                "clock_tower", "belltower", "arch", "monument", "ruins", "street", "storefront", "apartment"],
    ]

    /// Diese Themen schlagen schon bei sehr geringer Sicherheit an, z. B. „Menschen“ bei Nachthimmel.
    private static let minimumConfidence: [PhotoTheme: Float] = [.people: 0.3, .animals: 0.1]

    /// Häuser erkennt Vision selten als `building`, sondern als `structure` mit solchen Teilen.
    static let buildingParts = ["window", "portal", "roof", "domicile", "door", "brick", "stairs", "sidewalk"]
    private static let nature = ["mountain", "hill", "lake", "ocean", "beach", "shore", "sunset_sunrise", "waterfall", "forest",
                                 "desert", "canyon", "cliff", "glacier", "land", "night_sky"]

    /// Das erste Thema nach dem Vorrang von `PhotoTheme.allCases`, zu dem eine Kennung erkannt wurde. Bestimmen Gebäude das
    /// Bild, geht „Stadt“ der Landschaft vor; Himmel ist auch über Häusern zu sehen.
    static func theme(of labels: Set<String>, showsBuildings: Bool = false) -> PhotoTheme {
        let first = PhotoTheme.allCases.first { identifiers[$0]?.contains(where: labels.contains) == true } ?? .other
        return showsBuildings && (first == .landscape || first == .other) ? .city : first
    }

    /// Bestimmen Gebäude das Bild? `confidences` stammen aus dem ganzen Bild, `labels` sind die sicher erkannten Kennungen daraus.
    static func showsBuildings(labels: Set<String>, confidences: [String: Float]) -> Bool {
        func highest(_ ids: [String]) -> Float { ids.map { confidences[$0] ?? 0 }.max() ?? 0 }
        let structure = confidences["structure"] ?? 0, land = highest(nature), city = identifiers[.city] ?? []
        if city.contains(where: labels.contains), structure >= land { return true }
        return structure >= 0.4 && structure > land && highest(city + buildingParts) >= 0.2
    }

    /// Klassifiziert das ganze Bild und die auffälligsten Ausschnitte; kleine Tiere gehen im Gesamtbild sonst unter.
    public static func theme(of cg: CGImage) -> PhotoTheme {
        let full = VNClassifyImageRequest()
        let objects = VNGenerateObjectnessBasedSaliencyImageRequest()
        let attention = VNGenerateAttentionBasedSaliencyImageRequest()
        try? VNImageRequestHandler(cgImage: cg, options: [:]).perform([full, objects, attention])
        var found = labels(full)
        let buildings = showsBuildings(labels: found, confidences: Dictionary(
            (full.results ?? []).map { ($0.identifier, $0.confidence) }, uniquingKeysWith: { a, _ in a }))

        let bounds = CGRect(x: 0, y: 0, width: cg.width, height: cg.height)
        for saliency in [objects.results?.first, attention.results?.first] {
            for box in (saliency?.salientObjects ?? []).prefix(2).map(\.boundingBox) where box.width * box.height < 0.6 {
                // Vision zählt von unten, `cropping` von oben.
                let midX = box.midX * bounds.width, midY = (1 - box.midY) * bounds.height
                let side = max(box.width * bounds.width, box.height * bounds.height, 160) * 1.25
                let square = CGRect(x: midX - side / 2, y: midY - side / 2, width: side, height: side)
                guard let crop = cg.cropping(to: square.intersection(bounds)) else { continue }
                let request = VNClassifyImageRequest()
                try? VNImageRequestHandler(cgImage: crop, options: [:]).perform([request])
                found.formUnion(labels(request))
            }
        }
        return theme(of: found, showsBuildings: buildings)
    }

    private static let minimumByIdentifier = Dictionary(uniqueKeysWithValues: minimumConfidence.flatMap { theme, minimum in
        (identifiers[theme] ?? []).map { ($0, minimum) }
    })

    /// Nicht unter 0,8: Bei 0,7 gelten `animal`, `mammal` und `dog` schon mit einer Sicherheit nahe null.
    private static func labels(_ request: VNClassifyImageRequest) -> Set<String> {
        Set((request.results ?? []).filter {
            $0.hasMinimumRecall(0.01, forPrecision: 0.8) && $0.confidence >= (minimumByIdentifier[$0.identifier] ?? 0)
        }.map(\.identifier))
    }
}
