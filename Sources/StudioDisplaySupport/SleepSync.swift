import AppKit
import iScreenBarKit

/// What ``SleepSync`` needs from the lamp. ``LampDevice`` provides it; tests use a fake.
@MainActor
public protocol LampPowerControl: AnyObject {
    /// Asks the lamp whether it is on and waits for the answer; nil if it does not answer.
    func fetchIsLampOn() async -> Bool?

    /// Turns the lamp on or off. Returns whether the command was accepted.
    @discardableResult
    func setLampPower(on: Bool) -> Bool
}

extension LampDevice: LampPowerControl {
    public func fetchIsLampOn() async -> Bool? {
        await fetchStatus()?.isOn
    }

    @discardableResult
    public func setLampPower(on: Bool) -> Bool {
        send(.power(on: on))
    }
}

/// Turns the lamp off when the displays go to sleep and back on when they wake.
///
/// On a Studio Display the lamp's USB port stays powered while the display sleeps, so the lamp
/// stays lit (observed with two Studio Displays and `pmset displaysleepnow`). On an iMac this is
/// not needed; enable it only when ``StudioDisplay/isConnected()`` is true.
///
/// Event-driven, without polling: it listens for the workspace notifications
/// `screensDidSleepNotification` and `screensDidWakeNotification`. macOS delivers them only to a
/// process running the application event loop (`NSApplication.run()`), which a menu bar app does.
///
/// When the displays sleep, it asks the lamp for its current state and turns it off only if it
/// is on. When they wake, it turns the lamp back on only if it turned it off; a lamp that was
/// already off stays off.
///
/// Not handled yet: the lamp's own presence detection while the displays sleep.
@MainActor
public final class SleepSync: NSObject {
    /// Whether the displays going to sleep turns the lamp off. Turning this off does not stop a
    /// lamp that was already turned off from being turned back on at wake.
    public var isEnabled: Bool

    /// Whether the lamp is off because the displays went to sleep.
    public private(set) var hasTurnedLampOff = false

    /// The work started by the last sleep notification; tests wait for it.
    private(set) var pendingSleepWork: Task<Void, Never>?

    private let lamp: LampPowerControl
    private let notificationCenter: NotificationCenter
    private var areDisplaysAsleep = false

    /// Starts listening for display sleep and wake.
    /// - Parameter notificationCenter: The workspace notification center; tests pass their own.
    public init(lamp: LampPowerControl, isEnabled: Bool = true,
                notificationCenter: NotificationCenter = NSWorkspace.shared.notificationCenter) {
        self.lamp = lamp
        self.isEnabled = isEnabled
        self.notificationCenter = notificationCenter
        super.init()
        notificationCenter.addObserver(self, selector: #selector(displaysDidSleep),
                                       name: NSWorkspace.screensDidSleepNotification, object: nil)
        notificationCenter.addObserver(self, selector: #selector(displaysDidWake),
                                       name: NSWorkspace.screensDidWakeNotification, object: nil)
    }

    isolated deinit {
        notificationCenter.removeObserver(self)
        pendingSleepWork?.cancel()
    }

    @objc private func displaysDidSleep() {
        guard !areDisplaysAsleep else { return }
        areDisplaysAsleep = true
        guard isEnabled, !hasTurnedLampOff else { return }
        pendingSleepWork = Task { await turnLampOffIfOn() }
    }

    @objc private func displaysDidWake() {
        areDisplaysAsleep = false
        guard hasTurnedLampOff else { return }
        hasTurnedLampOff = false
        lamp.setLampPower(on: true)
    }

    private func turnLampOffIfOn() async {
        let isOn = await lamp.fetchIsLampOn()
        // The displays may have woken while the lamp was answering.
        guard areDisplaysAsleep, !Task.isCancelled, isOn == true else { return }
        hasTurnedLampOff = lamp.setLampPower(on: false)
    }
}
