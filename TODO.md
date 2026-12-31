# To do

Carried over from Tinycast, where this ran daily on two Macs.

- Not yet checked on hardware: Meh, the top row's actions from the built-in map, a Globe tap, the Caps
  Lock light while held, sleep and wake, no stuck modifier after `sudo killall KeyOverridesHelper`
  mid-chord, and typing latency measured rather than felt.
- Try the helper in `Contents/MacOS` with no embedded Info.plist. An early spike built that way was
  credited to the app's Accessibility grant and needed no Input Monitoring entry of its own.
- The driver protocol is pinned to 7 (driver v8.x), so a driver update can break overrides.
