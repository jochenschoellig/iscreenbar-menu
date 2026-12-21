import AppKit
import CoreGraphics

/// Recognises an Apple Studio Display among the connected displays, using public CoreGraphics
/// and AppKit APIs only.
///
/// The iScreenBar is designed for the iMac. On an iMac no Studio Display is found and the
/// Studio Display features stay off.
public enum StudioDisplay {
    /// Display vendor number of Apple displays as reported by CoreGraphics.
    public static let appleVendorNumber: UInt32 = 0x0610

    /// Model numbers seen on Studio Displays. Batches differ, so displays with an unknown model
    /// number are also recognised by name.
    public static let knownModelNumbers: Set<UInt32> = [0xAE46, 0xAE3A]

    /// Whether a display with these properties is a Studio Display. `name` is the localized
    /// screen name, such as "Studio Display" or "Studio Display (2)" when several are connected.
    public static func matches(vendorNumber: UInt32, modelNumber: UInt32, isBuiltIn: Bool, name: String?) -> Bool {
        guard vendorNumber == appleVendorNumber, !isBuiltIn else { return false }
        if knownModelNumbers.contains(modelNumber) { return true }
        let compactName = (name ?? "").replacingOccurrences(of: " ", with: "").lowercased()
        return compactName.contains("studiodisplay")
    }

    /// Whether at least one Studio Display is connected now.
    @MainActor
    public static func isConnected() -> Bool {
        onlineDisplays().contains { id in
            matches(vendorNumber: CGDisplayVendorNumber(id), modelNumber: CGDisplayModelNumber(id),
                    isBuiltIn: CGDisplayIsBuiltin(id) != 0, name: screenName(of: id))
        }
    }

    private static func onlineDisplays() -> [CGDirectDisplayID] {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &ids, &count) == .success else { return [] }
        return Array(ids.prefix(Int(count)))
    }

    @MainActor
    private static func screenName(of id: CGDirectDisplayID) -> String? {
        NSScreen.screens.first {
            ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id
        }?.localizedName
    }
}
