import ControlSupport
import Foundation
import LampMenuUI
import Testing

struct LightControlContentTests {
    private func state(connected: Bool = true, on: Bool = true, brightness: Int = 50, kelvin: Int = 3000,
                       auto: Bool = false, video: Bool = false) -> ControlShared.LampState {
        ControlShared.LampState(isConnected: connected, isOn: on, brightness: brightness, colorTemperature: kelvin,
                                isAutoLightOn: auto, isVideoModeOn: video)
    }

    @Test func withoutALampTheValueSaysSoAndTheSymbolIsOff() {
        let lamp = state(connected: false)
        #expect(LightControlContent.value(for: lamp, isOn: true) == .notConnected)
        #expect(LightControlContent.symbolName(for: lamp, isOn: true) == "iscreenbar.off")
    }

    @Test func withTheLightOffTheValueIsOff() {
        #expect(LightControlContent.value(for: state(), isOn: false) == .off)
        #expect(LightControlContent.symbolName(for: state(), isOn: false) == "iscreenbar.off")
    }

    @Test func theDetailIsTheModeOrElseTheColourTemperature() {
        #expect(LightControlContent.value(for: state(brightness: 33, auto: true), isOn: true)
                == .on(brightness: 33, detail: .autoLight))
        #expect(LightControlContent.value(for: state(brightness: 100, video: true), isOn: true)
                == .on(brightness: 100, detail: .videoMode))
        #expect(LightControlContent.value(for: state(brightness: 50, kelvin: 3000), isOn: true)
                == .on(brightness: 50, detail: .colorTemperature(kelvin: 3000)))
    }

    @Test func videoModeWinsOverAutoLight() {
        #expect(LightControlContent.value(for: state(brightness: 70, auto: true, video: true), isOn: true)
                == .on(brightness: 70, detail: .videoMode))
    }

    @Test(arguments: [0, 1, 20, 21, 40, 41, 60, 61, 80, 81, 100])
    func theSymbolLevelIsTheMenuBarIconsLevel(brightness: Int) {
        let level = MenuBarIcon.level(forBrightness: brightness)
        #expect(LightControlContent.level(forBrightness: brightness) == level)
        #expect(LightControlContent.symbolName(for: state(brightness: brightness), isOn: true)
                == "iscreenbar.level.\(level)")
    }

    @Test func theTintGoesFromAmberToLightBlue() {
        let warm = LightControlContent.tint(forKelvin: 2700)
        let cool = LightControlContent.tint(forKelvin: 6500)
        #expect(warm.red > warm.blue && cool.blue > cool.red)
        #expect(warm == (1.00, 0.55, 0.10))
        #expect(cool == (0.35, 0.60, 0.95))
    }

    @Test func theTintIsClampedAndInterpolated() {
        #expect(LightControlContent.tint(forKelvin: 1000) == LightControlContent.tint(forKelvin: 2700))
        #expect(LightControlContent.tint(forKelvin: 9000) == LightControlContent.tint(forKelvin: 6500))
        let middle = LightControlContent.tint(forKelvin: 4500)
        #expect(abs(middle.red - 0.93) < 0.0001 && abs(middle.green - 0.73) < 0.0001 && abs(middle.blue - 0.24) < 0.0001)
    }
}

struct LampStateTests {
    @Test func theStateIsWrittenAndReadBack() throws {
        let suite = "ControlSupportTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let lamp = ControlShared.LampState(isConnected: true, isOn: true, brightness: 42, colorTemperature: 4100,
                                           isAutoLightOn: true, isVideoModeOn: false)
        lamp.write(to: defaults)
        #expect(ControlShared.LampState.read(from: defaults) == lamp)
    }

    @Test func withNothingWrittenTheLampIsNotConnected() throws {
        let suite = "ControlSupportTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(ControlShared.LampState.read(from: defaults).isConnected == false)
        #expect(ControlShared.LampState.read(from: nil).isConnected == false)
    }
}
