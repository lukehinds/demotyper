// Renders the DemoTyper app icon to an .iconset directory.
// Usage: swift scripts/make-icon.swift <output.iconset>
import AppKit

let out = URL(fileURLWithPath: CommandLine.arguments[1])
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func render(_ px: Int) -> Data {
    let s = CGFloat(px)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // macOS icon grid: ~10% inset, continuous-corner squircle.
    let inset = s * 0.1
    let rect = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = rect.width * 0.225
    let body = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)

    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
    shadow.shadowBlurRadius = s * 0.025
    shadow.shadowOffset = NSSize(width: 0, height: -s * 0.012)
    NSGraphicsContext.saveGraphicsState()
    shadow.set()
    NSColor.black.setFill()
    body.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGradient(colors: [
        NSColor(red: 0.42, green: 0.36, blue: 0.98, alpha: 1),
        NSColor(red: 0.78, green: 0.32, blue: 0.86, alpha: 1),
    ])!.draw(in: body, angle: -60)

    // Keycap
    let capW = rect.width * 0.56
    let cap = NSRect(x: rect.midX - capW / 2, y: rect.midY - capW / 2 - rect.width * 0.02,
                     width: capW, height: capW)
    let capRadius = capW * 0.2
    let base = NSBezierPath(roundedRect: cap.offsetBy(dx: 0, dy: -capW * 0.07),
                            xRadius: capRadius, yRadius: capRadius)
    NSColor(white: 0.82, alpha: 1).setFill()
    base.fill()
    let top = NSBezierPath(roundedRect: cap, xRadius: capRadius, yRadius: capRadius)
    NSGradient(colors: [NSColor.white, NSColor(white: 0.94, alpha: 1)])!.draw(in: top, angle: -90)

    // Text caret glyph: "A▏"
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    let font = NSFont.systemFont(ofSize: capW * 0.5, weight: .heavy)
    let glyph = NSAttributedString(string: "A", attributes: [
        .font: NSFontManager.shared.convert(font, toHaveTrait: .unboldFontMask),
        .foregroundColor: NSColor(red: 0.36, green: 0.30, blue: 0.85, alpha: 1),
        .paragraphStyle: para,
    ])
    let gSize = glyph.size()
    let caretW = capW * 0.06
    let gap = capW * 0.04
    let total = gSize.width + gap + caretW
    let gx = cap.midX - total / 2
    glyph.draw(in: NSRect(x: gx, y: cap.midY - gSize.height / 2, width: gSize.width, height: gSize.height))
    let caretH = capW * 0.48
    let caret = NSBezierPath(roundedRect: NSRect(x: gx + gSize.width + gap, y: cap.midY - caretH / 2,
                                                 width: caretW, height: caretH),
                             xRadius: caretW / 2, yRadius: caretW / 2)
    NSColor(red: 0.95, green: 0.36, blue: 0.56, alpha: 1).setFill()
    caret.fill()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
    try render(size).write(to: out.appendingPathComponent("icon_\(size)x\(size).png"))
    try render(size * 2).write(to: out.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
