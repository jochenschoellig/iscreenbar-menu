import AppKit
import CameraSupport
import iScreenBarKit
import LampControl
import LampMenuUI
import Observation
import ServiceManagement
import StudioDisplaySupport

/// Puts the app together: the lamp connection, the model the menu shows, Sleep Sync, Camera
/// Sync, the menu bar icon's visibility and the login item. Reacts to events only: display wake,
/// display configuration changes, cameras starting or stopping, the lamp being plugged in or out,
/// and the user opening the app.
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

    /// The user's Camera Sync setting.
    var isCameraSyncEnabled: Bool {
        didSet {
            settings.isCameraSyncEnabled = isCameraSyncEnabled
            cameraSync.isEnabled = isCameraSyncEnabled
        }
    }

    /// When the menu bar icon is shown; see ``MenuBarIconVisibility``.
    let iconVisibility: MenuBarIconVisibility

    /// Whether the icon is in the menu bar. Removing it from the menu bar (⌘-drag) hides it.
    var isMenuBarIconInserted: Bool {
        get { iconVisibility.isInserted }
        set { if !newValue { iconVisibility.userHidIcon() } }
    }

    @ObservationIgnored private let device: LampDevice
    @ObservationIgnored private let settings: LampSettings
    @ObservationIgnored private let sleepSync: SleepSync
    @ObservationIgnored private let cameraSync: CameraSync
    @ObservationIgnored private var controlCenterBridge: ControlCenterBridge?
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
        isCameraSyncEnabled = settings.isCameraSyncEnabled
        cameraSync = CameraSync(lamp: lamp, camera: CameraActivity(), isEnabled: settings.isCameraSyncEnabled)
        updateSleepSync()
        addLoginItemOnce()
        lamp.onConnectionChange = { [iconVisibility] in iconVisibility.lampConnectionChanged($0) }
        controlCenterBridge = ControlCenterBridge(lamp: lamp)
        // A lamp that is already plugged in never reports a connection change, so read its status
        // now; otherwise the icon shows the light off until the menu is opened.
        if device.isConnected {
            Task { [lamp] in await lamp.refreshUntilAnswered(at: LampModel.launchRefreshTimes) }
        }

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

    /// Adds the app to the login items on its first launch, so that it starts hidden at login
    /// and waits for the lamp. Never again after that: whoever removes it in System Settings ›
    /// General › Login Items & Extensions keeps it removed. If macOS refuses, the next launch
    /// tries again.
    private func addLoginItemOnce() {
        guard !settings.hasAddedLoginItem else { return }
        do {
            try SMAppService.mainApp.register()
            settings.hasAddedLoginItem = true
        } catch {
            // Nothing to show: the app works the same without the login item.
        }
    }

    private func updateSleepSync() {
        sleepSync.isEnabled = isSleepSyncEnabled && isStudioDisplayConnected
    }
}
