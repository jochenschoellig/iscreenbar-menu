import AppKit

/// The menu bar icon: a desk lamp, filled while the light is on and struck through while no lamp
/// is connected. Template images, so macOS tints them for the menu bar.
enum MenuBarIcon {
    enum State {
        case notConnected, off, on
    }

    static func image(for state: State) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
        let symbolName = state == .on ? "lamp.desk.fill" : "lamp.desk"
        guard let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) else { return NSImage() }
        guard state == .notConnected else {
            symbol.isTemplate = true
            return symbol
        }
        let image = NSImage(size: symbol.size, flipped: false) { rect in
            symbol.draw(in: rect)
            let slash = NSBezierPath()
            slash.move(to: NSPoint(x: rect.minX + 1.5, y: rect.maxY - 1.5))
            slash.line(to: NSPoint(x: rect.maxX - 1.5, y: rect.minY + 1.5))
            slash.lineCapStyle = .round
            // Cut a gap around the slash, then draw it, so it stays readable over the lamp.
            NSGraphicsContext.current?.compositingOperation = .clear
            slash.lineWidth = 4
            slash.stroke()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            NSColor.black.setStroke()
            slash.lineWidth = 1.5
            slash.stroke()
            return true
        }
        image.isTemplate = true
        return image
    }
}
