import Foundation
import LampControl

/// What ``CameraSync`` needs from the lamp. ``LampModel`` provides it, so that the menu shows the
/// change; tests use a fake.
@MainActor
public protocol LampVideoControl: AnyObject {
    /// Asks the lamp for its state and waits for the answer; nil if nothing is known.
    func fetchLampState() async -> (isOn: Bool, isVideoModeOn: Bool)?
    /// Turns video mode on or off.
    func setLampVideoMode(on: Bool)
}

extension LampModel: LampVideoControl {
    public func fetchLampState() async -> (isOn: Bool, isVideoModeOn: Bool)? {
        await refresh()
        return status.map { ($0.isOn, $0.isVideoModeOn) }
    }

    public func setLampVideoMode(on: Bool) {
        setVideoMode(on: on)
    }
}

/// Puts the lamp into video mode while a camera is in use, and ends it again afterwards.
///
/// When a camera starts, it asks the lamp for its state and turns video mode on only if the light
/// is on and video mode is off; a lamp that is off is left alone. When no camera is in use any
/// more, it waits ``offDelay`` (a call switching cameras briefly stops one) and then turns video
/// mode off whoever turned it on, as long as the light is on and in video mode: a lamp that is off
/// gets no command, so that nothing can turn it back on.
@MainActor
public final class CameraSync {
    /// How long no camera must be in use before video mode is turned off.
    public static let offDelay: Duration = .seconds(1)

    /// Whether cameras starting and stopping switch video mode. Turning it on while a camera is in
    /// use acts at once; turning it off leaves the lamp as it is.
    public var isEnabled: Bool {
        didSet {
            guard isEnabled != oldValue else { return }
            pendingWork?.cancel()
            if isEnabled, camera.isCameraInUse { cameraChanged(true) }
        }
    }

    /// The work started by the last change; tests wait for it.
    private(set) var pendingWork: Task<Void, Never>?

    private let lamp: LampVideoControl
    private let camera: CameraActivityMonitoring
    private let wait: @MainActor (Duration) async -> Void

    /// Starts following the cameras.
    /// - Parameter wait: Waits for a duration; tests pass one that returns at once.
    public init(lamp: LampVideoControl, camera: CameraActivityMonitoring, isEnabled: Bool = false,
                wait: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) }) {
        self.lamp = lamp
        self.camera = camera
        self.isEnabled = isEnabled
        self.wait = wait
        camera.onChange = { [weak self] inUse in self?.cameraChanged(inUse) }
        if isEnabled, camera.isCameraInUse { cameraChanged(true) }
    }

    isolated deinit {
        pendingWork?.cancel()
    }

    private func cameraChanged(_ inUse: Bool) {
        pendingWork?.cancel()
        guard isEnabled else { return }
        pendingWork = Task { inUse ? await turnVideoModeOnIfLit() : await turnVideoModeOffAfterDelay() }
    }

    private func turnVideoModeOnIfLit() async {
        let state = await lamp.fetchLampState()
        // The camera may have stopped while the lamp was answering.
        guard !Task.isCancelled, camera.isCameraInUse, let state, state.isOn, !state.isVideoModeOn else { return }
        lamp.setLampVideoMode(on: true)
    }

    private func turnVideoModeOffAfterDelay() async {
        await wait(Self.offDelay)
        guard !Task.isCancelled, !camera.isCameraInUse else { return }
        let state = await lamp.fetchLampState()
        guard !Task.isCancelled, !camera.isCameraInUse, let state, state.isOn, state.isVideoModeOn else { return }
        lamp.setLampVideoMode(on: false)
    }
}
