import Foundation

/// What the user can do about a failed or ended audio session.
enum AudioRecovery: Equatable {
    /// Microphone access was denied; only the Settings app can grant it again.
    case openSettings
    /// The session ended for a transient reason (interruption, route change); starting again may work.
    case retry
}

extension AudioEngineControllerError {
    var recovery: AudioRecovery {
        switch self {
        case .permissionDenied: return .openSettings
        case .invalidInputFormat, .interrupted: return .retry
        }
    }
}

extension AudioRecovery {
    /// The recovery for any error surfaced by an audio session; unknown errors are treated as transient.
    init(for error: Error) {
        self = (error as? AudioEngineControllerError)?.recovery ?? .retry
    }
}
