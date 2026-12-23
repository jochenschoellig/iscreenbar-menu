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
    /// is not available, placed by ``framed(_:)``.
    public static func image(for state: State, symbolBundle: Bundle = .main) -> NSImage {
        let level = min(max(state.level ?? 1, 1), levelSteps.count)
        let image = drawing(state.level == nil ? nil : level, symbolBundle: symbolBundle) ?? NSImage()
        let result = framed(image)
        result.isTemplate = true
        result.accessibilityDescription = description(for: state)
        return result
    }

    /// The drawing of a level, or of the light off for `nil`, as the catalog or the SVG has it.
    private static func drawing(_ level: Int?, symbolBundle: Bundle) -> NSImage? {
        let symbolName = level.map { "iscreenbar.level.\($0)" } ?? "iscreenbar.off"
        if let symbol = NSImage(symbolName: symbolName, bundle: symbolBundle, variableValue: 1)?
            .withSymbolConfiguration(symbolConfiguration) {
            return symbol
        }
        let name = level.map { "level\($0)" } ?? "off"
        guard let url = Bundle.module.url(forResource: "MenuBarIcon-\(name)", withExtension: "svg"),
              let image = NSImage(contentsOf: url) else { return nil }
        image.size = size
        return image
    }

    /// The size every state is drawn in. Each symbol is only as large as its drawing (off 18 × 5 pt,
    /// level 2 17 × 10 pt at ``symbolConfiguration``), and the menu bar centres each one: the lamp
    /// then moved between states, and the flat off symbol was squashed to a thin line without its
    /// mount (observed on macOS 27).
    static let frameSize = NSSize(width: 20, height: 16)

    /// The lamp's bar in every framed state, in pixels at 2×: its top row and its centre. With the
    /// bar there, level 5, the tallest drawing (18 × 14 pt), sits in the middle of ``frameSize``.
    static let barTop = 7
    static let barCenter = 20

    /// A drawing in ``frameSize``, moved so that its bar, the first row whose longest run of
    /// pixels spans half the drawing, has its top row at ``barTop`` and its centre at
    /// ``barCenter``, in whole pixels at 2×.
    static func framed(_ image: NSImage) -> NSImage {
        let scale = 2.0
        let bar = barBox(of: image, scale: scale)
        let origin = NSPoint(x: (Double(barCenter) - bar.midX) / scale, y: Double(barTop - bar.top) / scale)
        return NSImage(size: frameSize, flipped: true) { _ in
            image.draw(in: NSRect(origin: origin, size: image.size), from: .zero, operation: .sourceOver,
                       fraction: 1, respectFlipped: true, hints: nil)
            return true
        }
    }

    /// The bar of a drawing rasterised at `scale`, from the top: its top row and its centre in
    /// pixels, the centre rounded to whole pixels.
    static func barBox(of image: NSImage, scale: Double) -> (top: Int, midX: Double) {
        let width = Int((image.size.width * scale).rounded(.up))
        let height = Int((image.size.height * scale).rounded(.up))
        guard width > 0, height > 0,
              let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { return (0, 0) }
        rep.size = image.size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: image.size))
        NSGraphicsContext.restoreGraphicsState()
        // Rows from the top: the bitmap's row 0 is its top.
        for y in 0..<height {
            var best = (start: 0, length: 0), start = -1
            for x in 0...width {
                let opaque = x < width && (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.5
                if opaque, start < 0 { start = x }
                if !opaque, start >= 0 {
                    if x - start > best.length { best = (start, x - start) }
                    start = -1
                }
            }
            if best.length * 2 >= width {
                return (y, (Double(best.start) + Double(best.length) / 2).rounded())
            }
        }
        return (0, Double(width) / 2)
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
