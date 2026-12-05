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
