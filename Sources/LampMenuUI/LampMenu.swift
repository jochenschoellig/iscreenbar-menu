import AppKit
import iScreenBarKit
import LampControl
import Observation
import SwiftUI

/// What the menu shows and changes besides the lamp. The app's controller provides it, and the
/// demo a simulated one. Conforming types are `@Observable`, so the menu follows their changes.
@MainActor
public protocol LampMenuHost: AnyObject {
    var lamp: LampModel { get }
    /// Whether a Studio Display is connected; Sleep Sync is offered only then.
    var isStudioDisplayConnected: Bool { get }
    var isSleepSyncEnabled: Bool { get set }
    var opensAtLogin: Bool { get }
    /// Why the last Open at Login change did not work, if it did not.
    var openAtLoginProblem: String? { get }
    func setOpensAtLogin(_ enabled: Bool)
    func openLoginItemsSettings()
}

/// The menu of the menu bar icon: a standard menu laid out like Apple's own menu bar menus.
/// All items exist once; the ones that do not apply right now are hidden, also while the menu
/// is open (no polling: the menu follows the observed state).
@MainActor
public final class LampMenu: NSObject, NSMenuDelegate {
    public let menu = NSMenu()
    /// Called when the menu opens or closes.
    public var onOpenChange: (Bool) -> Void = { _ in }

    private let controller: any LampMenuHost
    private var lamp: LampModel { controller.lamp }

    private var notConnectedItems: [NSMenuItem] = []
    private var connectedItems: [NSMenuItem] = []
    private var sleepSyncItem = NSMenuItem()
    private var presenceItems: [NSMenuItem] = []
    private var awayItems: [NSMenuItem] = []
    private var sensitivityItems: [NSMenuItem] = []
    private var loginItemsSettingsItem = NSMenuItem()
    private let brightnessRow: SliderRowView
    private let colorTemperatureRow: SliderRowView

    public init(host controller: any LampMenuHost) {
        self.controller = controller
        let lamp = controller.lamp
        brightnessRow = SliderRowView(
            label: "Brightness", range: 1...100, lowSymbol: "sun.min.fill", highSymbol: "sun.max.fill",
            onChange: { lamp.setBrightness(Int($0.rounded()), isFinal: false) },
            onEnd: { lamp.setBrightness(lamp.brightness, isFinal: true) })
        colorTemperatureRow = SliderRowView(
            label: "Colour Temperature", range: 2700...6500, lowSymbol: "thermometer.low", highSymbol: "thermometer.high",
            onChange: { lamp.setColorTemperature(Int(($0 / 100).rounded()) * 100, isFinal: false) },
            onEnd: { lamp.setColorTemperature(lamp.colorTemperature, isFinal: true) })
        super.init()
        menu.minimumWidth = MenuMetrics.width
        // Items are enabled by hand: the clickable rows have no action of their own.
        menu.autoenablesItems = false
        menu.delegate = self
        build()
        update()
    }

    public func menuWillOpen(_ menu: NSMenu) { onOpenChange(true) }
    public func menuDidClose(_ menu: NSMenu) { onOpenChange(false) }

    // MARK: Building

    private func build() {
        let controller = controller
        let lamp = lamp
        let notConnectedTitle = NSMenuItem()
        notConnectedTitle.view = TitleStatusView(title: "iScreenBar", status: "Not Connected")
        notConnectedTitle.isEnabled = false
        notConnectedItems = [add(notConnectedTitle), add(label("Connect the lamp over USB.", style: .note))]

        connectedItems = [
            add(row {
                TitleRow(title: "iScreenBar", isOn: Binding(get: { lamp.status?.isOn ?? false },
                                                           set: { lamp.setPower(on: $0) }))
            }),
            add(.separator()),
            add(label("Brightness", style: .sectionHeader)),
            add(item(brightnessRow)),
            add(label("Colour Temperature", style: .sectionHeader)),
            add(item(colorTemperatureRow)),
            add(.separator()),
            add(label("Modes", style: .sectionHeader)),
            add(row(highlights: true) {
                let isOn = lamp.status?.isAutoLightOn ?? false
                ToggleDiscRow(symbol: "a.circle", title: "Auto Light", isOn: isOn,
                              help: "The lamp sets its brightness from its own light sensor.") {
                    lamp.setAutoLight(on: !isOn)
                }
            }),
            add(row(highlights: true) {
                let isOn = lamp.status?.isVideoModeOn ?? false
                ToggleDiscRow(symbol: "video.fill", title: "Video Mode", isOn: isOn) { lamp.setVideoMode(on: !isOn) }
            })
        ]
        sleepSyncItem = add(row(highlights: true) {
            ToggleDiscRow(symbol: "moon.zzz.fill", title: "Sleep Sync", isOn: controller.isSleepSyncEnabled,
                          help: "Turns the lamp off when the displays sleep. The Studio Display keeps it powered otherwise.") {
                controller.isSleepSyncEnabled.toggle()
            }
        })
        connectedItems.append(add(row(highlights: true) {
            let isOn = lamp.status?.isPresenceDetectionOn ?? false
            ToggleDiscRow(symbol: "person.wave.2.fill", title: "Presence Detection", isOn: isOn,
                          help: "Turns the light off when nobody is at the desk and back on when someone is.") {
                lamp.setPresenceDetection(on: !isOn)
            }
        }))
        presenceItems = [
            add(submenu("Turn Off After", items: &awayItems,
                        options: LampSettings.awayMinuteOptions.map { ("\($0) min", $0) },
                        action: #selector(chooseAwayMinutes(_:)))),
            add(submenu("Sensitivity", items: &sensitivityItems,
                        options: PresenceSensitivity.allCases.map { (Self.title(of: $0), Int($0.rawValue)) },
                        action: #selector(chooseSensitivity(_:))))
        ]

        add(.separator())
        add(row {
            SwitchRow(title: "Open at Login",
                      isOn: Binding(get: { controller.opensAtLogin }, set: { controller.setOpensAtLogin($0) }),
                      help: "Starts hidden at login and shows the icon while the lamp is connected.")
        })
        loginItemsSettingsItem = add(NSMenuItem(title: "Login Items Settings …", action: #selector(openLoginItemsSettings),
                                                keyEquivalent: ""))
        loginItemsSettingsItem.target = self
        add(.separator())
        add(NSMenuItem(title: "Quit iScreenBar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @discardableResult
    private func add(_ item: NSMenuItem) -> NSMenuItem {
        menu.addItem(item)
        return item
    }

    /// A menu item that shows a SwiftUI row and redraws it whenever what it reads changes.
    /// `highlights`: whether the row is highlighted under the pointer, like a clickable item.
    private func row<Content: View>(highlights: Bool = false,
                                    @ViewBuilder _ content: @escaping () -> Content) -> NSMenuItem {
        let item = NSMenuItem()
        let host = NSHostingView(rootView: LiveRow(content: content))
        host.frame.size = host.fittingSize
        item.view = MenuRowView(content: host, highlights: highlights)
        // Only clickable rows take part in highlighting and keyboard navigation.
        item.isEnabled = highlights
        return item
    }

    /// A menu item that shows an AppKit view.
    private func item(_ view: NSView) -> NSMenuItem {
        let item = NSMenuItem()
        item.view = view
        item.isEnabled = false
        return item
    }

    /// A menu item with a line of secondary text.
    private func label(_ text: String, style: SecondaryLabelView.Style) -> NSMenuItem {
        let item = NSMenuItem()
        item.view = SecondaryLabelView(text, style: style)
        item.isEnabled = false
        return item
    }

    /// An indented item with a submenu of choices, each with the given tag.
    private func submenu(_ title: String, items: inout [NSMenuItem], options: [(title: String, tag: Int)],
                         action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.indentationLevel = 1
        let submenu = NSMenu()
        for option in options {
            let choice = NSMenuItem(title: option.title, action: action, keyEquivalent: "")
            choice.target = self
            choice.tag = option.tag
            submenu.addItem(choice)
            items.append(choice)
        }
        item.submenu = submenu
        return item
    }

    private static func title(of sensitivity: PresenceSensitivity) -> String {
        switch sensitivity {
        case .low: "Low"
        case .medium: "Medium"
        case .high: "High"
        }
    }

    // MARK: Updating

    /// Shows the items that apply and registers for the next change.
    private func update() {
        withObservationTracking {
            let isConnected = lamp.isConnected
            notConnectedItems.forEach { setHidden($0, isConnected) }
            connectedItems.forEach { setHidden($0, !isConnected) }
            brightnessRow.value = Double(lamp.brightness)
            colorTemperatureRow.value = Double(lamp.colorTemperature)
            setHidden(sleepSyncItem, !(isConnected && controller.isStudioDisplayConnected))
            let showsPresence = isConnected && lamp.status?.isPresenceDetectionOn == true
            presenceItems.forEach { setHidden($0, !showsPresence) }
            let minutes = lamp.presenceAwayMinutes
            awayItems.forEach { setState($0, $0.tag == minutes) }
            let sensitivity = Int(lamp.presenceSensitivity.rawValue)
            sensitivityItems.forEach { setState($0, $0.tag == sensitivity) }
            let problem = controller.openAtLoginProblem
            setHidden(loginItemsSettingsItem, problem == nil)
            if loginItemsSettingsItem.toolTip != problem { loginItemsSettingsItem.toolTip = problem }
        } onChange: { [weak self] in
            RunLoop.main.perform(inModes: [.common]) {
                MainActor.assumeIsolated { self?.update() }
            }
        }
    }

    /// Changes an item only when needed: every change makes an open menu lay out its items again.
    private func setHidden(_ item: NSMenuItem, _ hidden: Bool) {
        if item.isHidden != hidden { item.isHidden = hidden }
    }

    private func setState(_ item: NSMenuItem, _ isOn: Bool) {
        let state: NSControl.StateValue = isOn ? .on : .off
        if item.state != state { item.state = state }
    }


    // MARK: Actions

    @objc private func chooseAwayMinutes(_ sender: NSMenuItem) {
        lamp.presenceAwayMinutes = sender.tag
    }

    @objc private func chooseSensitivity(_ sender: NSMenuItem) {
        guard let sensitivity = PresenceSensitivity(rawValue: UInt8(clamping: sender.tag)) else { return }
        lamp.presenceSensitivity = sensitivity
    }

    @objc private func openLoginItemsSettings() {
        controller.openLoginItemsSettings()
    }
}

/// Evaluates its content in `body`, so SwiftUI observes what the content reads.
private struct LiveRow<Content: View>: View {
    let content: () -> Content
    var body: some View { content() }
}
