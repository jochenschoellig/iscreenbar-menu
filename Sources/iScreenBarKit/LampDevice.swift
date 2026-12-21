import Foundation

/// A connection to one BenQ iScreenBar over USB.
///
/// Create it on the main thread; it connects right away if a lamp is attached. Send commands
/// with ``send(_:)``. The lamp does not report changes on its own: call ``requestStatus()`` and
/// the answer arrives through ``onStatusChange`` and ``status``.
///
/// ```swift
/// let lamp = LampDevice()
/// lamp.onStatusChange = { status in print(status.brightness) }
/// lamp.send(.power(on: true))
/// lamp.send(.brightness(percent: 60))
/// lamp.requestStatus()
/// ```
///
/// The lamp's HID interface is rebuilt when it is unplugged or the Mac wakes from sleep, which
/// invalidates the connection. A command that fails is therefore retried once after reconnecting.
@MainActor
public final class LampDevice {
    /// The last status the lamp reported, or nil if it has not answered since connecting.
    public private(set) var status: LampStatus?

    /// Called on the main thread with every status report that differs from ``status``.
    public var onStatusChange: ((LampStatus) -> Void)?

    /// Whether a lamp was found and opened at the last connection attempt.
    public private(set) var isConnected = false

    private let connection: LampConnection
    /// Callers of ``fetchStatus(timeout:)`` waiting for the next status report.
    private var statusWaiters: [UUID: CheckedContinuation<LampStatus?, Never>] = [:]

    /// Connects to the first attached iScreenBar, if any.
    public convenience init() {
        self.init(connection: IOKitLampConnection())
    }

    init(connection: LampConnection) {
        self.connection = connection
        isConnected = open()
    }

    isolated deinit {
        connection.close()
    }

    /// Sends `command` to the lamp, reconnecting and retrying once if the write fails.
    /// Returns whether the lamp accepted the report; that does not prove the light changed.
    @discardableResult
    public func send(_ command: LampCommand) -> Bool {
        let report = LampProtocol.outputReport(for: command)
        if isConnected, connection.write(report) { return true }
        return reconnect() && connection.write(report)
    }

    /// Asks the lamp for its status. The answer arrives through ``onStatusChange``.
    @discardableResult
    public func requestStatus() -> Bool {
        send(.requestStatus)
    }

    /// Asks the lamp for its status and waits for the answer.
    ///
    /// Use this when a decision needs the lamp's current state, for example before switching it
    /// automatically: ``status`` may be out of date, because the lamp does not report changes
    /// made with its own buttons.
    ///
    /// - Parameter timeout: How long to wait for the answer.
    /// - Returns: The reported status, or nil if the request failed or no answer came in time.
    public func fetchStatus(timeout: Duration = .milliseconds(500)) async -> LampStatus? {
        let id = UUID()
        return await withCheckedContinuation { continuation in
            statusWaiters[id] = continuation
            guard requestStatus() else {
                resumeStatusWaiter(id, with: nil)
                return
            }
            Task { [weak self] in
                try? await Task.sleep(for: timeout)
                self?.resumeStatusWaiter(id, with: nil)
            }
        }
    }

    /// Closes the connection and looks for the lamp again. Clears ``status`` if no lamp is found.
    @discardableResult
    public func reconnect() -> Bool {
        connection.close()
        isConnected = open()
        if !isConnected { status = nil }
        return isConnected
    }

    private func open() -> Bool {
        connection.open { [weak self] report in self?.receive(report) }
    }

    private func receive(_ report: [UInt8]) {
        guard let newStatus = LampStatus(report: report) else { return }
        let hasChanged = newStatus != status
        status = newStatus
        let waiters = statusWaiters
        statusWaiters = [:]
        waiters.values.forEach { $0.resume(returning: newStatus) }
        if hasChanged { onStatusChange?(newStatus) }
    }

    private func resumeStatusWaiter(_ id: UUID, with status: LampStatus?) {
        statusWaiters.removeValue(forKey: id)?.resume(returning: status)
    }
}
