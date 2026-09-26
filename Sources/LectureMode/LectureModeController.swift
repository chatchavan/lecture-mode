import AppKit
import LectureModeCore

/// Owns the on/off state and turns the individual features on and off.
/// Which features run is read from Settings at start; stop undoes exactly
/// what that start did, even if Settings changed in between.
@MainActor
final class LectureModeController {
    static let dndOnShortcut = "Lecture DND On"
    static let dndOffShortcut = "Lecture DND Off"

    let paths: LogPaths
    let log: ActivityLog
    let shortcutInstaller: ShortcutInstaller
    private(set) var isOn = false
    var onChange: ((Bool) -> Void)?

    private let keepAwake = KeepAwake()
    private let screenSaver = ScreenSaverDelay()
    private let shortcuts = ShortcutRunner()
    private var poller: KeynotePoller?
    private var active: Set<LectureFeature> = []

    init(paths: LogPaths) {
        self.paths = paths
        self.log = ActivityLog(url: paths.activityLog)
        self.shortcutInstaller = ShortcutInstaller(log: log)
    }

    /// Call once at launch: undo a screen saver delay left by a crash.
    func recoverFromCrash() {
        if let previous = screenSaver.restoreStashedIfNeeded() {
            log.log("  screen-saver: restored delay left over from a previous run (\(Self.describe(previous)))")
        }
    }

    func toggle() { isOn ? stop() : start() }

    func start() {
        guard !isOn else { return }
        isOn = true
        let enabled = LectureFeature.allCases.filter { UserDefaults.standard.isEnabled($0) }
        log.log("Lecture mode ON (\(enabled.isEmpty ? "no features enabled" : enabled.map(\.rawValue).joined(separator: ", ")))")
        active = []

        if enabled.contains(.keepAwake) {
            if let error = keepAwake.start() {
                log.log("  keep-awake: FAILED \(error)")
            } else {
                log.log("  keep-awake: display sleep prevented")
                active.insert(.keepAwake)
            }
        }
        if enabled.contains(.screenSaverDelay) {
            switch screenSaver.apply() {
            case .lengthened(let previous):
                log.log("  screen-saver: delay set to 20 min (was \(Self.describe(previous)))")
                active.insert(.screenSaverDelay)
            case .unchanged(let current):
                log.log("  screen-saver: left at \(current == 0 ? "never" : "\(current / 60) min") (already ≥ 20 min)")
            }
        }
        if enabled.contains(.doNotDisturb) {
            runShortcut(Self.dndOnShortcut)
            active.insert(.doNotDisturb)
        }
        if enabled.contains(.keynoteLog) {
            let poller = KeynotePoller(slideLog: SlideLog(url: paths.slideLog(startedAt: Date())), log: log)
            poller.start()
            self.poller = poller
            active.insert(.keynoteLog)
        }

        onChange?(isOn)
    }

    func stop() {
        guard isOn else { return }
        isOn = false
        log.log("Lecture mode OFF")

        if active.contains(.keepAwake) {
            keepAwake.stop()
            log.log("  keep-awake: released")
        }
        if active.contains(.screenSaverDelay), let previous = screenSaver.restore() {
            log.log("  screen-saver: delay restored (\(Self.describe(previous)))")
        }
        if active.contains(.doNotDisturb) {
            runShortcut(Self.dndOffShortcut)
        }
        if active.contains(.keynoteLog) {
            poller?.cancel() // writes a final STOPPED row within ~1 s if a slideshow was playing
            poller = nil
        }
        active = []

        onChange?(isOn)
    }

    private static func describe(_ p: ScreenSaverDelay.Previous) -> String {
        switch p {
        case .absent: "system default"
        case .seconds(let s): "\(s) s"
        }
    }

    /// `shortcuts run` can take a second or two, so it runs in the background.
    private func runShortcut(_ name: String) {
        let runner = shortcuts, log = log
        Task.detached {
            let outcome = runner.run(name)
            switch outcome {
            case .ok: log.log("  dnd: ran Shortcut \"\(name)\"")
            case .notFound: log.log("  dnd: FAILED Shortcut \"\(name)\" not found")
            case .failed(let why): log.log("  dnd: FAILED Shortcut \"\(name)\" \(why)")
            }
            if outcome == .notFound {
                await MainActor.run { self.shortcutInstaller.checkAndOffer() }
            }
        }
    }
}
