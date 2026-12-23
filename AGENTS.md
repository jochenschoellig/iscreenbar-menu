# AGENTS.md

Instructions for AI coding agents working on this repository: iScreenBar Menu, a macOS menu bar
app that controls a BenQ iScreenBar monitor light over USB HID. Public repository, MIT licence.

## Scope (binding)

- The app controls the lamp and nothing else: power, brightness, colour temperature, the lamp's
  own auto light and presence detection, video mode, Shortcuts actions, widgets and a Control
  Center control.
- One exception, agreed with the maintainer: **Sleep Sync for the Studio Display**. On a Studio
  Display the lamp's USB port stays powered while the display sleeps (observed by the
  maintainer), so the app turns the lamp off with the displays and back on at wake. It is
  offered only when a Studio Display is connected, never on an iMac, and uses public APIs only.
- Agreed with the maintainer: **Camera Sync**. While any camera is in use (public CoreMediaIO
  property `kCMIODevicePropertyDeviceIsRunningSomewhere`, event-driven, no camera access, never a
  picture) and the light is on, the app turns video mode on; one second after the last camera
  stops, it turns video mode off, however it was turned on. A lamp that is off is left alone, also
  when the call ends. Off by default.
- Planned with the maintainer's consent, not built yet (listed in the README under “Coming next”):
  widgets and Shortcuts actions, and **automatic updates** (a check for
  new releases on GitHub that can be turned off). Automatic updates are the only planned exception
  to “no network access”: before they are built, this rule, the README's privacy section and the
  changelog must say exactly what is sent where. Each still needs its own design and the
  maintainer's go-ahead before it is built.
- Out of scope, also not as a hidden or debug option: network access of any kind (including smart
  lights), any other integration with displays or other devices (display brightness, ambient light
  sensors, True Tone or the display's white point: no public API offers it, and the earlier fork
  read it from the private CoreBrightness framework; dropped by the maintainer), private Apple
  frameworks or undocumented API, analytics, telemetry.
  Proposing a feature outside this list needs the maintainer's consent first.
- Talk only to the USB device with VID `0x04A5` / PID `0x2501`.

## Structure

| Path | Contents |
|---|---|
| `Sources/iScreenBarKit` | The interface to the iScreenBar and nothing else; public API documented in DocC |
| `Sources/iScreenBarKit/LampProtocol.swift` | Pure protocol: `LampCommand` → output report, status report → `LampStatus`. No I/O |
| `Sources/iScreenBarKit/LampConnection.swift` | Internal transport protocol and its IOKit HID implementation |
| `Sources/iScreenBarKit/LampDevice.swift` | Public connection: send with one retry after reconnecting, status callbacks (main actor) |
| `Sources/iScreenBarKit/iScreenBarKit.docc` | DocC overview: usage, lamp behaviour, origin of the protocol |
| `Sources/StudioDisplaySupport` | Studio Display detection (public CoreGraphics/AppKit) and `SleepSync`, event-driven through workspace notifications |
| `Sources/CameraSupport` | `CameraActivity` (whether any camera is in use, from CoreMediaIO property listeners) and `CameraSync` (video mode while a camera is in use) |
| `Sources/LampControl` | App logic: `LampModel` (state and actions the menu uses, no polling), `LampSettings` (all `UserDefaults` keys) |
| `iScreenBar.xcodeproj` | The app target "iScreenBar" and its Control Center extension "Controls"; uses the libraries of `Package.swift` as a local package. Files in `App/iScreenBar` and `App/Controls` join their targets by themselves |
| `App/iScreenBar` | The menu bar app: `AppController` wires lamp, model, Sleep Sync and the login item to events; `StatusItemController` owns the menu bar icon and its menu; `ControlCenterBridge` writes the lamp's state for the control, reloads it half a second after the last change, switches the light when the control asks, and ends the extension's old process on the first launch of a new build |
| `App/Controls` | The Control Center extension (sandboxed, never talks to the lamp): `LightControl`, a switch with the brightness and the mode or colour temperature, our symbol in five levels tinted after the colour temperature; `SetLightIntent` posts a Darwin notification for the app. Its own string tables (five languages) and `Assets.xcassets` with the SF Symbol templates (`iscreenbar.level.1` … `.level.5`, `iscreenbar.off`), the only symbols a control can show |
| `Sources/ControlSupport` | What app and extension share: `ControlShared` (app group from the Info.plist key `IScreenBarAppGroup`, the state's keys, the notification names) and `LightControlContent` (symbol, value and tint of a state, testable) |
| `App/Entitlements` | App groups for app and extension; the extension's sandbox. The group is `$(TeamIdentifierPrefix)io.github.jochenschoellig.iscreenbar-menu`, so ad hoc builds have none |
| `Config/Project.xcconfig` | Version (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`) and signing team; the team ID is only in the ignored `Config/Local.xcconfig` (template `Local.xcconfig.example`) |
| `Sources/LampMenuUI/LampMenu.swift` | The menu, shared by app and demo: a standard `NSMenu` laid out like Apple's own menu bar menus (Wi-Fi, Battery, Keyboard Brightness); items that do not apply are hidden, following the observed state. `LampMenuHost` is what it needs besides the lamp |
| `Sources/LampMenuUI/MenuRows.swift` | The menu's rows and `MenuMetrics`, measured on Apple's menus. Compare any change against those menus in light and dark mode |
| `Sources/LampMenuUI/MenuBarIcon.swift` | The menu bar icon: our own symbol of the lamp, drawn from `Resources/MenuBarIcon-<state>.svg` with its bar 32 px wide at 2×, as wide as the Wi-Fi symbol, in one frame for every state so that the bar stays in place (not from the SF Symbol templates: macOS crops each to its drawing and rounds it, which moved the bar and squashed the off symbol), light in five levels (`levelSteps`: 1–20 % … 81–100 %), off, and dimmed while not connected |
| `App/iScreenBar/AppIcon.icon` | The app icon, an Icon Composer document: the same symbol (level 5) as glass on graphite, in a half circle of warm light that begins sharply at the bar, placed on Apple's app icon grid (Icon Composer). Check every appearance with `ictool` (light, dark, clear, tinted) |
| `scripts/icon/` | `make_symbol.py` writes the symbol from one geometry: the SF Symbol templates and the menu bar SVGs, and documents the symbol's rules; and the app icon's symbol layers (level 5); `make_glow.swift` the icon's light layer. Change the symbol there, never in the SVGs |
| `scripts/docs/` | The README's images: `make_hero.swift` (menu bar, menu and icon on our own desktop picture), `make_symbol_levels.swift` (the symbol's states), `make_download_button.swift` (the download button), `make_control_center.swift` (`docs/images/control-center.png` from captures of the Control Center tile, English, in five states), `make_desktop_widgets.swift` (`docs/images/desktop-widgets-concept.png`, the desktop widget concept in `docs/desktop-widgets.md`, only on the `feature/desktop-widgets` branch). `docs/images/menu-*.png` are captures of the demo's menu |
| `Sources/LampMenuUI/Localization.swift`, `Resources/` | `localized(_:)` and the string tables, one per language; the keys are the English text |
| `Sources/iScreenBarDemo` | Demo for working without a lamp: the same menu with `SimulatedLamp`, which answers like the iScreenBar and never talks to a real one, and a window that plugs it in and out |
| `App/Info.plist` | Bundle metadata (`LSUIElement`); bundle ID `io.github.jochenschoellig.iscreenbar-menu` and version come from the build settings |
| `scripts/build-app.sh` | Builds `build/iScreenBar Menu.app` with `xcodebuild` (Release, Apple silicon only), signed ad hoc |
| `scripts/release.sh` | Archives, signs with Developer ID, notarizes and staples the app and packs `build/release/iScreenBar-Menu-<version>.zip` with its SHA-256; needs the team ID, the Developer ID certificate and an App Store Connect API key, all outside the repository (see the script). Publishing stays manual |
| `scripts/install-app.sh` | Builds the app, installs it in `/Applications` and opens it |
| `scripts/run-demo.sh` | Builds and runs the demo; its window can open the menu when a full menu bar hides the icon. Arguments go to the demo: `-DemoAppearance light` or `dark` and `-AppleLanguages '(fr)'` show the menu in that appearance and language without changing the system's |
| `Tests/iScreenBarKitTests` | Swift Testing: exact bytes of every command, status decoding, `LampDevice` against a fake connection |
| `Tests/StudioDisplaySupportTests` | Detection rules and `SleepSync` against a fake lamp and a private notification center |
| `Tests/CameraSupportTests` | `CameraSync` against a fake lamp and a fake camera |
| `Tests/LampControlTests` | `LampModel` against a fake device, `LampSettings` against a private defaults suite |
| `Tests/LampMenuUITests` | Every language has every text, with the same placeholders |
| `Tests/ControlSupportTests` | The control's symbol, value and tint for each state, the same levels as the menu bar icon, the shared state written and read back |
| `scripts/changelog-section.py` | Prints one version's section of `CHANGELOG.md`, for the notes of a GitHub release |
| `scripts/check.sh` | Package and app build without warnings, tests, secret scan, CJK text scan; run it before every commit. CI runs it only when started by hand, before a release |

`iScreenBarKit` stays limited to this one product's interface: no app state, UI or display
features. Those belong to the layers that build on it.

Extensions are sandboxed and must not open the USB device themselves; the running app stays the
only process that talks to the lamp. The Control Center extension reads the state the app writes
to their app group and asks the app through Darwin notifications. Builds of the app under
`build/` would register their extensions with the system, where they can stand in for the
installed one, so `check.sh`, `build-app.sh` and `release.sh` unregister them (`pluginkit -r`).
Planned: App Intents and widgets, built the same way.

## Rules

- **Hardware claims need observation.** A successful build, a `kIOReturnSuccess` or a status
  read-back does not prove that the light changed. Say what was observed and by whom; if nobody
  looked at the lamp, say so.
- **Protocol changes need tests.** Every command has a test with its exact bytes. Do not change
  the bytes of a command that is known to work without a recorded observation.
- **Keep the attribution.** The third-party notice in `NOTICE.md` (shipped in the app with `LICENSE`)
  and the acknowledgements in `README.md` stay as long as code derived from the earlier projects
  remains. `LICENSE` holds only the project's own MIT text, so that GitHub recognises the licence.
- **No secrets or personal data in the repository**: no tokens, keys, team ID, home directory
  paths, serial numbers or logs from a real machine. Tests use made-up reports.
- Swift 6 language mode, strict concurrency, no warnings, no third-party dependencies without
  consent.
- **English** in code, comments, logs and documentation; no Chinese, Japanese or Korean text
  (`check.sh` enforces this). User-facing text is American English and localized in German,
  French, Spanish and Portuguese (Brazil) in `Sources/LampMenuUI/Resources/<language>.lproj`:
  add every new text to all five tables (`LocalizationTests` checks them), using Apple's own
  terms where macOS has them. Further languages need the maintainer's consent.
- Every public symbol of `iScreenBarKit` has a documentation comment.
- **No polling.** The app reacts to events (menu opened, command sent, display wake, display
  configuration change, lamp plugged in or out over USB, app opened by the user). A short,
  bounded series of status requests after an event is fine.
  The lamp sends no report when it is operated on the bar itself (checked with a listener on its
  only HID interface, December 2026), so such changes show up at the next event; this is
  documented as a known limitation in README and changelog.
  The only way to see such changes sooner is to ask the lamp periodically. Measured in December
  2026 with a read-only listener (60–90 s each, lamp untouched): while the vendor's app
  (version 1.0.7) runs, the lamp answers a status request every 2.00 s, with or without its
  window open; with that app quit, it sends nothing. The maintainer weighed this and decided to
  keep "no polling" (December 2026). Do not propose polling again without new facts.
- Run `./scripts/check.sh` before declaring work done; report failures with their output.
- BenQ and Apple names only to describe compatibility (see `NOTICE.md`); no BenQ artwork or logos.
- No SF Symbols in the app icon or other artwork that identifies the app: the SF Symbols licence
  forbids them there. The menu's own controls may use SF Symbols.

## Releases

1. Every change a user notices gets a line in `CHANGELOG.md` under `[Unreleased]`, in the same
   pull request.
2. For a release: move the lines to a new section `## [x.y.z] - YYYY-MM-DD`, set
   `MARKETING_VERSION` (and raise `CURRENT_PROJECT_VERSION`) in `Config/Project.xcconfig`, and
   merge that.
3. Run the CI by hand on `main` (`gh workflow run CI`) and wait for it.
4. On a clean `main`: `./scripts/release.sh`. It refuses a dirty tree and a version without
   changelog notes.
5. Check the ZIP on a quarantined copy: `spctl -a -vv` must say “Notarized Developer ID”.
6. Only with the maintainer's OK: tag `vx.y.z`, push the tag and publish with
   `gh release create vx.y.z build/release/iScreenBar-Menu-x.y.z.zip
   build/release/iScreenBar-Menu-x.y.z.zip.sha256 --notes "$(scripts/changelog-section.py x.y.z)"`.

## Working with the maintainer

- Communicate in German. Code, comments, commits and documentation in English.
- Ask only one question per message.
- Commit, push, create repositories, merge and release only when asked.
- Git email `4106653+jochenschoellig@users.noreply.github.com`.
