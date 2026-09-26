## What this is
macOS menu bar app (Swift, AppKit + a little SwiftUI) that toggles "lecture
mode": display-sleep power assertion + Do Not Disturb via user-made Shortcuts +
Keynote slide logging to CSV. See README.md for user-facing behaviour.

## Layout
- `Sources/LectureModeCore/`: no AppKit, unit-tested: `ActivityLog` (capped
  log, trims oldest lines to 75% when an append would exceed 1 MB),
  `LogPaths` (`~/Library/Application Support/LectureMode/`), `Timestamp`,
  `SlideLog` (poll result → CSV rows), `KeepAwake` (IOPMAssertion),
  `ShortcutRunner` (`/usr/bin/shortcuts`), `Features` (`LectureFeature` +
  UserDefaults `feature.<name>`, default on), `ScreenSaverDelay`.
- `Sources/LectureMode/`: the app: `AppDelegate` (status item + menu),
  `LectureModeController` (start/stop orchestration, all logging of results;
  remembers which features a start turned on so stop undoes exactly those),
  `KeynotePoller` (Thread + NSAppleScript), `ShortcutInstaller` (offers to
  open the bundled `.shortcut` files), `SettingsWindow` (SwiftUI), `ToggleIcon`.
- `Shortcuts/`: the user-made signed `.shortcut` files for DND (binary, AEA1-signed; install by opening them).
- `build.sh [--arch arm64|x86_64|native|universal] [run]` builds each arch
  separately, lipos them, copies `Shortcuts/*.shortcut` into
  `Contents/Resources/Shortcuts/`, writes Info.plist from
  `Resources/Info.plist.template`, and ad-hoc codesigns it.
- `build/` is build output, gitignored. (`log/` is gitignored too; it's where
  logs went before 2026-09-26.)

## Environment / testing
- Laptop (macOS 26, CLT ships MacOSX27.0.sdk) needs full Xcode: SwiftUI `@State` needs the SwiftUIMacros plugin, not in CLT. build.sh sets DEVELOPER_DIR to Xcode if installed.
- Dev machine: macOS 15, Intel, command-line tools only (no Xcode, no
  XCTest; tests use swift-testing, which needs `platforms: .macOS(.v14)`).
  Target: macOS 26 Apple Silicon laptop; the user tests there and reports back.
- The shell here has no Accessibility permission, so the menu can't be clicked
  via System Events; use `open build/LectureMode.app --args --start --settings`.
  `screencapture -l <windowID>` works for screenshots.
- `pkill` (SIGTERM) skips `applicationWillTerminate`, so no "App quit" log line.

## Gotchas
- Screen saver delay = `idleTime` in the `-currentHost` `com.apple.screensaver`
  domain (seconds, 0 = never). Only lengthened (never shortened or changed from
  "never"). The value to restore is stashed in UserDefaults
  (`screenSaverDelay.previous`, -1 = key absent) before writing, and restored at
  next launch after a crash. **Don't run `--start` on the dev machine**: it
  really changes this setting and DND. Tests use throwaway domains
  `com.user.lecture-mode.test-*` and delete their plist files afterwards.
- Shortcuts has no CLI import: "install" = `NSWorkspace.open` on the bundled
  `.shortcut` file, then the user clicks Add Shortcut. The launch prompt has a
  "Don't ask again" option (`shortcuts.dontAskToInstall`); Settings' button ignores it.
- DND has no public API → `Lecture DND On` / `Lecture DND Off` Shortcuts
  (names are constants in `LectureModeController`). User asked: stop always
  runs the Off Shortcut; no cleanup on quit/crash (the power assertion dies
  with the process anyway).
- Keynote: Creator Studio build is `com.apple.Keynote`, old iWork one is
  `com.apple.iWork.Keynote`. Check `NSRunningApplication` before any Apple
  event (sending one would launch Keynote), and only compile the script for a
  running bundle ID (compiling against an uninstalled app pops a "Where is…"
  dialog).
- The old logger hit intermittent `-1700 Can't make «class KSdN» of «class
  crsl» … into Unicode text`. Now any script error → `.transientError`, which
  keeps state (no spurious STOPPED row); errors are logged once + repeat count.
- Ad-hoc signing ⇒ TCC Automation permission for Keynote re-prompts after each
  rebuild. `SMAppService.mainApp.status` is `.notFound` before first
  registration; don't treat it as an error on appear.
- `NSApp.activate()` doesn't raise the Settings window when triggered by a
  launch flag (cooperative activation); it does from the menu.
- The old `../keynote-presentation-logger` launchd agent may still be
  installed on the laptop; the user will uninstall it themselves.

## Verification status (2026-09-26)
- The user confirmed the first version works on the macOS 26 laptop.
- Shortcut install prompt verified on the dev machine (both Shortcuts now installed there).
- Not yet verified on real hardware: the screen saver delay taking effect
  live, feature checkboxes, Application Support paths.
