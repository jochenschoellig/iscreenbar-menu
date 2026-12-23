import AppKit
// Writes docs/images/symbol-levels-<light|dark>.png for the README: the menu bar symbol's states,
// from the SVGs. Usage, from the repository root: swift scripts/docs/make_symbol_levels.swift
let res = "Sources/LampMenuUI/Resources"
let names = ["off", "level1", "level2", "level3", "level4", "level5"]
let scale = 3.0                                   // the symbol at 3× its menu bar size, 2× pixels
let sym = NSSize(width: 95.74 * 0.16 * scale, height: 62.6 * 0.16 * scale)
let gap = 36.0, W = Double(names.count) * sym.width + Double(names.count - 1) * gap, H = sym.height
for (appearance, colour) in [("light", NSColor.black), ("dark", NSColor.white)] {
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W * 2), pixelsHigh: Int(H * 2), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: W, height: H)
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  for (i, n) in names.enumerated() {
    let svg = NSImage(contentsOfFile: "\(res)/MenuBarIcon-\(n).svg")!
    svg.size = sym
    let img = NSImage(size: sym, flipped: false) { r in svg.draw(in: r); colour.set(); r.fill(using: .sourceAtop); return true }
    img.draw(in: NSRect(x: Double(i) * (sym.width + gap), y: 0, width: sym.width, height: sym.height))
  }
  NSGraphicsContext.current = nil
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/images/symbol-levels-\(appearance).png"))
}
