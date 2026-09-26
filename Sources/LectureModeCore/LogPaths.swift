import Foundation

/// Where logs go. `build.sh` bakes the project's `log/` folder into the app's
/// Info.plist as `LMLogDirectory`; without it (e.g. `swift run`) we fall back
/// to `~/Library/Logs/LectureMode`.
public struct LogPaths: Sendable {
    public let root: URL

    public init(root: URL) { self.root = root }

    public static func resolve(infoDictionary: [String: Any]?) -> LogPaths {
        if let path = infoDictionary?["LMLogDirectory"] as? String, !path.isEmpty {
            return LogPaths(root: URL(fileURLWithPath: path, isDirectory: true))
        }
        let fallback = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/LectureMode", isDirectory: true)
        return LogPaths(root: fallback)
    }

    public var activityLog: URL { root.appendingPathComponent("lecture-mode.log") }
    public var keynoteDirectory: URL { root.appendingPathComponent("keynote", isDirectory: true) }

    /// e.g. `log/keynote/2026-09-26-T1430-slide-log.csv`
    public func slideLog(startedAt date: Date) -> URL {
        keynoteDirectory.appendingPathComponent("\(Timestamp.fileStamp(date))-slide-log.csv")
    }
}
