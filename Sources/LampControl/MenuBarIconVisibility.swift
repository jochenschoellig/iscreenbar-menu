import Observation

/// Decides whether the menu bar icon is shown. Event-driven; nothing is polled.
///
/// - While a lamp is connected, the icon is shown.
/// - Without a lamp, the icon is shown only briefly, struck through: for ``hideDelay`` after the
///   lamp is unplugged or after the user opens the app (Finder, Spotlight, opening it again).
/// - While the menu is open the icon stays; the delay starts again when the menu closes.
/// - Plugging the lamp in again keeps the icon.
@MainActor
@Observable
public final class MenuBarIconVisibility {
    /// How long the icon stays without a lamp.
    public static let hideDelay: Duration = .seconds(3)

    /// Whether the icon is in the menu bar.
    public var isInserted: Bool { isLampConnected || isShownWithoutLamp }

    private var isLampConnected: Bool
    private var isShownWithoutLamp = false
    @ObservationIgnored private var isMenuOpen = false
    @ObservationIgnored private let wait: @MainActor (Duration) async -> Void
    @ObservationIgnored private var hideTask: Task<Void, Never>?

    /// - Parameter wait: Suspends for a duration; tests pass one they control.
    public init(isLampConnected: Bool,
                wait: @escaping @MainActor (Duration) async -> Void = { try? await Task.sleep(for: $0) }) {
        self.isLampConnected = isLampConnected
        self.wait = wait
    }

    /// The user opened the app: without a lamp, show the icon for ``hideDelay``.
    public func userOpenedApp() {
        guard !isLampConnected else { return }
        showBriefly()
    }

    /// The user removed the icon from the menu bar (⌘-drag).
    public func userHidIcon() {
        cancelHide()
        isShownWithoutLamp = false
    }

    /// The lamp was plugged in or unplugged.
    public func lampConnectionChanged(_ isConnected: Bool) {
        guard isConnected != isLampConnected else { return }
        isLampConnected = isConnected
        if isConnected {
            cancelHide()
            isShownWithoutLamp = false
        } else {
            showBriefly()
        }
    }

    /// The menu opened or closed. While it is open, the icon is not hidden.
    public func menuOpenChanged(_ isOpen: Bool) {
        isMenuOpen = isOpen
        if isOpen {
            cancelHide()
        } else if isShownWithoutLamp, !isLampConnected {
            scheduleHide()
        }
    }

    private func showBriefly() {
        isShownWithoutLamp = true
        scheduleHide()
    }

    private func scheduleHide() {
        cancelHide()
        guard !isMenuOpen else { return }
        hideTask = Task { [weak self] in
            await self?.wait(Self.hideDelay)
            guard let self, !Task.isCancelled else { return }
            self.isShownWithoutLamp = false
            self.hideTask = nil
        }
    }

    private func cancelHide() {
        hideTask?.cancel()
        hideTask = nil
    }

    /// Waits until a pending hide has happened or was cancelled; for tests.
    func waitForPendingHide() async {
        await hideTask?.value
    }
}
