# Real-audio fixtures

WAV recordings of a real guitar or voice, run by `RecordedFixtureTests` through the same DSP
pipelines the app uses. The suite skips itself while this folder holds no `.wav` files.

## Recording

1. Run a Debug build on a device and tap the record button (top left of any tab).
2. Pick **Chord** or **Note**, type the label (`Am`, `G7`, `A2`, `C#4`), and play for 3 seconds.
3. Share the file to your Mac and drop it in this folder, then run `xcodegen generate`.

## Naming

The label lives in the file name, so a fixture is one self-describing file:

- `chord-<symbol>-<anything>.wav`: the strum should be recognised as that chord.
- `note-<name><octave>-<anything>.wav`: the dominant detected note should match.

Mono 16-bit PCM or 32-bit float WAV at any sample rate.
