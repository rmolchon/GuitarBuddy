struct MusicalKey: Equatable {
    let tonic: PitchClass

    var name: String {
        "\(tonic.displayName) major"
    }

    /// The seven triads built on the major scale: I, ii, iii, IV, V, vi, vii°.
    var diatonicChords: [Chord] {
        KeySignatureTable.diatonicSlots(for: tonic).map { slot in
            Chord(root: slot.root, quality: Self.triadQuality(for: slot.family))
        }
    }

    /// The pitch classes of the major scale.
    var scale: Set<PitchClass> {
        Set(KeySignatureTable.diatonicSlots(for: tonic).map(\.root))
    }

    private static func triadQuality(for family: QualityFamily) -> ChordQuality {
        switch family {
        case .majorFamily: return .major
        case .minorFamily: return .minor
        case .diminishedFamily: return .diminished
        }
    }
}

/// A key and how well the input fits it (fraction of chords or notes that are diatonic).
struct KeyCandidate: Equatable {
    let key: MusicalKey
    let score: Double
}
