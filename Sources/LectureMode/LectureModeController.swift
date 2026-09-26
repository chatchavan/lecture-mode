import Foundation
import LectureModeCore

/// Owns the on/off state and turns the individual features on and off.
@MainActor
final class LectureModeController {
    let paths: LogPaths
    let log: ActivityLog
    private(set) var isOn = false
    var onChange: ((Bool) -> Void)?

    init(paths: LogPaths) {
        self.paths = paths
        self.log = ActivityLog(url: paths.activityLog)
    }

    func toggle() { isOn ? stop() : start() }

    func start() {
        guard !isOn else { return }
        isOn = true
        log.log("Lecture mode ON")
        onChange?(isOn)
    }

    func stop() {
        guard isOn else { return }
        isOn = false
        log.log("Lecture mode OFF")
        onChange?(isOn)
    }
}
