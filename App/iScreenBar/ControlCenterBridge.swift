import ControlSupport
import Darwin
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
    private var pendingReload: Task<Void, Never>?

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
        restartExtensionAfterUpdate()
        publish()
    }

    /// On the first launch of a new build, ends the extension's process if one still runs: macOS
    /// keeps the process of the build before an update and shows the old control until it ends
    /// (observed on macOS 27). The system starts the new extension when it next needs the control,
    /// and ``publish()`` asks for that.
    private func restartExtensionAfterUpdate() {
        let key = "controlsExtensionBuild"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        guard UserDefaults.standard.string(forKey: key) != build else { return }
        UserDefaults.standard.set(build, forKey: key)
        // By the end of the path only: after an update the old build's files are gone or in the
        // Trash, and the system reports that place for the old process (observed on macOS 27).
        let executable = "/iScreenBar Controls.appex/Contents/MacOS/iScreenBar Controls"
        for pid in Self.processes(withExecutableEnding: executable) where pid != getpid() {
            kill(pid, SIGTERM)
        }
    }

    /// The processes of this user whose executable path ends with `suffix`.
    private static func processes(withExecutableEnding suffix: String) -> [pid_t] {
        let count = proc_listallpids(nil, 0)
        guard count > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(count) * 2)
        let filled = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        guard filled > 0 else { return [] }
        let buffer = UnsafeMutablePointer<CChar>.allocate(capacity: Int(MAXPATHLEN) * 4)
        defer { buffer.deallocate() }
        var info = proc_bsdshortinfo()
        let size = Int32(MemoryLayout<proc_bsdshortinfo>.size)
        return pids.prefix(Int(filled)).filter { pid in
            pid > 0 && proc_pidinfo(pid, PROC_PIDT_SHORTBSDINFO, 0, &info, size) == size
                && info.pbsi_uid == getuid()
                && proc_pidpath(pid, buffer, UInt32(MAXPATHLEN) * 4) > 0
                && String(cString: buffer).hasSuffix(suffix)
        }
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
        // One reload half a second after the last change: dragging a slider changes the state
        // many times a second, and the system may throttle a flood of reloads.
        pendingReload?.cancel()
        pendingReload = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            ControlCenter.shared.reloadControls(ofKind: ControlShared.lightControlKind)
        }
    }
}
