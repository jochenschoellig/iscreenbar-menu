import Foundation
import LampControl
import Observation
import WidgetKit

/// Connects the lamp to the Control Center extension: writes the lamp's state to the app group
/// whenever it changes and reloads the control, and switches the light when the control asks
/// through a Darwin notification. Event-driven: it follows the model's observed state.
@MainActor
final class ControlCenterBridge {
    private let lamp: LampModel
    private var lastState: ControlShared.LampState?

    init(lamp: LampModel) {
        self.lamp = lamp
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()
        for name in [ControlShared.turnOnNotification, ControlShared.turnOffNotification] {
            CFNotificationCenterAddObserver(center, observer, { _, observer, name, _, _ in
                guard let observer, let name else { return }
                let bridge = Unmanaged<ControlCenterBridge>.fromOpaque(observer).takeUnretainedValue()
                let on = name.rawValue as String == ControlShared.turnOnNotification
                DispatchQueue.main.async { MainActor.assumeIsolated { bridge.lamp.setPower(on: on) } }
            }, name as CFString, nil, .deliverImmediately)
        }
        publish()
    }

    /// Writes the state if it changed and registers for the next change.
    private func publish() {
        let state = withObservationTracking {
            ControlShared.LampState(isConnected: lamp.isConnected, isOn: lamp.status?.isOn ?? false,
                                    brightness: lamp.brightness, colorTemperature: lamp.colorTemperature,
                                    isAutoLightOn: lamp.status?.isAutoLightOn ?? false,
                                    isVideoModeOn: lamp.status?.isVideoModeOn ?? false)
        } onChange: { [weak self] in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.publish() } }
        }
        guard state != lastState else { return }
        lastState = state
        state.write()
        ControlCenter.shared.reloadControls(ofKind: ControlShared.lightControlKind)
    }
}
