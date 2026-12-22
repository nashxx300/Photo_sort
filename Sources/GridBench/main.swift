import AppKit
import SwiftUI
import os
import PhotoSortUI

// GridBench – Messung E3 (LazyVGrid vs. NSCollectionView).
// Aufruf: swift run -c release GridBench [--grid lazy|collection] [--count 4000] [--width 160]
//                                      [--passes 3] [--speed 4000] [--folder /Pfad/zu/Fotos]
// Ausgabe: Frame-Statistik als Text auf stdout; Signposts im Subsystem „PhotoSort.GridBench“ (Instruments).

struct Options {
    var grid: ThumbGridKind = .lazyVGrid
    var count = 4000
    var width: CGFloat = 160
    var passes = 2
    var speed: CGFloat = 8000       // pt/s
    var folder: String?

    init(_ args: [String]) {
        var i = 1
        func next() -> String? { i += 1; return i < args.count ? args[i] : nil }
        while i < args.count {
            switch args[i] {
            case "--grid": grid = next() == "collection" ? .collectionView : .lazyVGrid
            case "--count": count = Int(next() ?? "") ?? count
            case "--width": width = CGFloat(Double(next() ?? "") ?? Double(width))
            case "--passes": passes = Int(next() ?? "") ?? passes
            case "--speed": speed = CGFloat(Double(next() ?? "") ?? Double(speed))
            case "--folder": folder = next()
            default: break
            }
            i += 1
        }
    }
}

let signposter = OSSignposter(subsystem: "PhotoSort.GridBench", category: "scroll")

/// Erzeugt ein buntes Bild mit Muster (Pool, damit die Erzeugung nicht mitgemessen wird).
func makeImage(_ n: Int) -> CGImage {
    let w = 400, h = 300
    let cs = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let hue = Double(n % 64) / 64
    ctx.setFillColor(NSColor(hue: hue, saturation: 0.5, brightness: 0.7, alpha: 1).cgColor)
    ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
    ctx.setFillColor(NSColor(hue: fmod(hue + 0.3, 1), saturation: 0.6, brightness: 0.9, alpha: 1).cgColor)
    for k in 0..<6 { ctx.fillEllipse(in: CGRect(x: 30 + k * 50, y: 40 + (n * 7 + k * 31) % 160, width: 70, height: 70)) }
    return ctx.makeImage()!
}

@MainActor
final class Bench: NSObject {
    let opt: Options
    let models: [ThumbCellModel]
    let ids: [ThumbID]
    var byID: [ThumbID: ThumbCellModel] = [:]
    let driver = ThumbGridScrollDriver()
    var window: NSWindow!
    var link: CADisplayLink?
    var last: CFTimeInterval = 0
    var deltas: [Double] = []
    var offset: CGFloat = 0
    var dir: CGFloat = 1
    var passesDone = 0
    var interval: OSSignpostIntervalState?
    var startWall: Date = .now
    var warmup = 0
    var lastTickWall = Date.now

    init(_ opt: Options, models: [ThumbCellModel]) {
        self.opt = opt
        self.models = models
        self.ids = models.map(\.id)
        super.init()
        for m in models { byID[m.id] = m }
    }

    func start() {
        print("GridBench: start()")
        var cfg = ThumbGridConfig(ids: ids, model: { [byID] in byID[$0] ?? ThumbCellModel(id: $0, title: $0) }, cellWidth: opt.width)
        cfg.scroll = driver
        cfg.selection = Set(ids.enumerated().filter { $0.offset % 37 == 0 }.map(\.element))
        cfg.focus = ids.first
        let root = ThumbGrid(config: cfg, kind: opt.grid)
            .frame(minWidth: 1200, minHeight: 800)
            .background(DK.Surface.panel)
            .preferredColorScheme(.dark)
        window = NSWindow(contentRect: NSRect(x: 80, y: 80, width: 1400, height: 900),
                          styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.title = "GridBench – \(opt.grid.rawValue) – \(opt.count) Zellen @ \(Int(opt.width)) pt"
        window.contentView = NSHostingView(rootView: root)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        // Kurze Anlaufzeit (Layout, erste Bilder), dann Messung.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { self.beginMeasuring() }
    }

    func beginMeasuring() {
        print("GridBench: beginMeasuring")
        guard let view = window.contentView else { return }
        let l = view.displayLink(target: self, selector: #selector(tick(_:)))
        l.add(to: .main, forMode: .common)
        link = l
        // Wachhund: Steht der Display-Link (Fenster verdeckt, Display schläft, kein Window-Server), nicht ewig hängen.
        lastTickWall = .now
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.link != nil else { return }
                if Date.now.timeIntervalSince(self.lastTickWall) > 8 {
                    print("GridBench: ABBRUCH – seit 8 s keine Frames (Fenster verdeckt oder Display aus?). Teilergebnis:")
                    self.link?.invalidate(); self.link = nil
                    self.report(); exit(2)
                }
            }
        }
        interval = signposter.beginInterval("Scroll")
        startWall = .now
        print("GridBench: Start – Inhalt \(Int(driver.contentHeight)) pt, Sichtfenster \(Int(driver.viewportHeight)) pt, Display \(NSScreen.main?.maximumFramesPerSecond ?? 0) Hz (\(NSScreen.main?.localizedName ?? "?"))")
    }

    @objc func tick(_ l: CADisplayLink) {
        let now = l.timestamp
        lastTickWall = .now
        let dt = last == 0 ? 0 : (now - last)
        last = now
        warmup += 1
        if warmup > 5, dt > 0 {
            deltas.append(dt * 1000)
            if dt > 0.016 { signposter.emitEvent("Haenger", "\(dt * 1000, format: .fixed(precision: 1)) ms") }
        }
        // Hin- und Herscrollen mit konstanter Geschwindigkeit; `targetTimestamp - timestamp` = Soll-Intervall.
        let step = opt.speed * CGFloat(l.targetTimestamp - l.timestamp)
        offset += dir * step
        let maxOff = driver.maxOffset
        if offset >= maxOff { offset = maxOff; dir = -1; passesDone += 1 }
        else if offset <= 0, dir < 0 { offset = 0; dir = 1; passesDone += 1 }
        driver.scrollTo(offset)
        if passesDone >= opt.passes * 2 { finish() }
    }

    func finish() {
        link?.invalidate(); link = nil
        if let interval { signposter.endInterval("Scroll", interval) }
        report()
        NSApp.terminate(nil)
    }

    func report() {
        let n = deltas.count
        guard n > 0 else { print("GridBench: keine Frames gemessen"); return }
        let sorted = deltas.sorted()
        func pct(_ p: Double) -> Double { sorted[min(n - 1, Int(Double(n) * p))] }
        let mean = deltas.reduce(0, +) / Double(n)
        let targetMs = 1000.0 / Double(NSScreen.main?.maximumFramesPerSecond ?? 60)
        let h16 = deltas.filter { $0 > 16.0 }.count
        let h20 = deltas.filter { $0 > 20.0 }.count
        let h34 = deltas.filter { $0 > 33.4 }.count
        let h50 = deltas.filter { $0 > 50.0 }.count
        func f(_ x: Double) -> String { String(format: "%.1f", x) }
        print("""
        ===== GridBench-Ergebnis =====
        Raster:            \(opt.grid.rawValue)
        Zellen / Breite:   \(opt.count) @ \(Int(opt.width)) pt\(opt.folder.map { " (echte Fotos: \($0))" } ?? " (synthetisch)")
        Scrollgeschw.:     \(Int(opt.speed)) pt/s, \(opt.passes) Hin- und Rückläufe
        Dauer:             \(f(Date.now.timeIntervalSince(startWall))) s, \(n) Frames
        Frame-Zeit:        Mittel \(f(mean)) ms, p50 \(f(pct(0.5))), p95 \(f(pct(0.95))), p99 \(f(pct(0.99))), max \(f(sorted[n - 1])) ms
        Effektive Rate:    \(f(1000 / mean)) fps
        Hänger > 16 ms:    \(h16)  (\(f(Double(h16) / Double(n) * 100)) %)
        Hänger > 20 ms:    \(h20)
        Hänger > 33 ms:    \(h34)
        Hänger > 50 ms:    \(h50)
        Soll-Intervall:    \(f(targetMs)) ms; relative Hänger (> 1,5 × Soll): \(deltas.filter { $0 > targetMs * 1.5 }.count)
        Hinweis: Auf 120-Hz-Displays ist jeder Frame > 16 ms mindestens ein ausgelassener Frame.
        ==============================
        """)
    }
}

// MARK: - Start

setvbuf(stdout, nil, _IOLBF, 0)
let options = Options(CommandLine.arguments)
let app = NSApplication.shared
app.setActivationPolicy(.regular)

@MainActor func run() async {
    var models: [ThumbCellModel] = []
    if let folder = options.folder {
        // Dateizugriff nie auf dem Main-Thread.
        let urls: [URL] = await Task.detached {
            let dir = URL(filePath: folder, directoryHint: .isDirectory)
            let all = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
            return all.filter { ["jpg", "jpeg", "heic", "png", "nef", "cr2", "cr3", "arw", "dng", "raf"].contains($0.pathExtension.lowercased()) }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
        }.value
        guard !urls.isEmpty else { print("GridBench: keine Bilder in \(folder)"); exit(1) }
        // Auf die gewünschte Zellzahl auffüllen (Wiederholung mit eigener ID).
        for i in 0..<options.count {
            let u = urls[i % urls.count]
            models.append(ThumbCellModel(id: "\(i)", title: u.lastPathComponent, image: .file(u, pixels: PhotoSortSizing.pixels(options.width)),
                                         rating: i % 6))
        }
    } else {
        let pool = (0..<64).map(makeImage)
        let labels = [nil, "Rot", "Gelb", "Grün", "Blau", "Lila"]
        let tiers: [CurationTier?] = [nil, .mustHave, .nice, .additional, .rest]
        for i in 0..<options.count {
            models.append(ThumbCellModel(id: "\(i)", title: String(format: "DSC_%04d", i), image: .image(pool[i % pool.count]),
                                         rating: i % 11 == 0 ? -1 : i % 6, label: labels[i % labels.count],
                                         tier: tiers[i % tiers.count], source: i % 5 == 0 ? "Handy" : nil,
                                         flags: i % 13 == 0 ? [.developed] : [], stackCount: i % 29 == 0 ? 5 : 1))
        }
    }
    print("GridBench: \(models.count) Zellen bereit, öffne Fenster")
    let bench = Bench(options, models: models)
    benchRef = bench
    bench.start()
}

import PhotoSortCore

@MainActor var benchRef: Bench?

final class Delegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ n: Notification) { Task { @MainActor in await run() } }
}
let delegate = Delegate()
app.delegate = delegate
app.run()
