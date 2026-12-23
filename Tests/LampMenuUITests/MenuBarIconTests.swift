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

    @Test(arguments: [(0, 1), (1, 1), (20, 1), (21, 2), (40, 2), (41, 3), (60, 3), (61, 4), (80, 4), (81, 5), (100, 5)])
    func theBrightnessChoosesOneOfFiveLevels(_ brightness: Int, _ level: Int) {
        #expect(MenuBarIcon.state(isConnected: true, isOn: true, brightness: brightness) == .on(level: level))
    }

    @Test(arguments: [MenuBarIcon.State.notConnected, .off] + (1...5).map { .on(level: $0) })
    func everyStateHasATemplateImageOfTheMenuBarSize(_ state: MenuBarIcon.State) {
        let image = MenuBarIcon.image(for: state)
        #expect(image.isTemplate)
        #expect(image.size == MenuBarIcon.size)
        #expect(image.isValid)
        #expect(image.accessibilityDescription == MenuBarIcon.description(for: state))
    }

    @Test func everyStateHasTheSameFrame() {
        let states: [MenuBarIcon.State] = [.notConnected, .off] + (1...5).map { .on(level: $0) }
        #expect(Set(states.map { "\(MenuBarIcon.image(for: $0).size)" }).count == 1)
    }

    @Test func eachLevelHasItsOwnDrawing() {
        let drawings = (1...5).map { MenuBarIcon.image(for: .on(level: $0)).tiffRepresentation }
        #expect(Set(drawings).count == 5)
    }

    @Test func onlyAMissingLampIsDimmed() {
        #expect(MenuBarIcon.isDimmed(.notConnected))
        #expect(!MenuBarIcon.isDimmed(.off))
        #expect(!MenuBarIcon.isDimmed(.on(level: 5)))
    }
}
