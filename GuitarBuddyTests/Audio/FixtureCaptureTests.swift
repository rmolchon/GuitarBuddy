import XCTest
@testable import GuitarBuddy

final class FixtureCaptureTests: XCTestCase {
    func test_isIncompleteUntilDurationReached() {
        // Arrange
        let capture = FixtureCapture(duration: 1.0)
        // Act
        let next = capture.appending(AudioFrame(samples: Array(repeating: 0.1, count: 400), sampleRate: 1000))
        // Assert
        XCTAssertFalse(next.isComplete)
        XCTAssertNil(next.recording)
    }

    func test_completesAndTrimsToExactDuration() throws {
        let capture = FixtureCapture(duration: 1.0)
        let frame = AudioFrame(samples: Array(repeating: 0.1, count: 600), sampleRate: 1000)

        let next = capture.appending(frame).appending(frame)

        XCTAssertTrue(next.isComplete)
        let recording = try XCTUnwrap(next.recording)
        XCTAssertEqual(recording.samples.count, 1000)
        XCTAssertEqual(recording.sampleRate, 1000)
    }

    func test_appendingIsImmutable() {
        let original = FixtureCapture(duration: 1.0)

        _ = original.appending(AudioFrame(samples: Array(repeating: 0.1, count: 2000), sampleRate: 1000))

        XCTAssertFalse(original.isComplete)
    }

    func test_progressReportsFractionCaptured() {
        let capture = FixtureCapture(duration: 2.0)
            .appending(AudioFrame(samples: Array(repeating: 0, count: 500), sampleRate: 1000))

        XCTAssertEqual(capture.progress, 0.25, accuracy: 0.001)
    }
}
