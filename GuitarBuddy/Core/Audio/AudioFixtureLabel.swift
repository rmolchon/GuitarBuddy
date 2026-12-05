import Foundation

/// What a recorded fixture is expected to contain, encoded in its file name:
/// `chord-<symbol>-<suffix>.wav` (e.g. `chord-Am-1.wav`) or `note-<name><octave>-<suffix>.wav`
/// (e.g. `note-A2-1.wav`). Keeping the label in the name means a fixture is one self-describing file.
enum AudioFixtureLabel: Equatable {
    case chord(Chord)
    case note(pitchClass: PitchClass, octave: Int)

    private static let separator: Character = "-"

    init?(fileName: String) {
        let parts = fileName.split(separator: Self.separator, maxSplits: 2).map(String.init)
        guard parts.count == 3 else { return nil }
        switch parts[0] {
        case "chord":
            guard let chord = Chord.parse(parts[1]) else { return nil }
            self = .chord(chord)
        case "note":
            guard let (pitchClass, octave) = Self.parseNote(parts[1]) else { return nil }
            self = .note(pitchClass: pitchClass, octave: octave)
        default:
            return nil
        }
    }

    func fileName(suffix: String) -> String {
        switch self {
        case .chord(let chord):
            return "chord-\(chord.displayName)-\(suffix).wav"
        case .note(let pitchClass, let octave):
            return "note-\(pitchClass.displayName)\(octave)-\(suffix).wav"
        }
    }

    private static func parseNote(_ text: String) -> (PitchClass, Int)? {
        let digits = String(text.reversed().prefix { $0.isNumber }.reversed())
        let name = text.dropLast(digits.count)
        guard let octave = Int(digits), let letter = name.first,
              let natural = PitchClass.fromLetter(letter) else { return nil }
        switch name.dropFirst() {
        case "": return (natural, octave)
        case "#": return (natural.applying(semitones: 1), octave)
        case "b": return (natural.applying(semitones: -1), octave)
        default: return nil
        }
    }
}
