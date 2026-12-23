import Foundation
import LampControl
import LampMenuUI
import Observation

/// Everything the menu needs besides the lamp, simulated: Studio Display, Sleep Sync and Camera
/// Sync change nothing on the Mac. Settings go to their own defaults suite, so the demo leaves
/// the app's settings alone.
@MainActor
@Observable
final class DemoHost: LampMenuHost {
    static let defaultsSuite = "io.github.jochenschoellig.iscreenbar-menu.demo"

    let lamp: LampModel
    @ObservationIgnored let device: SimulatedLamp

    var isStudioDisplayConnected = true
    var isSleepSyncEnabled = true
    var isCameraSyncEnabled = false

    /// The state the menu bar icon shows for the simulated lamp.
    var iconState: MenuBarIcon.State {
        MenuBarIcon.state(of: lamp)
    }

    init() {
        let device = SimulatedLamp(isConnected: true)
        self.device = device
        let defaults = UserDefaults(suiteName: Self.defaultsSuite) ?? .standard
        lamp = LampModel(device: device, settings: LampSettings(defaults: defaults))
    }
}
