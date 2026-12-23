// Lays out captures of the Control Center switch for the README: one row of tiles on a dark
// panel, in the order given. The tiles are 360 × 160 px crops of the Control Center window at 2×, one per state.
// Usage: swift scripts/docs/make_control_center.swift docs/images/control-center.png tile...
import AppKit
let a = CommandLine.arguments
let tiles = a.dropFirst(2).map { NSImage(contentsOf: URL(fileURLWithPath: $0))! }
let tw = 360.0, th = 160.0, gap = 8.0, pad = 40.0
let W = pad * 2 + tw * Double(tiles.count) + gap * Double(tiles.count - 1), H = pad * 2 + th
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSColor.clear.setFill(); NSRect(x: 0, y: 0, width: W, height: H).fill()
NSColor.black.setFill(); NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: W, height: H), xRadius: 48, yRadius: 48).fill()
for (i, t) in tiles.enumerated() {
  t.draw(in: NSRect(x: pad + Double(i) * (tw + gap), y: pad, width: tw, height: th))
}
NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[1]))
