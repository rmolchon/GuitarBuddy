import SwiftUI

struct RootTabView: View {
    private enum Tab: Hashable {
        case tuner, keyFinder, humMode, transcribe
    }

    @AppStorage("appearanceMode") private var appearanceMode: AppearanceMode = .system
    @State private var selectedTab = Tab.tuner
    /// Owned here so other tabs (Transcribe) can hand it a progression.
    @State private var keyFinderViewModel = KeyFinderViewModel()

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                TunerView()
                    .toolbar { appearanceToolbarItem }
            }
            .tabItem {
                Label("Tuner", systemImage: "tuningfork")
            }
            .tag(Tab.tuner)

            NavigationStack {
                KeyFinderView(viewModel: keyFinderViewModel)
                    .toolbar { appearanceToolbarItem }
            }
            .tabItem {
                Label("Key Finder", systemImage: "music.quarternote.3")
            }
            .tag(Tab.keyFinder)

            NavigationStack {
                HumModeView()
                    .toolbar { appearanceToolbarItem }
            }
            .tabItem {
                Label("Hum Mode", systemImage: "waveform")
            }
            .tag(Tab.humMode)

            NavigationStack {
                TranscribeView { chords in
                    keyFinderViewModel.loadChords(chords)
                    selectedTab = .keyFinder
                }
                    .toolbar { appearanceToolbarItem }
            }
            .tabItem {
                Label("Transcribe", systemImage: "music.note.list")
            }
            .tag(Tab.transcribe)
        }
    }

    @ToolbarContentBuilder
    private var appearanceToolbarItem: some ToolbarContent {
        #if DEBUG
        ToolbarItem(placement: .topBarLeading) {
            NavigationLink {
                FixtureRecorderView()
            } label: {
                Image(systemName: "record.circle")
            }
            .accessibilityLabel("Record test fixture")
        }
        #endif
        ToolbarItem(placement: .topBarTrailing) {
            Picker(selection: $appearanceMode) {
                ForEach(AppearanceMode.allCases, id: \.self) { mode in
                    Label(mode.title, systemImage: mode.systemImage).tag(mode)
                }
            } label: {
                Image(systemName: appearanceMode.systemImage)
            }
            .pickerStyle(.menu)
        }
    }
}

#Preview {
    RootTabView()
}
