import AppKit
import LectureModeCore

/// Offers to install the DND Shortcuts bundled in Contents/Resources/Shortcuts.
/// Shortcuts has no command-line import, so "installing" opens each file,
/// and the Shortcuts app asks the user to confirm with "Add Shortcut".
@MainActor
final class ShortcutInstaller {
    static let names = [LectureModeController.dndOnShortcut, LectureModeController.dndOffShortcut]
    private static let dontAskKey = "shortcuts.dontAskToInstall"

    private let log: ActivityLog
    private let runner = ShortcutRunner()
    private var askedThisRun = false

    init(log: ActivityLog) { self.log = log }

    /// Checks in the background and, if any are missing, asks (at most once
    /// per app run). `force` ignores "Don't ask again" (Settings button, or
    /// a failed DND toggle).
    func checkAndOffer(force: Bool = false) {
        if !force && (askedThisRun || UserDefaults.standard.bool(forKey: Self.dontAskKey)) { return }
        let runner = runner, names = Self.names
        Task.detached {
            guard let installed = runner.installedNames() else { return }
            let missing = names.filter { !installed.contains($0) }
            await MainActor.run { self.offer(missing: missing, force: force) }
        }
    }

    private func offer(missing: [String], force: Bool) {
        if missing.isEmpty {
            if force { info("Both Do Not Disturb Shortcuts are installed.") }
            return
        }
        if !force && askedThisRun { return }
        askedThisRun = true

        let alert = NSAlert()
        alert.messageText = "Install the Do Not Disturb Shortcuts?"
        alert.informativeText = """
            Lecture Mode turns Do Not Disturb on and off with two Shortcuts. \
            Missing: \(missing.map { "\"\($0)\"" }.joined(separator: ", ")).

            The Shortcuts app will open each one; click "Add Shortcut" to confirm. \
            Keep the names unchanged.
            """
        alert.addButton(withTitle: "Install")
        alert.addButton(withTitle: "Not Now")
        alert.showsSuppressionButton = !force
        alert.suppressionButton?.title = "Don't ask again"
        NSApp.activate()
        let response = alert.runModal()
        if alert.suppressionButton?.state == .on {
            UserDefaults.standard.set(true, forKey: Self.dontAskKey)
        }
        guard response == .alertFirstButtonReturn else {
            log.log("Shortcuts: user declined installing \(missing)")
            return
        }
        install(missing)
    }

    private func install(_ names: [String]) {
        for name in names {
            guard let url = Bundle.main.url(forResource: name, withExtension: "shortcut", subdirectory: "Shortcuts") else {
                log.log("Shortcuts: FAILED \"\(name).shortcut\" isn't in the app bundle")
                info("\"\(name).shortcut\" is missing from the app. Rebuild with ./build.sh.")
                continue
            }
            NSWorkspace.shared.open(url)
            log.log("Shortcuts: opened \"\(name)\" for install")
        }
    }

    private func info(_ text: String) {
        let alert = NSAlert()
        alert.messageText = text
        NSApp.activate()
        alert.runModal()
    }
}
