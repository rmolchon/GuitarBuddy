import SwiftUI

struct RootTabView: View {
    @AppStorage("appearanceMode") private var appearanceMode: AppearanceMode = .system

    var body: some View {
        TabView {
            NavigationStack {
                TunerView()
                    .toolbar { appearanceToolbarItem }
            }
            .tabItem {
                Label("Tuner", systemImage: "tuningfork")
            }

            NavigationStack {
                KeyFinderView()
                    .toolbar { appearanceToolbarItem }
            }
            .tabItem {
                Label("Key Finder", systemImage: "music.quarternote.3")
            }

            NavigationStack {
                HumModeView()
                    .toolbar { appearanceToolbarItem }
            }
            .tabItem {
                Label("Hum Mode", systemImage: "waveform")
            }

            NavigationStack {
                TranscribeView()
                    .toolbar { appearanceToolbarItem }
            }
            .tabItem {
                Label("Transcribe", systemImage: "music.note.list")
            }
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
