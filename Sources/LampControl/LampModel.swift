import Foundation
import Observation
import iScreenBarKit

/// The app's view of the lamp: the state the menu shows and the actions it offers.
///
/// The lamp does not report changes on its own, and nothing here polls. The status is read when
/// the menu opens (``refresh()``), after every command, and in a short series after the displays
/// wake and after the lamp is plugged in (``refreshUntilAnswered()``), because the lamp does not
/// answer for a few seconds after waking (observed: no answer 1 s after wake, answers from about
/// 3 s). After auto light is turned on it is read a few more times (``autoLightRefreshTimes``):
/// the lamp measures the room and only then moves to its new brightness, so the status read right
/// after the command still shows the old one.
///
/// Lamp behaviour this model follows (see iScreenBarKit):
/// - While the lamp is off it ignores brightness, colour temperature and auto light, so the
///   model turns it on first and sends those commands after ``turnOnDelay``.
/// - Setting a brightness ends auto light; turning auto light off sends the current brightness.
@MainActor
@Observable
public final class LampModel {
    /// How long to wait after turning the lamp on before sending a command it ignores while off.
    public static let turnOnDelay: Duration = .milliseconds(500)
    /// How long to wait for a status answer.
    public static let statusTimeout: Duration = .milliseconds(500)
    /// When ``refreshUntilAnswered()`` asks for the status, counted from its start.
    public static let wakeRefreshTimes: [Duration] = [.seconds(1), .seconds(2), .seconds(4), .seconds(8)]
    /// When ``refreshUntilAnswered(at:)`` asks for the status when the app starts with the lamp
    /// connected: at once, then as after a wake, because nothing else reads it before the menu opens.
    public static let launchRefreshTimes: [Duration] = [.zero] + wakeRefreshTimes
    /// When the status is read after auto light is turned on, counted from the command, so that the
    /// slider follows the brightness the lamp chooses.
    public static let autoLightRefreshTimes: [Duration] = [.milliseconds(500), .seconds(1), .seconds(2), .seconds(4)]

    /// Whether a lamp is connected.
    public private(set) var isConnected: Bool
    /// The lamp's state as last reported, updated right away after own commands.
    public private(set) var status: LampStatus?
    /// The brightness the slider shows, in percent. Follows the lamp except while dragging.
    public private(set) var brightness = 50
    /// The colour temperature the slider shows, in kelvin. Follows the lamp except while dragging.
    public private(set) var colorTemperature = 4000

    /// The away time sent with presence detection; resent when changed while it is on.
    public var presenceAwayMinutes: Int {
        didSet {
            settings.presenceAwayMinutes = presenceAwayMinutes
            resendPresenceDetectionIfOn()
        }
    }

    /// The sensitivity sent with presence detection; resent when changed while it is on.
    public var presenceSensitivity: PresenceSensitivity {
        didSet {
            settings.presenceSensitivity = presenceSensitivity
            resendPresenceDetectionIfOn()
        }
    }

    @ObservationIgnored private let device: LampDeviceControlling
    @ObservationIgnored private let settings: LampSettings
    @ObservationIgnored private let wait: @MainActor (Duration) async -> Void
    @ObservationIgnored private let dragSendInterval: Duration
    @ObservationIgnored private var isDraggingBrightness = false
    @ObservationIgnored private var isDraggingColorTemperature = false
    @ObservationIgnored private var lastDragSend: ContinuousClock.Instant?
    /// Commands waiting for the lamp to finish turning on, at most one per kind, in order.
    @ObservationIgnored private var commandsAfterTurnOn: [(kind: CommandKind, command: LampCommand)] = []
    @ObservationIgnored private var turnOnTask: Task<Void, Never>?
    @ObservationIgnored private var autoLightRefreshTask: Task<Void, Never>?

    private enum CommandKind {
        case brightness, colorTemperature, autoLight
    }

    /// - Parameters:
    ///   - wait: Suspends for a duration; tests pass one that returns at once.
    ///   - dragSendInterval: Minimum time between commands while a slider is dragged.
    public init(device: LampDeviceControlling, settings: LampSettings,
                wait: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) },
                dragSendInterval: Duration = .milliseconds(50)) {
        self.device = device
        self.settings = settings
        self.wait = wait
        self.dragSendInterval = dragSendInterval
        isConnected = device.isConnected
        presenceAwayMinutes = settings.presenceAwayMinutes
        presenceSensitivity = settings.presenceSensitivity
        if let status = device.status { apply(status) }
        device.onStatusChange = { [weak self] status in self?.apply(status) }
        device.onConnectionChange = { [weak self] isConnected in self?.connectionChanged(isConnected) }
    }

    /// Called when the lamp is plugged in or unplugged, after the model has updated.
    @ObservationIgnored public var onConnectionChange: ((Bool) -> Void)?

    // MARK: Reading the status

    /// Asks the lamp for its status and shows it.
    public func refresh() async {
        if let status = await device.fetchStatus(timeout: Self.statusTimeout) { apply(status) }
        isConnected = device.isConnected
    }

    /// Asks for the status at `times` until the lamp answers. Use after the displays woke or the
    /// lamp was plugged in (``wakeRefreshTimes``), and when the app starts (``launchRefreshTimes``).
    public func refreshUntilAnswered(at times: [Duration] = wakeRefreshTimes) async {
        var elapsed = Duration.zero
        for time in times {
            if time > elapsed { await wait(time - elapsed) }
            elapsed = time
            if let status = await device.fetchStatus(timeout: Self.statusTimeout) {
                apply(status)
                break
            }
        }
        isConnected = device.isConnected
    }

    // MARK: Commands

    /// Turns the light on or off.
    public func setPower(on: Bool) {
        if !on {
            stopAutoLightRefresh()
            turnOnTask?.cancel()
            turnOnTask = nil
            commandsAfterTurnOn = []
        }
        send(.power(on: on))
        status?.isOn = on
    }

    /// Sets the brightness. Call with `isFinal: false` while a slider is dragged and with
    /// `isFinal: true` when it is released; while dragging, commands are sent at most every
    /// `dragSendInterval`. Ends auto light, as on the lamp.
    public func setBrightness(_ percent: Int, isFinal: Bool) {
        brightness = percent.clamped(to: LampProtocol.brightnessRange)
        isDraggingBrightness = !isFinal
        stopAutoLightRefresh()
        guard isFinal || mayDragSend() else { return }
        sendWhenOn(.brightness, .brightness(percent: brightness))
        status?.isAutoLightOn = false
        status?.brightness = brightness
    }

    /// Sets the colour temperature, rounded to 100 K. `isFinal` works as for ``setBrightness(_:isFinal:)``.
    public func setColorTemperature(_ kelvin: Int, isFinal: Bool) {
        let rounded = Int((Double(kelvin) / 100).rounded()) * 100
        colorTemperature = rounded.clamped(to: LampProtocol.colorTemperatureRange)
        isDraggingColorTemperature = !isFinal
        guard isFinal || mayDragSend() else { return }
        sendWhenOn(.colorTemperature, .colorTemperature(kelvin: colorTemperature))
        status?.colorTemperature = colorTemperature
    }

    /// Turns the lamp's auto light on, or off by sending the current brightness.
    public func setAutoLight(on: Bool) {
        stopAutoLightRefresh()
        if on {
            sendWhenOn(.autoLight, .enableAutoLight)
            refreshAfterAutoLight()
        } else {
            sendWhenOn(.brightness, .brightness(percent: brightness))
        }
        status?.isAutoLightOn = on
    }

    /// Turns video mode on or off.
    public func setVideoMode(on: Bool) {
        send(.videoMode(on: on))
        status?.isVideoModeOn = on
    }

    /// Turns presence detection on or off with the stored away time and sensitivity.
    public func setPresenceDetection(on: Bool) {
        send(.presenceDetection(on: on, awayMinutes: presenceAwayMinutes, sensitivity: presenceSensitivity))
        status?.isPresenceDetectionOn = on
    }

    // MARK: Internals

    private func connectionChanged(_ isConnected: Bool) {
        self.isConnected = isConnected
        if isConnected {
            Task { await refreshUntilAnswered() }
        } else {
            stopAutoLightRefresh()
            status = nil
        }
        onConnectionChange?(isConnected)
    }

    /// Reads the status at ``autoLightRefreshTimes`` while auto light stays on.
    private func refreshAfterAutoLight() {
        autoLightRefreshTask = Task { [weak self] in
            var elapsed = Duration.zero
            for time in Self.autoLightRefreshTimes {
                await self?.wait(time - elapsed)
                elapsed = time
                guard let self, !Task.isCancelled else { return }
                if let status = await self.device.fetchStatus(timeout: Self.statusTimeout), !Task.isCancelled {
                    self.apply(status)
                    if !status.isAutoLightOn { return }   // turned off on the lamp itself
                }
            }
        }
    }

    private func stopAutoLightRefresh() {
        autoLightRefreshTask?.cancel()
        autoLightRefreshTask = nil
    }

    private func resendPresenceDetectionIfOn() {
        guard status?.isPresenceDetectionOn == true else { return }
        setPresenceDetection(on: true)
    }

    private func mayDragSend() -> Bool {
        let now = ContinuousClock.now
        if let lastDragSend, now - lastDragSend < dragSendInterval { return false }
        lastDragSend = now
        return true
    }

    /// Sends a command the lamp ignores while off. If it is off, turns it on first and sends the
    /// latest command of each kind after ``turnOnDelay``.
    private func sendWhenOn(_ kind: CommandKind, _ command: LampCommand) {
        if turnOnTask == nil, status?.isOn != false {
            send(command)
            return
        }
        commandsAfterTurnOn.removeAll { $0.kind == kind }
        commandsAfterTurnOn.append((kind, command))
        guard turnOnTask == nil else { return }
        send(.power(on: true))
        status?.isOn = true
        turnOnTask = Task { [weak self] in
            await self?.wait(Self.turnOnDelay)
            guard let self, !Task.isCancelled else { return }
            let commands = self.commandsAfterTurnOn
            self.commandsAfterTurnOn = []
            self.turnOnTask = nil
            commands.forEach { self.send($0.command) }
        }
    }

    private func send(_ command: LampCommand) {
        device.send(command)
        device.send(.requestStatus)
        isConnected = device.isConnected
    }

    private func apply(_ newStatus: LampStatus) {
        status = newStatus
        isConnected = device.isConnected
        if !isDraggingBrightness { brightness = newStatus.brightness }
        if !isDraggingColorTemperature {
            colorTemperature = newStatus.colorTemperature.clamped(to: LampProtocol.colorTemperatureRange)
        }
    }

    /// Waits until commands queued behind a turn-on are sent; for tests.
    func waitForPendingCommands() async {
        await turnOnTask?.value
    }

    /// Waits until the reads after turning auto light on are done; for tests.
    func waitForAutoLightRefresh() async {
        await autoLightRefreshTask?.value
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
