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
    static let switchRowHeight: CGFloat = 32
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
struct SliderRow: View {
    var label: String
    var value: Double
    var range: ClosedRange<Double>
    var lowSymbol: String
    var highSymbol: String
    var onChange: @MainActor @Sendable (Double) -> Void
    var onEnd: () -> Void

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: lowSymbol).frame(width: MenuMetrics.sliderSymbolWidth)
            Slider(value: Binding(get: { value }, set: onChange), in: range) {
                Text(label)
            } onEditingChanged: { isEditing in
                if !isEditing { onEnd() }
            }
            .labelsHidden()
            Image(systemName: highSymbol).frame(width: MenuMetrics.sliderSymbolWidth)
        }
        .accessibilityElement(children: .contain)
        .padding(.horizontal, MenuMetrics.inset)
        .frame(width: MenuMetrics.width, height: MenuMetrics.sliderHeight)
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
        .accessibilityValue(isOn ? "On" : "Off")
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

/// A row with text and a switch on the right.
struct SwitchRow: View {
    var title: String
    var isOn: Binding<Bool>
    var help: String?

    var body: some View {
        HStack {
            Text(title).font(.system(size: MenuMetrics.fontSize))
            Spacer()
            Toggle(title, isOn: isOn).labelsHidden().toggleStyle(MenuSwitchStyle())
        }
        .padding(.horizontal, MenuMetrics.inset)
        .frame(width: MenuMetrics.width, height: MenuMetrics.switchRowHeight)
        .help(help ?? "")
    }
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
