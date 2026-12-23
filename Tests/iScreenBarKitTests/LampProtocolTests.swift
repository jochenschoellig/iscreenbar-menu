import Testing
@testable import iScreenBarKit

/// The expected bytes are the reports the lamp is known to accept. Power, status and
/// auto light match byte sequences recorded from the earlier projects (see NOTICE.md).
struct OutputReportTests {
    private func prefix(_ command: LampCommand, _ count: Int) -> [UInt8] {
        Array(LampProtocol.outputReport(for: command).prefix(count))
    }

    @Test func everyReportHasTheFixedLengthAndIsZeroPadded() {
        let report = LampProtocol.outputReport(for: .videoMode(on: true))
        #expect(report.count == 33)
        #expect(report[6...].allSatisfy { $0 == 0 })
    }

    @Test func power() {
        #expect(prefix(.power(on: true), 6) == [0x01, 0xF0, 0x07, 0x05, 0xFD, 0x01])
        #expect(prefix(.power(on: false), 6) == [0x01, 0xF0, 0x07, 0x05, 0xFC, 0x00])
    }

    @Test func requestStatus() {
        #expect(prefix(.requestStatus, 5) == [0x01, 0xF0, 0x20, 0x04, 0x14])
    }

    @Test func enableAutoLight() {
        #expect(prefix(.enableAutoLight, 5) == [0x01, 0xF0, 0x01, 0x04, 0xF5])
    }

    @Test func brightness() {
        #expect(prefix(.brightness(percent: 50), 7) == [0x01, 0xF0, 0x04, 0x06, 0x5E, 0x32, 0x32])
    }

    @Test func brightnessIsClampedToOneToHundred() {
        #expect(prefix(.brightness(percent: 0), 7) == [0x01, 0xF0, 0x04, 0x06, 0xFC, 0x01, 0x01])
        #expect(prefix(.brightness(percent: 250), 7) == [0x01, 0xF0, 0x04, 0x06, 0xC2, 0x64, 0x64])
    }

    @Test func colorTemperatureSetsMainAndBackLight() {
        #expect(prefix(.colorTemperature(kelvin: 4000), 9)
            == [0x01, 0xF0, 0x03, 0x08, 0x59, 0x0F, 0xA0, 0x0F, 0xA0])
    }

    @Test func colorTemperatureIsClampedToTheLampRange() {
        #expect(prefix(.colorTemperature(kelvin: 1000), 9)
            == [0x01, 0xF0, 0x03, 0x08, 0x27, 0x0A, 0x8C, 0x0A, 0x8C])
        #expect(prefix(.colorTemperature(kelvin: 9000), 9)
            == [0x01, 0xF0, 0x03, 0x08, 0xF5, 0x19, 0x64, 0x19, 0x64])
    }

    @Test func presenceDetection() {
        #expect(prefix(.presenceDetection(on: true, awayMinutes: 5, sensitivity: .medium), 8)
            == [0x01, 0xF0, 0x06, 0x07, 0x04, 0x01, 0x05, 0x01])
        #expect(prefix(.presenceDetectionSwitch(on: false), 6) == [0x01, 0xF0, 0x06, 0x05, 0xFB, 0x00])
    }

    @Test func presenceDetectionClampsTheAwayTimeToOneByte() {
        #expect(prefix(.presenceDetection(on: false, awayMinutes: -3, sensitivity: .low), 8)
            == [0x01, 0xF0, 0x06, 0x07, 0xFD, 0x00, 0x00, 0x00])
        #expect(prefix(.presenceDetection(on: true, awayMinutes: 300, sensitivity: .high), 8)
            == [0x01, 0xF0, 0x06, 0x07, 0xFF, 0x01, 0xFF, 0x02])
    }

    @Test func videoMode() {
        #expect(prefix(.videoMode(on: true), 6) == [0x01, 0xF0, 0x09, 0x05, 0xFF, 0x01])
    }

    @Test(arguments: [
        LampCommand.requestStatus, .power(on: true), .brightness(percent: 77), .colorTemperature(kelvin: 5100),
        .enableAutoLight, .presenceDetection(on: true, awayMinutes: 10, sensitivity: .high),
        .presenceDetectionSwitch(on: true), .videoMode(on: false)
    ])
    func lengthAndChecksumMatchThePayload(command: LampCommand) {
        let report = LampProtocol.outputReport(for: command)
        let payloadCount = Int(report[3]) - 4
        let sum = Int(report[1]) + Int(report[2]) + Int(report[3]) + report[5..<(5 + payloadCount)].reduce(0) { $0 + Int($1) }
        #expect(report[4] == UInt8(sum & 0xFF))
        #expect(report[(5 + payloadCount)...].allSatisfy { $0 == 0 })
    }
}

struct StatusReportTests {
    /// A made-up status report: on, presence detection on, 42 %, 4000 K main, 3000 K back.
    private let report: [UInt8] = [0x02, 0xE1, 0x20, 0x0D, 0x00, 0x00, 0x21, 0x00,
                                   0x0F, 0xA0, 0x2A, 0x0B, 0xB8, 0x00, 0x00]

    @Test func decodesFlagsAndValues() {
        #expect(LampStatus(report: report) == LampStatus(
            isOn: true, isAutoLightOn: false, isPresenceDetectionOn: true, isVideoModeOn: false,
            brightness: 42, colorTemperature: 4000, backColorTemperature: 3000))
    }

    @Test func decodesAutoLightAndVideoModeFlags() {
        var report = report
        report[6] = 0x84
        let status = LampStatus(report: report)
        #expect(status?.isOn == false)
        #expect(status?.isAutoLightOn == true)
        #expect(status?.isVideoModeOn == true)
    }

    @Test func rejectsShortReports() {
        #expect(LampStatus(report: Array(report.prefix(14))) == nil)
    }

    @Test func rejectsOtherReports() {
        var report = report
        report[2] = 0x21
        #expect(LampStatus(report: report) == nil)
    }
}
