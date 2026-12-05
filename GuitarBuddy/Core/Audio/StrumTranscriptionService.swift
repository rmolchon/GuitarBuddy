import Foundation

final class StrumTranscriptionService: AudioTranscriptionService {
    private let makeAudioEngineController: @Sendable () -> AudioEngineController
    private let referencePitch: Double

    init(
        makeAudioEngineController: @escaping @Sendable () -> AudioEngineController = { AudioEngineController() },
        referencePitch: Double = FrequencyToNote.standardReferencePitch
    ) {
        self.makeAudioEngineController = makeAudioEngineController
        self.referencePitch = referencePitch
    }

    func transcribe(audioSource: AudioSource) -> AsyncThrowingStream<TranscriptionEvent, Error> {
        let audioEngineController = makeAudioEngineController()
        let processor = StrumFrameProcessor(referencePitch: referencePitch)
        return AudioTranscriptionStreamBuilder.makeStream(
            audioEngineController: audioEngineController,
            rawStream: { $0.frameStream },
            logger: AppLogger.transcribe
        ) { frame in
            processor.process(frame)
        }
    }
}
