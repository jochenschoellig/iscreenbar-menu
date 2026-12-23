/// The USB HID protocol of the BenQ iScreenBar: how commands are encoded and status reports
/// decoded. Pure functions without I/O; ``LampDevice`` sends the reports.
///
/// BenQ does not document this protocol. The byte layout describes observed lamp behaviour, as
/// worked out by the projects credited in NOTICE.md and README.
///
/// ## Output report
///
/// 33 bytes, report ID `0x01`:
///
/// | Byte | Value |
/// |---|---|
/// | 0 | `0x01`, the report ID |
/// | 1 | `0xF0`, frame marker |
/// | 2 | command code (see ``LampCommand``) |
/// | 3 | payload length + 4 |
/// | 4 | checksum: `(0xF0 + command + length + sum of payload) & 0xFF` |
/// | 5… | payload, then zeros up to 33 bytes |
///
/// ## Status input report
///
/// Report ID `0x02`, at least 15 bytes, sent by the lamp after ``LampCommand/requestStatus``:
///
/// | Byte | Value |
/// |---|---|
/// | 0–3 | `0x02 0xE1 0x20 0x0D`, identifies a status report |
/// | 6 | flags: `0x01` on, `0x04` auto light, `0x20` presence detection, `0x80` video mode |
/// | 8–9 | main light colour temperature in kelvin, big-endian |
/// | 10 | brightness in percent |
/// | 11–12 | back light colour temperature in kelvin, big-endian |
public enum LampProtocol {
    /// USB vendor ID of BenQ.
    public static let vendorID = 0x04A5
    /// USB product ID of the iScreenBar.
    public static let productID = 0x2501

    /// Report ID of every output report.
    public static let outputReportID: UInt8 = 0x01
    /// Length of every output report in bytes, report ID included.
    public static let outputReportLength = 33

    /// Brightness the lamp accepts, in percent.
    public static let brightnessRange = 1...100
    /// Colour temperature the lamp accepts, in kelvin.
    public static let colorTemperatureRange = 2700...6500

    private static let frameMarker: UInt8 = 0xF0

    /// The complete output report for `command`, report ID included.
    public static func outputReport(for command: LampCommand) -> [UInt8] {
        let (code, payload) = command.codeAndPayload
        let length = UInt8(payload.count + 4)
        var report = [UInt8](repeating: 0, count: outputReportLength)
        report[0] = outputReportID
        report[1] = frameMarker
        report[2] = code
        report[3] = length
        report[4] = checksum(code: code, length: length, payload: payload)
        report.replaceSubrange(5..<(5 + payload.count), with: payload)
        return report
    }

    /// The low byte of the sum of frame marker, command code, length and payload.
    static func checksum(code: UInt8, length: UInt8, payload: [UInt8]) -> UInt8 {
        let sum = Int(frameMarker) + Int(code) + Int(length) + payload.reduce(0) { $0 + Int($1) }
        return UInt8(truncatingIfNeeded: sum)
    }
}

/// How sensitively presence detection notices that you have left.
public enum PresenceSensitivity: UInt8, CaseIterable, Sendable {
    case low = 0
    case medium = 1
    case high = 2
}

/// A command the lamp accepts. Values outside the lamp's range are clamped to it.
///
/// There is no command to leave auto light: the lamp leaves it when it receives a manual
/// brightness, so send ``brightness(percent:)`` with the current brightness instead.
///
/// The lamp ignores brightness, colour temperature and auto light while it is off; turn it on
/// first.
public enum LampCommand: Equatable, Sendable {
    /// Asks for a status input report. Code `0x20`, no payload.
    case requestStatus
    /// Turns the light on or off. Code `0x07`, payload `[on]`.
    case power(on: Bool)
    /// Sets a manual brightness and leaves auto light. Code `0x04`, payload `[percent, percent]`.
    case brightness(percent: Int)
    /// Sets the main and the back light to the same colour temperature. Code `0x03`, payload
    /// `[high, low, high, low]` of the kelvin value.
    case colorTemperature(kelvin: Int)
    /// Lets the lamp set its brightness from its own light sensor. Code `0x01`, no payload.
    ///
    /// The lamp's "A" button does the same: it only turns auto light on. Changing the
    /// brightness on the lamp turns it off again (observed by the maintainer).
    case enableAutoLight
    /// Switches presence detection, with the time after which the light turns off when nobody
    /// is there (in minutes, 0–255) and the sensitivity. Code `0x06`, payload
    /// `[on, minutes, sensitivity]`.
    case presenceDetection(on: Bool, awayMinutes: Int, sensitivity: PresenceSensitivity)
    /// Switches presence detection without changing away time or sensitivity, for firmware
    /// that rejects ``presenceDetection(on:awayMinutes:sensitivity:)``. Code `0x06`, payload `[on]`.
    case presenceDetectionSwitch(on: Bool)
    /// Switches video mode, the lamp's setting for video calls. Code `0x09`, payload `[on]`.
    case videoMode(on: Bool)

    var codeAndPayload: (code: UInt8, payload: [UInt8]) {
        switch self {
        case .requestStatus:
            return (0x20, [])
        case let .power(on):
            return (0x07, [on ? 1 : 0])
        case let .brightness(percent):
            let value = UInt8(percent.clamped(to: LampProtocol.brightnessRange))
            return (0x04, [value, value])
        case let .colorTemperature(kelvin):
            let value = kelvin.clamped(to: LampProtocol.colorTemperatureRange)
            let high = UInt8(value >> 8)
            let low = UInt8(value & 0xFF)
            return (0x03, [high, low, high, low])
        case .enableAutoLight:
            return (0x01, [])
        case let .presenceDetection(on, awayMinutes, sensitivity):
            return (0x06, [on ? 1 : 0, UInt8(awayMinutes.clamped(to: 0...255)), sensitivity.rawValue])
        case let .presenceDetectionSwitch(on):
            return (0x06, [on ? 1 : 0])
        case let .videoMode(on):
            return (0x09, [on ? 1 : 0])
        }
    }
}

/// The lamp's state, decoded from a status input report.
public struct LampStatus: Equatable, Sendable {
    /// Whether the light is on.
    public var isOn: Bool
    /// Whether the lamp sets its brightness from its own light sensor.
    public var isAutoLightOn: Bool
    /// Whether presence detection is on.
    public var isPresenceDetectionOn: Bool
    /// Whether video mode is on.
    public var isVideoModeOn: Bool
    /// Brightness in percent.
    public var brightness: Int
    /// Colour temperature of the main light in kelvin.
    public var colorTemperature: Int
    /// Colour temperature of the back light in kelvin. ``LampCommand/colorTemperature(kelvin:)``
    /// sets it to the same value as the main light.
    public var backColorTemperature: Int

    public init(isOn: Bool, isAutoLightOn: Bool, isPresenceDetectionOn: Bool, isVideoModeOn: Bool,
                brightness: Int, colorTemperature: Int, backColorTemperature: Int) {
        self.isOn = isOn
        self.isAutoLightOn = isAutoLightOn
        self.isPresenceDetectionOn = isPresenceDetectionOn
        self.isVideoModeOn = isVideoModeOn
        self.brightness = brightness
        self.colorTemperature = colorTemperature
        self.backColorTemperature = backColorTemperature
    }

    /// Decodes a status input report. Returns nil for any other report.
    public init?(report: [UInt8]) {
        guard report.count >= 15,
              report[0] == 0x02, report[1] == 0xE1, report[2] == 0x20, report[3] == 0x0D else { return nil }
        let flags = report[6]
        self.init(isOn: flags & 0x01 != 0,
                  isAutoLightOn: flags & 0x04 != 0,
                  isPresenceDetectionOn: flags & 0x20 != 0,
                  isVideoModeOn: flags & 0x80 != 0,
                  brightness: Int(report[10]),
                  colorTemperature: Int(report[8]) << 8 | Int(report[9]),
                  backColorTemperature: Int(report[11]) << 8 | Int(report[12]))
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
