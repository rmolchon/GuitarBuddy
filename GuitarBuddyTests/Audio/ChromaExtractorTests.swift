import XCTest
@testable import GuitarBuddy

final class ChromaExtractorTests: XCTestCase {
    private let sampleRate: Double = 44100
    private let duration: Double = 0.2

    func test_detectsActivePitchClassesForACMajorChordSineMixture() {
        // Arrange
        let samples = mix([
            sineWave(frequency: FrequencyToNote.frequency(forPitchClass: .c, octave: 4)),
            sineWave(frequency: FrequencyToNote.frequency(forPitchClass: .e, octave: 4)),
            sineWave(frequency: FrequencyToNote.frequency(forPitchClass: .g, octave: 4))
        ])
        // Act
        let activePitchClasses = ChromaExtractor.activePitchClasses(from: samples, sampleRate: sampleRate)
        // Assert
        XCTAssertEqual(activePitchClasses, [.c, .e, .g])
    }

    func test_detectsActivePitchClassesForAnAMinorChordSineMixture() {
        // Arrange
        let samples = mix([
            sineWave(frequency: FrequencyToNote.frequency(forPitchClass: .a, octave: 3)),
            sineWave(frequency: FrequencyToNote.frequency(forPitchClass: .c, octave: 4)),
            sineWave(frequency: FrequencyToNote.frequency(forPitchClass: .e, octave: 4))
        ])
        // Act
        let activePitchClasses = ChromaExtractor.activePitchClasses(from: samples, sampleRate: sampleRate)
        // Assert
        XCTAssertEqual(activePitchClasses, [.a, .c, .e])
    }

    func test_singleToneOnlyActivatesItsOwnPitchClass() {
        // Arrange
        let samples = sineWave(frequency: FrequencyToNote.frequency(forPitchClass: .a, octave: 4))
        // Act
        let activePitchClasses = ChromaExtractor.activePitchClasses(from: samples, sampleRate: sampleRate)
        // Assert
        XCTAssertEqual(activePitchClasses, [.a])
    }

    func test_returnsEmptySetForSilence() {
        // Arrange
        let samples = [Float](repeating: 0, count: Int(sampleRate * duration))
        // Act
        let activePitchClasses = ChromaExtractor.activePitchClasses(from: samples, sampleRate: sampleRate)
        // Assert
        XCTAssertTrue(activePitchClasses.isEmpty)
    }

    func test_aSingleToneIsNotOutvotedByAnOctaveDoubledRoot() {
        // Arrange: C in three octaves (an open C chord's doubled root) plus one quieter G.
        let samples = mix([
            sineWave(frequency: 130.81), sineWave(frequency: 261.63), sineWave(frequency: 523.25),
            sineWave(frequency: 196.00, amplitude: 0.12)
        ])
        // Act
        let activePitchClasses = ChromaExtractor.activePitchClasses(from: samples, sampleRate: sampleRate)
        // Assert
        XCTAssertEqual(activePitchClasses, [.c, .g])
    }

    private func sineWave(frequency: Double, amplitude: Double = 0.25) -> [Float] {
        let sampleCount = Int(sampleRate * duration)
        return (0..<sampleCount).map { i in
            Float(amplitude * sin(2 * Double.pi * frequency * Double(i) / sampleRate))
        }
    }

    private func mix(_ waves: [[Float]]) -> [Float] {
        let count = waves.map(\.count).min() ?? 0
        return (0..<count).map { index in waves.reduce(0) { $0 + $1[index] } }
    }

    // MARK: - Gating (indices are semitones above C2)

    private static let binCount = ChromaExtractor.octaveRange.count * 12

    private func bins(_ values: [Int: Double]) -> [Double] {
        (0..<Self.binCount).map { values[$0] ?? 0 }
    }

    func test_leakageGateDropsLowRegisterBinsBesideALouderNeighbour() {
        // F2 (index 5) bleeding into F#2 (index 6), which is only ~5 Hz away.
        let gated = ChromaExtractor.gatingLeakage(bins([5: 1.0, 6: 0.6]), referencePitch: 440, resolution: 10.77)

        XCTAssertEqual(gated[5], 1.0)
        XCTAssertEqual(gated[6], 0)
    }

    func test_leakageGateLeavesResolvableRegisterAlone() {
        // B4 / C5 (indices 35, 36) are ~30 Hz apart: both are real notes.
        let gated = ChromaExtractor.gatingLeakage(bins([35: 1.0, 36: 0.6]), referencePitch: 440, resolution: 10.77)

        XCTAssertEqual(gated[36], 0.6)
    }

    func test_harmonicGateDropsThirdHarmonicPhantomOfALowerNote() {
        // C3 (12) with its octave C4 (24) rings a G4 (31) overtone with no G below it.
        let gated = ChromaExtractor.gatingHarmonics(bins([12: 0.4, 24: 0.9, 31: 0.4]))

        XCTAssertEqual(gated[31], 0)
        XCTAssertEqual(gated[24], 0.9)
    }

    func test_harmonicGateKeepsAPhantomPositionNoteThatIsLoudEnoughToBePlayed() {
        let gated = ChromaExtractor.gatingHarmonics(bins([12: 0.4, 24: 0.9, 31: 0.8]))

        XCTAssertEqual(gated[31], 0.8)
    }

    func test_harmonicGateKeepsANoteSupportedByItsOwnOctaveBelow() {
        // G2 (7) -> D4 (26) is also the octave of a played D3 (14).
        let gated = ChromaExtractor.gatingHarmonics(bins([7: 0.4, 19: 0.9, 14: 0.35, 26: 0.4]))

        XCTAssertEqual(gated[26], 0.4)
    }

    func test_harmonicGateIgnoresAnOctaveWithNoFundamentalBelowIt() {
        // A lone C3 (12) must not imply a silent C2 (0) whose "overtone" would be a real G3 (19).
        let gated = ChromaExtractor.gatingHarmonics(bins([12: 1.0, 19: 0.3]))

        XCTAssertEqual(gated[19], 0.3)
    }
}
