import SwiftUI
import UIKit

/// Keeps the screen awake while any mic-based screen is listening — the player's hands are on the
/// guitar, not the phone. Reference-counted by holder id because a tab switch can run the incoming
/// tab's acquire before the outgoing tab's release.
@MainActor
final class ScreenWakeLock {
    static let shared = ScreenWakeLock { UIApplication.shared.isIdleTimerDisabled = $0 }

    private let applyIdleTimerDisabled: (Bool) -> Void
    private var holders: Set<String> = []

    init(applyIdleTimerDisabled: @escaping (Bool) -> Void) {
        self.applyIdleTimerDisabled = applyIdleTimerDisabled
    }

    func acquire(_ holder: String) {
        holders = holders.union([holder])
        applyIdleTimerDisabled(true)
    }

    func release(_ holder: String) {
        holders = holders.subtracting([holder])
        applyIdleTimerDisabled(!holders.isEmpty)
    }
}

private struct KeepsScreenAwake: ViewModifier {
    let isActive: Bool
    let holder: String

    func body(content: Content) -> some View {
        content
            .onChange(of: isActive, initial: true) { _, active in
                if active {
                    ScreenWakeLock.shared.acquire(holder)
                } else {
                    ScreenWakeLock.shared.release(holder)
                }
            }
            .onDisappear { ScreenWakeLock.shared.release(holder) }
    }
}

extension View {
    /// Disables auto-lock while `isActive` is true; always released when the view disappears.
    func keepsScreenAwake(while isActive: Bool, holder: String) -> some View {
        modifier(KeepsScreenAwake(isActive: isActive, holder: holder))
    }
}
