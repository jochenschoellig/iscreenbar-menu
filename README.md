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
  <a href="https://github.com/jochenschoellig/iscreenbar-menu/releases/latest"><img src="https://img.shields.io/github/v/release/jochenschoellig/iscreenbar-menu?label=release&color=f5a623" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-26%2B-000000?logo=apple&logoColor=white" alt="macOS 26 or later">
  <img src="https://img.shields.io/badge/Apple%20silicon-arm64-555555" alt="Apple silicon">
  <img src="https://img.shields.io/badge/Swift-6.2-F05138?logo=swift&logoColor=white" alt="Swift 6.2">
  <img src="https://img.shields.io/badge/notarized-Developer%20ID-2ea44f" alt="Signed with Developer ID and notarized">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/jochenschoellig/iscreenbar-menu?color=blue" alt="MIT licence"></a>
</p>

<br>

<p align="center">
  <a href="https://github.com/jochenschoellig/iscreenbar-menu/releases/latest">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/images/download-dark.png">
      <img src="docs/images/download-light.png" width="283" alt="Download for macOS">
    </picture>
  </a>
</p>

<br>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
    <img src="docs/images/hero-light.png" width="880" alt="The app icon beside the menu: a switch for the light, sliders for brightness and colour temperature, the modes auto light and video mode, and the settings Camera Sync, Sleep Sync and presence detection">
  </picture>
</p>

## Why iScreenBar Menu

<table>
  <tr>
    <td width="50%" valign="top">
      <b>🌙 Sleeps with your Studio Display</b><br><br>
      A Studio Display keeps its USB ports powered while it sleeps, so a lamp plugged into it
      stays on when you walk away. With <b>Sleep Sync</b> the lamp turns off when your displays
      go to sleep and back on when they wake. The option appears only when a Studio Display is
      connected; an iMac does not need it.<br><br>
    </td>
    <td width="50%" valign="top">
      <b>🎥 Ready for your video calls</b><br><br>
      With <b>Camera Sync</b> the lamp switches to video mode as soon as any app uses a camera,
      and back a second after the call. A lamp that is off stays off. The app learns only that a
      camera is running, never what it sees, and needs no camera access.<br><br>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <b>👻 There when the lamp is</b><br><br>
      The icon appears when you plug the lamp in and disappears a few seconds after you unplug
      it. Take your MacBook from the desk and the menu bar stays clean; come back and the lamp is
      one click away again. The app starts with your Mac and waits quietly for the lamp.<br><br>
    </td>
    <td width="50%" valign="top">
      <b>🎛️ Feels like part of macOS</b><br><br>
      The menu is built like the system's own menu bar menus, such as Wi-Fi, Battery or Keyboard
      Brightness: a switch, two sliders, the lamp's modes and the settings, in light and dark mode.
      The menu bar symbol shows the brightness in five levels.<br><br>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <b>🔒 Private and lightweight</b><br><br>
      No BenQ software, no account, no network connections, no analytics. The app talks to the
      lamp directly over USB and does nothing in the background while you do not use it.<br><br>
    </td>
    <td width="50%" valign="top">
      <b>🌍 Speaks your language</b><br><br>
      English, German, French, Spanish and Portuguese, following the language you set in macOS.<br><br>
    </td>
  </tr>
  <tr>
    <td colspan="2" valign="top">
      <b>🎚️ Right in Control Center</b><br><br>
      Add <b>iScreenBar</b> to Control Center or drag it to the menu bar: one click turns the light
      on or off. The tile shows the brightness with the active mode or the colour temperature, and
      its symbol takes the colour of the light, from warm amber to cool blue.<br><br>
      <img src="docs/images/control-center.png" width="100%" alt="The iScreenBar switch in Control Center in five states, from off over dim and warm to bright and cool: Off; 24 %, Video and 24 %, Auto with an amber symbol; 50 %, 5000 K with a yellow symbol; 100 %, 6500 K with a blue symbol"><br><br>
    </td>
  </tr>
</table>

## Everything the lamp can do

<table>
  <tr>
    <td align="center">💡</td>
    <td><b>Light</b></td>
    <td>On and off with one switch</td>
  </tr>
  <tr>
    <td align="center">☀️</td>
    <td><b>Brightness</b></td>
    <td>A slider, with the menu bar symbol following in five levels</td>
  </tr>
  <tr>
    <td align="center">🌡️</td>
    <td><b>Colour&nbsp;temperature</b></td>
    <td>A slider from warm to cool white</td>
  </tr>
  <tr>
    <td align="center">🅰️</td>
    <td><b>Auto&nbsp;light</b></td>
    <td>The lamp's own ambient light sensor sets the brightness; the slider follows</td>
  </tr>
  <tr>
    <td align="center">🎥</td>
    <td><b>Video&nbsp;mode</b></td>
    <td>The lamp's light for video calls</td>
  </tr>
  <tr>
    <td align="center">📷</td>
    <td><b>Camera&nbsp;Sync</b></td>
    <td>Video mode while any app uses a camera and the light is on, and off again a second after the call</td>
  </tr>
  <tr>
    <td align="center">🙋</td>
    <td><b>Presence&nbsp;detection</b></td>
    <td>Turns the light off when nobody is at the desk and back on when someone is, with away time and sensitivity</td>
  </tr>
  <tr>
    <td align="center">🌙</td>
    <td><b>Sleep&nbsp;Sync</b></td>
    <td>Off and on with your Studio Display</td>
  </tr>
  <tr>
    <td align="center">🎚️</td>
    <td><b>Control&nbsp;Center</b></td>
    <td>A switch for the light in Control Center or the menu bar, showing the brightness and the mode or colour temperature, its symbol in the colour of the light</td>
  </tr>
</table>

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
- [ ] **Shortcuts actions**
- [ ] **Automatic updates**: the app checks for new releases on GitHub and installs them; the
  check can be turned off, and until then the app makes no network connections at all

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
if you like, remove its settings with `defaults delete io.github.jochenschoellig.iscreenbar-menu`
and the folder ending in `io.github.jochenschoellig.iscreenbar-menu` in `~/Library/Group Containers`,
which holds the lamp's state for the Control Center switch.

</details>

<details>
<summary><b>Privacy</b></summary>

The app makes no network connections, collects no data and has no analytics. It talks only to
the iScreenBar's USB device (VID 0x04A5, PID 0x2501). For Sleep Sync it listens for the system's
display sleep and wake notifications; for Camera Sync, macOS tells it whether any camera is
running (CoreMediaIO), never what the camera sees, so it needs no camera access. Its only settings are stored in its own preferences.
For the Control Center switch, the app keeps the lamp's state (connected, on, brightness, colour
temperature, modes) in a container it shares only with its own extension, and the extension asks
the app to switch the light; the extension cannot reach the lamp itself.

</details>

## Development

<details>
<summary><b>Build, test and run without a lamp</b></summary>

Requires Xcode 26 or later (Swift 6.2).

The libraries and their tests are a Swift package (`Package.swift`); the app is the target
**iScreenBar** in `iScreenBar.xcodeproj`, which uses the package. To sign with your own team,
copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and enter your team ID; the
scripts below sign ad hoc and need no team. An ad hoc build has no app group, so its Control
Center switch shows the lamp as not connected; the switch needs a build signed with a team.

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

Both are published under the MIT licence; their notice is included in [NOTICE.md](NOTICE.md).

## Licence and trademarks

MIT, see [LICENSE](LICENSE). iScreenBar Menu is an independent project, not affiliated with or
endorsed by BenQ or Apple; see [NOTICE.md](NOTICE.md).
