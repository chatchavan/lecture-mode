import AppKit

MainActor.assumeIsolated {
    // Debug aid: `LectureMode --render-icons <dir>` writes the menu bar icons as PNGs.
    let args = CommandLine.arguments
    if let i = args.firstIndex(of: "--render-icons"), i + 1 < args.count {
        ToggleIcon.writePNGs(to: URL(fileURLWithPath: args[i + 1]))
        exit(0)
    }

    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
    app.run()
}
