import Foundation

/// Timestamp formats shared by the activity log and the slide CSV.
public enum Timestamp {
    /// `2026-09-26T14:30:05+0200`: same format the old keynote logger wrote.
    public static func iso(_ date: Date = Date()) -> String {
        isoFormatter.string(from: date)
    }

    /// `2026-09-26-T1430`: used in per-session CSV file names.
    public static func fileStamp(_ date: Date = Date()) -> String {
        fileFormatter.string(from: date)
    }

    private static let isoFormatter = makeFormatter("yyyy-MM-dd'T'HH:mm:ssZ")
    private static let fileFormatter = makeFormatter("yyyy-MM-dd-'T'HHmm")

    private static func makeFormatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = format
        return f
    }
}
