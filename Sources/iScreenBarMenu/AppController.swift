import AppKit
import iScreenBarKit
import LampControl
import LampMenuUI
import Observation
import ServiceManagement
import StudioDisplaySupport

/// Puts the app together: the lamp connection, the model the menu shows, Sleep Sync, the menu
/// bar icon's visibility and Open at Login. Reacts to events only: display wake, display
/// configuration changes, the lamp being plugged in or out, and the user opening the app.
@MainActor
@Observable
final class AppController: LampMenuHost {
    let lamp: LampModel

    /// Whether a Studio Display is connected; Sleep Sync is offered only then.
    private(set) var isStudioDisplayConnected: Bool

    /// The user's Sleep Sync setting. Takes effect only with a Studio Display.
    var isSleepSyncEnabled: Bool {
        didSet {
            settings.isSleepSyncEnabled = isSleepSyncEnabled
            updateSleepSync()
        }
    }

    /// When the menu bar icon is shown; see ``MenuBarIconVisibility``.
    let iconVisibility: MenuBarIconVisibility

    /// Whether the icon is in the menu bar. Removing it from the menu bar (⌘-drag) hides it.
    var isMenuBarIconInserted: Bool {
        get { iconVisibility.isInserted }
        set { if !newValue { iconVisibility.userHidIcon() } }
    }

    /// Whether the app opens at login, as registered with macOS.
    private(set) var opensAtLogin = false
    /// Why the last Open at Login change did not work, if it did not.
    private(set) var openAtLoginProblem: String?

    @ObservationIgnored private let device: LampDevice
    @ObservationIgnored private let settings: LampSettings
    @ObservationIgnored private let sleepSync: SleepSync
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    init() {
        let device = LampDevice()
        let settings = LampSettings()
        self.device = device
        self.settings = settings
        lamp = LampModel(device: device, settings: settings)
        iconVisibility = MenuBarIconVisibility(isLampConnected: device.isConnected)
        sleepSync = SleepSync(lamp: device, isEnabled: false)
        isStudioDisplayConnected = StudioDisplay.isConnected()
        isSleepSyncEnabled = settings.isSleepSyncEnabled
        updateSleepSync()
        updateOpenAtLoginState()
        lamp.onConnectionChange = { [iconVisibility] in iconVisibility.lampConnectionChanged($0) }

        let workspace = NSWorkspace.shared.notificationCenter
        observers.append(workspace.addObserver(forName: NSWorkspace.screensDidWakeNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                Task { await self.lamp.refreshUntilAnswered() }
            }
        })
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.isStudioDisplayConnected = StudioDisplay.isConnected()
                self.updateSleepSync()
            }
        })
    }

    /// The user opened the app, or opened it again while it was running: show the icon.
    func userOpenedApp() {
        iconVisibility.userOpenedApp()
    }

    /// Turns Open at Login on or off with macOS.
    func setOpensAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            openAtLoginProblem = nil
        } catch {
            openAtLoginProblem = error.localizedDescription
        }
        updateOpenAtLoginState()
    }

    /// Opens Login Items in System Settings, where the user approves or removes the app.
    func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    private func updateOpenAtLoginState() {
        let status = SMAppService.mainApp.status
        opensAtLogin = status == .enabled
        if status == .requiresApproval {
            openAtLoginProblem = "Allow iScreenBar in System Settings › General › Login Items."
        }
    }

    private func updateSleepSync() {
        sleepSync.isEnabled = isSleepSyncEnabled && isStudioDisplayConnected
    }
}
