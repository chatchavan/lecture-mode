import AppKit
import LectureModeCore

/// Owns the on/off state and turns the individual features on and off.
@MainActor
final class LectureModeController {
    static let dndOnShortcut = "Lecture DND On"
    static let dndOffShortcut = "Lecture DND Off"

    let paths: LogPaths
    let log: ActivityLog
    private(set) var isOn = false
    var onChange: ((Bool) -> Void)?

    private let keepAwake = KeepAwake()
    private let shortcuts = ShortcutRunner()
    private var warnedMissingShortcut = false
    private var poller: KeynotePoller?

    init(paths: LogPaths) {
        self.paths = paths
        self.log = ActivityLog(url: paths.activityLog)
    }

    func toggle() { isOn ? stop() : start() }

    func start() {
        guard !isOn else { return }
        isOn = true
        log.log("Lecture mode ON")

        if let error = keepAwake.start() {
            log.log("  keep-awake: FAILED \(error)")
        } else {
            log.log("  keep-awake: display sleep prevented")
        }
        runShortcut(Self.dndOnShortcut)

        let poller = KeynotePoller(slideLog: SlideLog(url: paths.slideLog(startedAt: Date())), log: log)
        poller.start()
        self.poller = poller

        onChange?(isOn)
    }

    func stop() {
        guard isOn else { return }
        isOn = false
        log.log("Lecture mode OFF")

        keepAwake.stop()
        log.log("  keep-awake: released")
        runShortcut(Self.dndOffShortcut)

        poller?.cancel() // writes a final STOPPED row within ~1 s if a slideshow was playing
        poller = nil

        onChange?(isOn)
    }

    /// `shortcuts run` can take a second or two, so it runs in the background.
    private func runShortcut(_ name: String) {
        let runner = shortcuts, log = log
        Task.detached {
            let outcome = runner.run(name)
            switch outcome {
            case .ok: log.log("  dnd: ran Shortcut \"\(name)\"")
            case .notFound: log.log("  dnd: FAILED Shortcut \"\(name)\" not found (see README to create it)")
            case .failed(let why): log.log("  dnd: FAILED Shortcut \"\(name)\" \(why)")
            }
            if outcome == .notFound {
                await MainActor.run { self.warnMissingShortcut(name) }
            }
        }
    }

    /// Shown once per app run: DND silently not working before a lecture is worse than a dialog.
    private func warnMissingShortcut(_ name: String) {
        guard !warnedMissingShortcut else { return }
        warnedMissingShortcut = true
        let alert = NSAlert()
        alert.messageText = "Shortcut \"\(name)\" not found"
        alert.informativeText = """
            Lecture Mode turns Do Not Disturb on and off by running two Shortcuts, \
            "\(Self.dndOnShortcut)" and "\(Self.dndOffShortcut)". Create them in the \
            Shortcuts app with the "Set Focus" action (see README). Everything else still works.
            """
        NSApp.activate()
        alert.runModal()
    }
}
