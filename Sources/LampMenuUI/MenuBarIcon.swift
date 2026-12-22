import AppKit
import LampControl

/// The menu bar icon: the iScreenBar seen from the front, its light falling below it, drawn in
/// the style of SF Symbols (`scripts/icon/make_symbol.py` writes the SVGs; the app icon uses the
/// same drawing). Three rays while the light is bright, three dots while it is dim, none while it
/// is off, and the dark lamp dimmed while no lamp is connected, as macOS shows unavailable menu
/// bar items. Template images, so macOS tints them for the menu bar.
public enum MenuBarIcon {
    public enum State: Sendable, Equatable {
        case notConnected, off, dim, bright
    }

    /// Below this brightness, in percent, the light counts as dim.
    public static let dimBelow = 40

    /// The size of the drawing: 128 × 66 units at 100 units per point of the 16 pt that the
    /// keyboard brightness item uses, measured in the menu bar of macOS 27.
    static let size = NSSize(width: 128 * 0.16, height: 66 * 0.16)

    /// The state for a lamp as the model shows it. `brightness` is the slider's value, so the
    /// icon follows a slider while it is dragged.
    public static func state(isConnected: Bool, isOn: Bool?, brightness: Int) -> State {
        guard isConnected else { return .notConnected }
        guard isOn == true else { return .off }
        return brightness < dimBelow ? .dim : .bright
    }

    /// The state for the lamp of a ``LampModel``.
    @MainActor
    public static func state(of lamp: LampModel) -> State {
        state(isConnected: lamp.isConnected, isOn: lamp.status?.isOn, brightness: lamp.brightness)
    }

    public static func image(for state: State) -> NSImage {
        let name = switch state {
        case .bright: "bright"
        case .dim: "dim"
        case .off, .notConnected: "off"
        }
        guard let url = Bundle.module.url(forResource: "MenuBarIcon-\(name)", withExtension: "svg"),
              let image = NSImage(contentsOf: url) else { return NSImage() }
        image.size = size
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
        case .dim, .bright: localized("iScreenBar, light on")
        }
    }
}
