import Foundation
import Testing
@testable import LectureModeCore

private func tempURL() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent("lm-test-\(UUID().uuidString)")
        .appendingPathComponent("lecture-mode.log")
}

@Test func appendsTimestampedLines() throws {
    let url = tempURL()
    let log = ActivityLog(url: url)
    log.log("Lecture mode ON")
    log.log("Lecture mode OFF")
    let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
    #expect(lines.count == 2)
    #expect(lines[0].hasSuffix(" Lecture mode ON"))
    #expect(lines[1].hasSuffix(" Lecture mode OFF"))
}

@Test func staysUnderCapAndKeepsNewestWholeLines() throws {
    let url = tempURL()
    let log = ActivityLog(url: url, maxBytes: 2_000)
    for i in 0..<500 { log.log("entry \(i)") }
    let text = try String(contentsOf: url, encoding: .utf8)
    #expect(text.utf8.count <= 2_000)
    #expect(text.hasSuffix(" entry 499\n"))
    // Every line is intact (starts with a timestamp year).
    for line in text.split(separator: "\n") { #expect(line.hasPrefix("20")) }
}

@Test func slideLogFileName() {
    var c = DateComponents()
    c.year = 2026; c.month = 9; c.day = 26; c.hour = 14; c.minute = 30
    let date = Calendar.current.date(from: c)!
    let paths = LogPaths(root: URL(fileURLWithPath: "/x/LectureMode"))
    #expect(paths.slideLog(startedAt: date).path == "/x/LectureMode/keynote/2026-09-26-T1430-slide-log.csv")
}
