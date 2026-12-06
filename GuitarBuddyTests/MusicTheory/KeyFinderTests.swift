import XCTest
@testable import GuitarBuddy

final class KeyFinderTests: XCTestCase {
    func test_identifiesKeyFromCommonProgression() {
        // Arrange
        let chords = [Chord.parse("C")!, Chord.parse("Am")!, Chord.parse("F")!, Chord.parse("G")!]
        // Act
        let result = KeyFinder.findKey(for: chords)
        // Assert
        XCTAssertEqual(result.key, MusicalKey(tonic: .c))
        XCTAssertEqual(result.confidence, 1.0, accuracy: 0.0001)
        XCTAssertFalse(result.isAmbiguous)
    }

    func test_resolvesTiedKeysUsingDominantChordPresence() {
        let chords = [Chord.parse("C")!, Chord.parse("G")!]
        let result = KeyFinder.findKey(for: chords)
        XCTAssertEqual(result.key, MusicalKey(tonic: .c))
        XCTAssertEqual(result.confidence, 1.0, accuracy: 0.0001)
        XCTAssertFalse(result.isAmbiguous)
    }

    func test_resolvesSingleMinorChordToItsRelativeMajorKey() {
        let chords = [Chord.parse("Dm")!]
        let result = KeyFinder.findKey(for: chords)
        XCTAssertEqual(result.key, MusicalKey(tonic: .f))
        XCTAssertEqual(result.confidence, 1.0, accuracy: 0.0001)
        XCTAssertFalse(result.isAmbiguous)
    }

    func test_reportsAmbiguousWhenTiedKeysSurviveBothTieBreakStages() {
        let chords = [Chord.parse("C")!, Chord.parse("Em")!]
        let result = KeyFinder.findKey(for: chords)
        XCTAssertNil(result.key)
        XCTAssertEqual(result.confidence, 1.0, accuracy: 0.0001)
        XCTAssertTrue(result.isAmbiguous)
    }

    func test_toleratesABorrowedChordAndStillPicksTheDominantKey() {
        let chords = [Chord.parse("C")!, Chord.parse("F")!, Chord.parse("G")!, Chord.parse("Ab")!]
        let result = KeyFinder.findKey(for: chords)
        XCTAssertEqual(result.key, MusicalKey(tonic: .c))
        XCTAssertEqual(result.confidence, 0.75, accuracy: 0.0001)
        XCTAssertFalse(result.isAmbiguous)
    }

    func test_returnsAmbiguousResultForEmptyChordList() {
        let result = KeyFinder.findKey(for: [])
        XCTAssertNil(result.key)
        XCTAssertEqual(result.confidence, 0, accuracy: 0.0001)
        XCTAssertTrue(result.isAmbiguous)
    }

    // MARK: - Ranked candidates

    func test_rankedKeysListsBestMatchFirstThenAlternatives() {
        // Arrange: C and G fit C major fully, G major fully too (C is IV, G is I).
        let chords = [Chord.parse("C")!, Chord.parse("G")!, Chord.parse("Am")!]
        // Act
        let ranked = KeyFinder.rankedKeys(for: chords, limit: 3)
        // Assert
        XCTAssertEqual(ranked.first?.key, KeyFinder.findKey(for: chords).key)
        XCTAssertEqual(ranked.count, 3)
        XCTAssertEqual(ranked.map(\.score), ranked.map(\.score).sorted(by: >))
    }

    func test_rankedKeysOmitsKeysThatMatchNothing() {
        let ranked = KeyFinder.rankedKeys(for: [Chord.parse("C")!], limit: 12)

        XCTAssertTrue(ranked.allSatisfy { $0.score > 0 })
    }

    func test_rankedKeysIsEmptyForNoChords() {
        XCTAssertTrue(KeyFinder.rankedKeys(for: [], limit: 3).isEmpty)
    }

    // MARK: - Diatonic chords

    func test_diatonicChordsOfCMajor() {
        XCTAssertEqual(
            MusicalKey(tonic: .c).diatonicChords.map(\.displayName),
            ["C", "Dm", "Em", "F", "G", "Am", "Bdim"]
        )
    }

    // MARK: - Keys from melody notes

    func test_findsKeyFromHummedNotesPreferringTheClosingNote() {
        // C E G F D C fits C major and F major alike; melodies tend to end on the tonic.
        let result = KeyFinder.findKey(forNotes: [.c, .e, .g, .f, .d, .c])

        XCTAssertEqual(result.key, MusicalKey(tonic: .c))
        XCTAssertFalse(result.isAmbiguous)
    }

    func test_noteKeyConfidenceIsFractionOfNotesInScale() {
        let result = KeyFinder.findKey(forNotes: [.g, .a, .b, .c, .d, .fSharp, .g])

        XCTAssertEqual(result.key, MusicalKey(tonic: .g))
        XCTAssertEqual(result.confidence, 1.0, accuracy: 0.0001)
    }

    func test_noNotesIsAmbiguous() {
        XCTAssertTrue(KeyFinder.findKey(forNotes: []).isAmbiguous)
    }
}
