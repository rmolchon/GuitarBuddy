final class HumModeViewModel: TranscriptionCollectorViewModel<DetectedNote> {
    /// A key guess needs a few notes; one or two fit too many keys to be useful.
    static let minimumNotesForKey = 3

    var notes: [DetectedNote] { items }

    /// The major key the hummed melody most likely sits in, or nil when too short or ambiguous.
    var likelyKey: MusicalKey? {
        guard notes.count >= Self.minimumNotesForKey else { return nil }
        let result = KeyFinder.findKey(forNotes: notes.map(\.pitchClass))
        return result.isAmbiguous ? nil : result.key
    }

    init(transcriptionService: AudioTranscriptionService = HumTranscriptionService()) {
        super.init(transcriptionService: transcriptionService, logger: AppLogger.humMode) { event in
            guard case .note(let note) = event else { return nil }
            return note
        }
    }
}
