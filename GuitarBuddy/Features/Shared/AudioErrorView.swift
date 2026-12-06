import SwiftUI
import UIKit

/// Shown in place of a bare error line on every mic-based screen: names the problem and offers
/// the one action that can fix it (open Settings for a denied permission, otherwise try again).
struct AudioErrorView: View {
    let message: String
    let recovery: AudioRecovery
    /// Distinguishes each screen's action button for UI tests.
    let actionIdentifier: String
    let retry: () -> Void

    @Environment(\.openURL) private var openURL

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

            Button(Self.actionTitle(for: recovery), action: performRecovery)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier(actionIdentifier)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .contain)
    }

    nonisolated static func actionTitle(for recovery: AudioRecovery) -> String {
        switch recovery {
        case .openSettings: return "Open Settings"
        case .retry: return "Try Again"
        }
    }

    private func performRecovery() {
        switch recovery {
        case .retry:
            retry()
        case .openSettings:
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            openURL(url)
        }
    }
}

private struct RetryOnReturnFromSettings: ViewModifier {
    let recovery: AudioRecovery?
    let retry: () -> Void

    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.onChange(of: scenePhase) { _, phase in
            // Coming back from Settings after granting the mic: resume without a manual tap.
            if phase == .active, recovery == .openSettings {
                retry()
            }
        }
    }
}

extension View {
    /// Retries automatically when the app becomes active while the current error needs Settings.
    func retryOnReturnFromSettings(recovery: AudioRecovery?, retry: @escaping () -> Void) -> some View {
        modifier(RetryOnReturnFromSettings(recovery: recovery, retry: retry))
    }
}

#Preview {
    AudioErrorView(
        message: AudioEngineControllerError.permissionDenied.errorDescription ?? "",
        recovery: .openSettings,
        actionIdentifier: "previewErrorAction"
    ) {}
        .padding()
}
