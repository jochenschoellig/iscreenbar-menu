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
    private var awayItem = NSMenuItem()
    private var sensitivityItem = NSMenuItem()
    private var awayChoices: [(view: MenuChoiceView, minutes: Int)] = []
    private var sensitivityChoices: [(view: MenuChoiceView, sensitivity: PresenceSensitivity)] = []
    private var loginItemsSettingsItem = NSMenuItem()
    private let brightnessRow: SliderRowView
    private let colorTemperatureRow: SliderRowView

    public init(host controller: any LampMenuHost) {
        self.controller = controller
        let lamp = controller.lamp
        brightnessRow = SliderRowView(
            label: localized("Brightness"), range: 1...100, lowSymbol: "sun.min.fill", highSymbol: "sun.max.fill",
            onChange: { lamp.setBrightness(Int($0.rounded()), isFinal: false) },
            onEnd: { lamp.setBrightness(lamp.brightness, isFinal: true) })
        colorTemperatureRow = SliderRowView(
            label: localized("Color Temperature"), range: 2700...6500, lowSymbol: "thermometer.sun", highSymbol: "thermometer.snowflake",
            trackGradient: Self.colorTemperatureGradient,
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
        notConnectedTitle.view = TitleStatusView(title: "iScreenBar", status: localized("Not Connected"))
        notConnectedTitle.isEnabled = false
        notConnectedItems = [add(notConnectedTitle), add(label(localized("Connect the lamp over USB."), style: .note))]

        connectedItems = [
            add(row {
                TitleRow(title: "iScreenBar", isOn: Binding(get: { lamp.status?.isOn ?? false },
                                                           set: { lamp.setPower(on: $0) }))
            }),
            add(.separator()),
            add(label(localized("Brightness"), style: .sectionHeader)),
            add(item(brightnessRow)),
            add(label(localized("Color Temperature"), style: .sectionHeader)),
            add(item(colorTemperatureRow)),
            add(.separator()),
            add(label(localized("Modes"), style: .sectionHeader)),
            add(row(highlights: true) {
                let isOn = lamp.status?.isAutoLightOn ?? false
                ToggleDiscRow(symbol: "a.circle", title: localized("Auto Light"), isOn: isOn,
                              help: localized("The lamp sets its brightness from its own light sensor.")) {
                    lamp.setAutoLight(on: !isOn)
                }
            }),
            add(row(highlights: true) {
                let isOn = lamp.status?.isVideoModeOn ?? false
                ToggleDiscRow(symbol: "video.fill", title: localized("Video Mode"), isOn: isOn) { lamp.setVideoMode(on: !isOn) }
            })
        ]
        sleepSyncItem = add(row(highlights: true) {
            ToggleDiscRow(symbol: "moon.zzz.fill", title: localized("Sleep Sync"), isOn: controller.isSleepSyncEnabled,
                          help: localized("Turns the lamp off when the displays sleep. The Studio Display keeps it powered otherwise.")) {
                controller.isSleepSyncEnabled.toggle()
            }
        })
        connectedItems.append(add(row(highlights: true) {
            let isOn = lamp.status?.isPresenceDetectionOn ?? false
            ToggleDiscRow(symbol: "person.wave.2.fill", title: localized("Presence Detection"), isOn: isOn,
                          help: localized("Turns the light off when nobody is at the desk and back on when someone is.")) {
                lamp.setPresenceDetection(on: !isOn)
            }
        }))
        awayChoices = LampSettings.awayMinuteOptions.map { minutes in
            (MenuChoiceView(title: Self.title(ofMinutes: minutes)) { lamp.presenceAwayMinutes = minutes }, minutes)
        }
        sensitivityChoices = PresenceSensitivity.allCases.map { sensitivity in
            (MenuChoiceView(title: Self.title(of: sensitivity)) { lamp.presenceSensitivity = sensitivity }, sensitivity)
        }
        awayItem = add(submenu(localized("Turn Off After"), choices: awayChoices.map(\.view)))
        sensitivityItem = add(submenu(localized("Sensitivity"), choices: sensitivityChoices.map(\.view)))
        presenceItems = [awayItem, sensitivityItem]

        add(.separator())
        add(row {
            SwitchRow(title: localized("Open at Login"),
                      isOn: Binding(get: { controller.opensAtLogin }, set: { controller.setOpensAtLogin($0) }),
                      help: localized("Starts hidden at login and shows the icon while the lamp is connected."))
        })
        loginItemsSettingsItem = add(NSMenuItem(title: localized("Login Items & Extensions…"), action: #selector(openLoginItemsSettings),
                                                keyEquivalent: ""))
        loginItemsSettingsItem.target = self
        add(.separator())
        add(NSMenuItem(title: localized("Quit iScreenBar"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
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

    /// An indented item with a submenu of choices.
    private func submenu(_ title: String, choices: [MenuChoiceView]) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.indentationLevel = 1
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        for view in choices {
            let choice = NSMenuItem()
            choice.view = view
            submenu.addItem(choice)
        }
        item.submenu = submenu
        return item
    }

    /// The light's colour from 2700 K to 6500 K: warm amber through warm white to cool blue,
    /// stronger than the light itself so that the track reads as a colour scale.
    private static let colorTemperatureGradient = NSGradient(colorsAndLocations:
        (NSColor(srgbRed: 1.0, green: 0.64, blue: 0.29, alpha: 1), 0),
        (NSColor(srgbRed: 1.0, green: 0.86, blue: 0.68, alpha: 1), 0.4),
        (NSColor(srgbRed: 0.93, green: 0.95, blue: 0.98, alpha: 1), 0.7),
        (NSColor(srgbRed: 0.62, green: 0.78, blue: 1.0, alpha: 1), 1))

    private static func title(ofMinutes minutes: Int) -> String {
        localized("\(minutes) min")
    }

    private static func title(of sensitivity: PresenceSensitivity) -> String {
        switch sensitivity {
        case .low: localized("Low")
        case .medium: localized("Medium")
        case .high: localized("High")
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
            awayChoices.forEach { $0.view.isChecked = $0.minutes == minutes }
            setTitle(of: awayItem, localized("Turn Off After"), value: Self.title(ofMinutes: minutes))
            let sensitivity = lamp.presenceSensitivity
            sensitivityChoices.forEach { $0.view.isChecked = $0.sensitivity == sensitivity }
            setTitle(of: sensitivityItem, localized("Sensitivity"), value: Self.title(of: sensitivity))
            let problem = controller.openAtLoginProblem
            setHidden(loginItemsSettingsItem, problem == nil)
            if loginItemsSettingsItem.toolTip != problem { loginItemsSettingsItem.toolTip = problem }
        } onChange: { [weak self] in
            RunLoop.main.perform(inModes: [.common]) {
                MainActor.assumeIsolated { self?.update() }
            }
        }
    }

    /// Where the value of a submenu item ends, measured from the start of its title: a little
    /// before the submenu's arrow.
    private static let valueTabLocation: CGFloat = 214

    /// Gives a submenu item its title and, on the right in secondary text, the current value.
    private func setTitle(of item: NSMenuItem, _ title: String, value: String) {
        guard item.attributedTitle?.string != "\(title)\t\(value)" else { return }
        let paragraph = NSMutableParagraphStyle()
        paragraph.tabStops = [NSTextTab(textAlignment: .right, location: Self.valueTabLocation)]
        let font = NSFont.menuFont(ofSize: 0)
        let text = NSMutableAttributedString(string: "\(title)\t", attributes: [.font: font, .paragraphStyle: paragraph])
        text.append(NSAttributedString(string: value, attributes: [
            // The menu draws this colour in white while the item is highlighted.
            .font: font, .paragraphStyle: paragraph, .foregroundColor: NSColor.secondaryLabelColor
        ]))
        item.title = title
        item.attributedTitle = text
    }

    /// Changes an item only when needed: every change makes an open menu lay out its items again.
    private func setHidden(_ item: NSMenuItem, _ hidden: Bool) {
        if item.isHidden != hidden { item.isHidden = hidden }
    }


    // MARK: Actions

    @objc private func openLoginItemsSettings() {
        controller.openLoginItemsSettings()
    }
}

/// Evaluates its content in `body`, so SwiftUI observes what the content reads.
private struct LiveRow<Content: View>: View {
    let content: () -> Content
    var body: some View { content() }
}
