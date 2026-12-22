import Foundation
import LampControl
import LampMenuUI
import Observation

/// Everything the menu needs besides the lamp, simulated: Studio Display, Sleep Sync and Open at
/// Login change nothing on the Mac. Settings go to their own defaults suite, so the demo leaves
/// the app's settings alone.
@MainActor
@Observable
final class DemoHost: LampMenuHost {
    static let defaultsSuite = "io.github.jochenschoellig.iscreenbar-menu.demo"

    let lamp: LampModel
    @ObservationIgnored let device: SimulatedLamp

    var isStudioDisplayConnected = true
    var isSleepSyncEnabled = true
    private(set) var opensAtLogin = false
    private(set) var openAtLoginProblem: String?
    /// Lets the demo show the menu as it looks when Open at Login is refused.
    var simulatesOpenAtLoginProblem = false {
        didSet { if !simulatesOpenAtLoginProblem { openAtLoginProblem = nil } }
    }

    init() {
        let device = SimulatedLamp(isConnected: true)
        self.device = device
        let defaults = UserDefaults(suiteName: Self.defaultsSuite) ?? .standard
        lamp = LampModel(device: device, settings: LampSettings(defaults: defaults))
    }

    func setOpensAtLogin(_ enabled: Bool) {
        if simulatesOpenAtLoginProblem {
            openAtLoginProblem = "Simulated: macOS needs your approval in Login Items."
        } else {
            opensAtLogin = enabled
        }
    }

    func openLoginItemsSettings() {
        simulatesOpenAtLoginProblem = false
        opensAtLogin = true
    }
}
