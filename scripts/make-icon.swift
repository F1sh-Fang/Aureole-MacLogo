import AppKit
import CoreGraphics

// Draws Aureole's 1024pt master icon. The squircle, light and Apple logo are vector-drawn,
// so rerunning this script gives a crisp icon again.
let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources/AppIcon-1024.png"
let canvas = 1024

guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: canvas,
    pixelsHigh: canvas,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
), let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fputs("Could not create the icon bitmap.\n", stderr)
    exit(1)
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context
context.imageInterpolation = .high

let full = NSRect(x: 0, y: 0, width: canvas, height: canvas)
NSColor.clear.setFill()
full.fill()

// macOS icons sit on their own transparent canvas with a little breathing room.
let tileRect = full.insetBy(dx: 55, dy: 55)
let tile = NSBezierPath(roundedRect: tileRect, xRadius: 225, yRadius: 225)
tile.addClip()

// Deep graphite with a cool mint undertone.
let background = NSGradient(colors: [
    NSColor(calibratedRed: 0.145, green: 0.205, blue: 0.250, alpha: 1),
    NSColor(calibratedRed: 0.070, green: 0.103, blue: 0.135, alpha: 1),
    NSColor(calibratedRed: 0.020, green: 0.030, blue: 0.045, alpha: 1),
])!
background.draw(in: tile, angle: -64)

// A soft pool of light behind the logo.
let colors = [
    NSColor(calibratedRed: 0.58, green: 0.95, blue: 0.86, alpha: 0.44).cgColor,
    NSColor(calibratedRed: 0.19, green: 0.64, blue: 0.56, alpha: 0.21).cgColor,
    NSColor(calibratedRed: 0.03, green: 0.12, blue: 0.14, alpha: 0).cgColor,
] as CFArray
if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.48, 1]) {
    let center = CGPoint(x: full.midX, y: full.midY + 18)
    context.cgContext.drawRadialGradient(
        gradient,
        startCenter: center,
        startRadius: 10,
        endCenter: center,
        endRadius: 445,
        options: [.drawsBeforeStartLocation]
    )
}

// A thin orbit of light, deliberately quiet.
let ring = NSBezierPath(ovalIn: NSRect(x: 182, y: 182, width: 660, height: 660))
ring.lineWidth = 2
NSColor(calibratedWhite: 1, alpha: 0.085).setStroke()
ring.stroke()

let innerRing = NSBezierPath(ovalIn: NSRect(x: 221, y: 221, width: 582, height: 582))
innerRing.lineWidth = 1
NSColor(calibratedWhite: 1, alpha: 0.045).setStroke()
innerRing.stroke()

// Top-edge glass highlight.
let sheen = NSGradient(colors: [NSColor(calibratedWhite: 1, alpha: 0.100), NSColor(calibratedWhite: 1, alpha: 0)])
if let sheen {
    sheen.draw(in: NSBezierPath(rect: NSRect(x: tileRect.minX, y: tileRect.maxY - 300, width: tileRect.width, height: 300)), angle: -90)
}

// The glowing Apple logo.
let symbolConfig = NSImage.SymbolConfiguration(pointSize: 390, weight: .regular)
    .applying(NSImage.SymbolConfiguration(hierarchicalColor: .white))
guard let symbol = NSImage(systemSymbolName: "apple.logo", accessibilityDescription: "Apple logo")?
    .withSymbolConfiguration(symbolConfig) else {
    fputs("Apple logo symbol unavailable.\n", stderr)
    exit(1)
}

let symbolSize = symbol.size
let symbolRect = NSRect(
    x: (CGFloat(canvas) - symbolSize.width) / 2,
    y: (CGFloat(canvas) - symbolSize.height) / 2 - 12,
    width: symbolSize.width,
    height: symbolSize.height
)

// Bloom: a few larger, very soft copies behind the crisp white mark.
for (blur, alpha) in [(46.0, 0.13), (24.0, 0.16), (10.0, 0.22)] {
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(calibratedRed: 0.76, green: 0.98, blue: 1.0, alpha: alpha)
    shadow.shadowBlurRadius = blur
    shadow.shadowOffset = .zero
    NSGraphicsContext.saveGraphicsState()
    shadow.set()
    symbol.draw(in: symbolRect, from: .zero, operation: .sourceOver, fraction: 1)
    NSGraphicsContext.restoreGraphicsState()
}

// The clean white face of the logo.
symbol.draw(in: symbolRect, from: .zero, operation: .sourceOver, fraction: 1)

// A tiny specular highlight on the top-left, then the glass border.
let edge = NSBezierPath(roundedRect: tileRect.insetBy(dx: 1.5, dy: 1.5), xRadius: 223.5, yRadius: 223.5)
edge.lineWidth = 3
NSColor(calibratedWhite: 1, alpha: 0.170).setStroke()
edge.stroke()

// Crisp, slightly lighter top rim.
let rim = NSBezierPath(roundedRect: tileRect, xRadius: 225, yRadius: 225)
rim.lineWidth = 9
NSColor(calibratedWhite: 0, alpha: 0.20).setStroke()
rim.stroke()

NSGraphicsContext.restoreGraphicsState()

guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fputs("Could not encode the icon.\n", stderr)
    exit(1)
}
try png.write(to: URL(fileURLWithPath: outputPath))
print("Wrote \(outputPath)")
