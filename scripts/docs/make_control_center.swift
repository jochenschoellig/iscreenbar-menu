// Lays out captures of the Control Center switch for the README: rows of three and two tiles on
// a dark panel. The tiles are 360 × 160 px crops of the Control Center window at 2×, one per state.
// Usage: swift scripts/docs/make_control_center.swift docs/images/control-center.png tile...
import AppKit
let a = CommandLine.arguments
let tiles = a.dropFirst(2).map { NSImage(contentsOf: URL(fileURLWithPath: $0))! }
let tw = 360.0, th = 160.0, gap = 8.0, pad = 40.0
let rows = [Array(tiles.prefix(3)), Array(tiles.dropFirst(3))]
let W = pad * 2 + tw * 3 + gap * 2, H = pad * 2 + th * 2 + gap
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSColor.clear.setFill(); NSRect(x: 0, y: 0, width: W, height: H).fill()
NSColor.black.setFill(); NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: W, height: H), xRadius: 48, yRadius: 48).fill()
for (r, row) in rows.enumerated() {
  let rowW = Double(row.count) * tw + Double(row.count - 1) * gap
  for (i, t) in row.enumerated() {
    t.draw(in: NSRect(x: (W - rowW) / 2 + Double(i) * (tw + gap), y: H - pad - th - Double(r) * (th + gap), width: tw, height: th))
  }
}
NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[1]))
