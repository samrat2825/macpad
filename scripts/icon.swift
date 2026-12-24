// Renders the app icon: a dark rounded square, a trackpad, and ⌘. Usage: swift scripts/icon.swift
import AppKit

func render(_ px: Int) -> NSImage {
    let img = NSImage(size: NSSize(width: px, height: px))
    img.lockFocus()
    let s = CGFloat(px)
    NSColor(calibratedRed: 0.11, green: 0.12, blue: 0.16, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: s, height: s), xRadius: s * 0.22, yRadius: s * 0.22).fill()
    let pad = NSRect(x: s * 0.14, y: s * 0.2, width: s * 0.72, height: s * 0.56)
    NSColor(calibratedWhite: 0.85, alpha: 1).setFill()
    NSBezierPath(roundedRect: pad, xRadius: s * 0.08, yRadius: s * 0.08).fill()
    NSColor(calibratedRed: 0.25, green: 0.52, blue: 0.96, alpha: 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: pad.minX + s * 0.04, y: pad.minY + s * 0.04, width: s * 0.09, height: s * 0.3), xRadius: s * 0.045, yRadius: s * 0.045).fill()
    NSBezierPath(roundedRect: NSRect(x: pad.maxX - s * 0.13, y: pad.minY + s * 0.04, width: s * 0.09, height: s * 0.22), xRadius: s * 0.045, yRadius: s * 0.045).fill()
    let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: s * 0.34, weight: .bold), .foregroundColor: NSColor(calibratedWhite: 0.15, alpha: 1)]
    let glyph = NSAttributedString(string: "⌘", attributes: attrs)
    let size = glyph.size()
    glyph.draw(at: NSPoint(x: pad.midX - size.width / 2, y: pad.midY - size.height / 2))
    img.unlockFocus()
    return img
}

let set = "build/AppIcon.iconset"
try? FileManager.default.removeItem(atPath: set)
try! FileManager.default.createDirectory(atPath: set, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = base * scale
        let rep = NSBitmapImageRep(cgImage: render(px).cgImage(forProposedRect: nil, context: nil, hints: nil)!)
        rep.size = NSSize(width: base, height: base)
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(set)/\(name)"))
    }
}
print("iconset written to \(set)")
