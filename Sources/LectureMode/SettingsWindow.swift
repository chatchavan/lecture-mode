import AppKit
import ServiceManagement
import SwiftUI

/// Settings… window: "Open at login" plus read-only info on the DND
/// Shortcuts and the log folder.
@MainActor
final class SettingsWindowController {
    private var window: NSWindow?
    private let logFolder: URL
    private let log: (String) -> Void

    init(logFolder: URL, log: @escaping (String) -> Void) {
        self.logFolder = logFolder
        self.log = log
    }

    func show() {
        if window == nil {
            let view = SettingsView(logFolder: logFolder, log: log)
            let w = NSWindow(contentViewController: NSHostingController(rootView: view))
            w.title = "Lecture Mode Settings"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

private struct SettingsView: View {
    let logFolder: URL
    let log: (String) -> Void
    @State private var openAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginNote: String?

    var body: some View {
        Form {
            Toggle("Open at login", isOn: $openAtLogin)
                .onChange(of: openAtLogin) { _, on in setOpenAtLogin(on) }
            if let loginNote {
                Text(loginNote).font(.caption).foregroundStyle(.secondary)
            }
            LabeledContent("Do Not Disturb Shortcuts") {
                Text("\(LectureModeController.dndOnShortcut) · \(LectureModeController.dndOffShortcut)")
                    .foregroundStyle(.secondary)
            }
            LabeledContent("Log folder") {
                Text(logFolder.path(percentEncoded: false).replacingOccurrences(of: NSHomeDirectory(), with: "~"))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize()
        .onAppear {
            // .notFound is also what an app that was never registered reports, so only flag approval here.
            if SMAppService.mainApp.status == .requiresApproval { loginNote = Self.note(for: .requiresApproval) }
        }
    }

    private func setOpenAtLogin(_ on: Bool) {
        let service = SMAppService.mainApp
        do {
            if on { try service.register() } else { try service.unregister() }
            log("Open at login \(on ? "enabled" : "disabled") (status: \(service.status.rawValue))")
        } catch {
            log("Open at login: FAILED to \(on ? "enable" : "disable"): \(error)")
            loginNote = "Couldn't change: \(error.localizedDescription)"
            openAtLogin = service.status == .enabled
            return
        }
        loginNote = Self.note(for: service.status)
    }

    private static func note(for status: SMAppService.Status) -> String? {
        switch status {
        case .requiresApproval: "Approve Lecture Mode in System Settings > General > Login Items."
        case .notFound: "macOS can't find this app to register it. Try moving it to /Applications."
        default: nil
        }
    }
}
