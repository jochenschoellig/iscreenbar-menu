import AppKit

/// The menu bar icon, from SF Symbols only: the brightness symbols of the keyboard brightness
/// item, turned upside down so that the light shines down like the lamp's. `light.max` while the
/// light is on, `light.min` while it is off, and `light.min` dimmed while no lamp is connected.
/// Template images, so macOS tints them for the menu bar.
public enum MenuBarIcon {
    public enum State: Sendable {
        case notConnected, off, on
    }

    /// The size of the keyboard brightness item's symbol, measured in the menu bar of macOS 27.
    static let pointSize: CGFloat = 16

    public static func image(for state: State) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .regular)
        guard let symbol = NSImage(systemSymbolName: state == .on ? "light.max" : "light.min",
                                   accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) else { return NSImage() }
        let image = NSImage(size: symbol.size, flipped: false) { rect in
            // Turned about the image's centre the symbol sits half a point higher than the
            // keyboard brightness symbol; moved down to its height.
            let transform = NSAffineTransform()
            transform.translateX(by: rect.width, yBy: rect.height - 0.5)
            transform.rotate(byDegrees: 180)
            transform.concat()
            symbol.draw(in: rect)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = description(for: state)
        return image
    }

    /// Whether the icon is shown dimmed, as macOS shows unavailable menu bar items.
    public static func isDimmed(_ state: State) -> Bool { state == .notConnected }

    public static func description(for state: State) -> String {
        switch state {
        case .notConnected: localized("iScreenBar, lamp not connected")
        case .off: localized("iScreenBar, light off")
        case .on: localized("iScreenBar, light on")
        }
    }
}
