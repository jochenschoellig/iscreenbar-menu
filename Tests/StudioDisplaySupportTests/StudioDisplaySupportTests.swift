import AppKit
import Testing
@testable import StudioDisplaySupport

struct StudioDisplayMatchingTests {
    @Test(arguments: [0xAE46, 0xAE3A] as [UInt32])
    func recognisesKnownModelNumbers(model: UInt32) {
        #expect(StudioDisplay.matches(vendorNumber: 0x0610, modelNumber: model, isBuiltIn: false, name: nil))
    }

    @Test(arguments: ["Studio Display", "Studio Display (2)", "StudioDisplay"])
    func recognisesUnknownModelsByName(name: String) {
        #expect(StudioDisplay.matches(vendorNumber: 0x0610, modelNumber: 0x1234, isBuiltIn: false, name: name))
    }

    @Test func rejectsOtherAppleDisplays() {
        #expect(!StudioDisplay.matches(vendorNumber: 0x0610, modelNumber: 0x1234, isBuiltIn: false, name: "Pro Display XDR"))
    }

    @Test func rejectsBuiltInDisplays() {
        #expect(!StudioDisplay.matches(vendorNumber: 0x0610, modelNumber: 0xAE46, isBuiltIn: true, name: "iMac"))
    }

    @Test func rejectsOtherVendorsEvenWithTheName() {
        #expect(!StudioDisplay.matches(vendorNumber: 0x10AC, modelNumber: 0xAE46, isBuiltIn: false, name: "Studio Display"))
    }
}

@MainActor
private final class FakeLamp: LampPowerControl {
    var isLampOn: Bool?
    var acceptsCommands = true
    /// Runs while the lamp is "answering" a status request, to simulate events in between.
    var whileAnswering: (() -> Void)?
    private(set) var statusRequests = 0
    private(set) var powerCommands: [Bool] = []

    init(isLampOn: Bool?) {
        self.isLampOn = isLampOn
    }

    func fetchIsLampOn() async -> Bool? {
        statusRequests += 1
        await Task.yield()
        whileAnswering?()
        return isLampOn
    }

    func setLampPower(on: Bool) -> Bool {
        powerCommands.append(on)
        guard acceptsCommands else { return false }
        isLampOn = on
        return true
    }
}

@MainActor
struct SleepSyncTests {
    private let center = NotificationCenter()

    private func displaysSleep(_ sync: SleepSync) async {
        center.post(name: NSWorkspace.screensDidSleepNotification, object: nil)
        await sync.pendingSleepWork?.value
    }

    private func displaysWake() {
        center.post(name: NSWorkspace.screensDidWakeNotification, object: nil)
    }

    @Test func turnsALitLampOffAndBackOn() async {
        let lamp = FakeLamp(isLampOn: true)
        let sync = SleepSync(lamp: lamp, notificationCenter: center)
        await displaysSleep(sync)
        #expect(lamp.statusRequests == 1)
        #expect(lamp.powerCommands == [false])
        #expect(sync.hasTurnedLampOff)
        displaysWake()
        #expect(lamp.powerCommands == [false, true])
        #expect(!sync.hasTurnedLampOff)
    }

    @Test func leavesALampThatWasOffAlone() async {
        let lamp = FakeLamp(isLampOn: false)
        let sync = SleepSync(lamp: lamp, notificationCenter: center)
        await displaysSleep(sync)
        displaysWake()
        #expect(lamp.powerCommands.isEmpty)
    }

    @Test func doesNothingWhenTheLampDoesNotAnswer() async {
        let lamp = FakeLamp(isLampOn: nil)
        let sync = SleepSync(lamp: lamp, notificationCenter: center)
        await displaysSleep(sync)
        displaysWake()
        #expect(lamp.powerCommands.isEmpty)
    }

    @Test func doesNothingWhenDisabled() async {
        let lamp = FakeLamp(isLampOn: true)
        let sync = SleepSync(lamp: lamp, isEnabled: false, notificationCenter: center)
        await displaysSleep(sync)
        displaysWake()
        #expect(lamp.statusRequests == 0)
        #expect(lamp.powerCommands.isEmpty)
    }

    @Test func restoresTheLampEvenIfDisabledWhileAsleep() async {
        let lamp = FakeLamp(isLampOn: true)
        let sync = SleepSync(lamp: lamp, notificationCenter: center)
        await displaysSleep(sync)
        sync.isEnabled = false
        displaysWake()
        #expect(lamp.powerCommands == [false, true])
    }

    @Test func doesNotTurnTheLampOnIfTurningItOffFailed() async {
        let lamp = FakeLamp(isLampOn: true)
        lamp.acceptsCommands = false
        let sync = SleepSync(lamp: lamp, notificationCenter: center)
        await displaysSleep(sync)
        displaysWake()
        #expect(lamp.powerCommands == [false])
        #expect(!sync.hasTurnedLampOff)
    }

    @Test func repeatedSleepNotificationsAskTheLampOnce() async {
        let lamp = FakeLamp(isLampOn: true)
        let sync = SleepSync(lamp: lamp, notificationCenter: center)
        await displaysSleep(sync)
        await displaysSleep(sync)
        #expect(lamp.statusRequests == 1)
        #expect(lamp.powerCommands == [false])
    }

    @Test func leavesTheLampOnIfTheDisplaysWakeWhileItAnswers() async {
        let lamp = FakeLamp(isLampOn: true)
        let sync = SleepSync(lamp: lamp, notificationCenter: center)
        lamp.whileAnswering = { displaysWake() }
        await displaysSleep(sync)
        #expect(lamp.powerCommands.isEmpty)
        #expect(!sync.hasTurnedLampOff)
    }

    @Test func handlesASecondSleepAfterWaking() async {
        let lamp = FakeLamp(isLampOn: true)
        let sync = SleepSync(lamp: lamp, notificationCenter: center)
        await displaysSleep(sync)
        displaysWake()
        await displaysSleep(sync)
        #expect(lamp.powerCommands == [false, true, false])
        #expect(sync.hasTurnedLampOff)
    }
}
