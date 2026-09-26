import Foundation
import IOKit.pwr_mgt

/// Holds a "prevent display sleep" power assertion, the in-process
/// equivalent of `caffeinate -d`. The assertion also ends if the app dies.
public final class KeepAwake {
    private var assertionID: IOPMAssertionID = 0
    public private(set) var isActive = false

    public init() {}

    /// Returns nil on success, or an error description.
    @discardableResult
    public func start(reason: String = "Lecture Mode") -> String? {
        guard !isActive else { return nil }
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            reason as CFString,
            &assertionID)
        guard result == kIOReturnSuccess else { return "IOPMAssertionCreateWithName failed (\(result))" }
        isActive = true
        return nil
    }

    public func stop() {
        guard isActive else { return }
        IOPMAssertionRelease(assertionID)
        isActive = false
    }

    deinit { stop() }
}
