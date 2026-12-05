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
}
