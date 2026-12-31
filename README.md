# Key Overrides

A tiny, native macOS menu bar app that gives three keys on a MacBook's built-in keyboard better jobs.

Extracted from [Tinycast](https://github.com/okbytes/tinycast).

## What it does

- **Caps Lock, Right Command and Right Option** can each hold any mix of ⌃ ⌥ ⇧ ⌘. All four make a Hyper key; ⌃⌥⇧ makes a Meh key.
- **Caps Lock** is also Escape when tapped, and turns H J K L into ← ↓ ↑ → while held.
- **Works everywhere**, password fields included, because it works below the level where macOS blocks key listeners.
- **External keyboards are left alone.**

## Requirements

- An Apple silicon MacBook running macOS 27 or later.
- The [Karabiner virtual keyboard driver](https://github.com/pqrs-org/Karabiner-DriverKit-VirtualHIDDevice/releases), v8. Karabiner-Elements itself is not needed.
- To build from source: Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`), and an Apple Development certificate. For another team, change `DEVELOPMENT_TEAM` in `project.yml`.

## Set up

1. Install the driver, then approve it under **System Settings → Login Items & Extensions → Driver Extensions**.
2. Install the app: `./scripts/install-dev.sh` builds it from this checkout.
3. Turn on a modifier in **Settings**, and allow the helper when macOS asks.
4. When Settings shows **Show Helper…**, click it and add `KeyOverridesHelper` under **Input Monitoring**.

Only one app can hold the keyboard. Turn off Karabiner-Elements, or key overrides in an older Tinycast, first.

[docs/key-remap.md](docs/key-remap.md) explains how it works.

## Test and release

```sh
./scripts/run-tests.sh

# Build, notarize, tag and publish to GitHub Releases
./scripts/release.sh 0.1.0

# Install or update /Applications/Key Overrides.app from the latest release
./scripts/install.sh

# Or into ~/Applications, for a Mac where /Applications is managed
./scripts/install-user.sh
```

## License

AGPL-3.0-or-later (derived from [Tinycast](https://github.com/okbytes/tinycast), modified 2026-12-31). See [LICENSE](LICENSE).
