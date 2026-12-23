import AppKit
import SwiftUI

/// The measures of Apple's own menu bar menus (Wi-Fi, Battery, Keyboard Brightness), taken from
/// screenshots on macOS 26.
enum MenuMetrics {
    static let width: CGFloat = 307
    /// Left and right inset of text and controls.
    static let inset: CGFloat = 14
    static let titleHeight: CGFloat = 32
    static let rowHeight: CGFloat = 34
    static let noteHeight: CGFloat = 18
    static let headerHeight: CGFloat = 22
    static let sliderHeight: CGFloat = 30
    /// Symbol columns beside a slider, so every slider track has the same length.
    static let sliderSymbolWidth: CGFloat = 20
    static let disc: CGFloat = 26
    static var fontSize: CGFloat { NSFont.menuFont(ofSize: 0).pointSize }
}

/// The menu's title, bold, with a switch on the right, like "Wi-Fi" in the Wi-Fi menu.
struct TitleRow: View {
    var title: String
    var isOn: Binding<Bool>

    var body: some View {
        HStack {
            Text(title).font(.system(size: MenuMetrics.fontSize, weight: .bold))
            Spacer()
            Toggle(title, isOn: isOn).labelsHidden().toggleStyle(MenuSwitchStyle())
        }
        .padding(.horizontal, MenuMetrics.inset)
        .frame(width: MenuMetrics.width, height: MenuMetrics.titleHeight)
    }
}

/// Secondary text that takes on the tint of the menu's glass, like Apple's grey texts. The
/// opacities come from measuring the Wi-Fi and Battery menus: black at about half opacity in
/// light mode, white at a little under half in dark mode.
final class VibrantSecondaryLabel: NSTextField {
    private static let color = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(white: 1, alpha: 0.46)
            : NSColor(white: 0, alpha: 0.5)
    }

    convenience init(_ text: String, weight: NSFont.Weight = .regular) {
        self.init(labelWithString: text)
        font = .systemFont(ofSize: MenuMetrics.fontSize, weight: weight)
        textColor = Self.color
    }
}

/// A line of secondary text in the menu: a section title such as "Known Network" in the Wi-Fi
/// menu, or a note such as "Power Source: Power Adapter" in the Battery menu.
final class SecondaryLabelView: NSView {
    enum Style {
        case sectionHeader, note
    }

    init(_ text: String, style: Style) {
        let height = style == .sectionHeader ? MenuMetrics.headerHeight : MenuMetrics.noteHeight
        super.init(frame: NSRect(x: 0, y: 0, width: MenuMetrics.width, height: height))
        let label = VibrantSecondaryLabel(text, weight: style == .sectionHeader ? .semibold : .regular)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: MenuMetrics.inset),
            label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -MenuMetrics.inset),
            label.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}

/// The menu's title with a status text on the right, like "Battery" and its percentage in the
/// Battery menu. In AppKit for the vibrancy of the status text.
final class TitleStatusView: NSView {
    init(title: String, status: String) {
        super.init(frame: NSRect(x: 0, y: 0, width: MenuMetrics.width, height: MenuMetrics.titleHeight))
        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.font = .systemFont(ofSize: MenuMetrics.fontSize, weight: .bold)
        let statusLabel = VibrantSecondaryLabel(status)
        for label in [titleLabel, statusLabel] {
            label.translatesAutoresizingMaskIntoConstraints = false
            addSubview(label)
            label.centerYAnchor.constraint(equalTo: centerYAnchor).isActive = true
        }
        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: MenuMetrics.inset),
            statusLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -MenuMetrics.inset)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}

/// A slider with a symbol at each end, like the one in the Keyboard Brightness menu. Reports
/// changes while dragging and once more when the drag ends.
final class SliderRowView: NSView {
    let slider: MenuSlider

    /// `trackGradient`: colours for the whole track from start to end, in place of the accent
    /// colour up to the knob.
    /// `valueDescription`: the value as VoiceOver reads it, with its unit.
    init(label: String, range: ClosedRange<Double>, lowSymbol: String, highSymbol: String,
         trackGradient: NSGradient? = nil, valueDescription: @escaping (Double) -> String,
         onChange: @escaping (Double) -> Void, onEnd: @escaping () -> Void) {
        slider = MenuSlider(range: range, trackGradient: trackGradient, onChange: onChange, onEnd: onEnd)
        slider.valueDescription = valueDescription
        super.init(frame: NSRect(x: 0, y: 0, width: MenuMetrics.width, height: MenuMetrics.sliderHeight))
        slider.setAccessibilityLabel(label)
        let symbolWidth = MenuMetrics.sliderSymbolWidth
        let spacing: CGFloat = 5
        let low = Self.symbolView(lowSymbol)
        let high = Self.symbolView(highSymbol)
        low.frame = NSRect(x: MenuMetrics.inset, y: 0, width: symbolWidth, height: bounds.height)
        high.frame = NSRect(x: bounds.width - MenuMetrics.inset - symbolWidth, y: 0, width: symbolWidth,
                            height: bounds.height)
        let sliderX = low.frame.maxX + spacing
        let sliderHeight = slider.fittingSize.height
        slider.frame = NSRect(x: sliderX, y: ((bounds.height - sliderHeight) / 2).rounded(),
                              width: high.frame.minX - spacing - sliderX, height: sliderHeight)
        for view in [low, slider, high] { addSubview(view) }
        symbolViews = [low, high]
    }

    private var symbolViews: [NSImageView] = []

    /// Whether the slider can be moved. A disabled row is dimmed and still shows the value.
    var isEnabled: Bool = true {
        didSet {
            guard isEnabled != oldValue else { return }
            slider.isEnabled = isEnabled
            slider.alphaValue = isEnabled ? 1 : 0.4
            symbolViews.forEach { $0.contentTintColor = isEnabled ? .labelColor : .tertiaryLabelColor }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// The value shown. Ignored while the slider is being dragged, so that the knob follows the
    /// pointer and not the rounded value it reports.
    var value: Double {
        get { slider.doubleValue }
        set { if !slider.isTracking, slider.doubleValue != newValue { slider.doubleValue = newValue } }
    }

    private static func symbolView(_ name: String) -> NSImageView {
        let view = NSImageView()
        view.image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: MenuMetrics.fontSize, weight: .regular))
        view.contentTintColor = .labelColor
        view.imageAlignment = .alignCenter
        // Decoration: the slider beside it is labelled, and VoiceOver would read the symbol's
        // English name.
        view.setAccessibilityElement(false)
        view.cell?.setAccessibilityElement(false)
        return view
    }
}

/// The slider of ``SliderRowView``. A menu closes when the mouse button goes up outside it, also
/// at the end of a drag that started on a standard slider. Observed on macOS 26 and 27: once a
/// subclass overrides `mouseDown(with:)` and calls `super`, the slider follows the pointer in its
/// own loop until the button goes up, and the menu never sees that event.
final class MenuSlider: NSSlider {
    private let onChange: (Double) -> Void
    private let onEnd: () -> Void
    private(set) var isTracking = false
    /// The value as VoiceOver reads it; see ``SliderRowView``.
    var valueDescription: ((Double) -> String)?

    override func accessibilityValueDescription() -> String? {
        valueDescription.map { $0(doubleValue) } ?? super.accessibilityValueDescription()
    }

    init(range: ClosedRange<Double>, trackGradient: NSGradient?, onChange: @escaping (Double) -> Void,
         onEnd: @escaping () -> Void) {
        self.onChange = onChange
        self.onEnd = onEnd
        super.init(frame: .zero)
        let cell = MenuSliderCell()
        cell.trackGradient = trackGradient
        self.cell = cell
        minValue = range.lowerBound
        maxValue = range.upperBound
        controlSize = .regular
        isContinuous = true
        target = self
        action = #selector(valueChanged)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func mouseDown(with event: NSEvent) {
        isTracking = true
        // Returns when the mouse button goes up; reports changes through the action meanwhile.
        super.mouseDown(with: event)
        isTracking = false
        onEnd()
    }

    /// While dragging, and for changes by assistive technologies, which end at once.
    @objc private func valueChanged() {
        onChange(doubleValue)
        if !isTracking { onEnd() }
    }
}

/// Draws the slider's track: filled in the accent colour up to the knob, or in a gradient along
/// its whole length. The standard track is filled grey in the menu of an app that is not
/// frontmost, and no API colours it there (`trackFillColor` and `tintProminence` are ignored).
/// The price: a slider that draws its own track does not get the glass knob while dragging.
final class MenuSliderCell: NSSliderCell {
    var trackGradient: NSGradient?

    override func drawBar(inside rect: NSRect, flipped: Bool) {
        let radius = rect.height / 2
        if let trackGradient {
            trackGradient.draw(in: NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius), angle: 0)
            return
        }
        NSColor.secondarySystemFill.setFill()
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
        let knob = knobRect(flipped: flipped)
        var filled = rect
        filled.size.width = max(knob.midX - rect.minX, rect.height)
        NSColor.controlAccentColor.setFill()
        NSBezierPath(roundedRect: filled, xRadius: radius, yRadius: radius).fill()
    }
}

/// A row with a round symbol disc that is blue while on, like a network in the Wi-Fi menu or
/// "Low Power Mode" in the Battery menu. Clicking it switches the setting; the menu stays open.
struct ToggleDiscRow: View {
    var symbol: String
    var title: String
    var isOn: Bool
    var help: String?
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                ZStack {
                    Circle().fill(isOn ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.quaternary))
                    Image(systemName: symbol)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isOn ? .white : .primary)
                }
                .frame(width: MenuMetrics.disc, height: MenuMetrics.disc)
                Text(title).font(.system(size: MenuMetrics.fontSize))
                Spacer()
            }
            .padding(.horizontal, MenuMetrics.inset)
            .frame(width: MenuMetrics.width, height: MenuMetrics.rowHeight)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(help ?? "")
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? localized("On") : localized("Off"))
        .accessibilityAddTraits(.isToggle)
    }
}

/// Holds a SwiftUI row in a menu item. Draws the item's highlight, as a view-based menu item
/// has to: the menu marks the item highlighted while the pointer or the keyboard is on it.
final class MenuRowView: NSView {
    private let highlights: Bool

    init(content: NSView, highlights: Bool) {
        self.highlights = highlights
        super.init(frame: NSRect(origin: .zero, size: content.frame.size))
        content.frame = bounds
        content.autoresizingMask = [.width, .height]
        addSubview(content)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func draw(_ dirtyRect: NSRect) {
        guard highlights, enclosingMenuItem?.isHighlighted == true else { return }
        NSColor.quaternaryLabelColor.setFill()
        NSBezierPath(roundedRect: bounds.insetBy(dx: 5, dy: 0), xRadius: 8, yRadius: 8).fill()
    }
}

/// An indented item that opens a submenu, laid out like a standard one, with the current value
/// in secondary text right before the arrow. A standard item cannot place it there: the menu keeps
/// a column for key equivalents (⌘Q) between title and arrow.
final class SubmenuRowView: NSView {
    var value = "" {
        didSet {
            if value != oldValue {
                needsDisplay = true
                setAccessibilityValue(value)
                updateItemTitle()
            }
        }
    }

    let title: String
    /// Measured on the standard item: title, arrow and arrow size.
    private static let height: CGFloat = 24
    private static let titleX: CGFloat = 28
    /// Where the arrow image ends; the symbol has a little space on its right.
    private static let arrowMaxX: CGFloat = 288
    private static let valueSpacing: CGFloat = 6

    init(title: String) {
        self.title = title
        super.init(frame: NSRect(x: 0, y: 0, width: MenuMetrics.width, height: Self.height))
        autoresizingMask = [.width]
        setAccessibilityElement(true)
        setAccessibilityRole(.menuItem)
        setAccessibilityLabel(title)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateItemTitle()
    }

    /// VoiceOver reads an item with a submenu from the item's title, not from this view, so the
    /// title carries what the row shows: "Turn Off After, 3 min". The menu does not draw it.
    private func updateItemTitle() {
        enclosingMenuItem?.title = value.isEmpty ? title : "\(title), \(value)"
    }

    private static var font: NSFont { .menuFont(ofSize: 0) }

    override func draw(_ dirtyRect: NSRect) {
        // Highlighted grey, like the rows of the Modes section, which are like a network in the
        // Wi-Fi menu; the text keeps its colours.
        if enclosingMenuItem?.isHighlighted == true {
            NSColor.quaternaryLabelColor.setFill()
            NSBezierPath(roundedRect: bounds.insetBy(dx: 5, dy: 0), xRadius: 8, yRadius: 8).fill()
        }
        let titleColor = NSColor.labelColor
        let valueColor = NSColor.secondaryLabelColor
        var arrowMinX = Self.arrowMaxX
        if let arrow = NSImage(systemSymbolName: "chevron.right", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 11, weight: .semibold).applying(.init(paletteColors: [titleColor]))) {
            arrowMinX = Self.arrowMaxX - arrow.size.width
            arrow.draw(in: NSRect(x: arrowMinX, y: ((bounds.height - arrow.size.height) / 2).rounded(),
                                  width: arrow.size.width, height: arrow.size.height))
        }
        let titleAttributes: [NSAttributedString.Key: Any] = [.font: Self.font, .foregroundColor: titleColor]
        let titleHeight = (title as NSString).size(withAttributes: titleAttributes).height
        let textY = ((bounds.height - titleHeight) / 2).rounded()
        (title as NSString).draw(at: NSPoint(x: Self.titleX, y: textY), withAttributes: titleAttributes)
        let valueAttributes: [NSAttributedString.Key: Any] = [.font: Self.font, .foregroundColor: valueColor]
        let valueWidth = (value as NSString).size(withAttributes: valueAttributes).width
        (value as NSString).draw(at: NSPoint(x: arrowMinX - Self.valueSpacing - valueWidth, y: textY),
                                 withAttributes: valueAttributes)
    }
}

/// An item that runs an action, laid out like a standard one with its key equivalent on the
/// right, but highlighted grey like the rows above it: a standard item is always highlighted in
/// the accent colour. The key equivalent is only shown here; a hidden standard item handles it.
final class ActionRowView: NSView {
    private let title: String
    private let keyEquivalent: String
    private let action: @MainActor @Sendable () -> Void
    /// Measured on the standard item.
    private static let height: CGFloat = 24
    private static let titleX: CGFloat = 16
    private static let keyEquivalentTrailing: CGFloat = 18

    init(title: String, keyEquivalent: String, action: @escaping @MainActor @Sendable () -> Void) {
        self.title = title
        self.keyEquivalent = keyEquivalent
        self.action = action
        super.init(frame: NSRect(x: 0, y: 0, width: MenuMetrics.width, height: Self.height))
        autoresizingMask = [.width]
        setAccessibilityElement(true)
        setAccessibilityRole(.menuItem)
        setAccessibilityLabel(title)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    private static var font: NSFont { .menuFont(ofSize: 0) }

    override func draw(_ dirtyRect: NSRect) {
        if enclosingMenuItem?.isHighlighted == true {
            NSColor.quaternaryLabelColor.setFill()
            NSBezierPath(roundedRect: bounds.insetBy(dx: 5, dy: 0), xRadius: 8, yRadius: 8).fill()
        }
        let titleAttributes: [NSAttributedString.Key: Any] = [.font: Self.font, .foregroundColor: NSColor.labelColor]
        let size = (title as NSString).size(withAttributes: titleAttributes)
        let y = ((bounds.height - size.height) / 2).rounded()
        (title as NSString).draw(at: NSPoint(x: Self.titleX, y: y), withAttributes: titleAttributes)
        let keyAttributes: [NSAttributedString.Key: Any] = [.font: Self.font, .foregroundColor: NSColor.tertiaryLabelColor]
        let keyWidth = (keyEquivalent as NSString).size(withAttributes: keyAttributes).width
        (keyEquivalent as NSString).draw(at: NSPoint(x: bounds.width - Self.keyEquivalentTrailing - keyWidth, y: y),
                                         withAttributes: keyAttributes)
    }

    override func mouseUp(with event: NSEvent) { perform() }

    override func accessibilityPerformPress() -> Bool {
        perform()
        return true
    }

    /// Closes the menu first, as a standard item does, then runs the action.
    private func perform() {
        enclosingMenuItem?.menu?.cancelTracking()
        let action = action
        RunLoop.main.perform { MainActor.assumeIsolated { action() } }
    }
}

/// A choice in a submenu, with a checkmark while chosen, drawn like a standard menu item.
/// Choosing it keeps the menu open, unlike a standard item, so that a change can be followed
/// in the menu.
final class MenuChoiceView: NSView {
    var isChecked = false {
        didSet { if isChecked != oldValue { needsDisplay = true } }
    }

    private let title: String
    private let onChoose: () -> Void
    private static let height: CGFloat = 24
    private static let checkmarkX: CGFloat = 14
    private static let titleX: CGFloat = 30.5

    init(title: String, onChoose: @escaping () -> Void) {
        self.title = title
        self.onChoose = onChoose
        // The menu adds the space after the title, as for a standard item.
        let width = Self.titleX + (title as NSString).size(withAttributes: [.font: Self.font]).width.rounded(.up)
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: Self.height))
        autoresizingMask = [.width]
        setAccessibilityElement(true)
        setAccessibilityRole(.menuItem)
        setAccessibilityLabel(title)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    private static var font: NSFont { .menuFont(ofSize: 0) }

    override func draw(_ dirtyRect: NSRect) {
        let isHighlighted = enclosingMenuItem?.isHighlighted == true
        if isHighlighted {
            NSColor.controlAccentColor.setFill()
            NSBezierPath(roundedRect: bounds.insetBy(dx: 5, dy: 0), xRadius: 8, yRadius: 8).fill()
        }
        let color: NSColor = isHighlighted ? .selectedMenuItemTextColor : .labelColor
        let attributes: [NSAttributedString.Key: Any] = [.font: Self.font, .foregroundColor: color]
        let size = (title as NSString).size(withAttributes: attributes)
        (title as NSString).draw(at: NSPoint(x: Self.titleX, y: ((bounds.height - size.height) / 2).rounded()),
                                 withAttributes: attributes)
        if isChecked, let checkmark = NSImage(systemSymbolName: "checkmark", accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: Self.font.pointSize - 1, weight: .semibold)
                .applying(.init(paletteColors: [color]))) {
            let origin = NSPoint(x: Self.checkmarkX, y: ((bounds.height - checkmark.size.height) / 2).rounded())
            checkmark.draw(in: NSRect(origin: origin, size: checkmark.size))
        }
    }

    override func mouseUp(with event: NSEvent) { onChoose() }

    override func accessibilityPerformPress() -> Bool {
        onChoose()
        return true
    }

    override func accessibilityValue() -> Any? { isChecked ? 1 : 0 }
}

/// The switch of Apple's menus, 53 × 24 pt as in the Wi-Fi menu. The standard switch draws grey
/// in a menu of an app that is not frontmost, so the menu draws the same shape itself.
struct MenuSwitchStyle: ToggleStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule().fill(configuration.isOn ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.quaternary))
                Capsule().fill(.white)
                    .frame(width: 32, height: 20)
                    .padding(2)
                    .shadow(color: .black.opacity(0.2), radius: 1, y: 0.5)
            }
            .frame(width: 53, height: 24)
            .opacity(isEnabled ? 1 : 0.5)
            .animation(.snappy(duration: 0.2), value: configuration.isOn)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }
}
