import Foundation
import Testing
@testable import LectureModeCore

@Test func keepAwakeAssertionIsVisibleToPmset() throws {
    let name = "LectureModeTest-\(UUID().uuidString.prefix(8))"
    let k = KeepAwake()
    #expect(k.start(reason: name) == nil)
    #expect(pmsetAssertions().contains(name))
    k.stop()
    #expect(!pmsetAssertions().contains(name))
}

private func pmsetAssertions() -> String {
    let r = ShortcutRunner(executable: "/usr/bin/pmset").execute(["-g", "assertions"])
    return r.stdout
}

@Test func missingShortcutIsReportedAsNotFound() {
    #expect(ShortcutRunner().run("No Such Shortcut \(UUID().uuidString)") == .notFound)
}
