import AppKit
import ServiceManagement
import SwiftUI
import LectureModeCore

/// Settings… window: which features Lecture Mode turns on, "Open at login",
/// the DND Shortcuts (with an install button) and the log folder.
@MainActor
final class SettingsWindowController {
    private var window: NSWindow?
    private let logFolder: URL
    private let log: (String) -> Void
    private let installShortcuts: () -> Void

    init(logFolder: URL, log: @escaping (String) -> Void, installShortcuts: @escaping () -> Void) {
        self.logFolder = logFolder
        self.log = log
        self.installShortcuts = installShortcuts
    }

    func show() {
        if window == nil {
            let view = SettingsView(logFolder: logFolder, log: log, installShortcuts: installShortcuts)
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
    let installShortcuts: () -> Void
    @State private var openAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginNote: String?

    var body: some View {
        Form {
            Section {
                ForEach(LectureFeature.allCases, id: \.self) { FeatureToggle(feature: $0, log: log) }
            } header: {
                Text("When Lecture Mode is on")
            } footer: {
                Text("Changes apply the next time you start Lecture Mode.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section {
                Toggle("Open at login", isOn: $openAtLogin)
                    .onChange(of: openAtLogin) { _, on in setOpenAtLogin(on) }
                if let loginNote {
                    Text(loginNote).font(.caption).foregroundStyle(.secondary)
                }
                LabeledContent {
                    Button("Install Shortcuts…", action: installShortcuts)
                } label: {
                    Text("Do Not Disturb Shortcuts")
                    Text("\(LectureModeController.dndOnShortcut) · \(LectureModeController.dndOffShortcut)")
                }
                LabeledContent("Log folder") {
                    Text(logFolder.path(percentEncoded: false).replacingOccurrences(of: NSHomeDirectory(), with: "~"))
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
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

private struct FeatureToggle: View {
    let feature: LectureFeature
    let log: (String) -> Void
    @AppStorage private var on: Bool

    init(feature: LectureFeature, log: @escaping (String) -> Void) {
        self.feature = feature
        self.log = log
        _on = AppStorage(wrappedValue: true, feature.defaultsKey)
    }

    var body: some View {
        Toggle(feature.title, isOn: $on)
            .toggleStyle(.checkbox)
            .onChange(of: on) { _, value in log("Setting: \(feature.rawValue) \(value ? "enabled" : "disabled")") }
    }
}
