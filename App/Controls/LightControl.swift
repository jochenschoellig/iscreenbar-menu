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
                Label(Self.valueText(state, isOn: isOn), systemImage: isOn ? "lightbulb.max.fill" : "lightbulb")
            }
            .disabled(!state.isConnected)
        }
        .displayName("iScreenBar")
        .description("Turns the light on or off and shows its brightness.")
    }

    private static func valueText(_ state: ControlShared.LampState, isOn: Bool) -> String {
        guard state.isConnected else { return String(localized: "Not Connected") }
        return isOn ? (Double(state.brightness) / 100).formatted(.percent.precision(.fractionLength(0)))
                    : String(localized: "Off")
    }

    struct Provider: ControlValueProvider {
        var previewValue: ControlShared.LampState {
            ControlShared.LampState(isConnected: true, isOn: true, brightness: 60)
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
