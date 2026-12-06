import XCTest
@testable import GuitarBuddy

/// Runs every real-audio WAV in `GuitarBuddyTests/Fixtures` through the production DSP pipelines.
/// Complements the synthetic suites: these catch what real strings, rooms and microphones do.
final class RecordedFixtureTests: XCTestCase {
    private static let frameSize = 4096

    private struct Fixture {
        let name: String
        let label: AudioFixtureLabel
        let audio: AudioFrame
    }

    private func loadFixtures() throws -> [Fixture] {
        let bundle = Bundle(for: RecordedFixtureTests.self)
        let urls = bundle.urls(forResourcesWithExtension: "wav", subdirectory: "Fixtures") ?? []
        let fixtures = try urls.sorted { $0.lastPathComponent < $1.lastPathComponent }.map { url in
            let name = url.lastPathComponent
            let label = try XCTUnwrap(AudioFixtureLabel(fileName: name), "\(name): unrecognised fixture name")
            let audio = try XCTUnwrap(WAVCodec.decode(Data(contentsOf: url)), "\(name): unreadable WAV")
            return Fixture(name: name, label: label, audio: audio)
        }
        try XCTSkipIf(fixtures.isEmpty, "No recorded fixtures yet — see GuitarBuddyTests/Fixtures/README.md")
        return fixtures
    }

    private func frames(of audio: AudioFrame) -> [[Float]] {
        stride(from: 0, to: audio.samples.count - Self.frameSize + 1, by: Self.frameSize).map {
            Array(audio.samples[$0..<$0 + Self.frameSize])
        }
    }

    func test_recordedChordsAreRecognized() throws {
        let fixtures = try loadFixtures().filter { if case .chord = $0.label { return true } else { return false } }
        try XCTSkipIf(fixtures.isEmpty, "No chord fixtures")
        for fixture in fixtures {
            guard case .chord(let expected) = fixture.label else { continue }
            let segmenter = StrumSegmenter()
            let events = frames(of: fixture.audio).compactMap { frame in
                segmenter.process(activePitchClasses: ChromaExtractor.activePitchClasses(from: frame, sampleRate: fixture.audio.sampleRate))
            }
            XCTAssertTrue(events.contains(.chord(expected)), "\(fixture.name): expected \(expected.displayName), got \(events)")
        }
    }

    func test_recordedNotesAreDetected() throws {
        let fixtures = try loadFixtures().filter { if case .note = $0.label { return true } else { return false } }
        try XCTSkipIf(fixtures.isEmpty, "No note fixtures")
        let detector = PitchDetector()
        for fixture in fixtures {
            guard case .note(let pitchClass, let octave) = fixture.label else { continue }
            let notes = frames(of: fixture.audio).compactMap { frame in
                detector.detectPitch(from: frame, sampleRate: fixture.audio.sampleRate).flatMap { FrequencyToNote.note(forFrequency: $0) }
            }
            let counts = Dictionary(grouping: notes) { "\($0.pitchClass.displayName)\($0.octave)" }.mapValues(\.count)
            let dominant = counts.max { $0.value < $1.value }?.key
            XCTAssertEqual(dominant, "\(pitchClass.displayName)\(octave)", "\(fixture.name): detections \(counts)")
        }
    }
}
