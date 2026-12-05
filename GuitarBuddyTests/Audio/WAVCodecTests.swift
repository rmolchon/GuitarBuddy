import XCTest
@testable import GuitarBuddy

final class WAVCodecTests: XCTestCase {
    func test_roundTripPreservesSampleRateAndSamplesWithin16BitPrecision() throws {
        // Arrange
        let samples: [Float] = [0, 0.5, -0.5, 0.999, -1, 0.25]
        // Act
        let data = WAVCodec.encode(samples: samples, sampleRate: 44100)
        let decoded = try XCTUnwrap(WAVCodec.decode(data))
        // Assert
        XCTAssertEqual(decoded.sampleRate, 44100)
        XCTAssertEqual(decoded.samples.count, samples.count)
        for (original, roundTripped) in zip(samples, decoded.samples) {
            XCTAssertEqual(roundTripped, original, accuracy: 1.0 / 16384)
        }
    }

    func test_encodeClampsOutOfRangeSamples() throws {
        let data = WAVCodec.encode(samples: [2, -3], sampleRate: 48000)

        let decoded = try XCTUnwrap(WAVCodec.decode(data))

        XCTAssertEqual(decoded.samples[0], 1, accuracy: 0.001)
        XCTAssertEqual(decoded.samples[1], -1, accuracy: 0.001)
    }

    func test_encodedHeaderIsStandardRIFFWave() {
        let data = WAVCodec.encode(samples: [0, 0], sampleRate: 44100)

        XCTAssertEqual(String(bytes: data.prefix(4), encoding: .ascii), "RIFF")
        XCTAssertEqual(String(bytes: data[8..<12], encoding: .ascii), "WAVE")
        XCTAssertEqual(data.count, 44 + 2 * 2)
    }

    func test_decodeRejectsGarbage() {
        XCTAssertNil(WAVCodec.decode(Data("not a wav file at all, clearly".utf8)))
        XCTAssertNil(WAVCodec.decode(Data()))
    }

    func test_decodeReadsFloat32Mono() throws {
        // Arrange: hand-built IEEE-float WAV, as exported by most audio editors.
        let samples: [Float] = [0.1, -0.2, 0.3]
        let data = WAVCodecTests.float32WAV(samples: samples, sampleRate: 22050)
        // Act
        let decoded = try XCTUnwrap(WAVCodec.decode(data))
        // Assert
        XCTAssertEqual(decoded.sampleRate, 22050)
        XCTAssertEqual(decoded.samples, samples)
    }

    private static func float32WAV(samples: [Float], sampleRate: UInt32) -> Data {
        func le<T: FixedWidthInteger>(_ value: T) -> Data { withUnsafeBytes(of: value.littleEndian) { Data($0) } }
        let payload = samples.reduce(into: Data()) { $0.append(le($1.bitPattern)) }
        var data = Data("RIFF".utf8)
        data.append(le(UInt32(36 + payload.count)))
        data.append(Data("WAVEfmt ".utf8))
        data.append(le(UInt32(16)))
        data.append(le(UInt16(3)))
        data.append(le(UInt16(1)))
        data.append(le(sampleRate))
        data.append(le(sampleRate * 4))
        data.append(le(UInt16(4)))
        data.append(le(UInt16(32)))
        data.append(Data("data".utf8))
        data.append(le(UInt32(payload.count)))
        data.append(payload)
        return data
    }
}

final class AudioFixtureLabelTests: XCTestCase {
    func test_parsesChordFileNames() {
        XCTAssertEqual(AudioFixtureLabel(fileName: "chord-Am-20261205T101500.wav"), .chord(Chord(root: .a, quality: .minor)))
        XCTAssertEqual(AudioFixtureLabel(fileName: "chord-F#7-x.wav"), .chord(Chord(root: .fSharp, quality: .dominant7)))
    }

    func test_parsesNoteFileNames() {
        XCTAssertEqual(AudioFixtureLabel(fileName: "note-A2-1.wav"), .note(pitchClass: .a, octave: 2))
        XCTAssertEqual(AudioFixtureLabel(fileName: "note-C#4-take2.wav"), .note(pitchClass: .cSharp, octave: 4))
    }

    func test_rejectsUnknownOrMalformedNames() {
        XCTAssertNil(AudioFixtureLabel(fileName: "README.md"))
        XCTAssertNil(AudioFixtureLabel(fileName: "chord-Xq-1.wav"))
        XCTAssertNil(AudioFixtureLabel(fileName: "note-A-1.wav"))
        XCTAssertNil(AudioFixtureLabel(fileName: "drum-A2-1.wav"))
    }

    func test_fileNameRoundTripsThroughLabel() {
        let label = AudioFixtureLabel.note(pitchClass: .e, octave: 2)
        XCTAssertEqual(AudioFixtureLabel(fileName: label.fileName(suffix: "abc")), label)
        let chord = AudioFixtureLabel.chord(Chord(root: .g, quality: .major))
        XCTAssertEqual(AudioFixtureLabel(fileName: chord.fileName(suffix: "abc")), chord)
    }
}
