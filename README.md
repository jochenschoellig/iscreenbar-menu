# iScreenBar Menu

Control a BenQ iScreenBar monitor light from the macOS menu bar.

> **Status: early development.** A first version of the menu bar app works; there is no signed
> release yet.

iScreenBar Menu does one thing: it controls the lamp. It talks to the iScreenBar directly over
USB, needs no BenQ software, makes no network connections and collects no data.

## Planned features

- Power, brightness and colour temperature
- The lamp's own auto light and presence detection (away time, sensitivity)
- Video mode
- In English, German, French, Spanish and Portuguese, following the language set in macOS
- Saved scenes
- Shortcuts actions and desktop widgets
- **Sleep Sync on a Studio Display:** the lamp turns off when the displays sleep and back on when
  they wake. Offered only when a Studio Display is connected; on an iMac it is not needed.

Other features that depend on other devices, such as following a display's brightness or
syncing with smart lights, are deliberately out of scope.

## Requirements

- macOS 26 or later on a Mac with Apple silicon
- BenQ iScreenBar connected over USB (USB VID 0x04A5, PID 0x2501). Other ScreenBar models
  have not been tested.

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

The installed app is called **iScreenBar Menu**. Its menu bar icon appears while the lamp is
connected over USB. Without a lamp it is shown dimmed for three seconds after the lamp is
unplugged or the app is opened from Finder or Spotlight, and stays while its menu is open.
On its first launch the app adds itself to the login items, so that it starts hidden at login
and waits for the lamp; it does not poll. Removing it in System Settings › General › Login Items
& Extensions stays removed: the app does not add itself again.

The menu looks like the system's own menu bar menus, such as Wi-Fi or Battery: a switch for the
light, sliders for brightness and colour temperature, auto light, video mode, Sleep Sync on a
Studio Display, and presence detection with its settings.

To work on the menu without a lamp, run `scripts/run-demo.sh`. It shows the same menu with a
simulated lamp and a window that plugs the simulated lamp in and out.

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
