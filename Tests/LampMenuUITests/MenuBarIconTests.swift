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
        #expect(image.size == MenuBarIcon.frameSize)
        #expect(image.isValid)
        #expect(image.accessibilityDescription == MenuBarIcon.description(for: state))
    }

    @Test func withoutTheAppsCatalogTheSVGIsScaledToTheSymbolsWidth() {
        // 24 px at 2× is the width macOS gives the symbol at 14 pt medium; the SVG's lamp spans
        // 21 of its 95.74 × 0.16 pt at 2×, hence the factor.
        #expect(abs(MenuBarIcon.size.width - 95.74 * 0.16 * 24 / 21) < 0.001)
    }

    @Test func eachLevelHasItsOwnDrawing() {
        let drawings = (1...5).map { MenuBarIcon.image(for: .on(level: $0)).tiffRepresentation }
        #expect(Set(drawings).count == 5)
    }

    @Test func theBarIsAtTheSamePlaceInEveryState() {
        let states: [MenuBarIcon.State] = [.notConnected, .off] + (1...5).map { .on(level: $0) }
        let bars = states.map { state in
            let image = MenuBarIcon.image(for: state)
            #expect(image.size == MenuBarIcon.frameSize)
            let bar = MenuBarIcon.barBox(of: image, scale: 2)
            return "\(bar.top) \(bar.midX)"
        }
        #expect(Set(bars).count == 1, "\(bars)")
        let bar = MenuBarIcon.barBox(of: MenuBarIcon.image(for: .off), scale: 2)
        #expect(bar.top == MenuBarIcon.barTop)
        #expect(abs(bar.midX - Double(MenuBarIcon.barCenter)) <= 1)
    }

    @Test func onlyAMissingLampIsDimmed() {
        #expect(MenuBarIcon.isDimmed(.notConnected))
        #expect(!MenuBarIcon.isDimmed(.off))
        #expect(!MenuBarIcon.isDimmed(.on(level: 5)))
    }
}
