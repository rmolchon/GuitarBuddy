import Foundation

/// Collapses a jittery active-pitch-class stream into discrete chord-onset events using a
/// `FrameDebouncer`, mapping each frame's active pitch classes to a `Chord` via `ChordRecognizer`
/// first. An unrecognizable pitch-class cluster is treated the same as silence (`nil`), since
/// there's no `Chord` value to hold a candidate for. An onset (a new strum) re-arms the debouncer,
/// so strumming the same chord again while it still rings emits a second event.
///
/// `@unchecked Sendable` for the same single-consumer reason as `FrameDebouncer`.
final class StrumSegmenter: @unchecked Sendable {
    private let debouncer: FrameDebouncer<Chord>

    init(requiredConsecutiveFrames: Int = 2) {
        self.debouncer = FrameDebouncer(requiredConsecutiveFrames: requiredConsecutiveFrames, areEqual: ==)
    }

    /// - Parameter isOnset: the frame starts a new strum; re-arms so a repeated chord emits again.
    func process(activePitchClasses: Set<PitchClass>, isOnset: Bool = false) -> TranscriptionEvent? {
        if isOnset { debouncer.rearm() }
        let chord = ChordRecognizer.recognizeChord(from: activePitchClasses)
        return debouncer.process(chord).map(TranscriptionEvent.chord)
    }
}
