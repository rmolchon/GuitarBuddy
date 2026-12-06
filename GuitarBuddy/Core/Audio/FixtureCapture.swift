import Foundation

/// Accumulates captured `AudioFrame`s until a target duration, producing one contiguous recording
/// for a real-audio test fixture. Immutable: `appending(_:)` returns a new value.
struct FixtureCapture: Equatable {
    let duration: TimeInterval
    private let samples: [Float]
    private let sampleRate: Double?

    init(duration: TimeInterval) {
        self.init(duration: duration, samples: [], sampleRate: nil)
    }

    private init(duration: TimeInterval, samples: [Float], sampleRate: Double?) {
        self.duration = duration
        self.samples = samples
        self.sampleRate = sampleRate
    }

    private var targetSampleCount: Int? {
        sampleRate.map { Int(($0 * duration).rounded()) }
    }

    var isComplete: Bool {
        guard let targetSampleCount else { return false }
        return samples.count >= targetSampleCount
    }

    var progress: Double {
        guard let targetSampleCount, targetSampleCount > 0 else { return 0 }
        return min(Double(samples.count) / Double(targetSampleCount), 1)
    }

    /// The trimmed recording once complete; nil while still capturing.
    var recording: AudioFrame? {
        guard isComplete, let sampleRate, let targetSampleCount else { return nil }
        return AudioFrame(samples: Array(samples.prefix(targetSampleCount)), sampleRate: sampleRate)
    }

    func appending(_ frame: AudioFrame) -> FixtureCapture {
        guard !isComplete else { return self }
        return FixtureCapture(duration: duration, samples: samples + frame.samples, sampleRate: sampleRate ?? frame.sampleRate)
    }
}
