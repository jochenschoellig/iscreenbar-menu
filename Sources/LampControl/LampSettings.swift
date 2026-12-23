import Foundation
import iScreenBarKit

/// The app's stored preferences. All keys live here so that nothing else touches `UserDefaults`.
@MainActor
public final class LampSettings {
    /// Away times offered for presence detection, in minutes.
    public static let awayMinuteOptions = [3, 5, 10]

    private enum Key {
        static let sleepSyncEnabled = "sleepSyncEnabled"
        static let cameraSyncEnabled = "cameraSyncEnabled"
        static let presenceAwayMinutes = "presenceAwayMinutes"
        static let presenceSensitivity = "presenceSensitivity"
        static let hasAddedLoginItem = "hasAddedLoginItem"
    }

    private let defaults: UserDefaults

    /// - Parameter defaults: The store; tests pass a private suite.
    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Whether Sleep Sync is on. Defaults to true; it only takes effect with a Studio Display.
    public var isSleepSyncEnabled: Bool {
        get { defaults.object(forKey: Key.sleepSyncEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.sleepSyncEnabled) }
    }

    /// Whether Camera Sync is on. Defaults to false: the user turns it on in the menu.
    public var isCameraSyncEnabled: Bool {
        get { defaults.bool(forKey: Key.cameraSyncEnabled) }
        set { defaults.set(newValue, forKey: Key.cameraSyncEnabled) }
    }

    /// Whether the app has added itself to the login items. It does so once only, so that
    /// removing it in System Settings stays the user's choice.
    public var hasAddedLoginItem: Bool {
        get { defaults.bool(forKey: Key.hasAddedLoginItem) }
        set { defaults.set(newValue, forKey: Key.hasAddedLoginItem) }
    }

    /// The away time sent with presence detection. The lamp does not report it, so it is kept here.
    public var presenceAwayMinutes: Int {
        get {
            let stored = defaults.integer(forKey: Key.presenceAwayMinutes)
            return Self.awayMinuteOptions.contains(stored) ? stored : 3
        }
        set { defaults.set(newValue, forKey: Key.presenceAwayMinutes) }
    }

    /// The sensitivity sent with presence detection. The lamp does not report it either.
    public var presenceSensitivity: PresenceSensitivity {
        get {
            defaults.object(forKey: Key.presenceSensitivity)
                .flatMap { $0 as? Int }
                .flatMap { PresenceSensitivity(rawValue: UInt8(clamping: $0)) } ?? .high
        }
        set { defaults.set(Int(newValue.rawValue), forKey: Key.presenceSensitivity) }
    }
}
