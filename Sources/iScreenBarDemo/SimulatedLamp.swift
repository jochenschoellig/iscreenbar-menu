import Foundation
import iScreenBarKit
import LampControl

/// A lamp in memory for the demo. It answers commands the way the iScreenBar does: it ignores
/// brightness, colour temperature and auto light while off, a brightness ends auto light, and it
/// reports its status after each command. With auto light it moves to a brightness of its own a
/// moment after the command, as the lamp does once it has measured the room. It never talks to a
/// real lamp.
@MainActor
final class SimulatedLamp: LampDeviceControlling {
    private(set) var status: LampStatus?
    private(set) var isConnected: Bool
    var onStatusChange: ((LampStatus) -> Void)?
    var onConnectionChange: ((Bool) -> Void)?

    /// The lamp's state, kept while it is unplugged.
    private var state = LampStatus(isOn: true, isAutoLightOn: false, isPresenceDetectionOn: false, isVideoModeOn: UserDefaults.standard.bool(forKey: "DemoVideoMode"),
                                   brightness: 60, colorTemperature: 4000, backColorTemperature: 4000)

    init(isConnected: Bool) {
        self.isConnected = isConnected
        status = isConnected ? state : nil
    }

    /// Plugs the simulated lamp in or unplugs it.
    func setConnected(_ connected: Bool) {
        guard connected != isConnected else { return }
        isConnected = connected
        status = connected ? state : nil
        onConnectionChange?(connected)
    }

    @discardableResult
    func send(_ command: LampCommand) -> Bool {
        guard isConnected else { return false }
        switch command {
        case .requestStatus:
            report()
        case let .power(on):
            state.isOn = on
        case let .brightness(percent):
            guard state.isOn else { break }
            state.brightness = percent
            state.isAutoLightOn = false
        case let .colorTemperature(kelvin):
            guard state.isOn else { break }
            state.colorTemperature = kelvin
            state.backColorTemperature = kelvin
        case .enableAutoLight:
            guard state.isOn else { break }
            state.isAutoLightOn = true
            autoLightStart = .now
        case let .presenceDetection(on, _, _), let .presenceDetectionSwitch(on):
            state.isPresenceDetectionOn = on
        case let .videoMode(on):
            state.isVideoModeOn = on
        }
        return true
    }

    func fetchStatus(timeout: Duration) async -> LampStatus? {
        settleAutoLight()
        return isConnected ? state : nil
    }

    /// The brightness auto light chooses for the simulated room, and how long it takes to get there.
    private static let autoLightBrightness = 72
    private static let autoLightDelay: Duration = .milliseconds(800)
    private var autoLightStart: ContinuousClock.Instant?

    private func settleAutoLight() {
        guard state.isAutoLightOn, let start = autoLightStart, .now - start >= Self.autoLightDelay else { return }
        state.brightness = Self.autoLightBrightness
        autoLightStart = nil
    }

    /// Reports the status a moment later, as the USB lamp does.
    private func report() {
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(30))
            guard let self, self.isConnected else { return }
            self.settleAutoLight()
            self.status = self.state
            self.onStatusChange?(self.state)
        }
    }
}
