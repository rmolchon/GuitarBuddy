import XCTest
@testable import GuitarBuddy

final class AudioEngineControllerErrorTests: XCTestCase {
    func test_permissionDeniedNeedsSettings() {
        XCTAssertEqual(AudioEngineControllerError.permissionDenied.recovery, .openSettings)
    }

    func test_interruptionAndMissingInputCanBeRetried() {
        XCTAssertEqual(AudioEngineControllerError.interrupted.recovery, .retry)
        XCTAssertEqual(AudioEngineControllerError.invalidInputFormat.recovery, .retry)
    }

    func test_interruptionCopyDoesNotReferenceAStartButTheTunerLacks() {
        XCTAssertFalse(AudioEngineControllerError.interrupted.errorDescription?.contains("Tap Start") ?? true)
    }

    func test_recoveryForArbitraryErrorDefaultsToRetry() {
        XCTAssertEqual(AudioRecovery(for: URLError(.unknown)), .retry)
        XCTAssertEqual(AudioRecovery(for: AudioEngineControllerError.permissionDenied), .openSettings)
    }

    func test_errorViewActionTitleMatchesRecovery() {
        XCTAssertEqual(AudioErrorView.actionTitle(for: .openSettings), "Open Settings")
        XCTAssertEqual(AudioErrorView.actionTitle(for: .retry), "Try Again")
    }
}
