# Key Overrides

Tiny, native macOS 27+ (`arm64`, Swift 6) menu bar app that gives a MacBook's **Caps Lock**, **Right Command** and **Right Option** better jobs. Extracted from Tinycast, with the same repo structure as What's Next. SwiftUI + AppKit, zero third-party code; it drives pqrs's separately installed virtual keyboard driver. `KeyOverrides.xcodeproj` is generated from `project.yml` via `xcodegen generate`.

Built for Brett's work laptop. Desktop Macs and external keyboards don't need it. Keep it small: no per-app rules, profiles, updater, or extra settings unless real-world use justifies them.

Read [`docs/key-remap.md`](docs/key-remap.md) before touching `Helper/` or `KeyOverrides/Model/`.

## Commands

- Tests (engine, wire format, mailbox): `./scripts/run-tests.sh`
- Build & install Dev (`/Applications/Key Overrides Dev.app`, `com.okbytes.key-overrides.dev`): `./scripts/install-dev.sh`
- Clean up Dev when finished: turn its overrides off, quit it, then delete only `/Applications/Key Overrides Dev.app`.
- Regenerate the Xcode project after adding/removing files or editing `project.yml`: `xcodegen generate`
- Verify a Release signature: `./scripts/verify-signature.sh <path-to-.app>`
- Cut a signed, notarized GitHub release (only when asked): `./scripts/release.sh [version]`
- Install/update from the latest release: `gh api repos/okbytes/key-overrides/contents/scripts/install.sh -H "Accept: application/vnd.github.raw" | bash`
- The same into `~/Applications`, for a Mac where `/Applications` is managed: use `install-user.sh` in that command.

## Product decisions

- **Three keys, four modifiers each.** Every key has a ⌃ ⌥ ⇧ ⌘ switch; none on leaves the key as macOS has it. Caps Lock with any on also taps as Escape and turns H J K L into arrows while held.
- **Menu bar:** visible unless **Show in menu bar** is off; opening the app again then brings up Settings. Filled keyboard when overrides are on, outline when off or starting, warning triangle when something needs fixing. The menu holds the status (with its fix button), **Settings…** and **Quit**.
- **Settings:** one native grouped `Form` sized to its content. It opens by itself on launch only when nothing is overridden.
- **Fresh defaults:** everything starts off. Nothing is imported from Tinycast.

## Invariants

- **Never leave the keyboard dead.** The helper holds the keyboard only while every report can reach the virtual one, and only while the app's XPC session is open.
- **`KeyOverrides/Model/` stays pure Foundation.** It compiles into the app, the helper and the tests.
- **One holder at a time.** Two apps cannot seize the same keyboard. Turn overrides off in Tinycast (before the release that removed them), Karabiner-Elements, or the other channel first.
- **Signing:** team `P4RDBS9676`. Both sides of the XPC connection check the team ID, so an unsigned or ad-hoc build runs but cannot override anything. `release.sh` notarizes with the API key in `~/.config/apple-notary/config`.
