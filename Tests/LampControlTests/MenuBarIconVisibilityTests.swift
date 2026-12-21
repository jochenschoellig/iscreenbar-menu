import Testing
@testable import LampControl

/// A wait that suspends until the test releases it.
@MainActor
private final class ManualClock {
    private(set) var requested: [Duration] = []
    private var continuations: [CheckedContinuation<Void, Never>] = []

    func wait(_ duration: Duration) async {
        requested.append(duration)
        await withCheckedContinuation { continuations.append($0) }
    }

    func release() {
        continuations.forEach { $0.resume() }
        continuations = []
    }

    /// Lets the hide task start and reach its wait.
    func settle() async {
        for _ in 0..<5 { await Task.yield() }
    }
}

@MainActor
struct MenuBarIconVisibilityTests {
    private let clock = ManualClock()

    private func makeVisibility(isLampConnected: Bool) -> MenuBarIconVisibility {
        MenuBarIconVisibility(isLampConnected: isLampConnected, wait: { [clock] in await clock.wait($0) })
    }

    @Test func shownWhileTheLampIsConnected() {
        #expect(makeVisibility(isLampConnected: true).isInserted)
        #expect(!makeVisibility(isLampConnected: false).isInserted)
    }

    /// Releases the pending wait and lets the hide happen.
    private func elapse(_ visibility: MenuBarIconVisibility) async {
        await clock.settle()
        clock.release()
        await visibility.waitForPendingHide()
    }

    @Test func openingTheAppWithoutLampShowsItBriefly() async {
        let visibility = makeVisibility(isLampConnected: false)
        visibility.userOpenedApp()
        #expect(visibility.isInserted)
        await clock.settle()
        #expect(clock.requested == [MenuBarIconVisibility.hideDelay])
        await elapse(visibility)
        #expect(!visibility.isInserted)
    }

    @Test func openingTheAppWithLampSchedulesNoHide() async {
        let visibility = makeVisibility(isLampConnected: true)
        visibility.userOpenedApp()
        await clock.settle()
        #expect(clock.requested.isEmpty)
        #expect(visibility.isInserted)
    }

    @Test func unpluggingHidesItAfterTheDelay() async {
        let visibility = makeVisibility(isLampConnected: true)
        visibility.lampConnectionChanged(false)
        #expect(visibility.isInserted)
        await elapse(visibility)
        #expect(!visibility.isInserted)
    }

    @Test func pluggingInAgainKeepsIt() async {
        let visibility = makeVisibility(isLampConnected: true)
        visibility.lampConnectionChanged(false)
        await clock.settle()
        visibility.lampConnectionChanged(true)
        await elapse(visibility)
        #expect(visibility.isInserted)
    }

    @Test func itStaysWhileTheMenuIsOpen() async {
        let visibility = makeVisibility(isLampConnected: false)
        visibility.userOpenedApp()
        await clock.settle()
        visibility.menuOpenChanged(true)
        await elapse(visibility)
        #expect(visibility.isInserted)
    }

    @Test func itHidesAfterTheDelayOnceTheMenuCloses() async {
        let visibility = makeVisibility(isLampConnected: false)
        visibility.userOpenedApp()
        visibility.menuOpenChanged(true)
        await elapse(visibility)
        visibility.menuOpenChanged(false)
        #expect(visibility.isInserted)
        await elapse(visibility)
        #expect(!visibility.isInserted)
    }

    @Test func unpluggingWhileTheMenuIsOpenWaitsForItToClose() async {
        let visibility = makeVisibility(isLampConnected: true)
        visibility.menuOpenChanged(true)
        visibility.lampConnectionChanged(false)
        await elapse(visibility)
        #expect(visibility.isInserted)
        visibility.menuOpenChanged(false)
        await elapse(visibility)
        #expect(!visibility.isInserted)
    }

    @Test func theUserCanHideIt() {
        let visibility = makeVisibility(isLampConnected: false)
        visibility.userOpenedApp()
        visibility.userHidIcon()
        #expect(!visibility.isInserted)
    }
}
