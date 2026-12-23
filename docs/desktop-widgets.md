# Desktop widgets: findings and concept

Status: **concept only, not implemented.** The maintainer's view is that desktop widgets are probably not needed
next to the menu and the Control Center switch. This branch (`feature/desktop-widgets`) keeps the findings so the
widget can be built here if someone asks for it.

![What macOS offers for desktop widgets and a proposal for iScreenBar Menu](images/desktop-widgets-concept.png)

The image is drawn by `scripts/docs/make_desktop_widgets.swift` (run it from the repository root). It is a mockup,
not a capture of a real widget.

## What WidgetKit offers on the Mac

Findings as of macOS 26 (Tahoe). Apple's notes for macOS 27 mention App Intent customisation and dynamic styling
for widgets, but nothing specific to desktop widgets that changes the points below.

- **Sizes:** `systemSmall`, `systemMedium`, `systemLarge` and `systemExtraLarge`. One widget can offer several;
  the user picks the size.
- **Places:** the desktop and Notification Centre.
- **Interaction:** only `Button` and `Toggle`, each running an App Intent. A click elsewhere on the widget opens
  the app.
- **No** sliders, text fields, scrolling, dragging, live values or animation other than transitions.
- **Rendering:** full colour, tinted or monochrome (vibrant). macOS decides from the user's widget style setting
  and whether the desktop is in front, so the design must work in all three.
- **Updates:** the app asks for a reload (`WidgetCenter.shared.reloadTimelines`), as it already does for the
  Control Center switch. The system may throttle reloads; how quickly a widget follows a change made at the lamp
  or in the menu would have to be measured.

## Can the widget be shown and hidden like the menu bar icon?

**No, not by the app.** The app decides whether its menu bar icon is there. A widget is placed on the desktop only
by the user (“Edit Widgets”), and only the user removes it. WidgetKit has no API for an app to add, hide or remove
a widget; the app can only change what the widget shows, for example “Not connected”.

What the user controls:

- System Settings › Desktop & Dock › Widgets: “Show Widgets: On Desktop / In Stage Manager” hides all widgets at
  once.
- Widgets lie behind open windows; a click on the wallpaper reveals them.
- Widget style: automatic, monochrome or full colour.

A setting in iScreenBar Menu could therefore only be a hint, not a switch.

## Proposal

One widget, “iScreenBar”, with the same values as the Control Center switch: the level symbol from the menu bar
SVGs and a colour from the colour temperature (`LightControlContent.tint(forKelvin:)` in `ControlSupport`).
Buttons in fixed steps replace the sliders.

| Size | Content |
|---|---|
| Small | State (brightness, then video mode, auto light or the colour temperature) and an on/off button. The real benefit: the state at a glance and on/off without opening the menu |
| Medium | Small's content plus brightness −/+ in 20 % steps, warmer/cooler in 500 K steps, auto light and video mode as toggles |
| Large (optional) | Brightness steps 20–100 % and colour temperatures 2700, 4000, 5000 and 6500 K to pick directly, plus the two modes. Overlaps a lot with the menu |
| Extra large | Not offered: no content justifies the space |

Further states: off, not connected (the app has no lamp) and monochrome. When the app is not running, the widget
keeps showing the last known state.

As in the menu, the brightness buttons are dimmed in video mode, because the lamp sets the brightness there.

## How it would be built

The same way as the Control Center switch (see `App/Controls`):

- A widget in the existing Controls extension or a new extension. It reads the state from the App Group defaults
  (`LampState.read(from:)`) and never talks to the lamp itself.
- The buttons' App Intents post Darwin notifications, which the menu bar app turns into commands for the lamp.
- The app reloads the widget's timeline after a change, debounced like `reloadControls`.
- No polling, no network access and no private API, as for the rest of the app.
