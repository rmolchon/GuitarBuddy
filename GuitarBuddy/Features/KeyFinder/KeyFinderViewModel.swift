import Foundation
import Observation

@MainActor
@Observable
final class KeyFinderViewModel {
    var selectedRoot: PitchClass?
    var selectedQuality: ChordQuality = .major
    /// Persisted as chord symbols (re-parsed on load) so the progression survives relaunches.
    private(set) var chords: [Chord] = [] {
        didSet { defaults.set(chords.map(\.displayName), forKey: Self.chordsKey) }
    }
    private(set) var isPlaying = false
    private(set) var playbackErrorMessage: String?

    static let chordsKey = "keyFinderChords"
    private static let alternativeKeyCount = 2

    @ObservationIgnored private let defaults: UserDefaults
    private let chordPlayer: ChordSequencePlaying
    private var playbackTask: Task<Void, Never>?
    private var currentPlaybackID: UUID?

    var result: KeyMatchResult {
        KeyFinder.findKey(for: chords)
    }

    /// Other keys the progression fits, best first, excluding the chosen key.
    var alternativeKeys: [MusicalKey] {
        KeyFinder.rankedKeys(for: chords, limit: Self.alternativeKeyCount + 1)
            .map(\.key)
            .filter { $0 != result.key }
            .prefix(Self.alternativeKeyCount)
            .map { $0 }
    }

    init(chordPlayer: ChordSequencePlaying = ChordSequencePlayer(), defaults: UserDefaults = .standard) {
        self.chordPlayer = chordPlayer
        self.defaults = defaults
        let saved = defaults.stringArray(forKey: Self.chordsKey) ?? []
        self.chords = saved.compactMap(Chord.parse)
    }

    /// Replaces the sequence, e.g. with chords sent over from Transcribe.
    func loadChords(_ newChords: [Chord]) {
        stopPlayback()
        chords = newChords
        selectedRoot = nil
        selectedQuality = .major
    }

    func addChord() {
        guard let selectedRoot else { return }
        chords.append(Chord(root: selectedRoot, quality: selectedQuality))
        self.selectedRoot = nil
        selectedQuality = .major
    }

    func removeChord(at index: Int) {
        guard chords.indices.contains(index) else { return }
        chords.remove(at: index)
    }

    func clear() {
        stopPlayback()
        chords.removeAll()
        selectedRoot = nil
        selectedQuality = .major
    }

    func playChords() {
        guard !isPlaying, !chords.isEmpty else { return }
        isPlaying = true
        playbackErrorMessage = nil
        let chordsToPlay = chords
        let playbackID = UUID()
        currentPlaybackID = playbackID
        playbackTask = Task { [weak self] in
            guard let self else { return }
            do {
                try await self.chordPlayer.play(chordsToPlay)
            } catch {
                AppLogger.keyFinder.error("Chord playback failed: \(error.localizedDescription, privacy: .public)")
                // A newer playChords() call may have superseded this one while it was awaiting
                // playback (e.g. Clear + Play in quick succession); only the still-current
                // playback should be allowed to update isPlaying/playbackErrorMessage.
                guard self.currentPlaybackID == playbackID else { return }
                self.playbackErrorMessage = error.localizedDescription
            }
            guard self.currentPlaybackID == playbackID else { return }
            self.isPlaying = false
        }
    }

    func stopPlayback() {
        currentPlaybackID = nil
        chordPlayer.stop()
        playbackTask?.cancel()
        playbackTask = nil
        isPlaying = false
    }
}
