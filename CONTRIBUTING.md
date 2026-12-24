# Contributing

1. Fork and clone, then `swift build`.
   Run `scripts/dev-cert.sh` once: it creates a local self-signed "MacPad Dev" signing identity so macOS keeps the Accessibility grant across your rebuilds. Without it every build is ad-hoc signed and you re-grant each time.
2. Make your change on a branch. Keep it small and to one topic.
3. Add or update a test in `Tests/MacPadTests` when you change logic in `Layout.swift` or anything else that can be tested without a trackpad.
4. Run `scripts/bundle.sh` and try the app on a real trackpad.
5. Open a pull request. CI builds and tests on macOS.

Ideas worth picking up: brightness slider, custom zone layouts, per-app profiles, a proper app icon, Developer ID signing and notarization.
