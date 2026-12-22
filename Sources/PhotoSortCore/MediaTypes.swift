import Foundation

/// Unterstützte Bild- und Video-Dateiendungen für Sichten und Import.
public enum MediaTypes {
    public static let rawExtensions: Set<String> = ["nef", "nrw", "cr2", "cr3", "arw", "dng", "raf", "orf", "rw2", "pef"]
    public static let supportedExtensions = rawExtensions.union(["jpg", "jpeg", "tif", "tiff", "png", "heic"])
    public static let videoExtensions: Set<String> = ["mov", "mp4", "m4v"]
    public static let allMediaExtensions = supportedExtensions.union(videoExtensions)

    public static func isVideo(_ url: URL) -> Bool {
        videoExtensions.contains(url.pathExtension.lowercased())
    }
}

/// Fehler beim Lesen, Sichten oder Importieren von Medien.
public enum PhotoSortError: LocalizedError, CustomStringConvertible {
    /// Ohne dies zeigt `localizedDescription` nur „… PhotoSortError-Fehler 1“ statt des Textes.
    public var errorDescription: String? { description }

    case cannotLoad(URL)
    case message(String)

    public var description: String {
        switch self {
        case .cannotLoad(let u): return L("Kann \(u.lastPathComponent) nicht laden")
        case .message(let m): return m
        }
    }
}

/// Gemeinsamer Speicherort für Karten-Bewertungen, Import-Protokoll, Vorgaben und Zähler.
/// Standardmäßig derselbe Ordner wie Landscape Post, damit beide Apps denselben Stand teilen.
public enum PhotoSortStorage {
    public nonisolated(unsafe) static var supportDirectory: URL =
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Landscape Post", isDirectory: true)
}
