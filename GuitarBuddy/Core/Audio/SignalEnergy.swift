import Foundation

/// Shared RMS-energy gate used to skip near-silent buffers before running detection —
/// both `PitchDetector` (single-fundamental YIN) and `ChromaExtractor` (polyphonic Goertzel)
/// need the same cheap "is there anything here worth analyzing" check.
enum SignalEnergy {
    static let defaultMinimumRMS: Float = 0.01

    static func hasSufficientEnergy(_ samples: [Float], minimumRMS: Float) -> Bool {
        !samples.isEmpty && rms(samples) >= minimumRMS
    }

    static func rms(_ samples: [Float]) -> Float {
        guard !samples.isEmpty else { return 0 }
        let sumOfSquares = samples.reduce(Float(0)) { $0 + $1 * $1 }
        return sqrt(sumOfSquares / Float(samples.count))
    }
}
