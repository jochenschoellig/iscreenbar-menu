// Writes docs/images/download-<light|dark>.png for the README: a download button, since GitHub
// strips the styles a real button would need.
// Usage, from the repository root: swift scripts/docs/make_download_button.swift
import AppKit

let scale = 2.0
let title = NSAttributedString(string: "Download for macOS", attributes: [
    .font: NSFont.systemFont(ofSize: 20, weight: .semibold), .foregroundColor: NSColor.white])
let arrowSize = 18.0, gap = 12.0, padX = 30.0, height = 56.0
let width = padX * 2 + arrowSize + gap + title.size().width
for (appearance, top, bottom) in [("light", (0.98, 0.66, 0.20), (0.93, 0.50, 0.10)),
                                  ("dark", (1.00, 0.72, 0.30), (0.95, 0.55, 0.15))] {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: width, height: height)
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let pill = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: width, height: height),
                            xRadius: height / 2, yRadius: height / 2)
    NSGradient(starting: NSColor(srgbRed: top.0, green: top.1, blue: top.2, alpha: 1),
               ending: NSColor(srgbRed: bottom.0, green: bottom.1, blue: bottom.2, alpha: 1))!.draw(in: pill, angle: -90)
    _ = appearance
    // the arrow: a stem and a head, drawn, not a symbol
    let ax = padX + arrowSize / 2, mid = height / 2
    NSColor.white.set()
    let arrow = NSBezierPath()
    arrow.lineWidth = 2.6
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    arrow.move(to: NSPoint(x: ax, y: mid + 8)); arrow.line(to: NSPoint(x: ax, y: mid - 7))
    arrow.move(to: NSPoint(x: ax - 6.5, y: mid - 0.5)); arrow.line(to: NSPoint(x: ax, y: mid - 7))
    arrow.line(to: NSPoint(x: ax + 6.5, y: mid - 0.5))
    arrow.move(to: NSPoint(x: ax - 9, y: mid - 11)); arrow.line(to: NSPoint(x: ax + 9, y: mid - 11))
    arrow.stroke()
    title.draw(at: NSPoint(x: padX + arrowSize + gap, y: mid - title.size().height / 2))
    NSGraphicsContext.current = nil
    try! rep.representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: "docs/images/download-\(appearance).png"))
}
