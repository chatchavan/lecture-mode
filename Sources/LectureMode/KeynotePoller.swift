import AppKit
import LectureModeCore

/// Polls Keynote once per second on its own thread and feeds the results to a
/// `SlideLog`. Ported from ../keynote-presentation-logger/log_slide.sh.
///
/// Works with both the Creator Studio Keynote (`com.apple.Keynote`) and the
/// older iWork one (`com.apple.iWork.Keynote`). NSAppleScript isn't thread
/// safe, so every script is compiled and run only on this thread.
final class KeynotePoller: Thread, @unchecked Sendable {
    static let bundleIDs = ["com.apple.Keynote", "com.apple.iWork.Keynote"]

    private let slideLog: SlideLog
    private let log: ActivityLog
    private var scripts: [String: NSAppleScript] = [:]
    private var lastError: String?
    private var lastErrorRepeats = 0

    init(slideLog: SlideLog, log: ActivityLog) {
        self.slideLog = slideLog
        self.log = log
        super.init()
        name = "KeynotePoller"
    }

    override func main() {
        log.log("  keynote: logging slides to \(slideLog.url.path)")
        while !isCancelled {
            record(poll())
            Thread.sleep(forTimeInterval: 1)
        }
        record(.notPlaying) // close an open slideshow with a STOPPED row
        flushRepeatedError()
        log.log("  keynote: logging stopped")
    }

    private func record(_ poll: KeynotePoll) {
        if case .transientError(let message) = poll { note(error: message) }
        do { try slideLog.record(poll) } catch { note(error: "writing CSV: \(error)") }
    }

    private func poll() -> KeynotePoll {
        // Check with NSRunningApplication first: an Apple event to a
        // non-running app would launch it.
        guard let bundleID = Self.bundleIDs.first(where: {
            !NSRunningApplication.runningApplications(withBundleIdentifier: $0).isEmpty
        }) else { return .notPlaying }

        let script = scripts[bundleID] ?? {
            let s = NSAppleScript(source: Self.source(bundleID: bundleID))!
            scripts[bundleID] = s
            return s
        }()
        var errorInfo: NSDictionary?
        let result = script.executeAndReturnError(&errorInfo)
        if let errorInfo {
            let number = errorInfo[NSAppleScript.errorNumber] as? Int ?? 0
            let message = errorInfo[NSAppleScript.errorMessage] as? String ?? "\(errorInfo)"
            if number == -1743 {
                return .transientError("not allowed to control Keynote (-1743). Allow it in System Settings > Privacy & Security > Automation > Lecture Mode")
            }
            return .transientError("\(message) (\(number))")
        }
        return KeynotePoll.parse(result.stringValue ?? "")
    }

    /// Logs each distinct error once, then how often it repeated, so a
    /// recurring error can't flood lecture-mode.log.
    private func note(error message: String) {
        if message == lastError {
            lastErrorRepeats += 1
            return
        }
        flushRepeatedError()
        lastError = message
        log.log("  keynote: error: \(message)")
    }

    private func flushRepeatedError() {
        if lastErrorRepeats > 0, let lastError {
            log.log("  keynote: previous error repeated \(lastErrorRepeats) more times: \(lastError)")
        }
        lastError = nil
        lastErrorRepeats = 0
    }

    /// Returns "" when not playing, else `filename<GS>slide number<GS>title`.
    /// The slide number is read and cast separately: concatenating it directly
    /// intermittently failed with -1700 ("Can't make «class KSdN» ... into
    /// type Unicode text") in the old logger; now such a failure only skips
    /// that one poll.
    static func source(bundleID: String) -> String {
        """
        if application id "\(bundleID)" is not running then return ""
        tell application id "\(bundleID)"
            with timeout of 5 seconds
                if not playing then return ""
                if (count of documents) is 0 then return ""
                tell front document
                    set theSlide to current slide
                    set slideNum to (slide number of theSlide) as integer
                    set slideTitle to ""
                    try
                        set t to title of theSlide
                        if t is not missing value and t is not "" then set slideTitle to t as string
                    end try
                    if slideTitle is "" then
                        try
                            set slideTitle to (object text of default title item of theSlide) as string
                        end try
                    end if
                    set gs to ASCII character 29
                    return (name as string) & gs & (slideNum as string) & gs & slideTitle
                end tell
            end timeout
        end tell
        """
    }
}
