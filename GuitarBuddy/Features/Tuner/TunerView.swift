import SwiftUI

struct TunerView: View {
    @State private var viewModel = TunerViewModel()
    @ScaledMetric(relativeTo: .largeTitle) private var readoutSize: CGFloat = 64

    var body: some View {
        VStack(spacing: 24) {
            TuningPickerView(selectedTuning: $viewModel.selectedTuning)

            StringIndicatorView(tuning: viewModel.selectedTuning, closestStringIndex: viewModel.closestStringIndex)

            VStack(spacing: 8) {
                TunerGaugeView(
                    noteLabel: detectedNoteLabel,
                    previousNeighborLabel: neighborLabel(semitones: -1),
                    nextNeighborLabel: neighborLabel(semitones: 1),
                    cents: viewModel.centsOffsetFromClosestString
                )
                .padding(.horizontal, 16)

                Text(detectedNoteLabel)
                    .font(.system(size: readoutSize, weight: .bold, design: .rounded))
                    .accessibilityHidden(true)
                    .foregroundStyle(TunerGaugeView.tuningColor(forCents: viewModel.centsOffsetFromClosestString))
                    .contentTransition(.numericText())
            }

            if let errorMessage = viewModel.errorMessage {
                AudioErrorView(
                    message: errorMessage,
                    recovery: viewModel.errorRecovery ?? .retry,
                    actionIdentifier: "tunerErrorAction",
                    retry: viewModel.retry
                )
            }

            Spacer()
        }
        .padding()
        .navigationTitle("Tuner")
        .onAppear { viewModel.start() }
        .onDisappear { viewModel.stop() }
        .retryOnReturnFromSettings(recovery: viewModel.errorRecovery, retry: viewModel.retry)
        .keepsScreenAwake(while: viewModel.isListening, holder: "tuner")
        .sensoryFeedback(.success, trigger: TunerGaugeView.isInTune(cents: viewModel.centsOffsetFromClosestString)) { _, isInTune in
            isInTune
        }
    }

    private var detectedNoteLabel: String {
        guard let note = viewModel.detectedNote else { return "—" }
        return "\(note.pitchClass.displayName)\(note.octave)"
    }

    private func neighborLabel(semitones: Int) -> String {
        guard let note = viewModel.detectedNote else { return "" }
        let neighbor = FrequencyToNote.neighborNote(pitchClass: note.pitchClass, octave: note.octave, semitones: semitones)
        return "\(neighbor.pitchClass.displayName)\(neighbor.octave)"
    }
}

#Preview {
    NavigationStack {
        TunerView()
    }
}
