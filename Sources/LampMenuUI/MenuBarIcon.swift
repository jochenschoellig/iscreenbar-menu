import AppKit
import LampControl

/// The menu bar icon: the iScreenBar seen from the front, its light falling below it, drawn after
/// the rules of SF Symbols (`scripts/icon/make_symbol.py` writes the SVGs, and the same symbol as
/// SF Symbol templates in the app's asset catalog). Five levels of light follow the brightness:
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

    /// How the symbol is drawn in the menu bar: the size and weight at which macOS draws the same
    /// symbol for a Control Center control placed in the menu bar. Measured on macOS 27 at 2×: the
    /// control shows level 2 at 24 × 15 px and off at 24 × 5 px, as the symbol does at 14 pt medium.
    static var symbolConfiguration: NSImage.SymbolConfiguration {
        NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
    }

    /// The size of the SVG drawing, used where the symbol templates are not compiled in (the demo
    /// and the tests build with SwiftPM): 95.74 × 62.6 units, scaled so that its lamp is as wide as
    /// the symbol at ``symbolConfiguration`` (24 px at 2× for 21 px at 0.16 pt per unit).
    static let size = NSSize(width: 95.74 * 0.16 * 24 / 21, height: 62.6 * 0.16 * 24 / 21)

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

    /// The icon for a state: the app's SF Symbol template (`iscreenbar.<state>` in its asset
    /// catalog) at ``symbolConfiguration``, or the SVG of the same drawing where the app's catalog
    /// is not available.
    public static func image(for state: State, symbolBundle: Bundle = .main) -> NSImage {
        let level = min(max(state.level ?? 1, 1), levelSteps.count)
        let symbolName = state.level == nil ? "iscreenbar.off" : "iscreenbar.level.\(level)"
        if let symbol = NSImage(symbolName: symbolName, bundle: symbolBundle, variableValue: 1)?
            .withSymbolConfiguration(symbolConfiguration) {
            symbol.isTemplate = true
            symbol.accessibilityDescription = description(for: state)
            return symbol
        }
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
