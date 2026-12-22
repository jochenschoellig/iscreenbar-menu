import AppKit

/// The menu bar icon, from SF Symbols only: a filled desk lamp while the light is on, an outlined
/// one while it is off, and the outlined one dimmed while no lamp is connected. Template images,
/// so macOS tints them for the menu bar.
public enum MenuBarIcon {
    public enum State: Sendable {
        case notConnected, off, on
    }

    public static func image(for state: State) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
        let symbol = NSImage(systemSymbolName: state == .on ? "lamp.desk.fill" : "lamp.desk",
                             accessibilityDescription: description(for: state))?
            .withSymbolConfiguration(configuration) ?? NSImage()
        symbol.isTemplate = true
        return symbol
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
