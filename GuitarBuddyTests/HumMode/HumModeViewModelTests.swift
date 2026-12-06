import XCTest
@testable import GuitarBuddy

@MainActor
final class HumModeViewModelTests: XCTestCase {
    func test_startSetsIsListeningAndAppendsNotesAsEventsArrive() async {
        // Arrange
        let fake = FakeAudioTranscriptionService()
        fake.eventsToYield = [
            .note(DetectedNote(pitchClass: .c, octave: 4, cents: 0)),
            .note(DetectedNote(pitchClass: .e, octave: 4, cents: 0))
        ]
        let viewModel = HumModeViewModel(transcriptionService: fake)
        // Act
        viewModel.start()
        // Assert
        XCTAssertTrue(viewModel.isListening)
        await waitUntil { viewModel.notes.count == 2 }
        XCTAssertEqual(viewModel.notes.map(\.pitchClass), [.c, .e])
    }

    func test_streamErrorSetsErrorMessageButLeavesIsListeningUntilExplicitStop() async {
        // Arrange
        let fake = FakeAudioTranscriptionService()
        fake.errorToThrow = HumTranscriptionTestError.microphoneUnavailable
        let viewModel = HumModeViewModel(transcriptionService: fake)
        // Act
        viewModel.start()
        // Assert
        await waitUntil { viewModel.errorMessage != nil }
        XCTAssertTrue(viewModel.isListening)

        viewModel.stop()
        XCTAssertFalse(viewModel.isListening)
    }

    func test_permissionDeniedErrorOffersSettingsRecovery() async {
        // Arrange
        let fake = FakeAudioTranscriptionService()
        fake.errorToThrow = AudioEngineControllerError.permissionDenied
        let viewModel = HumModeViewModel(transcriptionService: fake)
        // Act
        viewModel.start()
        // Assert
        await waitUntil { viewModel.errorMessage != nil }
        XCTAssertEqual(viewModel.errorRecovery, .openSettings)
    }

    func test_unknownErrorOffersRetryRecovery() async {
        // Arrange
        let fake = FakeAudioTranscriptionService()
        fake.errorToThrow = HumTranscriptionTestError.microphoneUnavailable
        let viewModel = HumModeViewModel(transcriptionService: fake)
        // Act
        viewModel.start()
        // Assert
        await waitUntil { viewModel.errorMessage != nil }
        XCTAssertEqual(viewModel.errorRecovery, .retry)
    }

    func test_retryClearsErrorAndStartsAFreshSession() async {
        // Arrange
        let fake = FakeAudioTranscriptionService()
        fake.errorToThrow = AudioEngineControllerError.interrupted
        let viewModel = HumModeViewModel(transcriptionService: fake)
        viewModel.start()
        await waitUntil { viewModel.errorMessage != nil }
        fake.errorToThrow = nil
        fake.eventsToYield = [.note(DetectedNote(pitchClass: .g, octave: 3, cents: 0))]
        // Act
        viewModel.retry()
        // Assert
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertNil(viewModel.errorRecovery)
        XCTAssertTrue(viewModel.isListening)
        await waitUntil { viewModel.notes.count == 1 }
        XCTAssertEqual(viewModel.notes.first?.pitchClass, .g)
    }

    func test_likelyKeyNeedsEnoughNotes() async {
        // Arrange
        let fake = FakeAudioTranscriptionService()
        fake.eventsToYield = [.c, .e].map { .note(DetectedNote(pitchClass: $0, octave: 4, cents: 0)) }
        let viewModel = HumModeViewModel(transcriptionService: fake)
        // Act
        viewModel.start()
        await waitUntil { viewModel.notes.count == 2 }
        // Assert
        XCTAssertNil(viewModel.likelyKey)
    }

    func test_likelyKeyComesFromHummedNotes() async {
        let fake = FakeAudioTranscriptionService()
        let melody: [PitchClass] = [.c, .e, .g, .f, .d, .c]
        fake.eventsToYield = melody.map { .note(DetectedNote(pitchClass: $0, octave: 4, cents: 0)) }
        let viewModel = HumModeViewModel(transcriptionService: fake)

        viewModel.start()
        await waitUntil { viewModel.notes.count == melody.count }

        XCTAssertEqual(viewModel.likelyKey, MusicalKey(tonic: .c))
    }

    func test_clearRemovesAllCollectedNotes() async {
        // Arrange
        let fake = FakeAudioTranscriptionService()
        fake.eventsToYield = [.note(DetectedNote(pitchClass: .a, octave: 4, cents: 0))]
        let viewModel = HumModeViewModel(transcriptionService: fake)
        viewModel.start()
        await waitUntil { viewModel.notes.count == 1 }
        // Act
        viewModel.clear()
        // Assert
        XCTAssertTrue(viewModel.notes.isEmpty)
    }

    private func waitUntil(_ condition: @escaping () -> Bool, timeout: TimeInterval = 1.0) async {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition(), Date() < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
    }
}

private enum HumTranscriptionTestError: Error {
    case microphoneUnavailable
}
