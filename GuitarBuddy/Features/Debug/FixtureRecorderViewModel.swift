#if DEBUG
import Foundation
import Observation

/// Debug-only: records a few seconds of real microphone audio and saves it as a labelled WAV
/// fixture (see `AudioFixtureLabel`) for `RecordedFixtureTests`.
@MainActor
@Observable
final class FixtureRecorderViewModel {
    enum Kind: String, CaseIterable {
        case chord, note
    }

    enum State: Equatable {
        case idle
        case recording(progress: Double)
        case saved(URL)
        case failed(String)
    }

    static let recordingDuration: TimeInterval = 3

    var kind: Kind = .chord
    var symbol = ""
    private(set) var state: State = .idle

    private let makeAudioEngineController: () -> AudioEngineController
    private let outputDirectory: URL
    private var recordingTask: Task<Void, Never>?

    init(
        makeAudioEngineController: @escaping () -> AudioEngineController = { AudioEngineController() },
        outputDirectory: URL = FileManager.default.temporaryDirectory.appendingPathComponent("Fixtures")
    ) {
        self.makeAudioEngineController = makeAudioEngineController
        self.outputDirectory = outputDirectory
    }

    /// The validated label, or nil while `symbol` doesn't parse for the selected kind.
    var label: AudioFixtureLabel? {
        let trimmed = symbol.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        return AudioFixtureLabel(fileName: "\(kind.rawValue)-\(trimmed)-x.wav")
    }

    var isRecording: Bool {
        if case .recording = state { return true }
        return false
    }

    func record() {
        guard let label, !isRecording else { return }
        state = .recording(progress: 0)
        let controller = makeAudioEngineController()
        recordingTask = Task { [weak self] in
            defer { controller.stop() }
            do {
                try await controller.start()
                guard let recording = await self?.capture(from: controller) else { return }
                try self?.save(recording, label: label)
            } catch {
                self?.state = .failed(error.localizedDescription)
            }
        }
    }

    private func capture(from controller: AudioEngineController) async -> AudioFrame? {
        var capture = FixtureCapture(duration: Self.recordingDuration)
        for await frame in controller.frameStream {
            capture = capture.appending(frame)
            state = .recording(progress: capture.progress)
            if capture.isComplete { break }
        }
        guard let recording = capture.recording else {
            state = .failed(controller.terminationError?.localizedDescription ?? "Recording ended early.")
            return nil
        }
        return recording
    }

    private func save(_ recording: AudioFrame, label: AudioFixtureLabel) throws {
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        let suffix = String(Int(Date().timeIntervalSince1970))
        let url = outputDirectory.appendingPathComponent(label.fileName(suffix: suffix))
        try WAVCodec.encode(samples: recording.samples, sampleRate: recording.sampleRate).write(to: url)
        state = .saved(url)
    }
}
#endif
