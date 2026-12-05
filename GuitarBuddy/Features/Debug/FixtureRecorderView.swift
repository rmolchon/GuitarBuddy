#if DEBUG
import SwiftUI

/// Debug-only screen for capturing real-audio fixtures; export them with the share sheet and drop
/// them into `GuitarBuddyTests/Fixtures`.
struct FixtureRecorderView: View {
    @State private var viewModel = FixtureRecorderViewModel()

    var body: some View {
        Form {
            Section("Label") {
                Picker("Kind", selection: $viewModel.kind) {
                    ForEach(FixtureRecorderViewModel.Kind.allCases, id: \.self) { kind in
                        Text(kind.rawValue.capitalized).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                TextField(viewModel.kind == .chord ? "Chord, e.g. Am" : "Note, e.g. A2", text: $viewModel.symbol)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            Section {
                Button("Record \(Int(FixtureRecorderViewModel.recordingDuration)) seconds", action: viewModel.record)
                    .disabled(viewModel.label == nil || viewModel.isRecording)
                statusView
            } footer: {
                Text("Files are named from the label so RecordedFixtureTests knows what to expect.")
            }
        }
        .navigationTitle("Record Fixture")
    }

    @ViewBuilder private var statusView: some View {
        switch viewModel.state {
        case .idle:
            EmptyView()
        case .recording(let progress):
            ProgressView(value: progress)
        case .saved(let url):
            ShareLink(item: url) { Label(url.lastPathComponent, systemImage: "square.and.arrow.up") }
        case .failed(let message):
            Text(message).foregroundStyle(.red)
        }
    }
}
#endif
