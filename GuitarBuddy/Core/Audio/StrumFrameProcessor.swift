import Foundation

/// The whole per-frame strum pipeline — onset detection, chroma extraction and chord
/// segmentation — in one place, so `StrumTranscriptionService` and the DSP tests run identical logic.
///
/// `@unchecked Sendable` for the same single-consumer reason as `StrumSegmenter`.
final class StrumFrameProcessor: @unchecked Sendable {
    private let referencePitch: Double
    private let segmenter = StrumSegmenter()
    private var onsetDetector = OnsetDetector()

    init(referencePitch: Double = FrequencyToNote.standardReferencePitch) {
        self.referencePitch = referencePitch
    }

    func process(_ frame: AudioFrame) -> TranscriptionEvent? {
        let (nextDetector, isOnset) = onsetDetector.processing(rms: SignalEnergy.rms(frame.samples))
        onsetDetector = nextDetector
        let activePitchClasses = ChromaExtractor.activePitchClasses(
            from: frame.samples,
            sampleRate: frame.sampleRate,
            referencePitch: referencePitch
        )
        return segmenter.process(activePitchClasses: activePitchClasses, isOnset: isOnset)
    }
}
