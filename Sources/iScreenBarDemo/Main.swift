import AppKit
import LampMenuUI
import Observation
import SwiftUI

/// A demo of the menu with a simulated lamp, for working on the menu without an iScreenBar. Shows
/// the app's own menu (``LampMenu``) under its own menu bar icon, and a small window that plugs the
/// simulated lamp in and out and changes the simulated Mac. It never talks to a real lamp.
@main
enum iScreenBarDemoMain {
    static func main() {
        MainActor.assumeIsolated {
            let app = NSApplication.shared
            app.setActivationPolicy(.accessory)
            // "-DemoAppearance light" or "dark" shows the demo and its menu in that appearance,
            // without changing the system's, to check both.
            switch UserDefaults.standard.string(forKey: "DemoAppearance") {
            case "light": app.appearance = NSAppearance(named: .aqua)
            case "dark": app.appearance = NSAppearance(named: .darkAqua)
            default: break
            }
            let demo = Demo()
            withExtendedLifetime(demo) { app.run() }
        }
    }
}

@MainActor
final class Demo: NSObject, NSWindowDelegate {
    private let host = DemoHost()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let lampMenu: LampMenu
    private let window: NSWindow

    override init() {
        lampMenu = LampMenu(host: host)
        statusItem.menu = lampMenu.menu
        let menu = MenuBox(menu: lampMenu.menu)
        // A full menu bar hides new icons behind its overflow, so the window can open the menu too.
        // The menu opens after the button's click is handled: while a menu is open, SwiftUI updates
        // nothing else, so opening it from inside the button's action would freeze its rows.
        // The menu opens left of the window, so that it covers none of the window's controls.
        let showMenu = {
            let location = menu.window.map {
                NSPoint(x: $0.frame.minX - 48 - menu.menu.size.width, y: $0.frame.maxY)
            } ?? NSEvent.mouseLocation
            // Opened from the run loop, not from a Task: popUp returns only when the menu closes,
            // and inside a Task it would hold up every other main-actor task until then, such as
            // the status reads that keep the open menu current.
            RunLoop.main.perform { MainActor.assumeIsolated { _ = menu.menu.popUp(positioning: nil, at: location, in: nil) } }
        }
        let controls = DemoControls(host: host, showMenu: showMenu)
        window = NSWindow(contentViewController: NSHostingController(rootView: controls))
        window.title = "iScreenBar Demo"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        menu.window = window
        super.init()
        window.delegate = self
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        updateIcon()
        // "-DemoShowMenu YES" opens the menu a moment after launch, for screenshots without clicks.
        // "-DemoVideoMode YES" starts the simulated lamp in video mode.
        if UserDefaults.standard.bool(forKey: "DemoShowMenu") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { MainActor.assumeIsolated { showMenu() } }
        }
    }

    /// The window is the demo's only way back in, so closing it ends the demo.
    func windowWillClose(_ notification: Notification) {
        NSApp.terminate(nil)
    }

    /// Keeps the icon in step with the simulated lamp (no polling).
    private func updateIcon() {
        withObservationTracking {
            let state = host.iconState
            statusItem.button?.image = MenuBarIcon.image(for: state)
            statusItem.button?.appearsDisabled = MenuBarIcon.isDimmed(state)
        } onChange: { [weak self] in
            Task { @MainActor in self?.updateIcon() }
        }
    }
}

/// The menu bar icon on a strip of a dark menu bar, for a full menu bar that hides the real one.
/// Dimmed about as much as macOS dims a disabled menu bar item.
struct MenuBarIconPreview: View {
    var state: MenuBarIcon.State

    var body: some View {
        Image(nsImage: MenuBarIcon.image(for: state))
            .renderingMode(.template)
            .foregroundStyle(.white)
            .opacity(MenuBarIcon.isDimmed(state) ? 0.5 : 1)
            .frame(width: 40, height: 24)
            .background(.black, in: RoundedRectangle(cornerRadius: 6))
            .environment(\.colorScheme, .dark)
            .accessibilityLabel(MenuBarIcon.description(for: state))
    }
}

/// Hands the menu to the window's button.
@MainActor
final class MenuBox {
    let menu: NSMenu
    weak var window: NSWindow?
    init(menu: NSMenu) { self.menu = menu }
}

/// The demo's window: what is simulated, and the state of the simulated lamp.
struct DemoControls: View {
    @Bindable var host: DemoHost
    var showMenu: () -> Void

    var body: some View {
        Form {
            Section {
                Toggle("Lamp connected", isOn: Binding(get: { host.lamp.isConnected },
                                                       set: { host.device.setConnected($0) }))
                Toggle("Studio Display connected", isOn: $host.isStudioDisplayConnected)
            } footer: {
                Text("Open the menu with the button or the lamp icon in the menu bar; the icon beside the button shows what it looks like. This demo simulates the lamp and never talks to a real one.")
                    .foregroundStyle(.secondary)
            }
            Section {
                HStack(spacing: 12) {
                    MenuBarIconPreview(state: host.iconState)
                    Button("Show Menu", action: showMenu)
                }
                .frame(maxWidth: .infinity, alignment: .center)
            }
            Section("Simulated lamp") {
                LabeledContent("Light", value: host.lamp.status.map { $0.isOn ? "On" : "Off" } ?? "–")
                LabeledContent("Brightness", value: "\(host.lamp.brightness) %")
                LabeledContent("Color temperature", value: "\(host.lamp.colorTemperature) K")
                LabeledContent("Presence", value: "\(host.lamp.presenceAwayMinutes) min, \(String(describing: host.lamp.presenceSensitivity).capitalized)")
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .fixedSize()
    }
}
