import AppKit

/// A menu bar app without Dock icon (LSUIElement in Info.plist). The icon is in the menu bar
/// only while a lamp is connected or after the user opened the app (see
/// ``AppController/isMenuBarIconInserted``); its menu is ``LampMenu``.
@main
enum iScreenBarMenuMain {
    static func main() {
        MainActor.assumeIsolated {
            let app = NSApplication.shared
            let delegate = AppDelegate()
            app.delegate = delegate
            withExtendedLifetime(delegate) { app.run() }
        }
    }
}

/// Tells apart launches by the user from launches at login, and handles opening the app again
/// while it runs. Both show the menu bar icon.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: AppController?
    private var statusItem: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = AppController()
        self.controller = controller
        statusItem = StatusItemController(controller: controller)
        if !Self.wasLaunchedAsLoginItem() { controller.userOpenedApp() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        controller?.userOpenedApp()
        return false
    }

    /// macOS marks the open-application event of a login item with `keyAELaunchedAsLogInItem`.
    private static func wasLaunchedAsLoginItem() -> Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == kAEOpenApplication else { return false }
        return event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
}
