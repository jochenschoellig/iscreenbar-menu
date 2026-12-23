import Foundation

/// What the app and its Control Center extension share: the lamp's state, which the app writes
/// to their app group's defaults, and the Darwin notifications the extension posts to ask the app
/// to switch the light. The extension runs sandboxed and cannot talk to the lamp itself.
public enum ControlShared {
    /// The kind of the light control.
    public static let lightControlKind = "io.github.jochenschoellig.iscreenbar-menu.light"

    /// The app group, from the Info.plist key `IScreenBarAppGroup`, which the build fills in with
    /// the signing team's prefix.
    public static var appGroup: String? {
        Bundle.main.object(forInfoDictionaryKey: "IScreenBarAppGroup") as? String
    }

    public static var defaults: UserDefaults? {
        appGroup.flatMap(UserDefaults.init(suiteName:))
    }

    public enum Key {
        public static let isConnected = "lampIsConnected"
        public static let isOn = "lampIsOn"
        public static let brightness = "lampBrightness"
        public static let colorTemperature = "lampColorTemperature"
        public static let isAutoLightOn = "lampIsAutoLightOn"
        public static let isVideoModeOn = "lampIsVideoModeOn"
    }

    /// Posted by the extension: turn the light on or off.
    public static let turnOnNotification = "io.github.jochenschoellig.iscreenbar-menu.light.on"
    public static let turnOffNotification = "io.github.jochenschoellig.iscreenbar-menu.light.off"

    /// The lamp's state as the app last saw it.
    public struct LampState: Equatable, Sendable {
        public var isConnected: Bool
        public var isOn: Bool
        public var brightness: Int
        public var colorTemperature: Int = 0
        public var isAutoLightOn = false
        public var isVideoModeOn = false

        public init(isConnected: Bool, isOn: Bool, brightness: Int, colorTemperature: Int = 0,
                    isAutoLightOn: Bool = false, isVideoModeOn: Bool = false) {
            self.isConnected = isConnected
            self.isOn = isOn
            self.brightness = brightness
            self.colorTemperature = colorTemperature
            self.isAutoLightOn = isAutoLightOn
            self.isVideoModeOn = isVideoModeOn
        }

        /// The state in `defaults`, by default the app group's; a lamp that is not connected
        /// while there is none.
        public static func read(from defaults: UserDefaults? = ControlShared.defaults) -> LampState {
            let d = defaults
            return LampState(isConnected: d?.bool(forKey: Key.isConnected) ?? false,
                             isOn: d?.bool(forKey: Key.isOn) ?? false,
                             brightness: d?.integer(forKey: Key.brightness) ?? 0,
                             colorTemperature: d?.integer(forKey: Key.colorTemperature) ?? 0,
                             isAutoLightOn: d?.bool(forKey: Key.isAutoLightOn) ?? false,
                             isVideoModeOn: d?.bool(forKey: Key.isVideoModeOn) ?? false)
        }

        public func write(to defaults: UserDefaults? = ControlShared.defaults) {
            let d = defaults
            d?.set(isConnected, forKey: Key.isConnected)
            d?.set(isOn, forKey: Key.isOn)
            d?.set(brightness, forKey: Key.brightness)
            d?.set(colorTemperature, forKey: Key.colorTemperature)
            d?.set(isAutoLightOn, forKey: Key.isAutoLightOn)
            d?.set(isVideoModeOn, forKey: Key.isVideoModeOn)
        }
    }

    public static func post(_ name: String) {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             CFNotificationName(name as CFString), nil, nil, true)
    }
}
