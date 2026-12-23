import AppKit
import LampControl

/// The menu bar icon: the iScreenBar seen from the front, its light falling below it, drawn after
/// the rules of SF Symbols (`scripts/icon/make_symbol.py` writes the SVGs, and the same symbol as
/// SF Symbol templates for Control Center). Five levels of light follow the brightness:
/// the rays get shorter and move up to the lamp, down to a row of dots. No light while the lamp
/// is off, and the dark lamp dimmed while no lamp is connected, as macOS shows unavailable menu
/// bar items. Template images, so macOS tints them for the menu bar.
public enum MenuBarIcon {
    public enum State: Sendable, Equatable {
        case notConnected, off
        /// The light on, at level 1 (dimmest) to 5 (brightest).
        case on(level: Int)

        /// The level of light, nil while there is none.
        var level: Int? {
            if case .on(let level) = self { level } else { nil }
        }
    }

    /// The highest brightness, in percent, of each level: 1–20 % is level 1, 81–100 % level 5.
    public static let levelSteps = [20, 40, 60, 80, 100]

    /// The size of the SVG drawing in the menu bar: 95.74 × 62.6 units, scaled so that the bar is
    /// 32 px wide at 2×, as wide as the Wi-Fi symbol (chosen by the maintainer from 24, 28, 32 and
    /// 36 px shown in the menu bar). Every state has the same frame, so the bar stays in place.
    /// Not the SF Symbol templates: macOS crops each to its own drawing and rounds it to whole
    /// points, which moved the bar by half a pixel or more between states and squashed the flat
    /// off symbol to a thin line (observed on macOS 27).
    static let size = NSSize(width: 95.74 * scale, height: 62.6 * scale)
    private static let scale = 0.16 * 24 / 21 * 32 / 26

    /// The state for a lamp as the model shows it. `brightness` is the slider's value, so the
    /// icon follows a slider while it is dragged.
    public static func state(isConnected: Bool, isOn: Bool?, brightness: Int) -> State {
        guard isConnected else { return .notConnected }
        guard isOn == true else { return .off }
        return .on(level: level(forBrightness: brightness))
    }

    /// The level, 1–5, of a brightness in percent.
    public static func level(forBrightness brightness: Int) -> Int {
        (levelSteps.firstIndex { brightness <= $0 } ?? levelSteps.count - 1) + 1
    }

    /// The state for the lamp of a ``LampModel``.
    @MainActor
    public static func state(of lamp: LampModel) -> State {
        state(isConnected: lamp.isConnected, isOn: lamp.status?.isOn, brightness: lamp.brightness)
    }

    /// The icon for a state, from the SVG of its drawing.
    public static func image(for state: State) -> NSImage {
        let level = min(max(state.level ?? 1, 1), levelSteps.count)
        let name = state.level == nil ? "off" : "level\(level)"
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
        case .on: localized("iScreenBar, light on")
        }
    }
}
