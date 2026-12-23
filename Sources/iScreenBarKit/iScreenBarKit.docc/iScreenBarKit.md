# ``iScreenBarKit``

Control a BenQ iScreenBar monitor light over USB.

## Overview

iScreenBarKit is the interface to exactly one product: the BenQ iScreenBar (USB vendor ID
`0x04A5`, product ID `0x2501`). It talks to the lamp's USB HID interface directly and needs no
BenQ software. It makes no network connections.

The library has two layers:

- ``LampProtocol``, ``LampCommand`` and ``LampStatus`` encode commands and decode status
  reports. They are pure values without I/O and are fully covered by tests.
- ``LampDevice`` owns the USB connection: it sends commands, reconnects after the lamp was
  unplugged or the Mac slept, and reports status changes.

```swift
import iScreenBarKit

let lamp = LampDevice()
lamp.onStatusChange = { status in
    print("on: \(status.isOn), \(status.brightness) %, \(status.colorTemperature) K")
}
lamp.send(.power(on: true))
lamp.send(.colorTemperature(kelvin: 4000))
lamp.requestStatus()
```

### What a successful send means

``LampDevice/send(_:)`` returns true when macOS accepted the output report. It does not prove
that the light changed; only looking at the lamp does. Ask for a status report to read back the
lamp's state.

### Lamp behaviour to know

- While the light is off, the lamp ignores brightness, colour temperature and auto light.
  Turn it on first.
- There is no command to leave auto light. Sending a brightness leaves it. The lamp's own
  "A" button behaves the same way: it turns auto light on, and changing the brightness on the
  lamp turns it off (observed by the maintainer).
- The lamp has a main and a back light with separate colour temperatures.
  ``LampCommand/colorTemperature(kelvin:)`` sets both to the same value.
- The lamp sends status only when asked with ``LampCommand/requestStatus``.
- In video mode the lamp sets its brightness itself: a brightness sent while video mode is on
  is taken at first and replaced by the lamp's own value moments later (observed by the
  maintainer, December 2026).

### Origin of the protocol

BenQ does not publish this protocol. It was worked out in the open-source projects
iScreenBar-StudioDisplay-Sync by rogerbush007-a11y and its fork by alexcding; see NOTICE.md and
README for credits and the licence notice. Other ScreenBar models use other USB IDs and are not
supported.

## Topics

### Connecting to the lamp

- ``LampDevice``

### Commands and status

- ``LampCommand``
- ``LampStatus``
- ``PresenceSensitivity``

### Protocol details

- ``LampProtocol``
