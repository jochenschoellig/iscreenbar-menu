import iScreenBarKit

/// What ``LampModel`` needs from the lamp. ``LampDevice`` provides it; tests use a fake.
@MainActor
public protocol LampDeviceControlling: AnyObject {
    /// The last status the lamp reported, or nil if unknown.
    var status: LampStatus? { get }

    /// Whether a lamp was found at the last connection attempt.
    var isConnected: Bool { get }

    /// Called with every status report that differs from ``status``.
    var onStatusChange: ((LampStatus) -> Void)? { get set }

    /// Called when the lamp is plugged in or unplugged.
    var onConnectionChange: ((Bool) -> Void)? { get set }

    /// Sends a command, reconnecting once if needed. Returns whether it was accepted.
    @discardableResult
    func send(_ command: LampCommand) -> Bool

    /// Asks for the status and waits for the answer; nil if none came in time.
    func fetchStatus(timeout: Duration) async -> LampStatus?
}

extension LampDevice: LampDeviceControlling {}
