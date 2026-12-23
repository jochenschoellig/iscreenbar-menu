import AppIntents
import SwiftUI
import WidgetKit

@main
struct ControlsBundle: WidgetBundle {
    var body: some Widget {
        LightControl()
    }
}

/// The light as a switch in Control Center and the menu bar. Its value shows the brightness.
struct LightControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: ControlShared.lightControlKind, provider: Provider()) { state in
            ControlWidgetToggle("iScreenBar", isOn: state.isOn, action: SetLightIntent()) { isOn in
                Label(Self.valueText(state, isOn: isOn), image: Self.symbol(state, isOn: isOn))
            }
            .disabled(!state.isConnected)
            .tint(Self.tint(forKelvin: state.colorTemperature))
        }
        .displayName("iScreenBar")
        .description("Turns the light on or off and shows its brightness.")
    }

    /// The symbol's colour while the light is on, following the colour temperature: amber at
    /// 2700 K to a clear light blue at 6500 K. The cool end is blue, not white, so that it stays
    /// visible on the white tile of a control that is on.
    static func tint(forKelvin kelvin: Int) -> Color {
        let stops: [(kelvin: Double, rgb: (Double, Double, Double))] = [
            (2700, (1.00, 0.55, 0.10)), (4000, (0.98, 0.70, 0.18)),
            (5000, (0.88, 0.76, 0.30)), (6500, (0.35, 0.60, 0.95))
        ]
        let k = min(max(Double(kelvin), stops.first!.kelvin), stops.last!.kelvin)
        let upper = stops.firstIndex { $0.kelvin >= k } ?? stops.count - 1
        let lower = max(upper - 1, 0)
        let (a, b) = (stops[lower], stops[upper])
        let t = b.kelvin == a.kelvin ? 0 : (k - a.kelvin) / (b.kelvin - a.kelvin)
        return Color(red: a.rgb.0 + (b.rgb.0 - a.rgb.0) * t,
                     green: a.rgb.1 + (b.rgb.1 - a.rgb.1) * t,
                     blue: a.rgb.2 + (b.rgb.2 - a.rgb.2) * t)
    }

    /// Our lamp symbol, as in the menu bar: light in five levels of brightness, or off.
    private static func symbol(_ state: ControlShared.LampState, isOn: Bool) -> String {
        guard state.isConnected, isOn else { return "iscreenbar.off" }
        let level = min(5, max(1, (state.brightness + 19) / 20))
        return "iscreenbar.level.\(level)"
    }

    private static func valueText(_ state: ControlShared.LampState, isOn: Bool) -> String {
        guard state.isConnected else { return String(localized: "Not Connected") }
        guard isOn else { return String(localized: "Off") }
        // The brightness, then the active mode, or else the colour temperature: "33 %, Auto",
        // "100 %, Video", "50 %, 3000 K". Video mode wins when both modes are on.
        let brightness = (Double(state.brightness) / 100).formatted(.percent.precision(.fractionLength(0)))
        let detail = state.isVideoModeOn ? String(localized: "Video")
            : state.isAutoLightOn ? String(localized: "Auto")
            : "\(state.colorTemperature) K"
        return "\(brightness), \(detail)"
    }

    struct Provider: ControlValueProvider {
        var previewValue: ControlShared.LampState {
            ControlShared.LampState(isConnected: true, isOn: true, brightness: 60, colorTemperature: 4000)
        }

        func currentValue() async throws -> ControlShared.LampState {
            // Diagnostics for the test branch: how often and when macOS asks for the value.
            let d = ControlShared.defaults
            d?.set((d?.integer(forKey: "diagProviderCalls") ?? 0) + 1, forKey: "diagProviderCalls")
            d?.set(Date().timeIntervalSince1970, forKey: "diagProviderLastCall")
            return ControlShared.LampState.read()
        }
    }
}

/// Asks the app to switch the light; the app talks to the lamp and updates the control.
struct SetLightIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Turn the Light On or Off"

    @Parameter(title: "Light On")
    var value: Bool

    func perform() async throws -> some IntentResult {
        ControlShared.post(value ? ControlShared.turnOnNotification : ControlShared.turnOffNotification)
        return .result()
    }
}
