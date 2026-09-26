import Foundation

/// Append-only text log (`log/lecture-mode.log`) capped at `maxBytes`.
/// When an append would push the file past the cap, the oldest lines are
/// dropped until it is at most `trimTargetBytes`, so trimming happens rarely
/// rather than on every write. Safe to call from any thread.
public final class ActivityLog: @unchecked Sendable {
    public let url: URL
    public let maxBytes: Int
    public let trimTargetBytes: Int
    private let lock = NSLock()

    public init(url: URL, maxBytes: Int = 1_000_000, trimTargetBytes: Int? = nil) {
        self.url = url
        self.maxBytes = maxBytes
        self.trimTargetBytes = trimTargetBytes ?? maxBytes * 3 / 4
    }

    public func log(_ message: String, date: Date = Date()) {
        let line = "\(Timestamp.iso(date)) \(message)\n"
        let data = Data(line.utf8)
        lock.lock()
        defer { lock.unlock() }
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
            if size + data.count > maxBytes {
                try trim(keepingAtMost: max(0, trimTargetBytes - data.count))
            }
            try append(data)
        } catch {
            NSLog("LectureMode: failed to write \(url.path): \(error)")
        }
    }

    private func append(_ data: Data) throws {
        if !FileManager.default.fileExists(atPath: url.path) {
            try data.write(to: url)
            return
        }
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: data)
    }

    /// Keep only the newest whole lines whose total size fits in `limit` bytes.
    private func trim(keepingAtMost limit: Int) throws {
        let data = try Data(contentsOf: url)
        guard data.count > limit else { return }
        var start = data.count - limit
        // Advance to just after the next newline so we never keep half a line.
        if let nl = data[start...].firstIndex(of: UInt8(ascii: "\n")) {
            start = nl + 1
        } else {
            start = data.count
        }
        try data[start...].write(to: url, options: .atomic)
    }
}
