import Foundation
import Testing
@testable import LectureModeCore

private let gs = String(KeynotePoll.separator)

@Test func parsesScriptResults() {
    #expect(KeynotePoll.parse("") == .notPlaying)
    #expect(KeynotePoll.parse("a.key\(gs)3\(gs)Recap") == .slide(filename: "a.key", number: "3", title: "Recap"))
    #expect(KeynotePoll.parse("a.key\(gs)3\(gs)") == .slide(filename: "a.key", number: "3", title: ""))
    // Title containing the separator and newlines stays whole.
    #expect(KeynotePoll.parse("a.key\(gs)1\(gs)x\(gs)y\nz") == .slide(filename: "a.key", number: "1", title: "x\(gs)y\nz"))
    if case .transientError = KeynotePoll.parse("garbage") {} else { Issue.record("expected transientError") }
    if case .transientError = KeynotePoll.parse("a.key\(gs)\(gs)t") {} else { Issue.record("expected transientError") }
}

@Test func writesRowsOnChangeOnlyAndStoppedOnEnd() throws {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("lm-\(UUID().uuidString)/keynote/s.csv")
    let log = SlideLog(url: url)

    try log.record(.notPlaying)
    #expect(!FileManager.default.fileExists(atPath: url.path)) // created lazily

    try log.record(.slide(filename: "Deck \"v2\".key", number: "1", title: "Intro"))
    try log.record(.slide(filename: "Deck \"v2\".key", number: "1", title: "Intro"))
    try log.record(.transientError("-1700"))
    try log.record(.slide(filename: "Deck \"v2\".key", number: "2", title: "Line1\nLine2"))
    try log.record(.notPlaying)
    try log.record(.notPlaying)
    try log.record(.slide(filename: "Other.key", number: "5", title: ""))
    try log.finish()
    try log.finish()

    let lines = try String(contentsOf: url, encoding: .utf8).components(separatedBy: "\n")
    let rows = lines.dropFirst().joined(separator: "\n")
    #expect(lines[0] == SlideLog.header)
    let expected = [
        #","Deck ""v2"".key",1,"Intro""#,
        #","Deck ""v2"".key",2,"Line1"#, // newline inside quoted title
        #"Line2""#,
        #","Deck ""v2"".key",STOPPED,"#,
        #","Other.key",5,"""#,
        #","Other.key",STOPPED,"#,
    ]
    let got = rows.split(separator: "\n").map { line in
        // Strip leading timestamp (continuation line of a multi-line title has none).
        line.hasPrefix("20") ? String(line.drop(while: { $0 != "," })) : String(line)
    }
    #expect(got == expected)
}
