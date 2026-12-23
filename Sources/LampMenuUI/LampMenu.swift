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
    /// Whether a camera in use puts the lamp into video mode.
    var isCameraSyncEnabled: Bool { get set }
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
    private var videoModeBrightnessNote = NSMenuItem()
    private var presenceItems: [NSMenuItem] = []
    private let awayRow = SubmenuRowView(title: localized("Turn Off After"))
    private let sensitivityRow = SubmenuRowView(title: localized("Sensitivity"))
    private var awayChoices: [(view: MenuChoiceView, minutes: Int)] = []
    private var sensitivityChoices: [(view: MenuChoiceView, sensitivity: PresenceSensitivity)] = []
    private let brightnessRow: SliderRowView
    private let colorTemperatureRow: SliderRowView

    public init(host controller: any LampMenuHost) {
        self.controller = controller
        let lamp = controller.lamp
        brightnessRow = SliderRowView(
            label: localized("Brightness"), range: 1...100, lowSymbol: "sun.min.fill", highSymbol: "sun.max.fill",
            valueDescription: { ($0 / 100).formatted(.percent.precision(.fractionLength(0))) },
            onChange: { lamp.setBrightness(Int($0.rounded()), isFinal: false) },
            onEnd: { lamp.setBrightness(lamp.brightness, isFinal: true) })
        colorTemperatureRow = SliderRowView(
            label: localized("Color Temperature"), range: 2700...6500, lowSymbol: "thermometer.sun", highSymbol: "thermometer.snowflake",
            trackGradient: Self.colorTemperatureGradient,
            valueDescription: { "\(Int($0.rounded())) K" },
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

        // The lamp sets its own brightness in video mode and replaces any other value moments later,
        // so the slider is dimmed then and says why.
        videoModeBrightnessNote = label(localized("Set by video mode."), style: .note)
        connectedItems = [
            add(row {
                TitleRow(title: "iScreenBar", isOn: Binding(get: { lamp.status?.isOn ?? false },
                                                           set: { lamp.setPower(on: $0) }))
            }),
            add(.separator()),
            add(label(localized("Brightness"), style: .sectionHeader)),
            add(item(brightnessRow)),
            add(videoModeBrightnessNote),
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
            }),
            add(.separator()),
            add(label(localized("Settings"), style: .sectionHeader))
        ]
        connectedItems.append(add(row(highlights: true) {
            ToggleDiscRow(symbol: "web.camera.fill", title: localized("Camera Sync"), isOn: controller.isCameraSyncEnabled,
                          help: localized("Turns video mode on while a camera is in use and the light is on, and off afterwards.")) {
                controller.isCameraSyncEnabled.toggle()
            }
        }))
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
        presenceItems = [
            add(submenu(awayRow, choices: awayChoices.map(\.view))),
            add(submenu(sensitivityRow, choices: sensitivityChoices.map(\.view)))
        ]

        add(.separator())
        let quitRow = NSMenuItem()
        quitRow.view = ActionRowView(title: localized("Quit iScreenBar Menu"), keyEquivalent: "⌘Q") {
            NSApp.terminate(nil)
        }
        add(quitRow)
        // ⌘Q while the menu is open, from a hidden standard item: the row above only shows it.
        let quitKey = add(NSMenuItem(title: localized("Quit iScreenBar Menu"), action: #selector(NSApplication.terminate(_:)),
                                     keyEquivalent: "q"))
        quitKey.isHidden = true
        quitKey.allowsKeyEquivalentWhenHidden = true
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

    /// An item, shown by `row`, with a submenu of choices.
    private func submenu(_ row: SubmenuRowView, choices: [MenuChoiceView]) -> NSMenuItem {
        let item = NSMenuItem()
        item.view = row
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
            let isVideoModeOn = lamp.status?.isVideoModeOn == true
            brightnessRow.isEnabled = !isVideoModeOn
            setHidden(videoModeBrightnessNote, !(isConnected && isVideoModeOn))
            colorTemperatureRow.value = Double(lamp.colorTemperature)
            setHidden(sleepSyncItem, !(isConnected && controller.isStudioDisplayConnected))
            let showsPresence = isConnected && lamp.status?.isPresenceDetectionOn == true
            presenceItems.forEach { setHidden($0, !showsPresence) }
            let minutes = lamp.presenceAwayMinutes
            awayChoices.forEach { $0.view.isChecked = $0.minutes == minutes }
            awayRow.value = Self.title(ofMinutes: minutes)
            let sensitivity = lamp.presenceSensitivity
            sensitivityChoices.forEach { $0.view.isChecked = $0.sensitivity == sensitivity }
            sensitivityRow.value = Self.title(of: sensitivity)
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
}

/// Evaluates its content in `body`, so SwiftUI observes what the content reads.
private struct LiveRow<Content: View>: View {
    let content: () -> Content
    var body: some View { content() }
}
