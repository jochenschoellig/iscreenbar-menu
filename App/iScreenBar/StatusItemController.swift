import AppKit
import LampMenuUI
import Observation

/// The menu bar icon and its menu. Shows the icon while ``AppController/isMenuBarIconInserted``
/// says so, keeps its image in step with the lamp, and shows the lamp menu on a click.
@MainActor
final class StatusItemController: NSObject {
    private let controller: AppController
    private let statusItem: NSStatusItem
    private let lampMenu: LampMenu
    private var visibilityObservation: NSKeyValueObservation?

    init(controller: AppController) {
        self.controller = controller
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.behavior = .removalAllowed
        lampMenu = LampMenu(host: controller)
        super.init()

        statusItem.menu = lampMenu.menu
        lampMenu.onOpenChange = { [weak self] isOpen in self?.menuOpenChanged(isOpen) }
        // ⌘-dragging the icon out of the menu bar hides it, as with any menu bar item.
        visibilityObservation = statusItem.observe(\.isVisible) { [weak self] item, _ in
            let isVisible = item.isVisible
            MainActor.assumeIsolated {
                guard let self, !isVisible, self.controller.isMenuBarIconInserted else { return }
                self.controller.isMenuBarIconInserted = false
            }
        }
        update()
    }

    /// Applies the state to the icon and registers for the next change (no polling).
    private func update() {
        withObservationTracking {
            let state = iconState
            if let button = statusItem.button {
                button.image = MenuBarIcon.image(for: state)
                button.appearsDisabled = MenuBarIcon.isDimmed(state)
                button.setAccessibilityLabel(MenuBarIcon.description(for: state))
            }
            let inserted = controller.isMenuBarIconInserted
            if statusItem.isVisible != inserted { statusItem.isVisible = inserted }
        } onChange: { [weak self] in
            Task { @MainActor in self?.update() }
        }
    }

    private var iconState: MenuBarIcon.State {
        guard controller.lamp.isConnected else { return .notConnected }
        return controller.lamp.status?.isOn == true ? .on : .off
    }

    private func menuOpenChanged(_ isOpen: Bool) {
        controller.iconVisibility.menuOpenChanged(isOpen)
        if isOpen { Task { await controller.lamp.refresh() } }
    }
}
