import CoreGraphics
import Foundation
import PhotoSortCore

/// Die letzten entwickelten RAW-Vollbilder, damit Hin- und Herschalten nicht neu entwickelt.
@MainActor
enum DevelopedImages {
    /// Lange Seite für das eingebettete JPEG in voller Größe.
    nonisolated static let jpegSize = 20000

    private static let cache: NSCache<NSURL, CGImage> = {
        let c = NSCache<NSURL, CGImage>()
        c.countLimit = 3
        return c
    }()

    nonisolated static func isRaw(_ url: URL) -> Bool {
        MediaTypes.rawExtensions.contains(url.pathExtension.lowercased())
    }

    static func forgetAll() { cache.removeAllObjects() }

    static func cached(_ url: URL) -> CGImage? { cache.object(forKey: url as NSURL) }

    static func load(_ url: URL, with developer: @Sendable (URL) async -> CGImage?) async -> CGImage? {
        if let hit = cached(url) { return hit }
        guard let raw = await developer(url) else { return nil }
        let image = await Task.detached(priority: .userInitiated) { DisplayImages.prepared(raw) }.value
        cache.setObject(image, forKey: url as NSURL)
        return image
    }
}
