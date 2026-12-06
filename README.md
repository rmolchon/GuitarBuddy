# GuitarBuddy

[![CI](https://github.com/rmolchon/GuitarBuddy/actions/workflows/ci.yml/badge.svg)](https://github.com/rmolchon/GuitarBuddy/actions/workflows/ci.yml)

An iOS toolbox for guitar players. Native Swift/SwiftUI, iOS 17+.

## Features

- **Tuner** — real-time pitch detection (YIN algorithm) with standard tuning plus common alt tunings: Drop D, Open G, Open D, DADGAD, Half-Step Down.
- **Key Finder** — build a chord sequence by tapping a root note and quality onscreen (e.g. `C`, `Am`, `F`, `G`), get a best-guess musical key with a confidence score using diatonic chord matching, and hit Play to hear the sequence played back as synthesized chord tones.
- **Hum Mode** — hum a melody and see the sequence of detected notes as a scrollable chip history.
- **Transcribe** — strum chords and see the sequence of detected chords as a scrollable chip history (polyphonic detection via the Goertzel algorithm).
- **Dark Mode** — follows the system appearance by default, with a per-screen toolbar control to override to Light/Dark/System.

All four tools are fully on-device and offline — no network calls, no third-party dependencies. The first time a mic-based tool is used, the app requests microphone permission (`AVAudioApplication.requestRecordPermission`); if denied, each tool surfaces an in-app error message with instructions to enable it in Settings. Diagnostic logging uses Apple's native `os.Logger` (`Core/Logging/AppLogger`) rather than a third-party library — view logs in Console.app filtered by subsystem `com.guitarbuddy.app`.

## Requirements

- macOS with [Xcode](https://apps.apple.com/us/app/xcode/id497799835) 16+ installed (the project builds in Swift 6 language mode) (full Xcode.app, not just the Command Line Tools)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)
- iOS 17+ simulator or device

## Getting Started

```bash
# Generate the Xcode project from project.yml
xcodegen generate

# Open in Xcode
open GuitarBuddy.xcodeproj
```

Use the Simulator for quick UI work, and your iPhone for anything that listens. The Simulator has no real microphone, so the Tuner, Hum Mode, Transcribe and the debug fixture recorder all show a "microphone unavailable" message there (see [Troubleshooting Audio in Xcode](#troubleshooting-audio-in-xcode)).

### Running in the Simulator

1. Run `xcodegen generate` after every pull, and whenever files are added or removed.
2. `open GuitarBuddy.xcodeproj`, pick the **GuitarBuddy** scheme and an iPhone simulator, then press **⌘R**.

Key Finder works fully in the Simulator; the mic-based tabs need a device.

### Running on your iPhone

1. **Sign in to Xcode.** Go to Xcode → Settings → Accounts and add your Apple ID. A free Apple ID is enough for your own phone; a paid Apple Developer account isn't required.
2. **Connect the phone** by cable, unlock it, and tap **Trust This Computer**.
3. **Turn on Developer Mode** on the phone: Settings → Privacy & Security → Developer Mode. The phone restarts. The option only appears after Xcode has seen the phone once.
4. **Set up signing.** In Xcode, select the **GuitarBuddy** target → **Signing & Capabilities**:
   - Tick **Automatically manage signing** and choose your **Team**.
   - Change the **Bundle Identifier** to something unique, such as `com.yourname.guitarbuddy`. The default `com.guitarbuddy.app` may already be registered to another account, which makes signing fail.
5. **Run it.** Pick your iPhone as the run destination and press **⌘R**.
   - The first time, iOS may block the app. Allow it under Settings → General → VPN & Device Management → your Apple ID → **Trust**.
   - Accept the microphone prompt when a mic-based tab starts.

Two things to watch for:

- **`xcodegen generate` resets signing.** `project.yml` sets `DEVELOPMENT_TEAM: ""` and the default bundle identifier, and the Xcode project is regenerated from it. So the Team and Bundle Identifier you set in Xcode are lost on every regenerate; set them again before running on the phone.
- **Free Apple ID builds expire after 7 days.** Press ⌘R again to reinstall. A paid Apple Developer account gives builds that last a year, and is also needed for TestFlight.

Debug builds have a **record button** at the top left of every tab. It captures 3 seconds of real guitar or voice audio as a labelled WAV fixture; see [`GuitarBuddyTests/Fixtures/README.md`](GuitarBuddyTests/Fixtures/README.md) for how these feed the accuracy tests.

### Running tests

```bash
xcodebuild test -scheme GuitarBuddy -destination 'platform=iOS Simulator,name=iPhone 16'
```

Or use the Xcode Test navigator (⌘U).

### Continuous integration and linting

GitHub Actions (`.github/workflows/ci.yml`) runs [SwiftLint](https://github.com/realm/SwiftLint) (`swiftlint lint --strict`, config in `.swiftlint.yml`) and the unit tests on every pull request and push to `main`. The slower UI tests run nightly and on manual dispatch (Actions → CI → Run workflow → `run_ui_tests`). Run the linter locally with `brew install swiftlint && swiftlint lint --strict`.

For a full walkthrough of building and testing with either Xcode or VS Code — including running individual tests, reading coverage reports, and troubleshooting common setup issues — see **[BUILDING.md](BUILDING.md)**.

## Troubleshooting Audio in Xcode

Tuner, Hum Mode, and Transcribe all go through `AudioEngineController`, which needs a live microphone route. A few things commonly trip people up when testing audio from Xcode:

### "Microphone input isn't available" in the Simulator

Expected, not a bug. The iOS Simulator has no real microphone route by default — `AudioEngineController.start()` checks the input format before doing anything else and throws `AudioEngineControllerError.invalidInputFormat` when there isn't one, which is what surfaces this message in the UI.

To exercise the audio features with real input:
- **Run on a physical device** — the most reliable option. Plug in an iPhone/iPad, select it as the run destination, and trust the developer certificate if prompted.
- **Or enable Simulator audio passthrough** — with the Simulator focused, go to **I/O → Audio Input** in the menu bar and select your Mac's microphone. Availability depends on your Xcode/macOS combination, and even when it works, latency and gain behave differently from a real device — treat it as a rough check, not a substitute for on-device verification.

### Microphone permission

The app requests access the first time a mic-based tool is started (`AVAudioApplication.requestRecordPermission`, backed by `NSMicrophoneUsageDescription` in `Info.plist`). If you previously denied it:
- **In Settings** (device or Simulator): Settings → Privacy & Security → Microphone → GuitarBuddy → toggle on.
- **From the command line**, for a specific simulator:
  ```bash
  xcrun simctl privacy booted grant microphone com.guitarbuddy.app
  ```
  If GuitarBuddy is already running, relaunch it — a permission change doesn't retroactively unstick a session that already failed.

When permission is denied, the UI shows `AudioEngineControllerError.permissionDenied`'s message directly rather than failing silently.

### A change to `AudioEngineController` makes a test hang or crash

`start()` depends on live system permission state and the real audio session, both of which are non-deterministic in a headless XCTest run: an undetermined permission hangs the test awaiting a system prompt that never appears, and reaching `AVAudioSession`/`engine.start()` with no real input route crashes the process (`SIGKILL`) instead of throwing. Inject `FakeRecordPermissionProvider` (see `AudioEngineControllerTests`/`HumTranscriptionServiceTests`) rather than letting a test touch the real `AVAudioApplication`/`AVAudioSession` APIs, and keep any cheap guard that can fail deterministically (like the input-format check) running *before* anything that touches the live session.

For broader, non-audio build/test troubleshooting, see **[BUILDING.md's Troubleshooting section](BUILDING.md#troubleshooting)**.

## Project Structure

```
GuitarBuddy/
  App/                 # App entry point, root tab navigation
  Features/
    Tuner/              # Tuner screen and view model
    KeyFinder/           # Key Finder screen and view model
    HumMode/             # Hum Mode screen and view model
    Transcribe/          # Transcribe screen and view model
  Core/
    Audio/               # Pitch detection (YIN), audio capture, chroma extraction, frequency/note math
    MusicTheory/          # Chord parsing, tunings, key-matching engine
    Logging/              # Centralized os.Logger instances, one per feature
  Resources/            # Assets, Info.plist
GuitarBuddyTests/       # Unit tests for Core/
GuitarBuddyUITests/     # UI flow tests
project.yml             # XcodeGen project spec (source of truth for the Xcode project)
```

`Core/` is pure, UI-independent logic (no SwiftUI/AVFoundation view code), so it's exhaustively unit-testable. `Features/` holds the SwiftUI screens that consume `Core/`.

The `.xcodeproj` is generated by XcodeGen and is not committed — run `xcodegen generate` any time `project.yml` or the file layout changes.

## Status

All four tools (Tuner, Key Finder, Hum Mode, Transcribe), plus Dark Mode, are code-complete, with navigation/interaction UI tests. Recent additions:

- **Clear mic errors everywhere:** Tuner, Hum Mode and Transcribe share one error panel with **Open Settings** or **Try Again**, and resume automatically when you return from Settings after granting the mic.
- **Hands-free:** the screen stays awake while any mic tool is listening.
- **Connected tools:** Transcribe's **Find Key** sends its chords to Key Finder. Hum Mode shows a likely key once it has heard three or more notes. Key Finder lists the chosen key's chords and up to two other keys that fit, and keeps your progression between launches.
- **Chord detection:** fewer phantom notes from low-string overtones and bass bleed, and a chord strummed again while still ringing is now transcribed twice.
- **Real-audio testing:** a Debug-only recorder saves labelled WAV fixtures that `RecordedFixtureTests` runs through the real detection pipelines.

CI runs lint and the unit tests on every PR and fails if `Core/` line coverage drops below 80%; UI tests run nightly.

**Next:** on-device verification of tuner, hum and chord-detection accuracy with a real guitar and voice. This means recording fixtures with the Debug recorder and re-tuning the chord-detection thresholds against them, which are currently tuned on synthetic audio only. See `CLAUDE.md` for architecture notes.
