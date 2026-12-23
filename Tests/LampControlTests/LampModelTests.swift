import Foundation
import Testing
import iScreenBarKit
@testable import LampControl

/// A lamp in memory: records commands, answers status requests with `reply`.
@MainActor
private final class FakeDevice: LampDeviceControlling {
    var status: LampStatus?
    var isConnected = true
    var onStatusChange: ((LampStatus) -> Void)?
    var onConnectionChange: ((Bool) -> Void)?
    /// Answers to `fetchStatus`, in order; nil means no answer. Empty means: answer with `status`.
    var replies: [LampStatus?] = []
    private(set) var fetchCount = 0
    private(set) var commands: [LampCommand] = []

    /// The commands other than status requests.
    var sentCommands: [LampCommand] { commands.filter { $0 != .requestStatus } }

    init(status: LampStatus?) {
        self.status = status
    }

    func send(_ command: LampCommand) -> Bool {
        commands.append(command)
        return isConnected
    }

    func fetchStatus(timeout: Duration) async -> LampStatus? {
        fetchCount += 1
        return replies.isEmpty ? status : replies.removeFirst()
    }

    func simulateConnection(_ connected: Bool) {
        isConnected = connected
        onConnectionChange?(connected)
    }

    func report(_ newStatus: LampStatus) {
        status = newStatus
        onStatusChange?(newStatus)
    }
}

private func lampStatus(on: Bool = true, auto: Bool = false, presence: Bool = false,
                        brightness: Int = 40, kelvin: Int = 4000) -> LampStatus {
    LampStatus(isOn: on, isAutoLightOn: auto, isPresenceDetectionOn: presence, isVideoModeOn: false,
               brightness: brightness, colorTemperature: kelvin, backColorTemperature: kelvin)
}

@MainActor
struct LampModelTests {
    private let settings = LampSettings(defaults: UserDefaults(suiteName: "LampModelTests-\(UUID())")!)

    private func makeModel(_ device: FakeDevice, waits: Recorder? = nil) -> LampModel {
        LampModel(device: device, settings: settings, wait: { waits?.durations.append($0) },
                  dragSendInterval: .zero)
    }

    @MainActor final class Recorder {
        var durations: [Duration] = []
    }

    @Test func showsTheStatusTheLampReports() {
        let device = FakeDevice(status: lampStatus(brightness: 70, kelvin: 3500))
        let model = makeModel(device)
        #expect(model.brightness == 70)
        #expect(model.colorTemperature == 3500)
        device.report(lampStatus(brightness: 20))
        #expect(model.brightness == 20)
    }

    @Test func refreshReadsTheCurrentStatus() async {
        let device = FakeDevice(status: nil)
        let model = makeModel(device)
        device.replies = [lampStatus(brightness: 66)]
        await model.refresh()
        #expect(model.status?.brightness == 66)
    }

    @Test func brightnessIsSentAndEndsAutoLight() {
        let device = FakeDevice(status: lampStatus(auto: true))
        let model = makeModel(device)
        model.setBrightness(80, isFinal: true)
        #expect(device.sentCommands == [.brightness(percent: 80)])
        #expect(model.status?.isAutoLightOn == false)
    }

    @Test func aDraggedSliderIsNotMovedByStatusReports() {
        let device = FakeDevice(status: lampStatus(brightness: 40))
        let model = makeModel(device)
        model.setBrightness(60, isFinal: false)
        device.report(lampStatus(brightness: 45))
        #expect(model.brightness == 60)
        model.setBrightness(60, isFinal: true)
        device.report(lampStatus(brightness: 60))
        #expect(model.brightness == 60)
    }

    @Test func colourTemperatureIsRoundedTo100K() {
        let device = FakeDevice(status: lampStatus())
        let model = makeModel(device)
        model.setColorTemperature(4249, isFinal: true)
        #expect(device.sentCommands == [.colorTemperature(kelvin: 4200)])
    }

    @Test func aLampThatIsOffIsTurnedOnBeforeTheBrightness() async {
        let device = FakeDevice(status: lampStatus(on: false))
        let waits = Recorder()
        let model = makeModel(device, waits: waits)
        model.setBrightness(30, isFinal: false)
        model.setBrightness(35, isFinal: true)
        #expect(device.sentCommands == [.power(on: true)])
        await model.waitForPendingCommands()
        #expect(waits.durations == [LampModel.turnOnDelay])
        #expect(device.sentCommands == [.power(on: true), .brightness(percent: 35)])
    }

    @Test func theLatestCommandOfEachKindIsSentAfterTurningOn() async {
        let device = FakeDevice(status: lampStatus(on: false))
        let model = makeModel(device)
        model.setColorTemperature(3000, isFinal: true)
        model.setBrightness(50, isFinal: true)
        model.setColorTemperature(3200, isFinal: true)
        await model.waitForPendingCommands()
        #expect(device.sentCommands == [.power(on: true), .brightness(percent: 50), .colorTemperature(kelvin: 3200)])
    }

    @Test func turningOffCancelsCommandsWaitingForTurnOn() async {
        let device = FakeDevice(status: lampStatus(on: false))
        let model = makeModel(device)
        model.setBrightness(50, isFinal: true)
        model.setPower(on: false)
        await model.waitForPendingCommands()
        #expect(device.sentCommands == [.power(on: true), .power(on: false)])
    }

    @Test func autoLightOnSendsItsCommand() {
        let device = FakeDevice(status: lampStatus())
        let model = makeModel(device)
        model.setAutoLight(on: true)
        #expect(device.sentCommands == [.enableAutoLight])
        #expect(model.status?.isAutoLightOn == true)
    }

    @Test func autoLightOffSendsTheCurrentBrightness() {
        let device = FakeDevice(status: lampStatus(auto: true, brightness: 39))
        let model = makeModel(device)
        model.setAutoLight(on: false)
        #expect(device.sentCommands == [.brightness(percent: 39)])
        #expect(model.status?.isAutoLightOn == false)
    }

    @Test func afterAutoLightTheSliderFollowsTheBrightnessTheLampChooses() async {
        let device = FakeDevice(status: lampStatus(brightness: 40))
        let waits = Recorder()
        let model = makeModel(device, waits: waits)
        // The lamp still reports the old brightness at first, then moves to its own.
        device.replies = [lampStatus(auto: true, brightness: 40), lampStatus(auto: true, brightness: 63),
                          lampStatus(auto: true, brightness: 71), lampStatus(auto: true, brightness: 71)]
        model.setAutoLight(on: true)
        await model.waitForAutoLightRefresh()
        #expect(device.fetchCount == LampModel.autoLightRefreshTimes.count)
        #expect(waits.durations == [.milliseconds(500), .milliseconds(500), .seconds(1), .seconds(2)])
        #expect(model.brightness == 71)
        #expect(model.status?.isAutoLightOn == true)
    }

    @Test func readingAfterAutoLightStopsWhenTheLampEndsIt() async {
        let device = FakeDevice(status: lampStatus())
        let model = makeModel(device)
        device.replies = [lampStatus(auto: true, brightness: 55), lampStatus(auto: false, brightness: 30)]
        model.setAutoLight(on: true)
        await model.waitForAutoLightRefresh()
        #expect(device.fetchCount == 2)
        #expect(model.brightness == 30)
    }

    @Test func movingTheSliderStopsTheReadingAfterAutoLight() async {
        let device = FakeDevice(status: lampStatus())
        let model = LampModel(device: device, settings: settings, wait: { _ in await Task.yield() },
                              dragSendInterval: .zero)
        model.setAutoLight(on: true)
        model.setBrightness(20, isFinal: true)
        await model.waitForAutoLightRefresh()
        #expect(device.fetchCount == 0)
        #expect(model.brightness == 20)
    }

    @Test func everyCommandIsFollowedByAStatusRequest() {
        let device = FakeDevice(status: lampStatus())
        let model = makeModel(device)
        model.setVideoMode(on: true)
        #expect(device.commands == [.videoMode(on: true), .requestStatus])
    }

    @Test func presenceDetectionUsesTheStoredSettings() {
        let device = FakeDevice(status: lampStatus())
        let model = makeModel(device)
        model.presenceAwayMinutes = 10
        model.presenceSensitivity = .low
        #expect(device.sentCommands.isEmpty)
        model.setPresenceDetection(on: true)
        #expect(device.sentCommands == [.presenceDetection(on: true, awayMinutes: 10, sensitivity: .low)])
    }

    @Test func changingTheAwayTimeWhilePresenceDetectionIsOnResendsIt() {
        let device = FakeDevice(status: lampStatus(presence: true))
        let model = makeModel(device)
        model.presenceAwayMinutes = 5
        #expect(device.sentCommands.last == .presenceDetection(on: true, awayMinutes: 5, sensitivity: .high))
        #expect(settings.presenceAwayMinutes == 5)
    }

    @Test func afterWakeTheStatusIsAskedUntilTheLampAnswers() async {
        let device = FakeDevice(status: lampStatus(on: false))
        let waits = Recorder()
        let model = makeModel(device, waits: waits)
        device.replies = [nil, nil, lampStatus(on: true)]
        await model.refreshUntilAnswered()
        #expect(device.fetchCount == 3)
        #expect(waits.durations == [.seconds(1), .seconds(1), .seconds(2)])
        #expect(model.status?.isOn == true)
    }

    @Test func unpluggingTheLampClearsTheStatus() {
        let device = FakeDevice(status: lampStatus())
        let model = makeModel(device)
        device.simulateConnection(false)
        #expect(!model.isConnected)
        #expect(model.status == nil)
    }

    @Test func pluggingInTheLampReadsItsStatus() async {
        let device = FakeDevice(status: nil)
        let model = makeModel(device)
        device.isConnected = false
        device.replies = [lampStatus(brightness: 12)]
        device.simulateConnection(true)
        #expect(model.isConnected)
        await model.refreshUntilAnswered()
        #expect(model.status?.brightness == 12)
    }

    @Test func atLaunchTheStatusIsAskedAtOnceThenUntilTheLampAnswers() async {
        let device = FakeDevice(status: nil)
        let waits = Recorder()
        let model = makeModel(device, waits: waits)
        device.replies = [lampStatus(on: true, brightness: 55)]
        await model.refreshUntilAnswered(at: LampModel.launchRefreshTimes)
        #expect(device.fetchCount == 1)
        #expect(waits.durations.isEmpty)
        #expect(model.status?.isOn == true)
        #expect(model.brightness == 55)

        let retried = FakeDevice(status: nil)
        let retriedWaits = Recorder()
        let retriedModel = makeModel(retried, waits: retriedWaits)
        retried.replies = [nil, lampStatus(on: true)]
        await retriedModel.refreshUntilAnswered(at: LampModel.launchRefreshTimes)
        #expect(retried.fetchCount == 2)
        #expect(retriedWaits.durations == [.seconds(1)])
        #expect(retriedModel.status?.isOn == true)
    }

    @Test func afterWakeItGivesUpAfterTheLastAttempt() async {
        let device = FakeDevice(status: lampStatus())
        let model = makeModel(device)
        device.replies = [nil, nil, nil, nil, lampStatus(brightness: 99)]
        await model.refreshUntilAnswered()
        #expect(device.fetchCount == LampModel.wakeRefreshTimes.count)
        #expect(model.status?.brightness == 40)
    }
}

@MainActor
struct LampSettingsTests {
    private let defaults = UserDefaults(suiteName: "LampSettingsTests-\(UUID())")!

    @Test func defaultValues() {
        let settings = LampSettings(defaults: defaults)
        #expect(settings.isSleepSyncEnabled)
        #expect(!settings.isCameraSyncEnabled)
        #expect(settings.presenceAwayMinutes == 3)
        #expect(settings.presenceSensitivity == .high)
        #expect(!settings.hasAddedLoginItem)
    }

    @Test func storesValues() {
        let settings = LampSettings(defaults: defaults)
        settings.isSleepSyncEnabled = false
        settings.isCameraSyncEnabled = true
        settings.presenceAwayMinutes = 10
        settings.presenceSensitivity = .medium
        settings.hasAddedLoginItem = true
        let reloaded = LampSettings(defaults: defaults)
        #expect(!reloaded.isSleepSyncEnabled)
        #expect(reloaded.isCameraSyncEnabled)
        #expect(reloaded.presenceAwayMinutes == 10)
        #expect(reloaded.presenceSensitivity == .medium)
        #expect(reloaded.hasAddedLoginItem)
    }

    @Test func ignoresAnUnknownAwayTime() {
        defaults.set(7, forKey: "presenceAwayMinutes")
        #expect(LampSettings(defaults: defaults).presenceAwayMinutes == 3)
    }
}
