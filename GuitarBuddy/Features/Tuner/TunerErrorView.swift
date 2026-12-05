import SwiftUI

/// Shown in place of a bare error line: names the problem and offers the one action that can fix it.
struct TunerErrorView: View {
    let message: String
    let recovery: AudioRecovery
    let action: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Label {
                Text(message)
                    .font(.callout)
                    .multilineTextAlignment(.leading)
            } icon: {
                Image(systemName: "mic.slash.fill")
                    .foregroundStyle(.red)
            }

            Button(actionTitle, action: action)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("tunerErrorAction")
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .contain)
    }

    private var actionTitle: String {
        switch recovery {
        case .openSettings: return "Open Settings"
        case .retry: return "Try Again"
        }
    }
}

#Preview {
    TunerErrorView(message: AudioEngineControllerError.permissionDenied.errorDescription ?? "", recovery: .openSettings) {}
        .padding()
}
