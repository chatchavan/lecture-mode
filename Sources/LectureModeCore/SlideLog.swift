import Foundation

/// One poll of Keynote, as returned by the AppleScript in `KeynotePoller`.
public enum KeynotePoll: Equatable, Sendable {
    /// Keynote not running, no document, or no slideshow playing.
    case notPlaying
    /// A slideshow is playing and showing this slide.
    case slide(filename: String, number: String, title: String)
    /// The read failed this time (e.g. mid-transition -1700). Keep the current
    /// state rather than logging a spurious STOPPED row.
    case transientError(String)

    /// Field separator in the script's result: ASCII 29 (group separator),
    /// which won't appear in filenames or slide titles.
    public static let separator: Character = "\u{1d}"

    /// Parses the script's string result: "" means not playing, otherwise
    /// `filename<GS>number<GS>title`.
    public static func parse(_ result: String) -> KeynotePoll {
        if result.isEmpty { return .notPlaying }
        let parts = result.split(separator: separator, maxSplits: 2, omittingEmptySubsequences: false)
        guard parts.count == 3, !parts[1].isEmpty else {
            return .transientError("unexpected result: \(result.debugDescription)")
        }
        return .slide(filename: String(parts[0]), number: String(parts[1]), title: String(parts[2]))
    }
}

/// Turns a stream of polls into CSV rows, the same format as the old
/// keynote-presentation-logger: `timestamp,filename,slide_number,slide_title`,
/// one row per slide change plus a `STOPPED` row when playback ends.
/// The file is created (with its header) on the first row, so a session
/// with no slideshow leaves no empty CSV behind.
public final class SlideLog {
    public static let header = "timestamp,filename,slide_number,slide_title"

    public let url: URL
    private var lastKey: String?
    private var lastFilename = ""

    public init(url: URL) { self.url = url }

    public func record(_ poll: KeynotePoll, at date: Date = Date()) throws {
        switch poll {
        case .transientError:
            return
        case let .slide(filename, number, title):
            let key = "\(filename)|\(number)"
            guard key != lastKey else { return }
            try write("\(Timestamp.iso(date)),\(Self.quote(filename)),\(number),\(Self.quote(title))")
            lastKey = key
            lastFilename = filename
        case .notPlaying:
            try finish(at: date)
        }
    }

    /// Writes a STOPPED row if a slide is currently being tracked (playback
    /// ended, or lecture mode was turned off mid-slideshow).
    public func finish(at date: Date = Date()) throws {
        guard lastKey != nil else { return }
        try write("\(Timestamp.iso(date)),\(Self.quote(lastFilename)),STOPPED,")
        lastKey = nil
        lastFilename = ""
    }

    static func quote(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    private func write(_ row: String) throws {
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) {
            try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data((Self.header + "\n").utf8).write(to: url)
        }
        let h = try FileHandle(forWritingTo: url)
        defer { try? h.close() }
        try h.seekToEnd()
        try h.write(contentsOf: Data((row + "\n").utf8))
    }
}
