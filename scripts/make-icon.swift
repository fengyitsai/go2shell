// Renders a 1024x1024 app icon PNG: `swift scripts/make-icon.swift <output.png>`
import AppKit

let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"
let size = 1024
guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { exit(1) }

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

let canvas = NSRect(x: 0, y: 0, width: size, height: size)
let body = canvas.insetBy(dx: 100, dy: 100)
let radius: CGFloat = 185

// Shadow + body
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
shadow.shadowBlurRadius = 28
shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.set()
let bodyPath = NSBezierPath(roundedRect: body, xRadius: radius, yRadius: radius)
NSGradient(starting: NSColor(calibratedRed: 0.16, green: 0.18, blue: 0.22, alpha: 1),
           ending: NSColor(calibratedRed: 0.05, green: 0.06, blue: 0.08, alpha: 1))!.draw(in: bodyPath, angle: -90)
NSShadow().set()

// Title bar
let bar = NSRect(x: body.minX, y: body.maxY - 120, width: body.width, height: 120)
NSGraphicsContext.saveGraphicsState()
bodyPath.addClip()
NSColor(calibratedWhite: 0.28, alpha: 1).setFill()
bar.fill()
NSGraphicsContext.restoreGraphicsState()
let dots: [NSColor] = [.systemRed, .systemYellow, .systemGreen]
for (i, color) in dots.enumerated() {
    color.setFill()
    NSBezierPath(ovalIn: NSRect(x: body.minX + 60 + CGFloat(i) * 70, y: bar.midY - 22, width: 44, height: 44)).fill()
}

// Prompt
let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.monospacedSystemFont(ofSize: 300, weight: .bold),
    .foregroundColor: NSColor(calibratedRed: 0.35, green: 0.95, blue: 0.55, alpha: 1),
]
NSAttributedString(string: ">_", attributes: attrs).draw(at: NSPoint(x: body.minX + 90, y: body.minY + 150))

NSGraphicsContext.restoreGraphicsState()
guard let data = rep.representation(using: .png, properties: [:]) else { exit(1) }
try data.write(to: URL(fileURLWithPath: output))
