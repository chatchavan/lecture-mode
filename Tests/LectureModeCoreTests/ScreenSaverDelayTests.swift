import Foundation
import Testing
@testable import LectureModeCore

/// Uses a throwaway preferences domain, never the real com.apple.screensaver.
private func makeDelay() -> (ScreenSaverDelay, String, UserDefaults, String) {
    let domain = "com.user.lecture-mode.test-screensaver-\(UUID().uuidString.prefix(8))"
    let stashName = "com.user.lecture-mode.test-stash-\(UUID().uuidString.prefix(8))"
    let stash = UserDefaults(suiteName: stashName)!
    return (ScreenSaverDelay(domain: domain, stash: stash), domain, stash, stashName)
}

/// Runs `body` with a fresh delay, then removes its preference files.
private func withDelay(_ body: (ScreenSaverDelay, String, UserDefaults) -> Void) {
    let (d, domain, stash, stashName) = makeDelay()
    body(d, domain, stash)
    cleanUp(domain, stashName)
}

/// Deletes the test domains' plist files (in Preferences and Preferences/ByHost).
private func cleanUp(_ names: String...) {
    let fm = FileManager.default
    let prefs = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Preferences")
    for dir in [prefs, prefs.appendingPathComponent("ByHost")] {
        for file in (try? fm.contentsOfDirectory(atPath: dir.path)) ?? [] where names.contains(where: { file.hasPrefix($0) }) {
            try? fm.removeItem(at: dir.appendingPathComponent(file))
        }
    }
}

private func set(_ domain: String, _ value: Int?) {
    CFPreferencesSetValue("idleTime" as CFString, value.map { $0 as CFNumber }, domain as CFString,
                          kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
    CFPreferencesSynchronize(domain as CFString, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
}

@Test func lengthensShortDelayAndRestoresIt() { withDelay { d, domain, _ in
    set(domain, 180)
    #expect(d.apply() == .lengthened(previous: .seconds(180)))
    #expect(d.currentValue == 1200)
    #expect(d.isApplied)
    #expect(d.restore() == .seconds(180))
    #expect(d.currentValue == 180)
    #expect(!d.isApplied)
    #expect(d.restore() == nil)
} }

@Test func absentKeyIsRestoredAsAbsent() { withDelay { d, _, _ in
    #expect(d.currentValue == nil)
    #expect(d.apply() == .lengthened(previous: .absent))
    #expect(d.currentValue == 1200)
    #expect(d.restore() == .absent)
    #expect(d.currentValue == nil)
} }

@Test func leavesNeverAndLongerDelaysAlone() { withDelay { d, domain, _ in
    set(domain, 0)
    #expect(d.apply() == .unchanged(current: 0))
    set(domain, 3600)
    #expect(d.apply() == .unchanged(current: 3600))
    #expect(!d.isApplied)
    #expect(d.currentValue == 3600)
} }

@Test func crashRecoveryRestoresFromStash() { withDelay { d, domain, stash in
    set(domain, 300)
    _ = d.apply()
    // Simulate a relaunch: a new instance with the same stash.
    let relaunched = ScreenSaverDelay(domain: domain, stash: stash)
    #expect(relaunched.restoreStashedIfNeeded() == .seconds(300))
    #expect(relaunched.currentValue == 300)
} }

@Test func featuresDefaultToOn() {
    let name = "com.user.lecture-mode.test-features-\(UUID().uuidString.prefix(8))"
    let defaults = UserDefaults(suiteName: name)!
    for f in LectureFeature.allCases { #expect(defaults.isEnabled(f)) }
    defaults.setEnabled(.keynoteLog, false)
    #expect(!defaults.isEnabled(.keynoteLog))
    cleanUp(name)
}
