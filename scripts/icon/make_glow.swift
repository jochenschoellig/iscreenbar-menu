// Writes the app icon's light layer: a soft fan of warm light below the bar that radiates from the
// same centre as the rays, a little wider than the outer rays (±60°), and fades out a little beyond
// their ends, on a transparent 1024 canvas.
// Usage, from the repository root: swift scripts/icon/make_glow.swift
import AppKit
import CoreImage

let size = 1024
let centreY = 299.1                                 // make_symbol.py prints both, top-down coordinates
let rayEnd = 406.6
let centre = NSPoint(x: 512, y: Double(size) - centreY)

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
// A sector of ±72° around the downward direction; its point lies under the bar.
let fan = NSBezierPath()
fan.move(to: centre)
fan.appendArc(withCenter: centre, radius: rayEnd * 1.5, startAngle: -90 - 72, endAngle: -90 + 72)
fan.close()
fan.addClip()
NSGradient(colors: [NSColor(srgbRed: 1, green: 0.87, blue: 0.64, alpha: 0.55),
                    NSColor(srgbRed: 1, green: 0.84, blue: 0.60, alpha: 0.35),
                    NSColor(srgbRed: 1, green: 0.82, blue: 0.56, alpha: 0.12),
                    NSColor(srgbRed: 1, green: 0.80, blue: 0.55, alpha: 0)],
           atLocations: [0, 0.45, 0.8, 1], colorSpace: .sRGB)!
    .draw(fromCenter: centre, radius: 0, toCenter: centre, radius: rayEnd * 1.35, options: [])
NSGraphicsContext.restoreGraphicsState()

// Soften the edge along the bar; the bar covers its middle.
let blurred = CIImage(bitmapImageRep: rep)!
    .clampedToExtent()
    .applyingGaussianBlur(sigma: 18)
    .cropped(to: CGRect(x: 0, y: 0, width: size, height: size))
let context = CIContext()
let cg = context.createCGImage(blurred, from: blurred.extent)!
let out = NSBitmapImageRep(cgImage: cg)
try! out.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: "App/iScreenBar/AppIcon.icon/Assets/glow.png"))
