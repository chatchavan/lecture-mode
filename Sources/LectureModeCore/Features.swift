import Foundation

/// What Lecture Mode turns on; each can be switched off in Settings.
public enum LectureFeature: String, CaseIterable, Sendable {
    case doNotDisturb
    case keynoteLog
    case keepAwake
    case screenSaverDelay

    public var title: String {
        switch self {
        case .doNotDisturb: "Do Not Disturb focus"
        case .keynoteLog: "Keynote slide log"
        case .keepAwake: "Keep the computer awake"
        case .screenSaverDelay: "Delay screen saver (20 min)"
        }
    }

    /// UserDefaults key; every feature defaults to on.
    public var defaultsKey: String { "feature.\(rawValue)" }
}

public extension UserDefaults {
    func isEnabled(_ feature: LectureFeature) -> Bool {
        object(forKey: feature.defaultsKey) as? Bool ?? true
    }

    func setEnabled(_ feature: LectureFeature, _ on: Bool) {
        set(on, forKey: feature.defaultsKey)
    }
}
