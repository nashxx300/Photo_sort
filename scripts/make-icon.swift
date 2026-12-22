// Zeichnet das App-Icon von Photo_sort als 1024×1024-PNG.
// Aufruf: swift scripts/make-icon.swift <ziel.png>
import AppKit
import CoreGraphics

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"
let S: CGFloat = 1024
let cs = CGColorSpace(name: CGColorSpace.displayP3)!
let ctx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
func gradient(_ stops: [(CGFloat, UInt32)]) -> CGGradient {
    CGGradient(colorsSpace: cs, colors: stops.map { rgb($0.1) } as CFArray, locations: stops.map { $0.0 })!
}
func squircle(_ r: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

// --- Grundfläche (macOS-Raster: 824 pt Körper, 100 pt Rand) ---
let body = CGRect(x: 100, y: 100, width: 824, height: 824)
let bodyPath = squircle(body, 185)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0x000000, 0.45))
ctx.addPath(bodyPath); ctx.setFillColor(rgb(0x1B1B1C)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState()
ctx.addPath(bodyPath); ctx.clip()
ctx.drawLinearGradient(gradient([(0, 0x3A3A3F), (1, 0x141415)]),
                       start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
// leichter Glanz oben
ctx.drawRadialGradient(CGGradient(colorsSpace: cs, colors: [rgb(0xFFFFFF, 0.10), rgb(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!,
                       startCenter: CGPoint(x: 512, y: 980), startRadius: 0,
                       endCenter: CGPoint(x: 512, y: 980), endRadius: 620, options: [])
ctx.restoreGState()
// feine Kante
ctx.addPath(squircle(body.insetBy(dx: 1.5, dy: 1.5), 184)); ctx.setStrokeColor(rgb(0xFFFFFF, 0.10)); ctx.setLineWidth(3); ctx.strokePath()

// --- Fotokarten ---
let card = CGSize(width: 430, height: 330)   // Querformat-Abzug
let border: CGFloat = 20
func photo(in r: CGRect, dim: CGFloat) {
    // Strand-Motiv: Himmel, Meer, Sand (wie in den Entwürfen)
    let sky = gradient([(0, 0xC7DBE6), (1, 0x86B2D2)])
    let sea = gradient([(0, 0x7FC6C6), (1, 0x2A6683)])
    let sand = gradient([(0, 0xCDAE80), (1, 0xE3CFA8)])
    let horizon = r.minY + r.height * 0.52, shore = r.minY + r.height * 0.30
    ctx.saveGState(); ctx.clip(to: CGRect(x: r.minX, y: horizon, width: r.width, height: r.maxY - horizon))
    ctx.drawLinearGradient(sky, start: CGPoint(x: 0, y: horizon), end: CGPoint(x: 0, y: r.maxY), options: []); ctx.restoreGState()
    ctx.saveGState(); ctx.clip(to: CGRect(x: r.minX, y: shore, width: r.width, height: horizon - shore))
    ctx.drawLinearGradient(sea, start: CGPoint(x: 0, y: shore), end: CGPoint(x: 0, y: horizon), options: []); ctx.restoreGState()
    ctx.saveGState(); ctx.clip(to: CGRect(x: r.minX, y: r.minY, width: r.width, height: shore - r.minY))
    ctx.drawLinearGradient(sand, start: CGPoint(x: 0, y: r.minY), end: CGPoint(x: 0, y: shore), options: []); ctx.restoreGState()
    // Sonne
    ctx.setFillColor(rgb(0xFFF4D6, 0.95))
    ctx.fillEllipse(in: CGRect(x: r.maxX - r.width * 0.30, y: horizon + r.height * 0.16, width: r.width * 0.11, height: r.width * 0.11))
    if dim > 0 { ctx.setFillColor(rgb(0x000000, dim)); ctx.fill(r) }
}
func drawCard(center: CGPoint, angle: CGFloat, dim: CGFloat) {
    ctx.saveGState()
    ctx.translateBy(x: center.x, y: center.y); ctx.rotate(by: angle * .pi / 180)
    let r = CGRect(x: -card.width / 2, y: -card.height / 2, width: card.width, height: card.height)
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 30, color: rgb(0x000000, 0.55))
    ctx.addPath(squircle(r, 14)); ctx.setFillColor(rgb(0xF2F2F2)); ctx.fillPath()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    let inner = r.insetBy(dx: border, dy: border)
    ctx.saveGState(); ctx.addPath(squircle(inner, 4)); ctx.clip(); photo(in: inner, dim: dim); ctx.restoreGState()
    if dim > 0 { ctx.addPath(squircle(r, 14)); ctx.setFillColor(rgb(0x000000, dim * 0.6)); ctx.fillPath() }
    ctx.restoreGState()
}
drawCard(center: CGPoint(x: 470, y: 590), angle: 14, dim: 0.38)
drawCard(center: CGPoint(x: 548, y: 540), angle: -9, dim: 0.18)
drawCard(center: CGPoint(x: 512, y: 450), angle: 2, dim: 0)

// --- Must-Have-Abzeichen ◆ (Gold) ---
let badgeC = CGPoint(x: 712, y: 318), badgeR: CGFloat = 92
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 22, color: rgb(0x000000, 0.5))
ctx.setFillColor(rgb(0x1B1B1C)); ctx.fillEllipse(in: CGRect(x: badgeC.x - badgeR, y: badgeC.y - badgeR, width: badgeR * 2, height: badgeR * 2))
ctx.restoreGState()
ctx.saveGState()
ctx.addEllipse(in: CGRect(x: badgeC.x - badgeR + 10, y: badgeC.y - badgeR + 10, width: badgeR * 2 - 20, height: badgeR * 2 - 20)); ctx.clip()
ctx.drawLinearGradient(gradient([(0, 0xF5C451), (1, 0xC98A12)]),
                       start: CGPoint(x: badgeC.x, y: badgeC.y + badgeR), end: CGPoint(x: badgeC.x, y: badgeC.y - badgeR), options: [])
ctx.restoreGState()
let d: CGFloat = 46
let diamond = CGMutablePath()
diamond.move(to: CGPoint(x: badgeC.x, y: badgeC.y + d)); diamond.addLine(to: CGPoint(x: badgeC.x + d * 0.78, y: badgeC.y))
diamond.addLine(to: CGPoint(x: badgeC.x, y: badgeC.y - d)); diamond.addLine(to: CGPoint(x: badgeC.x - d * 0.78, y: badgeC.y)); diamond.closeSubpath()
ctx.addPath(diamond); ctx.setFillColor(rgb(0xFFFFFF)); ctx.fillPath()

let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("Icon geschrieben: \(out)")
