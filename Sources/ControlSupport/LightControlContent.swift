/// What the light control shows for a state, apart from the localised words: the symbol, the
/// value's parts and the symbol's colour. In this library so that it can be tested; the
/// extension turns it into the control.
public enum LightControlContent {
    /// The name of our lamp symbol in the extension's asset catalog: light in five levels of
    /// brightness, as in the menu bar (``levelSteps``), or off.
    public static func symbolName(for state: ControlShared.LampState, isOn: Bool) -> String {
        guard state.isConnected, isOn else { return "iscreenbar.off" }
        return "iscreenbar.level.\(level(forBrightness: state.brightness))"
    }

    /// The highest brightness, in percent, of each level, as for the menu bar icon.
    public static let levelSteps = [20, 40, 60, 80, 100]

    public static func level(forBrightness brightness: Int) -> Int {
        (levelSteps.firstIndex { brightness <= $0 } ?? levelSteps.count - 1) + 1
    }

    /// What follows the brightness in the value: the active mode, or else the colour
    /// temperature. Video mode wins when both modes are on.
    public enum Detail: Equatable, Sendable {
        case videoMode, autoLight
        case colorTemperature(kelvin: Int)
    }

    /// The value: no lamp, the light off, or its brightness and a detail ("33 %, Auto").
    public enum Value: Equatable, Sendable {
        case notConnected, off
        case on(brightness: Int, detail: Detail)
    }

    public static func value(for state: ControlShared.LampState, isOn: Bool) -> Value {
        guard state.isConnected else { return .notConnected }
        guard isOn else { return .off }
        let detail: Detail = state.isVideoModeOn ? .videoMode
            : state.isAutoLightOn ? .autoLight
            : .colorTemperature(kelvin: state.colorTemperature)
        return .on(brightness: state.brightness, detail: detail)
    }

    /// The symbol's colour while the light is on, red, green and blue from 0 to 1, following the
    /// colour temperature: amber at 2700 K to a clear light blue at 6500 K, interpolated between
    /// stops. The cool end is blue, not white, so that it stays visible on the white tile of a
    /// control that is on.
    public static func tint(forKelvin kelvin: Int) -> (red: Double, green: Double, blue: Double) {
        let stops: [(kelvin: Double, rgb: (Double, Double, Double))] = [
            (2700, (1.00, 0.55, 0.10)), (4000, (0.98, 0.70, 0.18)),
            (5000, (0.88, 0.76, 0.30)), (6500, (0.35, 0.60, 0.95))
        ]
        let k = min(max(Double(kelvin), stops[0].kelvin), stops[stops.count - 1].kelvin)
        let upper = stops.firstIndex { $0.kelvin >= k } ?? stops.count - 1
        let lower = max(upper - 1, 0)
        let (a, b) = (stops[lower], stops[upper])
        let t = b.kelvin == a.kelvin ? 0 : (k - a.kelvin) / (b.kelvin - a.kelvin)
        return (a.rgb.0 + (b.rgb.0 - a.rgb.0) * t, a.rgb.1 + (b.rgb.1 - a.rgb.1) * t,
                a.rgb.2 + (b.rgb.2 - a.rgb.2) * t)
    }
}
