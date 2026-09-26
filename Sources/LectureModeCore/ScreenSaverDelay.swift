import Foundation

/// Lengthens the screen saver's idle delay (System Settings > Lock Screen >
/// "Start Screen Saver when inactive") while lecture mode is on, and puts the
/// previous value back afterwards.
///
/// The setting is `idleTime` (seconds, 0 = never) in the per-host
/// `com.apple.screensaver` domain. The value to restore is also saved in
/// `stash` so that if the app crashes while it's on, the next launch can
/// restore it (`restoreStashedIfNeeded`).
public final class ScreenSaverDelay {
    public static let lectureDelay = 20 * 60

    /// The key's previous value: nil means the key was absent (system default).
    public enum Previous: Equatable, Sendable { case absent, seconds(Int) }

    public enum Change: Equatable, Sendable {
        /// Set to `lectureDelay`; `previous` will be restored on `restore()`.
        case lengthened(previous: Previous)
        /// Already `never` or at least `lectureDelay`: left as is.
        case unchanged(current: Int)
    }

    private let domain: String
    private let stash: UserDefaults
    private static let stashKey = "screenSaverDelay.previous"
    private static let key = "idleTime" as CFString

    public init(domain: String = "com.apple.screensaver", stash: UserDefaults = .standard) {
        self.domain = domain
        self.stash = stash
    }

    public var currentValue: Int? {
        CFPreferencesCopyValue(Self.key, domain as CFString, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost) as? Int
    }

    public var isApplied: Bool { stash.object(forKey: Self.stashKey) != nil }

    /// Lengthens the delay to 20 min unless it's already longer or off.
    public func apply() -> Change {
        let current = currentValue
        if let current, current == 0 || current >= Self.lectureDelay {
            return .unchanged(current: current)
        }
        let previous: Previous = current.map { .seconds($0) } ?? .absent
        // Stash first, so a crash between the two writes still restores.
        stash.set(Self.encode(previous), forKey: Self.stashKey)
        write(Self.lectureDelay)
        return .lengthened(previous: previous)
    }

    /// Puts back the value saved by `apply()`. Returns what it restored, or
    /// nil if nothing was applied.
    @discardableResult
    public func restore() -> Previous? {
        guard let raw = stash.object(forKey: Self.stashKey) as? Int else { return nil }
        let previous = Self.decode(raw)
        switch previous {
        case .absent: write(nil)
        case .seconds(let s): write(s)
        }
        stash.removeObject(forKey: Self.stashKey)
        return previous
    }

    /// For app launch: restore a value left behind by a crash.
    @discardableResult
    public func restoreStashedIfNeeded() -> Previous? { restore() }

    private func write(_ seconds: Int?) {
        CFPreferencesSetValue(Self.key, seconds.map { $0 as CFNumber }, domain as CFString,
                              kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
        CFPreferencesSynchronize(domain as CFString, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
    }

    // -1 stands for "key was absent".
    private static func encode(_ p: Previous) -> Int { if case .seconds(let s) = p { s } else { -1 } }
    private static func decode(_ raw: Int) -> Previous { raw < 0 ? .absent : .seconds(raw) }
}
