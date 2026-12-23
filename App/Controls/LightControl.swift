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
        }
        .displayName("iScreenBar")
        .description("Turns the light on or off and shows its brightness.")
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
            ControlShared.LampState.read()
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
