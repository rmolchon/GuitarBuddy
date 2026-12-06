import Foundation

/// Flags the frame where a new strum starts: its RMS jumps well above the previous frame's, as a
/// fresh pluck does over a decaying ring. Immutable: `processing(rms:)` returns the next state.
struct OnsetDetector: Equatable {
    /// A frame this many times louder than the one before it starts a new strum. A guitar's
    /// natural decay only ever lowers RMS frame to frame, so any clear rise is a new attack.
    static let riseRatio: Float = 1.5
    /// Rises below this level are noise, not a strum (matches the analysis energy floor).
    static let minimumRMS = SignalEnergy.defaultMinimumRMS

    private let previousRMS: Float

    init() {
        self.init(previousRMS: 0)
    }

    private init(previousRMS: Float) {
        self.previousRMS = previousRMS
    }

    func processing(rms: Float) -> (next: OnsetDetector, isOnset: Bool) {
        let isOnset = rms >= Self.minimumRMS && rms >= Self.riseRatio * previousRMS
        return (OnsetDetector(previousRMS: rms), isOnset)
    }
}
