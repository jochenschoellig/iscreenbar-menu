import iScreenBarKit
import LampControl
import SwiftUI

/// The window that opens from the menu bar icon.
struct MenuContentView: View {
    @Bindable var controller: AppController

    var body: some View {
        @Bindable var lamp = controller.lamp
        VStack(alignment: .leading, spacing: 14) {
            header(lamp)
            if lamp.isConnected {
                sliders(lamp)
                Divider()
                lampFeatures(lamp)
                if controller.isStudioDisplayConnected {
                    Divider()
                    studioDisplay
                }
            } else {
                Text("No iScreenBar connected. The controls appear as soon as the lamp is connected over USB.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Divider()
            openAtLogin
            HStack {
                Spacer()
                Button("Quit iScreenBar") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            }
        }
        .padding(16)
        .frame(width: 300)
        .background(WindowVisibilityReader { isOpen in
            controller.iconVisibility.menuOpenChanged(isOpen)
            if isOpen { Task { await controller.lamp.refresh() } }
        })
    }

    private func header(_ lamp: LampModel) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("iScreenBar").font(.headline)
                Text(statusLine(lamp)).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Toggle("Light", isOn: Binding(get: { lamp.status?.isOn ?? false },
                                          set: { lamp.setPower(on: $0) }))
                .toggleStyle(.switch)
                .labelsHidden()
                .disabled(!lamp.isConnected)
        }
    }

    private func statusLine(_ lamp: LampModel) -> String {
        guard lamp.isConnected else { return "Not connected" }
        guard let status = lamp.status else { return "Connected" }
        guard status.isOn else { return "Off" }
        let auto = status.isAutoLightOn ? " · Auto Light" : ""
        return "On · \(status.brightness) % · \(status.colorTemperature) K" + auto
    }

    private func sliders(_ lamp: LampModel) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            labeledSlider(title: "Brightness", symbol: "sun.max", value: "\(lamp.brightness) %") {
                Slider(value: Binding(get: { Double(lamp.brightness) },
                                      set: { lamp.setBrightness(Int($0.rounded()), isFinal: false) }),
                       in: 1...100) { isEditing in
                    if !isEditing { lamp.setBrightness(lamp.brightness, isFinal: true) }
                }
            }
            labeledSlider(title: "Colour Temperature", symbol: "thermometer.sun", value: "\(lamp.colorTemperature) K") {
                Slider(value: Binding(get: { Double(lamp.colorTemperature) },
                                      set: { lamp.setColorTemperature(Int($0.rounded()), isFinal: false) }),
                       in: 2700...6500, step: 100) { isEditing in
                    if !isEditing { lamp.setColorTemperature(lamp.colorTemperature, isFinal: true) }
                }
            }
        }
    }

    private func labeledSlider(title: String, symbol: String, value: String,
                               @ViewBuilder slider: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(title, systemImage: symbol)
                Spacer()
                Text(value).monospacedDigit().foregroundStyle(.secondary)
            }
            .font(.callout)
            slider()
        }
    }

    private func lampFeatures(_ lamp: LampModel) -> some View {
        @Bindable var lamp = lamp
        return VStack(alignment: .leading, spacing: 8) {
            Toggle("Auto Light", isOn: Binding(get: { lamp.status?.isAutoLightOn ?? false },
                                               set: { lamp.setAutoLight(on: $0) }))
                .help("The lamp sets its brightness from its own light sensor, like its A button.")
            Toggle("Video Mode", isOn: Binding(get: { lamp.status?.isVideoModeOn ?? false },
                                               set: { lamp.setVideoMode(on: $0) }))
            Toggle("Presence Detection", isOn: Binding(get: { lamp.status?.isPresenceDetectionOn ?? false },
                                                       set: { lamp.setPresenceDetection(on: $0) }))
            if lamp.status?.isPresenceDetectionOn == true {
                Picker("Turn off after", selection: $lamp.presenceAwayMinutes) {
                    ForEach(LampSettings.awayMinuteOptions, id: \.self) { Text("\($0) min").tag($0) }
                }
                Picker("Sensitivity", selection: $lamp.presenceSensitivity) {
                    Text("Low").tag(PresenceSensitivity.low)
                    Text("Medium").tag(PresenceSensitivity.medium)
                    Text("High").tag(PresenceSensitivity.high)
                }
            }
        }
        .toggleStyle(.switch)
        .controlSize(.small)
        .font(.callout)
    }

    private var openAtLogin: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Open at Login", isOn: Binding(get: { controller.opensAtLogin },
                                                  set: { controller.setOpensAtLogin($0) }))
                .toggleStyle(.switch)
                .controlSize(.small)
                .font(.callout)
            Text("Starts hidden and shows the icon while the lamp is connected.")
                .font(.caption)
                .foregroundStyle(.secondary)
            if let problem = controller.openAtLoginProblem {
                Button(problem) { controller.openLoginItemsSettings() }
                    .buttonStyle(.link)
                    .font(.caption)
            }
        }
    }

    private var studioDisplay: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Turn Off When Displays Sleep", isOn: $controller.isSleepSyncEnabled)
                .toggleStyle(.switch)
                .controlSize(.small)
                .font(.callout)
            Text("Studio Display keeps the lamp powered while it sleeps.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
