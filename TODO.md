# To do

## Now: first hardware test of 0.1.0

0.1.0 (2026-12-31) is released, signed and notarized, but the extracted app has not yet remapped a
real key. The engine and helper came from Tinycast nearly unchanged, where they ran daily on two Macs;
what is new is the app around them, the helper's label, and the missing ⌃⌘Space path.

Brett tests on the personal MacBook until it is traded in, then the work laptop is the only Mac that
runs this. Tinycast must be on 0.41.0 or later first, or it keeps hold of the keyboard.

- Setup: the helper's approval prompt, the Input Monitoring step, and overrides turning on after it.
- Caps Lock: a tap is Escape; held, H J K L are arrows; fast ⌃C in Terminal never types a c.
- Right Command and Right Option fire Tinycast shortcuts, and all of it works in a password field.
- Quitting the app gives the keyboard back; launch at login brings overrides back after a restart.

## Later

- Not yet checked on hardware: Meh, the top row's actions from the built-in map, a Globe tap, the Caps
  Lock light while held, sleep and wake, no stuck modifier after `sudo killall KeyOverridesHelper`
  mid-chord, and typing latency measured rather than felt.
- Try the helper in `Contents/MacOS` with no embedded Info.plist. An early spike built that way was
  credited to the app's Accessibility grant and needed no Input Monitoring entry of its own.
- The driver protocol is pinned to 7 (driver v8.x), so a driver update can break overrides.
