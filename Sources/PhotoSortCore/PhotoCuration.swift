import Foundation

/// Gecachte Bildanalyse-Metriken für die automatische Vorauswahl (100 % lokal via Vision + Pixel-Analyse).
public struct PhotoAnalysisMetrics: Codable, Equatable, Sendable {
    /// Apple Vision Ästhetik-Wert im Bereich ca. -1.0 bis +1.0.
    public var aestheticScore: Float
    /// Von Vision als Utility/Ausschuss erkannt (Screenshot, Beleg, verdeckte Linse, Testbild).
    public var isUtility: Bool
    /// Normierte Schärfe (0.0 = sehr unscharf, 1.0 = sehr scharf).
    public var sharpness: Float
    /// Normierte Belichtungsqualität (0.0 = stark über-/unterbelichtet, 1.0 = ausgewogen).
    public var exposureQuality: Float
    /// Anzahl erkannter Gesichter.
    public var faceCount: Int
    /// Beste erkannte Gesichtsqualität (0.0 bis 1.0).
    public var faceQuality: Float
    /// Rohdaten des Vision-FeaturePrint-Vektors (Float32-Array für Mikrosekunden-Distanz via vDSP).
    public var featurePrintData: Data?
    /// Gecachtes Aufnahmedatum (spart bei Cache-Treffern das erneute Öffnen der RAW-Datei).
    public var cachedDate: Date?
    /// Gecachter Kameraname.
    public var cachedCamera: String?
    /// `true`, wenn `cachedDate` aus den EXIF-/TIFF-Daten stammt, `false` bei Datei-Erstelldatum.
    /// `nil` bei älteren Cache-Einträgen (wird beim nächsten Analyse-Lauf ergänzt).
    public var cachedDateIsEXIF: Bool?
    /// Lange Seite des analysierten Bildes. `nil` bei älteren Einträgen: Bei JPEG & Co. kann das eine
    /// 160-px-Vorschau gewesen sein, sie werden deshalb neu analysiert.
    public var analyzedPixels: Int?
    /// Erkanntes Hauptthema (`PhotoTheme.rawValue`). Als Text, damit ein Thema aus einer neueren Version den Cache nicht unlesbar macht.
    public var themeRaw: String?
    /// Stand der Themen-Erkennung, mit dem `themeRaw` entstand; passt er nicht mehr, wird nur das Thema neu bestimmt.
    public var themeVersion: Int?
    public var theme: PhotoTheme? { themeRaw.flatMap(PhotoTheme.init) }

    public init(
        aestheticScore: Float = 0,
        isUtility: Bool = false,
        sharpness: Float = 0.5,
        exposureQuality: Float = 0.7,
        faceCount: Int = 0,
        faceQuality: Float = 0,
        featurePrintData: Data? = nil,
        cachedDate: Date? = nil,
        cachedCamera: String? = nil,
        cachedDateIsEXIF: Bool? = nil,
        analyzedPixels: Int? = nil,
        theme: PhotoTheme? = nil,
        themeVersion: Int? = nil
    ) {
        self.aestheticScore = aestheticScore
        self.isUtility = isUtility
        self.sharpness = sharpness
        self.exposureQuality = exposureQuality
        self.faceCount = faceCount
        self.faceQuality = faceQuality
        self.featurePrintData = featurePrintData
        self.cachedDate = cachedDate
        self.cachedCamera = cachedCamera
        self.cachedDateIsEXIF = cachedDateIsEXIF
        self.analyzedPixels = analyzedPixels
        self.themeRaw = theme?.rawValue
        self.themeVersion = themeVersion
    }
}

/// Vollständiger Datensatz eines Fotos für die Vorauswahl-Verteilung.
public struct PhotoCurationRecord: Sendable {
    /// Änderbar, weil Fotos nach der Analyse umbenannt oder verschoben werden können.
    public var url: URL
    public let date: Date?
    public let camera: String?
    public let isRAW: Bool
    public let userStars: Int
    public let metrics: PhotoAnalysisMetrics
    /// `true`, wenn `date` das echte Aufnahmedatum aus EXIF ist (nicht das Datei-Erstelldatum).
    public let hasEXIFDate: Bool
    /// Von Hand gewähltes Thema; geht der Erkennung vor.
    public var themeOverride: PhotoTheme?
    /// Hauptthema für die Verteilung.
    public var theme: PhotoTheme { themeOverride ?? metrics.theme ?? .other }

    /// Handyfoto (iPhone, Pixel, Galaxy …) – alle Handys werden gleich behandelt, unabhängig vom Gerät.
    public var isPhone: Bool {
        if isRAW { return false }
        let cam = (camera ?? "").lowercased()
        let phoneMarkers = ["iphone", "pixel", "galaxy", "sm-", "huawei", "xiaomi", "oneplus", "redmi", "oppo", "motorola", "nokia"]
        if phoneMarkers.contains(where: { cam.contains($0) }) { return true }
        // HEIC ohne Kameramodell stammt praktisch immer vom Handy
        return cam.isEmpty && ["heic", "heif"].contains(url.pathExtension.lowercased())
    }

    public init(
        url: URL,
        date: Date?,
        camera: String?,
        isRAW: Bool,
        userStars: Int,
        metrics: PhotoAnalysisMetrics,
        hasEXIFDate: Bool = true,
        themeOverride: PhotoTheme? = nil
    ) {
        self.url = url
        self.date = date
        self.hasEXIFDate = hasEXIFDate && date != nil
        self.camera = camera
        self.isRAW = isRAW
        self.userStars = userStars
        self.metrics = metrics
        self.themeOverride = themeOverride
    }
}

/// Einstellungen des Vorauswahl- & Fotobuch-Assistenten.
public struct CurationOptions: Codable, Equatable, Sendable {
    public var mustHaveCount: Int = 80
    public var niceCount: Int = 150
    public var additionalCount: Int = 250
    public var balanceByDay: Bool = true
    public var clusterSimilarMotifs: Bool = true
    public var respectRatings: Bool = true
    public var preferFaces: Bool = true
    public var utilityToRest: Bool = true
    public var preferRAWOverJPEG: Bool = true
    public var includeSubfolders: Bool = true
    public var excludeVideos: Bool = true
    /// Maximale FeaturePrint-Distanz für „gleiches Motiv“ (niedriger = strenger).
    /// Kalibriert an echten Kamera-Serien (Vision FeaturePrint Rev. 2, normierte 768-D-Vektoren):
    /// Serienbilder liegen bei ~0,2–0,7, zufällige Bildpaare bei ~0,85–1,1.
    /// Bei kurzen Abständen zwischen den Aufnahmen wird die Schwelle automatisch großzügiger (siehe `motifThreshold`).
    public var motifDistanceThreshold: Float = 0.55
    /// Zeitfenster (Sekunden), innerhalb dessen ähnliche Motive als eine Serie gebündelt werden.
    public var motifTimeWindow: TimeInterval = 600
    /// Vielfalt in Must Have / Nice: Zwei Fotos innerhalb von `motifDiversityWindow` Sekunden,
    /// deren Distanz unter diesem Wert liegt, gelten als „zu ähnlich“ für dieselbe Stufe.
    public var motifDiversityDistance: Float = 0.75
    public var motifDiversityWindow: TimeInterval = 900
    /// Handy-Anteil je Stufe (0…1). `nil` = automatisch nach dem Anteil der Handy-Motive.
    public var phoneShareOverride: Double?
    /// Feste Anteile je Thema an jeder Stufe; leer = alles automatisch, Verteilung wie ohne Themen.
    public var themeShares = ThemeShares()

    /// Maximaler Abstand (Sekunden) zwischen zwei Aufnahmen derselben Fokus-/Belichtungsreihe (2★/4★).
    public var bracketSeriesWindow: TimeInterval = 30

    /// Sterne-Schema: 2★ und 4★ markieren Fotos einer Fokus- oder Belichtungsreihe.
    public static func isBracketRating(_ stars: Int) -> Bool { stars == 2 || stars == 4 }
    /// Sterne-Schema: 1★ (und Ablehnen) = Ausschuss.
    public static func isRejectRating(_ stars: Int) -> Bool { stars < 0 || stars == 1 }

    /// Schwelle für „gleiches Motiv“ abhängig vom zeitlichen Abstand zweier Aufnahmen:
    /// Serienbilder (Sekunden auseinander) dürfen sich stärker unterscheiden (Schwenk, Zoom, Fahrt).
    public func motifThreshold(secondsApart dt: TimeInterval?) -> Float {
        guard let dt else { return motifDistanceThreshold }
        if dt <= 20 { return motifDistanceThreshold + 0.30 }
        if dt <= 90 { return motifDistanceThreshold + 0.18 }
        return motifDistanceThreshold
    }

    /// Nur Fotos berücksichtigen, deren EXIF-Aufnahmedatum im Zeitraum liegt.
    public var limitToDateRange: Bool = false
    /// Erster Tag des Zeitraums (inklusive, ab 00:00 Uhr).
    public var dateRangeStart: Date?
    /// Letzter Tag des Zeitraums (inklusive, bis 23:59:59 Uhr).
    public var dateRangeEnd: Date?
    /// Fotos ohne EXIF-Aufnahmedatum (z. B. Screenshots, Messenger-Bilder) trotz Zeitraum behalten.
    public var keepPhotosWithoutEXIFDate: Bool = true

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case mustHaveCount, niceCount, additionalCount, balanceByDay, clusterSimilarMotifs, respectRatings
        case preferFaces, utilityToRest, preferRAWOverJPEG, includeSubfolders, excludeVideos
        case motifDistanceThreshold, motifTimeWindow
        case limitToDateRange, dateRangeStart, dateRangeEnd, keepPhotosWithoutEXIFDate
        case phoneShareOverride, themeShares
    }

    /// Tolerantes Dekodieren: fehlende Felder (ältere gespeicherte Projekte) behalten ihren Standardwert.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = CurationOptions()
        mustHaveCount = try c.decodeIfPresent(Int.self, forKey: .mustHaveCount) ?? d.mustHaveCount
        niceCount = try c.decodeIfPresent(Int.self, forKey: .niceCount) ?? d.niceCount
        additionalCount = try c.decodeIfPresent(Int.self, forKey: .additionalCount) ?? d.additionalCount
        balanceByDay = try c.decodeIfPresent(Bool.self, forKey: .balanceByDay) ?? d.balanceByDay
        clusterSimilarMotifs = try c.decodeIfPresent(Bool.self, forKey: .clusterSimilarMotifs) ?? d.clusterSimilarMotifs
        respectRatings = try c.decodeIfPresent(Bool.self, forKey: .respectRatings) ?? d.respectRatings
        preferFaces = try c.decodeIfPresent(Bool.self, forKey: .preferFaces) ?? d.preferFaces
        utilityToRest = try c.decodeIfPresent(Bool.self, forKey: .utilityToRest) ?? d.utilityToRest
        preferRAWOverJPEG = try c.decodeIfPresent(Bool.self, forKey: .preferRAWOverJPEG) ?? d.preferRAWOverJPEG
        includeSubfolders = try c.decodeIfPresent(Bool.self, forKey: .includeSubfolders) ?? d.includeSubfolders
        excludeVideos = try c.decodeIfPresent(Bool.self, forKey: .excludeVideos) ?? d.excludeVideos
        // Ähnlichkeits-Schwellen sind interne, kalibrierte Werte – immer die aktuellen Standardwerte verwenden.
        motifDistanceThreshold = d.motifDistanceThreshold
        motifTimeWindow = d.motifTimeWindow
        limitToDateRange = try c.decodeIfPresent(Bool.self, forKey: .limitToDateRange) ?? d.limitToDateRange
        dateRangeStart = try c.decodeIfPresent(Date.self, forKey: .dateRangeStart)
        dateRangeEnd = try c.decodeIfPresent(Date.self, forKey: .dateRangeEnd)
        keepPhotosWithoutEXIFDate = try c.decodeIfPresent(Bool.self, forKey: .keepPhotosWithoutEXIFDate) ?? d.keepPhotosWithoutEXIFDate
        phoneShareOverride = try c.decodeIfPresent(Double.self, forKey: .phoneShareOverride)
        themeShares = try c.decodeIfPresent(ThemeShares.self, forKey: .themeShares) ?? d.themeShares
    }

    /// Prüft, ob ein Foto den Zeitraum-Filter passiert.
    public func passesDateRange(_ rec: PhotoCurationRecord, calendar: Calendar = .current) -> Bool {
        guard limitToDateRange else { return true }
        guard rec.hasEXIFDate, let date = rec.date else { return keepPhotosWithoutEXIFDate }
        if let start = dateRangeStart, date < calendar.startOfDay(for: start) { return false }
        if let end = dateRangeEnd,
           let endExclusive = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: end)),
           date >= endExclusive {
            return false
        }
        return true
    }
}

/// Tages-Zusammenfassung einer berechneten Vorauswahl.
public struct CurationDayBreakdown: Identifiable, Equatable, Sendable {
    public let dayKey: String
    public let title: String
    public let total: Int
    public let mustHave: Int
    public let nice: Int
    public let additional: Int
    public let rest: Int
    public var id: String { dayKey }
}

/// Ergebnis der automatischen Aufteilung in die 4 Sammlungs-Stufen.
public struct CurationResult: Sendable {
    public let tiers: [CurationTier: [URL]]
    public let dayBreakdowns: [CurationDayBreakdown]
    public let clustersByURL: [URL: [URL]]
    public let totalAnalyzed: Int
    public let utilityCount: Int
    public let clusterCount: Int
    /// Fotos, die wegen des Zeitraum-Filters in keiner Stufe landen.
    public var excludedByDateCount: Int = 0
    /// Anteil der Motive, deren bestes Bild ein Handyfoto ist (Grundlage des automatischen Handy-Anteils).
    public var automaticPhoneShare: Double = 0
    /// Tatsächlich verwendeter Handy-Anteil (automatisch oder manuell).
    public var appliedPhoneShare: Double = 0
    /// Berücksichtigte Handyfotos insgesamt (im Zeitraum).
    public var phonePhotoCount: Int = 0
    /// Handyfotos je Stufe.
    public var phoneCountsByTier: [CurationTier: Int] = [:]
    /// Berücksichtigte Fotos (analysiert minus Zeitraum-Ausschluss).
    public var totalIncluded: Int { totalAnalyzed - excludedByDateCount }

    public func urls(for tier: CurationTier) -> [URL] {
        tiers[tier] ?? []
    }
}
