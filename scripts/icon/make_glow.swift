// Writes the app icon's light layer: a soft cone of warm light from under the bar to the bottom
// edge, with blurred sides, on a transparent 1024 canvas.
// Usage, from the repository root: swift scripts/icon/make_glow.swift
import AppKit
import CoreImage

let size = 1024
let barBottom = 512 - 34 * 6.2 + 22 * 6.2          // from make_symbol.py, in top-down coordinates
let top = Double(size) - barBottom                  // the same in AppKit's bottom-up coordinates

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let cone = NSBezierPath()
cone.move(to: NSPoint(x: 512 - 345, y: top))
cone.line(to: NSPoint(x: 512 + 345, y: top))
cone.line(to: NSPoint(x: 512 + 560, y: -40))
cone.line(to: NSPoint(x: 512 - 560, y: -40))
cone.close()
cone.addClip()
NSGradient(colors: [NSColor(srgbRed: 1, green: 0.87, blue: 0.64, alpha: 0.6),
                    NSColor(srgbRed: 1, green: 0.82, blue: 0.56, alpha: 0.18),
                    NSColor(srgbRed: 1, green: 0.80, blue: 0.55, alpha: 0)],
           atLocations: [0, 0.55, 1], colorSpace: .sRGB)!
    .draw(from: NSPoint(x: 512, y: top), to: NSPoint(x: 512, y: 40), options: [])
NSGraphicsContext.restoreGraphicsState()

// Soften the sides; the top edge stays under the bar, which covers it.
let blurred = CIImage(bitmapImageRep: rep)!
    .clampedToExtent()
    .applyingGaussianBlur(sigma: 14)
    .cropped(to: CGRect(x: 0, y: 0, width: size, height: size))
let context = CIContext()
let cg = context.createCGImage(blurred, from: blurred.extent)!
let out = NSBitmapImageRep(cgImage: cg)
try! out.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: "App/iScreenBar/AppIcon.icon/Assets/glow.png"))
