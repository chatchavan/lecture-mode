import Foundation

/// Where logs go: `~/Library/Application Support/LectureMode/`, holding
/// `lecture-mode.log` and `keynote/<session>-slide-log.csv`.
public struct LogPaths: Sendable {
    public let root: URL

    public init(root: URL) { self.root = root }

    public static func standard() -> LogPaths {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return LogPaths(root: support.appendingPathComponent("LectureMode", isDirectory: true))
    }

    public var activityLog: URL { root.appendingPathComponent("lecture-mode.log") }
    public var keynoteDirectory: URL { root.appendingPathComponent("keynote", isDirectory: true) }

    /// e.g. `keynote/2026-09-26-T1430-slide-log.csv`
    public func slideLog(startedAt date: Date) -> URL {
        keynoteDirectory.appendingPathComponent("\(Timestamp.fileStamp(date))-slide-log.csv")
    }
}
