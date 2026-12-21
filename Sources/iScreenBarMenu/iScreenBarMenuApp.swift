import AppKit
import SwiftUI

/// A menu bar app without Dock icon (LSUIElement in Info.plist). The window style lets the menu
/// hold sliders. The icon is in the menu bar only while a lamp is connected or after the user
/// opened the app (see ``AppController/isMenuBarIconInserted``).
@main
struct iScreenBarMenuApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        @Bindable var controller = appDelegate.controller
        MenuBarExtra(isInserted: $controller.isMenuBarIconInserted) {
            MenuContentView(controller: controller)
        } label: {
            Image(nsImage: MenuBarIcon.image(for: iconState(controller)))
                .accessibilityLabel(iconDescription(controller))
        }
        .menuBarExtraStyle(.window)
    }

    private func iconState(_ controller: AppController) -> MenuBarIcon.State {
        guard controller.lamp.isConnected else { return .notConnected }
        return controller.lamp.status?.isOn == true ? .on : .off
    }

    private func iconDescription(_ controller: AppController) -> String {
        switch iconState(controller) {
        case .notConnected: "iScreenBar, lamp not connected"
        case .off: "iScreenBar, light off"
        case .on: "iScreenBar, light on"
        }
    }
}

/// Tells apart launches by the user from launches at login, and handles opening the app again
/// while it runs. Both show the menu bar icon.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let controller = AppController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        if !Self.wasLaunchedAsLoginItem() { controller.userOpenedApp() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        controller.userOpenedApp()
        return false
    }

    /// macOS marks the open-application event of a login item with `keyAELaunchedAsLogInItem`.
    private static func wasLaunchedAsLoginItem() -> Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == kAEOpenApplication else { return false }
        return event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
}
