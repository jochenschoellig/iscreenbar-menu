import AppKit
// Writes docs/images/desktop-widgets-concept.png for docs/desktop-widgets.md: what macOS offers for desktop
// widgets and a proposal for iScreenBar Menu. A concept, not app code. Usage, from the repository root:
// swift scripts/docs/make_desktop_widgets.swift

let W: CGFloat = 1560, H: CGFloat = 2010, S: CGFloat = 2
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(W * S), pixelsHigh: Int(H * S),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
let base = NSGraphicsContext(bitmapImageRep: rep)!
let cg = base.cgContext
cg.scaleBy(x: S, y: S); cg.translateBy(x: 0, y: H); cg.scaleBy(x: 1, y: -1)
NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: true)

let res = "Sources/LampMenuUI/Resources"

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: a) }
func tint(_ k: CGFloat) -> NSColor {
    let stops: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(2700, 1, 0.55, 0.10), (4000, 0.98, 0.70, 0.18), (5000, 0.88, 0.76, 0.30), (6500, 0.35, 0.60, 0.95)]
    if k <= stops[0].0 { return rgb(stops[0].1, stops[0].2, stops[0].3) }
    for i in 1..<stops.count where k <= stops[i].0 {
        let a = stops[i - 1], b = stops[i], t = (k - a.0) / (b.0 - a.0)
        return rgb(a.1 + (b.1 - a.1) * t, a.2 + (b.2 - a.2) * t, a.3 + (b.3 - a.3) * t)
    }
    return rgb(0.35, 0.60, 0.95)
}
func fill(_ r: NSRect, _ c: NSColor, _ rad: CGFloat) { c.setFill(); NSBezierPath(roundedRect: r, xRadius: rad, yRadius: rad).fill() }
func stroke(_ r: NSRect, _ c: NSColor, _ rad: CGFloat, _ w: CGFloat = 1, dash: Bool = false) {
    c.setStroke(); let p = NSBezierPath(roundedRect: r, xRadius: rad, yRadius: rad); p.lineWidth = w
    if dash { p.setLineDash([6, 4], count: 2, phase: 0) }; p.stroke()
}
@discardableResult
func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ c: NSColor = .white, weight: NSFont.Weight = .regular,
          width: CGFloat? = nil, align: NSTextAlignment = .left) -> CGFloat {
    let p = NSMutableParagraphStyle(); p.alignment = align; p.lineSpacing = 2
    let a: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: c, .paragraphStyle: p]
    let str = NSAttributedString(string: s, attributes: a)
    let w = width ?? 2000
    let b = str.boundingRect(with: NSSize(width: w, height: 2000), options: [.usesLineFragmentOrigin])
    str.draw(with: NSRect(x: x, y: y, width: w, height: b.height), options: [.usesLineFragmentOrigin])
    return b.height
}
func symbol(_ name: String, _ r: NSRect, _ c: NSColor, weight: NSFont.Weight = .semibold) {
    let cfg = NSImage.SymbolConfiguration(pointSize: r.height, weight: weight).applying(.init(paletteColors: [c]))
    guard let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) else { return }
    let s = img.size, f = min(r.width / s.width, r.height / s.height)
    let d = NSRect(x: r.midX - s.width * f / 2, y: r.midY - s.height * f / 2, width: s.width * f, height: s.height * f)
    img.draw(in: d, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
}
func lamp(_ state: String, _ r: NSRect, _ c: NSColor) {
    let src = NSImage(contentsOfFile: "\(res)/MenuBarIcon-\(state).svg")!
    let img = NSImage(size: src.size, flipped: false) { rect in
        src.draw(in: rect); c.set(); rect.fill(using: .sourceAtop); return true
    }
    let s = src.size, f = min(r.width / s.width, r.height / s.height)
    img.draw(in: NSRect(x: r.midX - s.width * f / 2, y: r.midY - s.height * f / 2, width: s.width * f, height: s.height * f),
             from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
}

// Desktop-like wallpaper
let grad = NSGradient(colors: [rgb(0.13, 0.18, 0.38), rgb(0.33, 0.22, 0.48), rgb(0.62, 0.36, 0.45)])!
grad.draw(in: NSRect(x: 0, y: 0, width: W, height: H), angle: -90)  // vertical: rows stay uniform, so the PNG stays small

let glass = rgb(0.10, 0.10, 0.13, 0.62), line = rgb(1, 1, 1, 0.14)
let dim = rgb(1, 1, 1, 0.62), faint = rgb(1, 1, 1, 0.38)

func section(_ n: String, _ title: String, _ sub: String, _ y: CGFloat) {
    text(n, 48, y, 15, faint, weight: .bold)
    text(title, 48, y + 20, 30, .white, weight: .bold)
    text(sub, 48, y + 60, 16, dim, width: W - 96)
}
func card(_ r: NSRect) { fill(r, rgb(0, 0, 0, 0.22), 22); stroke(r, line, 22) }

struct Lamp { var on = true; var pct = 60; var kelvin: CGFloat = 4000; var auto = false; var video = false; var connected = true; var mono = false }
func level(_ l: Lamp) -> String { l.on ? "level\(min(5, max(1, (l.pct + 19) / 20)))" : "off" }
func detail(_ l: Lamp) -> String { l.video ? "Video" : l.auto ? "Auto" : "\(Int(l.kelvin)) K" }
func accent(_ l: Lamp) -> NSColor { l.mono ? .white : (l.on ? tint(l.kelvin) : rgb(1, 1, 1, 0.5)) }

func widgetBG(_ r: NSRect, mono: Bool = false) {
    fill(r, mono ? rgb(1, 1, 1, 0.10) : glass, 22); stroke(r, line, 22)
}
func powerButton(_ c: NSPoint, _ l: Lamp, _ d: CGFloat = 36) {
    let r = NSRect(x: c.x - d / 2, y: c.y - d / 2, width: d, height: d)
    if l.on { fill(r, accent(l), d / 2); symbol("power", r.insetBy(dx: d * 0.28, dy: d * 0.28), l.mono ? .black : .black) }
    else { fill(r, rgb(1, 1, 1, 0.16), d / 2); symbol("power", r.insetBy(dx: d * 0.28, dy: d * 0.28), .white) }
}
func chip(_ r: NSRect, _ label: String, _ symbolName: String?, on: Bool, color: NSColor) {
    fill(r, on ? color : rgb(1, 1, 1, 0.12), r.height / 2)
    let fg: NSColor = on ? .black : .white
    var x = r.minX + 12
    if let s = symbolName { symbol(s, NSRect(x: x, y: r.midY - 7, width: 14, height: 14), fg); x += 20 }
    text(label, x, r.midY - 9, 13, fg, weight: .semibold)
}
func roundButton(_ r: NSRect, _ s: String) { fill(r, rgb(1, 1, 1, 0.14), r.height / 2); symbol(s, r.insetBy(dx: r.width * 0.3, dy: r.height * 0.3), .white) }

func small(_ o: NSPoint, _ l: Lamp) {
    let r = NSRect(x: o.x, y: o.y, width: 170, height: 170)
    widgetBG(r, mono: l.mono)
    if !l.connected {
        lamp("off", NSRect(x: o.x + 16, y: o.y + 18, width: 46, height: 30), faint)
        text("iScreenBar", o.x + 16, o.y + 96, 15, .white, weight: .semibold)
        text("Not connected", o.x + 16, o.y + 118, 13, dim)
        return
    }
    lamp(level(l), NSRect(x: o.x + 16, y: o.y + 18, width: 46, height: 30), accent(l))
    powerButton(NSPoint(x: o.x + 134, y: o.y + 34), l)
    text(l.on ? "\(l.pct) %" : "Off", o.x + 16, o.y + 88, 34, .white, weight: .semibold)
    text(l.on ? detail(l) : "iScreenBar", o.x + 16, o.y + 132, 14, dim, weight: .medium)
}
func medium(_ o: NSPoint, _ l: Lamp) {
    let r = NSRect(x: o.x, y: o.y, width: 364, height: 170)
    widgetBG(r)
    lamp(level(l), NSRect(x: o.x + 16, y: o.y + 18, width: 46, height: 30), accent(l))
    text("\(l.pct) %", o.x + 16, o.y + 88, 34, .white, weight: .semibold)
    text(detail(l), o.x + 16, o.y + 132, 14, dim, weight: .medium)
    powerButton(NSPoint(x: o.x + 134, y: o.y + 34), l)
    let x0 = o.x + 172
    text("Brightness", x0, o.y + 20, 12, dim, weight: .medium)
    roundButton(NSRect(x: x0 + 96, y: o.y + 14, width: 38, height: 28), "minus")
    roundButton(NSRect(x: x0 + 140, y: o.y + 14, width: 38, height: 28), "plus")
    text("Colour", x0, o.y + 62, 12, dim, weight: .medium)
    let warm = NSRect(x: x0 + 96, y: o.y + 56, width: 38, height: 28), cool = NSRect(x: x0 + 140, y: o.y + 56, width: 38, height: 28)
    fill(warm, rgb(1, 1, 1, 0.14), 14); fill(NSRect(x: warm.midX - 6, y: warm.midY - 6, width: 12, height: 12), tint(2700), 6)
    fill(cool, rgb(1, 1, 1, 0.14), 14); fill(NSRect(x: cool.midX - 6, y: cool.midY - 6, width: 12, height: 12), tint(6500), 6)
    chip(NSRect(x: x0, y: o.y + 118, width: 84, height: 32), "Auto", "sun.max", on: l.auto, color: accent(l))
    chip(NSRect(x: x0 + 94, y: o.y + 118, width: 84, height: 32), "Video", "video", on: l.video, color: accent(l))
}
func large(_ o: NSPoint, _ l: Lamp) {
    let r = NSRect(x: o.x, y: o.y, width: 364, height: 382)
    widgetBG(r)
    lamp(level(l), NSRect(x: o.x + 18, y: o.y + 20, width: 46, height: 30), accent(l))
    text("iScreenBar", o.x + 76, o.y + 18, 15, .white, weight: .semibold)
    text("\(l.pct) % · \(detail(l))", o.x + 76, o.y + 38, 13, dim)
    powerButton(NSPoint(x: o.x + 328, y: o.y + 36), l)
    text("Brightness", o.x + 18, o.y + 84, 12, dim, weight: .medium)
    let steps = [20, 40, 60, 80, 100], bw: CGFloat = (364 - 36 - 4 * 8) / 5
    for (i, s) in steps.enumerated() {
        let b = NSRect(x: o.x + 18 + CGFloat(i) * (bw + 8), y: o.y + 104, width: bw, height: 40)
        let sel = s == l.pct
        fill(b, sel ? accent(l) : rgb(1, 1, 1, 0.12), 12)
        text("\(s)", b.minX, b.minY + 11, 14, sel ? .black : .white, weight: .semibold, width: bw, align: .center)
    }
    text("Colour temperature", o.x + 18, o.y + 162, 12, dim, weight: .medium)
    let ks: [CGFloat] = [2700, 4000, 5000, 6500], kw: CGFloat = (364 - 36 - 3 * 8) / 4
    for (i, k) in ks.enumerated() {
        let b = NSRect(x: o.x + 18 + CGFloat(i) * (kw + 8), y: o.y + 182, width: kw, height: 40)
        let sel = k == l.kelvin
        fill(b, rgb(1, 1, 1, 0.12), 12)
        if sel { stroke(b.insetBy(dx: 1, dy: 1), tint(k), 11, 2) }
        fill(NSRect(x: b.minX + 12, y: b.midY - 6, width: 12, height: 12), tint(k), 6)
        text("\(Int(k)) K", b.minX + 28, b.minY + 12, 12, .white, weight: .semibold)
    }
    text("Modes", o.x + 18, o.y + 240, 12, dim, weight: .medium)
    chip(NSRect(x: o.x + 18, y: o.y + 260, width: 160, height: 36), "Auto light", "sun.max", on: l.auto, color: accent(l))
    chip(NSRect(x: o.x + 186, y: o.y + 260, width: 160, height: 36), "Video mode", "video", on: l.video, color: accent(l))
    text("Each button runs an app action;\nthe menu bar app switches the lamp.", o.x + 18, o.y + 318, 12, faint, width: 330)
}

// ---- Section 1: what macOS offers
var y: CGFloat = 40
text("iScreenBar Menu · Desktop widgets · Concept, not implemented", 48, y, 14, faint, weight: .semibold)
y += 40
section("1", "What macOS offers for widgets", "WidgetKit on the Mac: four sizes, on the desktop and in Notification Centre. Drawn at half size.", y)
y += 104
let sizes: [(String, CGFloat, CGFloat, String)] = [("Small", 170, 170, "systemSmall"), ("Medium", 364, 170, "systemMedium"),
                                                     ("Large", 364, 382, "systemLarge"), ("Extra large", 768, 382, "systemExtraLarge")]
var x: CGFloat = 48
for (n, w, h, id) in sizes {
    let r = NSRect(x: x, y: y, width: w / 2, height: h / 2)
    fill(r, rgb(1, 1, 1, 0.10), 11); stroke(r, rgb(1, 1, 1, 0.4), 11, 1.2, dash: true)
    text(n, x, y + h / 2 + 8, 14, .white, weight: .semibold)
    text(id, x, y + h / 2 + 27, 12, faint)
    x += w / 2 + 28
}
// can / cannot
let colX: CGFloat = 48, colW: CGFloat = 712
let cy = y + 240
let can = NSRect(x: colX, y: cy, width: colW, height: 230), cannot = NSRect(x: colX + colW + 40, y: cy, width: colW, height: 230)
card(can); card(cannot)
symbol("checkmark.circle.fill", NSRect(x: can.minX + 20, y: can.minY + 20, width: 22, height: 22), rgb(0.45, 0.85, 0.5))
text("Possible", can.minX + 52, can.minY + 19, 18, .white, weight: .bold)
text("""
• Text, symbols, colours, shapes: one fixed state per update
• Buttons and toggles that run an app action (App Intent)
• Several sizes in one widget; the user picks the size
• Full colour, tinted or monochrome; macOS decides from its settings
• The app asks for an update (as for Control Center)
""", can.minX + 20, can.minY + 56, 15, .white, width: colW - 40)
symbol("xmark.circle.fill", NSRect(x: cannot.minX + 20, y: cannot.minY + 20, width: 22, height: 22), rgb(1, 0.45, 0.42))
text("Not possible", cannot.minX + 52, cannot.minY + 19, 18, .white, weight: .bold)
text("""
• Sliders, text fields, scrolling, dragging
• Live values without an update; no animation other than transitions
• Showing or hiding itself, or being placed on the desktop by the app
• Opening its own windows or menus (a click beside the buttons opens the app)
• Guaranteed frequent updates: the system may throttle them
""", cannot.minX + 20, cannot.minY + 56, 15, .white, width: colW - 40)

// ---- Section 2: proposal
y = cy + 290
section("2", "Proposal: one widget “iScreenBar” in three sizes",
        "The same values as in Control Center: the level symbol and a colour from the colour temperature. Buttons in fixed steps instead of sliders.", y)
y += 104
let base1 = Lamp()
small(NSPoint(x: 48, y: y), base1)
text("Small: state + on/off", 48, y + 180, 13, .white, weight: .semibold)
text("A click on the widget opens the menu", 48, y + 198, 12, faint, width: 180)
medium(NSPoint(x: 258, y: y), Lamp(pct: 60, kelvin: 4000, auto: true))
text("Medium: + brightness in 20 % steps, warmer/cooler, modes", 258, y + 180, 13, .white, weight: .semibold, width: 364)
large(NSPoint(x: 662, y: y), Lamp(pct: 80, kelvin: 5000))
text("Large: pick a step directly (like the five symbol levels)", 662, y + 392, 13, .white, weight: .semibold, width: 364)
// recommendation card
let rec = NSRect(x: 1066, y: y, width: 446, height: 382)
card(rec)
text("Recommendation", rec.minX + 22, rec.minY + 20, 18, .white, weight: .bold)
text("""
Offer small and medium, large optional.

Small is the real benefit: the state at a glance and on/off without opening the menu.

Medium replaces the sliders with steps: brightness ±20 %, colour temperature ±500 K, auto light and video mode as toggles.

Large only pays off for picking a step directly. It overlaps a lot with the menu.

Extra large: no content that justifies the space.

As in the menu, the brightness buttons are dimmed in video mode, because the lamp sets the brightness.
""", rec.minX + 22, rec.minY + 54, 14, .white, width: rec.width - 44)

// ---- Section 3: states
y += 440
section("3", "States", "The widget always shows the last known state; when the app is not running, the last state stays.", y)
y += 104
let states: [(Lamp, String)] = [
    (Lamp(pct: 100, kelvin: 2700), "Warm, 100 %"),
    (Lamp(pct: 40, kelvin: 6500), "Cool, 40 %"),
    (Lamp(pct: 60, kelvin: 4000, video: true), "Video mode"),
    (Lamp(on: false), "Off"),
    (Lamp(connected: false), "Not connected"),
    (Lamp(pct: 60, kelvin: 4000, mono: true), "Monochrome (system style)"),
]
x = 48
for (l, label) in states {
    small(NSPoint(x: x, y: y), l)
    text(label, x, y + 180, 13, .white, weight: .semibold)
    x += 248
}

// ---- Section 4: show / hide
y += 240
section("4", "Can the widget be shown and hidden like the menu bar icon?", "", y)
y += 72
let a = NSRect(x: 48, y: y, width: 712, height: 250), b = NSRect(x: 800, y: y, width: 712, height: 250)
card(a); card(b)
text("No, not by the app", a.minX + 22, a.minY + 20, 18, .white, weight: .bold)
text("""
The app decides whether the menu bar icon is there. A widget, by contrast, is placed on the desktop only by the user (“Edit Widgets”), and only the user removes it.

WidgetKit has no API for the app to add, hide or remove a widget. The app can only change the content, for example show “Not connected”.
""", a.minX + 22, a.minY + 56, 15, .white, width: a.width - 44)
text("What the user controls", b.minX + 22, b.minY + 20, 18, .white, weight: .bold)
text("""
• System Settings › Desktop & Dock › Widgets: “Show Widgets: On Desktop / In Stage Manager” hides all widgets at once.
• Widgets lie behind open windows; a click on the wallpaper reveals them.
• Widget style: automatic, monochrome or full colour.
• A setting in our app could therefore only be a hint, not a switch.
""", b.minX + 22, b.minY + 56, 15, .white, width: b.width - 44)

NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/images/desktop-widgets-concept.png"))
