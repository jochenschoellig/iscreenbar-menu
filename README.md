<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/icon-dark.png">
    <img src="docs/images/icon-light.png" width="128" alt="The app icon: the lamp seen from the front, its light falling below it">
  </picture>
</p>

<h1 align="center">iScreenBar Menu</h1>

<p align="center">
  Control a BenQ iScreenBar monitor light from the macOS menu bar.<br>
  <a href="https://github.com/jochenschoellig/iscreenbar-menu/releases/latest"><b>Download the latest release</b></a>
  · macOS 26 or later · Apple silicon · Free and open source
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-dark.png">
    <img src="docs/images/menu-light.png" width="347" alt="The menu: a switch for the light, sliders for brightness and colour temperature, and the modes auto light, video mode, Sleep Sync and presence detection">
  </picture>
</p>

iScreenBar Menu does one thing: it controls the lamp. It talks to the iScreenBar directly over
USB, needs no BenQ software, makes no network connections and collects no data. Its menu looks
and behaves like the system's own menu bar menus, such as Wi-Fi or Battery.

## Features

- Power, brightness and colour temperature
- The lamp's own auto light and presence detection (away time, sensitivity)
- Video mode
- **Sleep Sync on a Studio Display:** the lamp turns off when the displays sleep and back on when
  they wake. Offered only when a Studio Display is connected; on an iMac it is not needed.
- A menu bar symbol of the lamp whose light follows the brightness, see below
- In English, German, French, Spanish and Portuguese, following the language set in macOS

Planned: saved scenes, Shortcuts actions, desktop widgets and Control Center controls.

Other features that depend on other devices, such as following a display's brightness or
syncing with smart lights, are deliberately out of scope.

### The menu bar symbol

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/symbol-levels-dark.png">
    <img src="docs/images/symbol-levels-light.png" width="455" alt="The menu bar symbol in six states: the lamp without light, then five levels of light, from a row of dots to long rays">
  </picture>
</p>

The symbol shows the lamp, with its light in five levels: off, then 1–20 %, 21–40 %, 41–60 %,
61–80 % and 81–100 % brightness. It is drawn after the rules of Apple's SF Symbols, but is the
app's own. It appears while the lamp is plugged in and hides a few seconds after it is unplugged;
while it is shown without a lamp, for example right after unplugging or when you open the app from
Finder or Spotlight, it is dimmed, as macOS shows unavailable menu bar items.

### Known limitation

The lamp does not tell the computer when it is operated on the bar itself, and the app does not
poll it. After you switch or turn the lamp by hand, the menu bar icon keeps its last state until
the app next reads the lamp: when you open the menu, which always shows the lamp's real state,
when the displays wake, or when the lamp is plugged in.

## Requirements

- macOS 26 or later on a Mac with Apple silicon
- BenQ iScreenBar connected over USB (USB VID 0x04A5, PID 0x2501). Other ScreenBar models
  have not been tested.

## Install

1. Download `iScreenBar-Menu-<version>.zip` from the
   [latest release](https://github.com/jochenschoellig/iscreenbar-menu/releases/latest). The app
   is signed with Developer ID and notarized by Apple.
2. Open the ZIP and move **iScreenBar Menu** to the Applications folder.
3. Open it. Its icon appears in the menu bar while the lamp is connected over USB.

On its first launch the app adds itself to the login items, so that it starts hidden at login and
waits for the lamp; it does not poll. You can remove it in System Settings › General › Login
Items & Extensions; it does not add itself again.

### Uninstall

Quit the app from its menu, move it from the Applications folder to the Trash and, if you like,
remove its settings with `defaults delete io.github.jochenschoellig.iscreenbar-menu`.

## Privacy

The app makes no network connections, collects no data and has no analytics. It talks only to
the iScreenBar's USB device (VID 0x04A5, PID 0x2501) and, for Sleep Sync, listens for the system's
display sleep and wake notifications. Its only settings are stored in its own preferences.

## Development

Requires Xcode 26 or later (Swift 6.2).

The libraries and their tests are a Swift package (`Package.swift`); the app is the target
**iScreenBar** in `iScreenBar.xcodeproj`, which uses the package. To sign with your own team,
copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and enter your team ID; the
scripts below sign ad hoc and need no team.

```bash
swift build
swift test
./scripts/check.sh   # warning-free build of package and app, tests, secret and language scan
./scripts/install-app.sh   # build, install in /Applications and open
```

To work on the menu without a lamp, run `scripts/run-demo.sh`. It shows the same menu with a
simulated lamp and a window that plugs the simulated lamp in and out; add
`-DemoAppearance dark` or `-AppleLanguages '(de)'` to see another appearance or language.

Changes are listed in [CHANGELOG.md](CHANGELOG.md). `scripts/release.sh` builds a signed and
notarized release; see the script for what it needs.

`iScreenBarKit` is the interface to the lamp and nothing else. Its documentation, including the
USB report format, is in `Sources/iScreenBarKit/iScreenBarKit.docc` and in the source comments;
in Xcode, choose Product › Build Documentation. See [AGENTS.md](AGENTS.md) for the project's rules.

## Acknowledgements

The USB protocol of the iScreenBar was worked out in two earlier open-source projects. This app
is a new implementation, but it builds on their work:

- [rogerbush007-a11y/iScreenBar-StudioDisplay-Sync](https://github.com/rogerbush007-a11y/iScreenBar-StudioDisplay-Sync),
  the original utility that first controlled the lamp over USB HID
- [alexcding/iScreenBar-StudioDisplay-Sync](https://github.com/alexcding/iScreenBar-StudioDisplay-Sync),
  a fork with a redesigned native menu and localization

Both are published under the MIT licence; the notice is included in [LICENSE](LICENSE).

## Licence and trademarks

MIT, see [LICENSE](LICENSE). iScreenBar Menu is an independent project, not affiliated with or
endorsed by BenQ or Apple; see [NOTICE.md](NOTICE.md).
