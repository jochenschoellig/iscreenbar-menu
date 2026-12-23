// Writes the app icon's light layer on a transparent 1024 canvas: warm light that radiates from the
// rays' centre in a half circle, 90° to either side, fades out a little beyond the rays' ends and
// begins exactly at the bar's lower edge, with a sharp edge there and no light above it.
// Usage, from the repository root: swift scripts/icon/make_glow.swift
import AppKit

let size = 1024.0
let centreY = 353.9                                 // make_symbol.py prints these, top-down coordinates
let barBottom = 384.0
let rayEnd = 406.6
let centre = NSPoint(x: 512, y: size - centreY)

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSBezierPath(rect: NSRect(x: 0, y: 0, width: size, height: size - barBottom)).addClip()
NSGradient(colors: [NSColor(srgbRed: 1, green: 0.87, blue: 0.64, alpha: 0.55),
                    NSColor(srgbRed: 1, green: 0.84, blue: 0.60, alpha: 0.35),
                    NSColor(srgbRed: 1, green: 0.82, blue: 0.56, alpha: 0.12),
                    NSColor(srgbRed: 1, green: 0.80, blue: 0.55, alpha: 0)],
           atLocations: [0, 0.45, 0.8, 1], colorSpace: .sRGB)!
    .draw(fromCenter: centre, radius: 0, toCenter: centre, radius: rayEnd * 1.35, options: [])
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: "App/iScreenBar/AppIcon.icon/Assets/glow.png"))
