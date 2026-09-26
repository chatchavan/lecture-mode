import AppKit
import LectureModeCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var toggleItem: NSMenuItem!
    private var controller: LectureModeController!
    private var settings: SettingsWindowController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        controller = LectureModeController(paths: LogPaths.standard())
        controller.log.log("App launched (version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") ?? "dev"))")
        controller.recoverFromCrash()

        let log = controller.log, installer = controller.shortcutInstaller
        settings = SettingsWindowController(
            logFolder: controller.paths.root,
            log: { log.log($0) },
            installShortcuts: { installer.checkAndOffer(force: true) })

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.menu = buildMenu()
        controller.onChange = { [weak self] _ in self?.refresh() }
        refresh()

        if UserDefaults.standard.isEnabled(.doNotDisturb) { installer.checkAndOffer() }

        // Testing aids: `open build/LectureMode.app --args --start --settings`
        if CommandLine.arguments.contains("--start") { controller.start() }
        if CommandLine.arguments.contains("--settings") { settings.show() }
    }

    func applicationWillTerminate(_ notification: Notification) {
        controller.log.log("App quit (lecture mode was \(controller.isOn ? "ON" : "OFF"))")
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        toggleItem = NSMenuItem(title: "", action: #selector(toggle), keyEquivalent: "")
        toggleItem.target = self
        menu.addItem(toggleItem)
        menu.addItem(.separator())
        let show = NSMenuItem(title: "Show Log Folder", action: #selector(showLogFolder), keyEquivalent: "")
        show.target = self
        menu.addItem(show)
        let prefs = NSMenuItem(title: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        prefs.target = self
        menu.addItem(prefs)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Lecture Mode", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        return menu
    }

    private func refresh() {
        toggleItem.title = controller.isOn ? "Stop Lecture Mode" : "Start Lecture Mode"
        statusItem.button?.image = ToggleIcon.image(on: controller.isOn)
    }

    @objc private func toggle() { controller.toggle() }

    @objc private func showSettings() { settings.show() }

    @objc private func showLogFolder() {
        let root = controller.paths.root
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        NSWorkspace.shared.open(root)
    }
}
