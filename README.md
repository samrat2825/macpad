# CmdPad

Hold ⌘, and your Mac's trackpad becomes a control pad. Let go, and it's a trackpad again.

While ⌘ is held, a translucent pad appears on screen mirroring your trackpad, in four parts, like ZincWolf's:

- **Left edge**: brightness slider. Slide a finger up or down.
- **Right edge**: volume slider.
- **Top row**: Previous, Play / Pause, Next. Tap one to trigger it.
- **Middle**: a pad. ZincWolf lets you draw shapes here; CmdPad does nothing there yet.

Free, open source (MIT), no account, no tracking. Inspired by [ZincWolf Trackpad](https://zincwolf.app/).

## Install

1. Download `CmdPad-<version>.zip` from [Releases](../../releases) and unzip it.
2. Move `CmdPad.app` to `/Applications` and open it. Builds are not notarized yet, so macOS will ask you to confirm in **System Settings → Privacy & Security → Open Anyway**.
3. Grant **Accessibility** when prompted. CmdPad needs it to see when ⌘ is held and to stop the cursor moving while you use the pad.
4. CmdPad lives in the menu bar. Hold ⌘ for a moment or hold ⌘ and touch the trackpad.

Requires macOS 14 Sonoma or later. Apple silicon and Intel.

## Build from source

Only the Xcode Command Line Tools are needed.

```sh
scripts/bundle.sh 0.1.0   # builds build/CmdPad.app
open build/CmdPad.app
```

`swift build` builds the bare binary, `swift test` runs the tests (needs full Xcode for XCTest).

## How it works

- Finger positions come from the private `MultitouchSupport` framework. It is the only way to read absolute finger positions on macOS, and the reason this app can never ship on the Mac App Store.
- A `CGEvent` tap watches the ⌘ key and drops mouse events while ⌘ is held and a finger is on the pad.
- Media keys are posted as system-defined events. Volume is set through AppleScript, brightness through the private `DisplayServices` framework.
- The pad is an `NSPanel` with a SwiftUI view. Zones are a plain array in `Sources/CmdPad/Layout.swift`; add or rearrange them there.

## Known limits

- ⌘-click and ⌘-scroll on the trackpad are swallowed while ⌘ is held.
- Each ad-hoc build has a new signature, so macOS asks for Accessibility again after you rebuild.
- Private API: a macOS update could break finger tracking.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Issues and pull requests are welcome.
