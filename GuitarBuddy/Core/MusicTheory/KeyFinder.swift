struct KeyMatchResult: Equatable {
    let key: MusicalKey?
    let confidence: Double
    let isAmbiguous: Bool
}

enum KeyFinder {
    static func findKey(for chords: [Chord]) -> KeyMatchResult {
        guard !chords.isEmpty else {
            return KeyMatchResult(key: nil, confidence: 0, isAmbiguous: true)
        }

        let scores = PitchClass.allCases.map { tonic in
            (tonic: tonic, score: diatonicScore(tonic: tonic, chords: chords))
        }
        let maxScore = scores.map(\.score).max() ?? 0
        let tied = scores.filter { $0.score == maxScore }.map(\.tonic)
        let candidates = narrowing(tied, by: [
            { tonicOrRelativeMinorPresent(tonic: $0, chords: chords) },
            { dominantPresent(tonic: $0, chords: chords) }
        ])

        guard candidates.count == 1, let tonic = candidates.first else {
            return KeyMatchResult(key: nil, confidence: maxScore, isAmbiguous: true)
        }

        return KeyMatchResult(key: MusicalKey(tonic: tonic), confidence: maxScore, isAmbiguous: false)
    }

    /// Every key that fits at least one chord, best first: by score, then the same tie-breaks
    /// `findKey` uses (tonic/relative minor present, then dominant present).
    static func rankedKeys(for chords: [Chord], limit: Int) -> [KeyCandidate] {
        guard !chords.isEmpty else { return [] }
        let ranked = PitchClass.allCases
            .map { tonic in (tonic: tonic, score: diatonicScore(tonic: tonic, chords: chords)) }
            .filter { $0.score > 0 }
            .sorted { lhs, rhs in
                if lhs.score != rhs.score { return lhs.score > rhs.score }
                let lhsRank = tieBreakRank(lhs.tonic, chords), rhsRank = tieBreakRank(rhs.tonic, chords)
                if lhsRank != rhsRank { return lhsRank > rhsRank }
                return lhs.tonic.rawValue < rhs.tonic.rawValue
            }
        return ranked.prefix(limit).map { KeyCandidate(key: MusicalKey(tonic: $0.tonic), score: $0.score) }
    }

    /// The major key a melody most likely sits in: scored by the fraction of notes in the scale,
    /// ties broken by which candidate the melody ends on, then starts on (melodies gravitate to the tonic).
    static func findKey(forNotes notes: [PitchClass]) -> KeyMatchResult {
        guard !notes.isEmpty else {
            return KeyMatchResult(key: nil, confidence: 0, isAmbiguous: true)
        }
        let scores = PitchClass.allCases.map { tonic in
            (tonic: tonic, score: scaleScore(tonic: tonic, notes: notes))
        }
        let maxScore = scores.map(\.score).max() ?? 0
        let tied = scores.filter { $0.score == maxScore }.map(\.tonic)
        let candidates = narrowing(tied, by: [{ $0 == notes.last }, { $0 == notes.first }])

        guard candidates.count == 1, let tonic = candidates.first else {
            return KeyMatchResult(key: nil, confidence: maxScore, isAmbiguous: true)
        }
        return KeyMatchResult(key: MusicalKey(tonic: tonic), confidence: maxScore, isAmbiguous: false)
    }

    /// Applies each tie-break in turn, keeping the survivors only when some candidates pass it.
    private static func narrowing(_ candidates: [PitchClass], by tieBreaks: [(PitchClass) -> Bool]) -> [PitchClass] {
        tieBreaks.reduce(candidates) { remaining, passes in
            guard remaining.count > 1 else { return remaining }
            let survivors = remaining.filter(passes)
            return survivors.isEmpty ? remaining : survivors
        }
    }

    /// Tonic/relative-minor presence outranks dominant presence, matching `findKey`'s order.
    private static func tieBreakRank(_ tonic: PitchClass, _ chords: [Chord]) -> Int {
        (tonicOrRelativeMinorPresent(tonic: tonic, chords: chords) ? 2 : 0)
            + (dominantPresent(tonic: tonic, chords: chords) ? 1 : 0)
    }

    private static func scaleScore(tonic: PitchClass, notes: [PitchClass]) -> Double {
        let scale = MusicalKey(tonic: tonic).scale
        return Double(notes.filter(scale.contains).count) / Double(notes.count)
    }

    private static func diatonicScore(tonic: PitchClass, chords: [Chord]) -> Double {
        let slots = KeySignatureTable.diatonicSlots(for: tonic)
        let matchCount = chords.filter { chord in
            slots.contains { $0.root == chord.root && $0.family == chord.quality.family }
        }.count
        return Double(matchCount) / Double(chords.count)
    }

    private static func tonicOrRelativeMinorPresent(tonic: PitchClass, chords: [Chord]) -> Bool {
        let relativeMinorRoot = tonic.applying(semitones: 9)
        return chords.contains { chord in
            (chord.root == tonic && chord.quality.family == .majorFamily) ||
            (chord.root == relativeMinorRoot && chord.quality.family == .minorFamily)
        }
    }

    private static func dominantPresent(tonic: PitchClass, chords: [Chord]) -> Bool {
        let dominantRoot = tonic.applying(semitones: 7)
        return chords.contains { chord in
            chord.root == dominantRoot && (chord.quality == .major || chord.quality == .dominant7)
        }
    }
}
