# MacPad

Hold a key, and your Mac's trackpad becomes a control pad. Let go, and it's a trackpad again.

While the key is held (Right ⌘ by default; change it in **Settings → Pad** to any one, two or three of ⌘, ⌥, ⌃, ⇧ and fn), a translucent pad appears on screen mirroring your trackpad, in four parts, like ZincWolf's:

- **Left edge**: brightness slider. Slide a finger up or down.
- **Right edge**: volume slider.
- **Top row**: up to 8 buttons you choose, 4 to a page (swipe the row with two fingers). Previous, Play / Pause, Next and Draw to start with.
- **Middle**: a draw pad. Draw a shape with one finger and it runs an action. An S opens the Shut Down dialog to start with; teach your own shapes in Settings.

Free, open source (MIT), no account, no tracking. Inspired by [ZincWolf Trackpad](https://zincwolf.app/).

![MacPad demo: slide the volume, draw a circle](docs/demo.gif)

## How to use it

| | |
|---|---|
| ![The pad with a finger on the volume slider](docs/hero.png) | **Hold Right ⌘.** The pad appears. Slide a finger up or down the **left edge** for brightness and the **right edge** for volume. Tap **Previous**, **Play / Pause** or **Next** along the top. |
| ![A Z drawn in the middle of the pad](docs/shapes.png) | **Draw a shape in the middle.** Teach your own in Settings → Gestures (a Z for Undo, say): draw it three times, name it, pick its action. The name flashes when it is recognized. Let go of the key and the trackpad is a trackpad again. |
| ![Red lines drawn over a window with the drawing badge at the top](docs/screen-draw.png) | **Draw on Screen.** Tap **Draw** on the pad or pick it from the menu bar. Press and drag to draw anywhere, for pointing things out while sharing your screen. ⌫ clears, esc stops. |

The pictures are rendered from the app's own views by `scripts/mockups.sh`.

## Settings

**Settings…** in the menu bar opens four tabs:

- **Pad**: the hold key, placement (left, centre, right), size and opacity. Double-tap the hold key or press **⌃⌥L** to lock the pad on; again to release. A locked pad can also be clicked and its sliders dragged with the pointer; clicks outside it pass through.
- **Buttons**: the top row, up to 8 buttons from a palette: media keys, Draw, Undo, Redo, Copy, Paste, Select All, Screenshot, Spotlight, New Tab, Close Tab, Lock Screen, Mission Control, any snippet, any running app. **Add folder…** adds a button that opens a folder. An app or folder appears once per layout. **Save** or **Discard** your changes. The default layout is fixed: **New layout** makes your own, with a name, for all apps or one app.
- **Gestures**: the shapes the middle pad recognizes. Teach a new one by drawing it three times.
- **Snippets**: text a button types for you. Each needs a name and the text.

Settings are saved in `~/Library/Application Support/MacPad/config.json`.

## Draw on your screen

Tap **Draw** on the pad, press **⌃⌥D**, or pick **Draw on Screen** from the menu bar. A red pen takes over the trackpad: press and drag to draw anywhere on screen, for pointing things out while sharing your screen in a call. Moving without pressing still moves the pointer. **⌫** clears, **esc** stops. Share your whole screen, not a single window, so the drawing is captured.

## Mirror

Give a button in your own layout, or a gesture, the **Mirror** action to check how you look before a call. The pad spins and shows your camera. Tap the trackpad while holding the key, or click the picture, to close it. The camera is off whenever the mirror is not showing.

## Presenter Notes

Give a button in your own layout, or a gesture, the **Presenter Notes** action. Release the hold key and unlock the pad before interacting with the panel. Choose **Reveal → Edit**, write your cues and put `---` on its own line between cards. Choose **Done** to read. Scroll long cards, change the text size or use Previous and Next. The app saves plain text in local preferences. Avoid storing secrets.

**Sharing a display can show this window.** Share just your slide window or browser tab and check from a second device before revealing anything. Cover hides the contents manually. Reopening starts covered. MacPad cannot detect or prevent capture.

## Bolt Run

Give a button in your own layout, or a gesture, the **Bolt Run** action. The pad spins into a black and white runner: press **Space** to jump the crates, cones, rolling gears and drones, which keep coming faster. The colours swap to white on black at 1000, and back every 1000 after. Your best score is kept. **Esc**, the ✕, or switching apps closes it. While it is open, Space goes to the game and not to other apps.

## Install

1. Download `MacPad-<version>.dmg` from [Releases](../../releases) and open it.
2. Drag `MacPad.app` to `Applications` and open it. Builds are not notarized yet, so macOS will ask you to confirm in **System Settings → Privacy & Security → Open Anyway**.
3. Grant the permission. MacPad needs it to see when ⌘ is held and to stop the cursor moving while you use the pad. In System Settings → Privacy & Security the pane is called **Accessibility** before macOS 27, **Device Control and Data Access** on macOS 27.0 to 27.2, and **System & App Protection Override** on 27.3 and later (click +, choose MacPad, then the grey "Override System Protections" button). The MacPad menu shows whether the permission is active.
4. MacPad lives in the menu bar. Hold Right ⌘ for a moment, or hold it and touch the trackpad. Change it in **Settings → Pad** to any one, two or three of ⌘, ⌥, ⌃, ⇧ and fn.

Requires macOS 14 Sonoma or later. Apple silicon and Intel.

## Build from source

Only the Xcode Command Line Tools are needed.

```sh
scripts/bundle.sh 0.1.0   # builds build/MacPad.app
scripts/dmg.sh 0.1.0      # wraps it in build/MacPad-0.1.0.dmg
open build/MacPad.app
```

The app icon is generated by `scripts/icon.swift` into `Assets/AppIcon.icns`.

`swift build` builds the bare binary, `swift test` runs the tests (needs full Xcode for XCTest). Run `scripts/dev-cert.sh` once so rebuilds keep the same signature and macOS keeps the permission.

## How it works

- Finger positions come from the private `MultitouchSupport` framework. It is the only way to read absolute finger positions on macOS, and the reason this app can never ship on the Mac App Store.
- A `CGEvent` tap watches the ⌘ key and drops mouse events while ⌘ is held and a finger is on the pad.
- Shapes are matched with the $1 Unistroke Recognizer against the samples you drew when teaching them.
- Media keys are posted as system-defined events. Volume is set through AppleScript, brightness through the private `DisplayServices` framework.
- The pad is an `NSPanel` with a SwiftUI view. Zones are a plain array in `Sources/MacPad/Layout.swift`; add or rearrange them there.

## Known limits

- Clicks and scrolls on the trackpad are swallowed while the hold key is down.
- Release builds are self-signed, not notarized, so macOS asks you to confirm opening them.
- Private API: a macOS update could break finger tracking.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Issues and pull requests are welcome.
