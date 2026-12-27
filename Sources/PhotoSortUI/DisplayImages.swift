import AppKit

/// Rechnet Bilder beim Laden in die Farben des Bildschirms um. Passt der Farbraum nicht (Vorschauen in Adobe RGB, sRGB),
/// holt macOS das sonst beim Anzeigen auf dem Hauptthread nach: 10–25 ms je Bildschirm-Vorschau, über 100 ms je Vollbild.
enum DisplayImages {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var current: CGColorSpace?
    @MainActor private static var observers: [NSObjectProtocol] = []

    /// `nil`, bis `follow()` aufgerufen wurde (Tests, kein Bildschirm): Dann bleiben die Bilder, wie sie sind.
    static var space: CGColorSpace? { lock.withLock { current } }

    /// Ab jetzt gilt der Bildschirm, auf dem die App liegt.
    @MainActor static func follow() {
        guard observers.isEmpty else { return }
        update()
        for name in [NSWindow.didChangeScreenNotification, NSWindow.didChangeScreenProfileNotification,
                     NSWindow.didBecomeMainNotification, NSApplication.didChangeScreenParametersNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { update() }
            })
        }
    }

    @MainActor private static func update() {
        let screen = NSApp?.mainWindow?.screen ?? NSScreen.main
        guard let new = screen?.colorSpace?.cgColorSpace, new.model == .rgb else { return }
        let old = lock.withLock { () -> CGColorSpace? in
            let old = current
            current = new
            return old
        }
        // Für den alten Bildschirm umgerechnet: Auf einem mit größerem Farbumfang fehlten Farben.
        if let old, old != new { ThumbnailCache.shared.forgetAll() }
    }

    /// Fassung, die ohne weitere Umrechnung angezeigt werden kann; sonst das Bild selbst. Nicht auf dem Hauptthread.
    /// Mehr als 8 Bit je Kanal bleiben unangetastet.
    static func prepared(_ image: CGImage, for space: CGColorSpace? = DisplayImages.space) -> CGImage {
        guard let space, image.bitsPerComponent == 8, let own = image.colorSpace, own != space else { return image }
        let opaque = [.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo)
        let alpha: CGImageAlphaInfo = opaque ? .noneSkipFirst : .premultipliedFirst
        guard let c = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                                space: space, bitmapInfo: alpha.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return image }
        c.setBlendMode(.copy)
        c.interpolationQuality = .none
        c.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return c.makeImage() ?? image
    }
}
