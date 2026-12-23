# Changelog

All notable changes to iScreenBar Menu are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Fixed

- With the light off, the menu bar showed a thin line without the lamp's mount: every state is
  now drawn in the frame of the tallest one, with the lamp at the same place.

### Changed

- The menu bar symbol has the size macOS itself gives a symbol in the menu bar: it is drawn
  from the app's symbol templates at 14 pt medium, as large as the same symbol shown by a
  Control Center control, instead of slightly smaller.
- In video mode the brightness slider is dimmed and says that video mode sets the brightness:
  the lamp replaces any other brightness moments later.

## [0.2.0] - 2026-12-23

### Added

- Camera Sync: while a camera is in use and the light is on, the lamp switches to video mode; a
  second after the last camera stops, video mode ends, however it was turned on. A lamp that is
  off is left alone. Off by default; turn it on under Settings. The app learns only whether a
  camera is running, never a picture, and needs no camera access.

### Changed

- The menu has a separate Settings section: Camera Sync, Sleep Sync and presence detection.
  Modes keeps auto light and video mode.

## [0.1.0] - 2026-12-23

The first release.

### Added

- A menu bar menu in the style of the system's own, such as Wi-Fi or Battery: a switch for the
  light, sliders for brightness and colour temperature, auto light, video mode, and presence
  detection with its away time and sensitivity.
- Sleep Sync on a Studio Display: the lamp turns off when the displays sleep and back on when
  they wake. Offered only while a Studio Display is connected.
- A menu bar symbol of the lamp whose light follows the brightness in five levels, or shows it off,
  and whether the lamp is connected. The icon appears while the lamp is plugged in and hides a few
  seconds after it is unplugged.
- The app adds itself to the login items on its first launch; removing it in System Settings
  stays removed.
- English, German, French, Spanish and Portuguese.
- Signed with Developer ID and notarized by Apple.

### Known limitations

- Changes made on the lamp itself reach the app only when it next reads the lamp (opening the
  menu, display wake, plugging in): the lamp does not report them, and the app does not poll.

[Unreleased]: https://github.com/jochenschoellig/iscreenbar-menu/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/jochenschoellig/iscreenbar-menu/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/jochenschoellig/iscreenbar-menu/releases/tag/v0.1.0
