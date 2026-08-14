// Renders AppIcon.iconset + AppIcon.icns programmatically.
// Usage: swift Scripts/make_icon.swift <project_root>
import AppKit

let root = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : FileManager.default.currentDirectoryPath
let iconsetURL = URL(fileURLWithPath: root).appendingPathComponent("Resources/AppIcon.iconset")
try? FileManager.default.removeItem(at: iconsetURL)
try! FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func render(_ px: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: px, height: px)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    defer { NSGraphicsContext.restoreGraphicsState() }

    let s = CGFloat(px) / 1024.0

    // Background squircle with diagonal gradient
    let bgRect = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    let bg = NSBezierPath(roundedRect: bgRect, xRadius: 186 * s, yRadius: 186 * s)
    let gradient = NSGradient(colors: [color(0x6D5CF6), color(0x9B4DF0), color(0xB44CE8)])!
    gradient.draw(in: bg, angle: -60)

    // Soft inner glow at top
    let glow = NSGradient(colors: [NSColor.white.withAlphaComponent(0.22), NSColor.white.withAlphaComponent(0.0)])!
    glow.draw(in: bg, angle: -90)

    // Clipboard board with drop shadow
    let boardRect = NSRect(x: 312 * s, y: 200 * s, width: 400 * s, height: 510 * s)
    let board = NSBezierPath(roundedRect: boardRect, xRadius: 56 * s, yRadius: 56 * s)
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.30)
    shadow.shadowOffset = NSSize(width: 0, height: -14 * s)
    shadow.shadowBlurRadius = 34 * s
    NSGraphicsContext.current?.saveGraphicsState()
    shadow.set()
    color(0xFFFFFF).setFill()
    board.fill()
    NSGraphicsContext.current?.restoreGraphicsState()

    // Clip (top tab)
    let clipOuter = NSBezierPath(roundedRect: NSRect(x: 432 * s, y: 664 * s, width: 160 * s, height: 116 * s),
                                 xRadius: 40 * s, yRadius: 40 * s)
    color(0x4C3FD6).setFill()
    clipOuter.fill()
    let clipHole = NSBezierPath(roundedRect: NSRect(x: 466 * s, y: 700 * s, width: 92 * s, height: 46 * s),
                                xRadius: 23 * s, yRadius: 23 * s)
    color(0xFFFFFF).setFill()
    clipHole.fill()

    // History lines on the board
    func bar(_ y: CGFloat, _ width: CGFloat, _ c: NSColor) {
        let path = NSBezierPath(roundedRect: NSRect(x: 368 * s, y: y * s, width: width * s, height: 44 * s),
                                xRadius: 22 * s, yRadius: 22 * s)
        c.setFill()
        path.fill()
    }
    bar(556, 288, color(0xD9D3F8))
    bar(464, 244, color(0xB44CE8, 0.55))
    bar(372, 288, color(0xD9D3F8))
    bar(280, 180, color(0xD9D3F8))

    // Accent dot (recent item indicator)
    let dot = NSBezierPath(ovalIn: NSRect(x: 596 * s, y: 272 * s, width: 60 * s, height: 60 * s))
    let dotGrad = NSGradient(colors: [color(0xFF7AB6), color(0xEC4899)])!
    dotGrad.draw(in: dot, angle: -70)

    return rep
}

let specs: [(Int, String)] = [
    (16, "icon_16x16"), (32, "icon_16x16@2x"),
    (32, "icon_32x32"), (64, "icon_32x32@2x"),
    (128, "icon_128x128"), (256, "icon_128x128@2x"),
    (256, "icon_256x256"), (512, "icon_256x256@2x"),
    (512, "icon_512x512"), (1024, "icon_512x512@2x"),
]

for (px, name) in specs {
    let rep = render(px)
    let png = rep.representation(using: .png, properties: [:])!
    try! png.write(to: iconsetURL.appendingPathComponent("\(name).png"))
}
print("iconset written: \(iconsetURL.path)")
