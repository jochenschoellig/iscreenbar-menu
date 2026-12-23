import AppKit
// Writes docs/images/hero-<light|dark>.png for the README: a Mac menu bar across the top with the
// app's symbol selected, its menu open below it (docs/images/menu-<appearance>.png), and the app
// icon beside it, on a desktop picture of our own (no Apple wallpaper). The system items in the
// menu bar are SF Symbols, as in any mockup of a Mac app.
// Usage, from the repository root:
//   ICT="/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool"
//   for r in Default Dark; do "$ICT" App/iScreenBar/AppIcon.icon --export-image \
//     --output-file "$TMPDIR/hero-icon-$r.png" --platform macOS --rendition $r \
//     --width 512 --height 512 --scale 1; done
//   swift scripts/docs/make_hero.swift "$TMPDIR"
let s = CommandLine.arguments[1]                              // where the exported icons are
let W = 1760.0, H = 1080.0, bar = 56.0                       // 2 px per point: a 28 pt menu bar
func symbol(_ name: String, _ size: Double, _ weight: NSFont.Weight, _ colour: NSColor) -> NSImage {
  let base = NSImage(systemSymbolName: name, accessibilityDescription: nil)!
    .withSymbolConfiguration(.init(pointSize: size, weight: weight))!
  return NSImage(size: base.size, flipped: false) { r in base.draw(in: r); colour.set(); r.fill(using: .sourceAtop); return true }
}
for (appearance, rendition) in [("light", "Default"), ("dark", "Dark")] {
  let dark = appearance == "dark"
  let ink = dark ? NSColor.white : NSColor.black
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W), pixelsHigh: Int(H), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  let card = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: W, height: H), xRadius: 48, yRadius: 48)
  card.addClip()
  // a desktop picture of our own: soft overlapping colour fields, like a macOS wallpaper
  (dark ? NSColor(srgbRed: 0.09, green: 0.07, blue: 0.16, alpha: 1) : NSColor(srgbRed: 0.91, green: 0.88, blue: 0.97, alpha: 1)).setFill()
  NSRect(x: 0, y: 0, width: W, height: H).fill()
  let fields: [(Double, Double, Double, (Double, Double, Double))] = dark
    ? [(200, 900, 900, (0.33, 0.16, 0.52)), (1500, 950, 850, (0.16, 0.22, 0.55)), (1300, 100, 900, (0.42, 0.15, 0.38)),
       (300, 80, 800, (0.12, 0.18, 0.42)), (880, 520, 600, (0.25, 0.14, 0.45))]
    : [(200, 900, 900, (0.98, 0.80, 0.90)), (1500, 950, 850, (0.76, 0.80, 1.00)), (1300, 100, 900, (1.00, 0.78, 0.92)),
       (300, 80, 800, (0.82, 0.86, 1.00)), (880, 520, 600, (0.90, 0.82, 1.00))]
  for (x, y, r, c) in fields {
    let colour = NSColor(srgbRed: c.0, green: c.1, blue: c.2, alpha: 1)
    NSGradient(colors: [colour, colour.withAlphaComponent(0)])!
      .draw(fromCenter: NSPoint(x: x, y: y), radius: 0, toCenter: NSPoint(x: x, y: y), radius: r, options: [])
  }

  // the app icon with a warm glow, left
  let iconCentre = NSPoint(x: 500, y: (H - bar) / 2)
  NSGradient(colors: [NSColor(srgbRed: 1, green: 0.82, blue: 0.55, alpha: dark ? 0.28 : 0.35), NSColor(srgbRed: 1, green: 0.82, blue: 0.55, alpha: 0)])!
    .draw(fromCenter: iconCentre, radius: 0, toCenter: iconCentre, radius: 430, options: [])
  NSImage(contentsOfFile: "\(s)/hero-icon-\(rendition).png")!.draw(in: NSRect(x: iconCentre.x - 230, y: iconCentre.y - 230, width: 460, height: 460))

  // the menu bar
  let barRect = NSRect(x: 0, y: H - bar, width: W, height: bar)
  (dark ? NSColor(white: 0.12, alpha: 0.75) : NSColor(white: 1, alpha: 0.6)).setFill(); barRect.fill()
  let text: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 26, weight: .regular), .foregroundColor: ink]
  let bold: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 26, weight: .bold), .foregroundColor: ink]
  var x = 40.0
  for (i, item) in ["Finder", "File", "Edit", "View", "Go", "Window", "Help"].enumerated() {
    let str = NSAttributedString(string: item, attributes: i == 0 ? bold : text)
    str.draw(at: NSPoint(x: x, y: H - bar / 2 - str.size().height / 2))
    x += str.size().width + 40
  }
  // right side, from the right edge: clock, Control Center, Wi-Fi, battery, then the app's symbol
  var right = W - 40
  let clock = NSAttributedString(string: "Tue 23 Dec  9:41", attributes: text)
  right -= clock.size().width
  clock.draw(at: NSPoint(x: right, y: H - bar / 2 - clock.size().height / 2))
  for name in ["switch.2", "magnifyingglass", "wifi", "speaker.wave.2.fill", "battery.75percent"] {
    let img = symbol(name, 26, .regular, ink)
    right -= 44 + img.size.width
    img.draw(in: NSRect(x: right, y: H - bar / 2 - img.size.height / 2, width: img.size.width, height: img.size.height))
  }
  // the app's symbol, selected because its menu is open
  let svg = NSImage(contentsOfFile: "Sources/LampMenuUI/Resources/MenuBarIcon-level3.svg")!
  // at 2x the size MenuBarIcon gives it: its bar as wide as the Wi-Fi symbol
  let scale = 0.16 * 24 / 21 * 32 / 26 * 2
  svg.size = NSSize(width: 95.74 * scale, height: 62.6 * scale)
  let lamp = NSImage(size: svg.size, flipped: false) { r in svg.draw(in: r); ink.set(); r.fill(using: .sourceAtop); return true }
  right -= 44 + lamp.size.width
  let pill = NSRect(x: right - 16, y: H - bar + 6, width: lamp.size.width + 32, height: bar - 12)
  (dark ? NSColor(white: 1, alpha: 0.22) : NSColor(white: 0, alpha: 0.12)).setFill()
  NSBezierPath(roundedRect: pill, xRadius: 12, yRadius: 12).fill()
  lamp.draw(in: NSRect(x: right, y: H - bar / 2 - lamp.size.height / 2, width: lamp.size.width, height: lamp.size.height))

  // the menu, its left edge under the selected item, just below the bar
  let menu = NSImage(contentsOfFile: "docs/images/menu-\(appearance).png")!
  let k = 1.05
  let panelSize = NSSize(width: (650 - 43) * k, height: (893 - 42) * k)
  let panel = NSRect(x: min(pill.minX, W - 40 - panelSize.width), y: H - bar - 12 - panelSize.height, width: panelSize.width, height: panelSize.height)
  let frame = NSRect(x: panel.minX - 43 * k, y: panel.maxY - (936 - 42) * k, width: 694 * k, height: 936 * k)
  NSGraphicsContext.saveGraphicsState()
  let shadow = NSShadow(); shadow.shadowBlurRadius = 40; shadow.shadowOffset = NSSize(width: 0, height: -12)
  shadow.shadowColor = NSColor(white: 0, alpha: dark ? 0.6 : 0.25); shadow.set()
  NSColor(white: dark ? 0.2 : 0.95, alpha: 1).setFill()
  NSBezierPath(roundedRect: panel, xRadius: 36, yRadius: 36).fill()
  NSGraphicsContext.restoreGraphicsState()
  NSGraphicsContext.saveGraphicsState()
  NSBezierPath(roundedRect: panel, xRadius: 36, yRadius: 36).addClip()
  menu.draw(in: frame)
  NSGraphicsContext.restoreGraphicsState()
  NSGraphicsContext.current = nil
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/images/hero-\(appearance).png"))
}
