# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users

Guitar players using an iPhone while they play, in two equally primary situations:

- **Practice sessions:** hobbyist to intermediate players at home, guitar on lap, phone nearby, who need a quick tuner between songs.
- **Songwriting and learning by ear:** players working out the chords, key or melody of a song they are writing or learning.

## Product Purpose

A single iOS toolbox that covers the small jobs a guitarist keeps reaching for. Success is a player getting an answer within seconds of opening the app, without signing in or reading instructions.

## Positioning

Four tools in one free app that runs fully on-device and offline: no network calls, no accounts, no ads, no third-party dependencies. Other tuner apps do not usually bundle key finding, hum-to-note and strum-to-chord transcription with a privacy guarantee like this.

## Operating Context

- Used with a real guitar or voice making sound near the phone's microphone.
- Mic permission is requested the first time a mic-based tool starts. A denied permission, an interrupted audio session or a missing input route must surface as a clear in-app message and never a silent failure.
- The Simulator has no real mic route, so on-device checks matter for the audio tools.

## Capabilities and Constraints

- Four tabs, all implemented:
  - **Tuner:** real-time pitch detection, an analog needle gauge, standard tuning plus Drop D, Open G, Open D, DADGAD and Half-Step Down, an adjustable reference pitch, and a haptic when in tune.
  - **Key Finder:** the user builds a chord sequence by tapping a root and a quality (no typed text). The app returns a best-guess key with a confidence score and can play the sequence back.
  - **Hum Mode:** the user hums, and the app shows the detected notes as a scrollable chip history (order and identity only).
  - **Transcribe:** the user strums, and the app shows the detected chords as a scrollable chip history.
- Native Swift/SwiftUI, iOS 17+, no third-party dependencies, and everything works offline.
- Light, Dark and System appearance, overridable per screen.
- Known weakness: chord detection can add a phantom pitch class on some voicings (for example F-shaped barre chords).
- Still undecided: on-device accuracy verification with a real guitar and voice is not yet done.

## Brand Commitments

None confirmed. The user stated there are no binding brand, monetisation or accessibility constraints. The repo contains an unused-in-code `MomoGuitar.png` and `Misc/GuitarTuner.png` (a tuner gauge mockup); neither is a declared commitment.

## Evidence on Hand

- A working app with unit tests and CI.
- No testimonials, user numbers, store reviews or benchmarks exist. Future work must not fabricate any.

## Product Principles

1. **Seconds to an answer:** each tool should deliver its result immediately, with no setup or account.
2. **Private by construction:** audio stays on the device, and nothing leaves it.
3. **Honest about uncertainty:** show confidence and fail loudly, with clear errors, instead of presenting a wrong reading as certain.
4. **Playable hands-free:** the tools are used while someone holds a guitar, so glanceable readouts and large targets matter.
5. **One toolbox, four equal tabs:** no tool is demoted to a secondary feature.

## Accessibility & Inclusion

No product-specific standard was set. Existing behaviour to preserve in practice: Dynamic Type scaling, a single VoiceOver description for the tuner gauge, and haptic in-tune feedback.
