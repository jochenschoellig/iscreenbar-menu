import AppIntents
import ControlSupport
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

    private static func tint(forKelvin kelvin: Int) -> Color {
        let rgb = LightControlContent.tint(forKelvin: kelvin)
        return Color(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }

    private static func symbol(_ state: ControlShared.LampState, isOn: Bool) -> String {
        LightControlContent.symbolName(for: state, isOn: isOn)
    }

    /// "33 %, Auto", "100 %, Video", "50 %, 3000 K", "Off" or "Not Connected".
    private static func valueText(_ state: ControlShared.LampState, isOn: Bool) -> String {
        switch LightControlContent.value(for: state, isOn: isOn) {
        case .notConnected: return String(localized: "Not Connected")
        case .off: return String(localized: "Off")
        case .on(let brightness, let detail):
            let percent = (Double(brightness) / 100).formatted(.percent.precision(.fractionLength(0)))
            let text = switch detail {
            case .videoMode: String(localized: "Video")
            case .autoLight: String(localized: "Auto")
            case .colorTemperature(let kelvin): "\(kelvin) K"
            }
            return "\(percent), \(text)"
        }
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
