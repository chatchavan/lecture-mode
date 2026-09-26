import Foundation

/// Runs a user-created Shortcut via `/usr/bin/shortcuts run <name>`. Used for
/// Do Not Disturb, which has no public API: the user makes Shortcuts that
/// call "Set Focus", and we invoke them by name.
public struct ShortcutRunner: Sendable {
    public enum Outcome: Equatable, Sendable {
        case ok
        case notFound
        case failed(String)
    }

    public var executable: String

    public init(executable: String = "/usr/bin/shortcuts") {
        self.executable = executable
    }

    /// Blocking; call off the main thread.
    public func run(_ name: String) -> Outcome {
        let list = execute(["list"])
        if list.status == 0, !list.stdout.split(separator: "\n").contains(where: { $0 == name }) {
            return .notFound
        }
        let r = execute(["run", name])
        if r.status == 0 { return .ok }
        let detail = r.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        return .failed("exit \(r.status)\(detail.isEmpty ? "" : ": \(detail)")")
    }

    struct Result { var status: Int32; var stdout: String; var stderr: String }

    func execute(_ args: [String]) -> Result {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: executable)
        p.arguments = args
        let out = Pipe(), err = Pipe()
        p.standardOutput = out
        p.standardError = err
        do { try p.run() } catch { return Result(status: -1, stdout: "", stderr: "\(error)") }
        let o = out.fileHandleForReading.readDataToEndOfFile()
        let e = err.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return Result(status: p.terminationStatus,
                      stdout: String(decoding: o, as: UTF8.self),
                      stderr: String(decoding: e, as: UTF8.self))
    }
}
