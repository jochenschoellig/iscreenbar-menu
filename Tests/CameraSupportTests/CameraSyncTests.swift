import Testing
@testable import CameraSupport

@MainActor
private final class FakeCamera: CameraActivityMonitoring {
    var isCameraInUse = false
    var onChange: ((Bool) -> Void)?

    func set(inUse: Bool) {
        isCameraInUse = inUse
        onChange?(inUse)
    }
}

@MainActor
private final class FakeLamp: LampVideoControl {
    var isOn: Bool
    var isVideoModeOn: Bool
    var answers = true
    /// Runs while the lamp is "answering", to simulate events in between.
    var whileAnswering: (() -> Void)?
    private(set) var videoModeCommands: [Bool] = []

    init(isOn: Bool, isVideoModeOn: Bool = false) {
        self.isOn = isOn
        self.isVideoModeOn = isVideoModeOn
    }

    func fetchLampState() async -> (isOn: Bool, isVideoModeOn: Bool)? {
        whileAnswering?()
        return answers ? (isOn, isVideoModeOn) : nil
    }

    func setLampVideoMode(on: Bool) {
        videoModeCommands.append(on)
        isVideoModeOn = on
    }
}

@MainActor
struct CameraSyncTests {
    private func makeSync(_ lamp: FakeLamp, _ camera: FakeCamera, isEnabled: Bool = true) -> CameraSync {
        CameraSync(lamp: lamp, camera: camera, isEnabled: isEnabled, wait: { _ in })
    }

    private func settle(_ sync: CameraSync) async {
        await sync.pendingWork?.value
    }

    @Test func aCameraTurnsVideoModeOnWhileTheLightIsOn() async {
        let lamp = FakeLamp(isOn: true)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera)
        camera.set(inUse: true)
        await settle(sync)
        #expect(lamp.videoModeCommands == [true])
    }

    @Test func aLampThatIsOffIsLeftAlone() async {
        let lamp = FakeLamp(isOn: false)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera)
        camera.set(inUse: true)
        await settle(sync)
        camera.set(inUse: false)
        await settle(sync)
        #expect(lamp.videoModeCommands.isEmpty)
    }

    @Test func afterTheCallVideoModeEndsAgain() async {
        let lamp = FakeLamp(isOn: true)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera)
        camera.set(inUse: true)
        await settle(sync)
        camera.set(inUse: false)
        await settle(sync)
        #expect(lamp.videoModeCommands == [true, false])
    }

    @Test func aLampTurnedOffDuringTheCallGetsNoCommand() async {
        let lamp = FakeLamp(isOn: true)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera)
        camera.set(inUse: true)
        await settle(sync)
        lamp.isOn = false
        camera.set(inUse: false)
        await settle(sync)
        #expect(lamp.videoModeCommands == [true])
    }

    @Test func videoModeEndedByHandDuringTheCallGetsNoCommand() async {
        let lamp = FakeLamp(isOn: true)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera)
        camera.set(inUse: true)
        await settle(sync)
        lamp.isVideoModeOn = false
        camera.set(inUse: false)
        await settle(sync)
        #expect(lamp.videoModeCommands == [true])
    }

    @Test func videoModeThatWasAlreadyOnAlsoEndsAfterTheCall() async {
        let lamp = FakeLamp(isOn: true, isVideoModeOn: true)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera)
        camera.set(inUse: true)
        await settle(sync)
        camera.set(inUse: false)
        await settle(sync)
        #expect(lamp.videoModeCommands == [false])
    }

    @Test func videoModeTurnedOnByHandDuringTheCallEndsAfterIt() async {
        let lamp = FakeLamp(isOn: false)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera)
        camera.set(inUse: true)
        await settle(sync)
        lamp.isOn = true
        lamp.isVideoModeOn = true
        camera.set(inUse: false)
        await settle(sync)
        #expect(lamp.videoModeCommands == [false])
    }

    @Test func turningItOnWithoutACameraLeavesVideoModeOn() async {
        let lamp = FakeLamp(isOn: true, isVideoModeOn: true)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera, isEnabled: false)
        sync.isEnabled = true
        await settle(sync)
        #expect(lamp.videoModeCommands.isEmpty)
    }

    @Test func aCameraStartingAgainWithinTheDelayKeepsVideoModeOn() async {
        let lamp = FakeLamp(isOn: true)
        let camera = FakeCamera()
        var waits = 0
        var sync: CameraSync!
        sync = CameraSync(lamp: lamp, camera: camera, isEnabled: true, wait: { _ in
            waits += 1
            camera.set(inUse: true)          // another camera starts during the delay
        })
        camera.set(inUse: true)
        await settle(sync)
        camera.set(inUse: false)
        await settle(sync)
        #expect(waits == 1)
        #expect(lamp.videoModeCommands == [true])
    }

    @Test func aCameraStoppingWhileTheLampAnswersChangesNothing() async {
        let lamp = FakeLamp(isOn: true)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera)
        lamp.whileAnswering = { camera.isCameraInUse = false }
        camera.set(inUse: true)
        await settle(sync)
        #expect(lamp.videoModeCommands.isEmpty)
    }

    @Test func aLampThatDoesNotAnswerIsLeftAlone() async {
        let lamp = FakeLamp(isOn: true)
        lamp.answers = false
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera)
        camera.set(inUse: true)
        await settle(sync)
        #expect(lamp.videoModeCommands.isEmpty)
    }

    @Test func whileDisabledCamerasChangeNothing() async {
        let lamp = FakeLamp(isOn: true)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera, isEnabled: false)
        camera.set(inUse: true)
        await settle(sync)
        #expect(lamp.videoModeCommands.isEmpty)
    }

    @Test func enablingDuringACallActsAtOnce() async {
        let lamp = FakeLamp(isOn: true)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera, isEnabled: false)
        camera.set(inUse: true)
        sync.isEnabled = true
        await settle(sync)
        #expect(lamp.videoModeCommands == [true])
    }

    @Test func disablingLeavesTheLampAsItIs() async {
        let lamp = FakeLamp(isOn: true)
        let camera = FakeCamera()
        let sync = makeSync(lamp, camera)
        camera.set(inUse: true)
        await settle(sync)
        sync.isEnabled = false
        camera.set(inUse: false)
        await settle(sync)
        #expect(lamp.videoModeCommands == [true])
    }
}
