<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/icon-dark.png">
    <img src="docs/images/icon-light.png" width="128" alt="The app icon: the lamp seen from the front, its light falling below it">
  </picture>
</p>

<h1 align="center">iScreenBar Menu</h1>

<p align="center">
  <b>Your BenQ iScreenBar, right in the Mac menu bar.</b><br>
  Light, brightness and colour temperature in one click, and a lamp that sleeps and wakes with
  your Studio Display.
</p>

<p align="center">
  <a href="https://github.com/jochenschoellig/iscreenbar-menu/releases/latest"><b>Download the latest release</b></a>
  &nbsp;·&nbsp; macOS 26 or later &nbsp;·&nbsp; Apple silicon &nbsp;·&nbsp; Free and open source
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
    <img src="docs/images/hero-light.png" width="880" alt="The app icon beside the menu: a switch for the light, sliders for brightness and colour temperature, and the modes auto light, video mode, Sleep Sync and presence detection">
  </picture>
</p>

## Why iScreenBar Menu

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>🌙 Sleeps with your Studio Display</h3>
      A Studio Display keeps its USB ports powered while it sleeps, so a lamp plugged into it
      stays on when you walk away. With <b>Sleep Sync</b> the lamp turns off when your displays
      go to sleep and back on when they wake. The option appears only when a Studio Display is
      connected; an iMac does not need it.
    </td>
    <td width="50%" valign="top">
      <h3>👻 There when the lamp is</h3>
      The icon appears when you plug the lamp in and disappears a few seconds after you unplug
      it. Take your MacBook from the desk and the menu bar stays clean; come back and the lamp is
      one click away again.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>🎛️ Feels like part of macOS</h3>
      The menu is built like the system's own menu bar menus, such as Wi-Fi, Battery or Keyboard
      Brightness: a switch, two sliders and the lamp's modes, in light and dark mode. The menu
      bar symbol shows the brightness in five levels.
    </td>
    <td width="50%" valign="top">
      <h3>🔒 Private and lightweight</h3>
      No BenQ software, no account, no network connections, no analytics. The app talks to the
      lamp directly over USB and does nothing in the background while you do not use it.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>🌍 Speaks your language</h3>
      English, German, French, Spanish and Portuguese, following the language you set in macOS.
    </td>
    <td width="50%" valign="top">
      <h3>🚀 Starts with your Mac</h3>
      The app adds itself to the login items once and then waits quietly for the lamp. Remove it
      in System Settings, and it stays removed.
    </td>
  </tr>
</table>

## Everything the lamp can do

| | |
|---|---|
| 💡 **Light** | On and off with one switch |
| ☀️ **Brightness** | A slider, with the menu bar symbol following in five levels |
| 🌡️ **Colour temperature** | A slider from warm to cool white |
| 🅰️ **Auto light** | The lamp's own ambient light sensor sets the brightness; the slider follows |
| 🎥 **Video mode** | The lamp's light for video calls |
| 🙋 **Presence detection** | Turns the light off when nobody is at the desk and back on when someone is, with away time and sensitivity |
| 🌙 **Sleep Sync** | Off and on with your Studio Display |

### The menu bar symbol

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/symbol-levels-dark.png">
    <img src="docs/images/symbol-levels-light.png" width="455" alt="The menu bar symbol in six states: the lamp without light, then five levels of light, from a row of dots to long rays">
  </picture>
</p>

The app's own symbol, drawn after the rules of Apple's SF Symbols: the lamp, with its light in
five levels from 1–20 % to 81–100 % brightness, or no light while the lamp is off. While no lamp
is connected, for example right after unplugging, the symbol is dimmed, as macOS shows
unavailable menu bar items.

> [!NOTE]
> The lamp does not tell the computer when it is operated on the bar itself, and the app does not
> poll it. After you switch or turn the lamp by hand, the menu bar symbol keeps its last state
> until the app next reads the lamp: when you open the menu, which always shows the lamp's real
> state, when the displays wake, or when the lamp is plugged in.

## Coming next

- [ ] **Widgets** for the desktop and Notification Centre
- [ ] **Controls** for Control Center and the menu bar, and **Shortcuts actions**
- [ ] **Scenes**: save and recall your favourite light settings
- [ ] **Camera Sync**: video mode turns on while a camera is in use and off again afterwards
- [ ] **True Tone Sync**: the lamp's colour temperature follows your display's True Tone

Ideas and wishes are welcome as [issues](https://github.com/jochenschoellig/iscreenbar-menu/issues).

## Install

1. Download `iScreenBar-Menu-<version>.zip` from the
   [latest release](https://github.com/jochenschoellig/iscreenbar-menu/releases/latest).
2. Open the ZIP and move **iScreenBar Menu** to the Applications folder.
3. Open it. Its icon appears in the menu bar while the lamp is connected over USB.

> [!TIP]
> The app is signed with Developer ID and notarized by Apple, so macOS opens it after a single
> confirmation, without warnings.

<details>
<summary><b>Requirements</b></summary>

- macOS 26 or later on a Mac with Apple silicon
- BenQ iScreenBar connected over USB (USB VID 0x04A5, PID 0x2501). Other ScreenBar models have
  not been tested.

</details>

<details>
<summary><b>Login item and uninstalling</b></summary>

On its first launch the app adds itself to the login items, so that it starts hidden at login and
waits for the lamp; it does not poll. You can remove it in System Settings › General › Login
Items & Extensions; it does not add itself again.

To uninstall, quit the app from its menu, move it from the Applications folder to the Trash and,
if you like, remove its settings with `defaults delete io.github.jochenschoellig.iscreenbar-menu`.

</details>

<details>
<summary><b>Privacy</b></summary>

The app makes no network connections, collects no data and has no analytics. It talks only to
the iScreenBar's USB device (VID 0x04A5, PID 0x2501) and, for Sleep Sync, listens for the system's
display sleep and wake notifications. Its only settings are stored in its own preferences.

</details>

## Development

<details>
<summary><b>Build, test and run without a lamp</b></summary>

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

</details>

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
