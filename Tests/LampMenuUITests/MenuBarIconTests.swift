import AppKit
import Testing
@testable import LampMenuUI

struct MenuBarIconTests {
    @Test func withoutALampItIsNotConnected() {
        #expect(MenuBarIcon.state(isConnected: false, isOn: true, brightness: 100) == .notConnected)
    }

    @Test func anUnknownStatusCountsAsOff() {
        #expect(MenuBarIcon.state(isConnected: true, isOn: nil, brightness: 100) == .off)
        #expect(MenuBarIcon.state(isConnected: true, isOn: false, brightness: 100) == .off)
    }

    @Test func theBrightnessDecidesBetweenDimAndBright() {
        #expect(MenuBarIcon.state(isConnected: true, isOn: true, brightness: 1) == .dim)
        #expect(MenuBarIcon.state(isConnected: true, isOn: true, brightness: MenuBarIcon.dimBelow - 1) == .dim)
        #expect(MenuBarIcon.state(isConnected: true, isOn: true, brightness: MenuBarIcon.dimBelow) == .bright)
        #expect(MenuBarIcon.state(isConnected: true, isOn: true, brightness: 100) == .bright)
    }

    @Test(arguments: [MenuBarIcon.State.notConnected, .off, .dim, .bright])
    func everyStateHasATemplateImageOfTheMenuBarSize(_ state: MenuBarIcon.State) {
        let image = MenuBarIcon.image(for: state)
        #expect(image.isTemplate)
        #expect(image.size == MenuBarIcon.size)
        #expect(image.isValid)
        #expect(image.accessibilityDescription == MenuBarIcon.description(for: state))
    }

    @Test func onlyAMissingLampIsDimmed() {
        #expect(MenuBarIcon.isDimmed(.notConnected))
        #expect(!MenuBarIcon.isDimmed(.off))
        #expect(!MenuBarIcon.isDimmed(.bright))
    }
}
