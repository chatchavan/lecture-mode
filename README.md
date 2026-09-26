# Lecture Mode

A macOS menu bar app that toggles "lecture mode". While it's on (each one can
be switched off in **Settings…**):

- **Do Not Disturb focus** turns on (by running a bundled Shortcut; see below).
- **Keynote slide log**: one CSV per session in `keynote/`, e.g.
  `2026-09-26-T1430-slide-log.csv`, one row each time the slide changes.
- **Keep the computer awake**: the display doesn't sleep (an in-app power
  assertion, the same as `caffeinate -d`).
- **Delay screen saver**: the screen saver delay is set to 20 minutes, and your
  previous delay is restored when you stop. A delay that's already 20 minutes
  or longer, or "Never", is left alone. If the app crashes while it's on,
  the next launch restores the previous delay.

Turning it off undoes whatever that session turned on, and writes a final `STOPPED`
row to the CSV if a slideshow was playing. Changes in Settings apply the next
time you start.

Every toggle and its results are logged to `lecture-mode.log`, kept under
1 MB by dropping the oldest lines.

Menu: **Start/Stop Lecture Mode**, **Show Log Folder**, **Settings…**,
**Quit Lecture Mode**.

## Where logs go

`~/Library/Application Support/LectureMode/`:

```
lecture-mode.log
keynote/2026-09-26-T1430-slide-log.csv
```

## Build and run

Requires macOS 14 or later and **Xcode** (with the macOS 27 SDK, SwiftUI needs a compiler plugin that only ships with Xcode, not the command-line tools alone). `build.sh` uses `/Applications/Xcode.app` even if `xcode-select` points at the command-line tools.

```bash
./build.sh run
```

This builds `build/LectureMode.app` for both Apple Silicon and Intel, then launches it.
To build only one architecture (faster), use one of:

```bash
./build.sh --arch native run
```

`--arch arm64`, `--arch x86_64` and `--arch universal` (the default) also
work. The app is self-contained, so you can copy `build/LectureMode.app` to
`/Applications` or to another Mac.

## One-time setup

### 1. Do Not Disturb Shortcuts

macOS has no public API for Focus, so the app runs two Shortcuts by name,
`Lecture DND On` and `Lecture DND Off`. Both are bundled in the app (from
`Shortcuts/` in this repo). When the app launches and they're missing, it
asks whether to install them. Click **Install**, then **Add Shortcut** in
the Shortcuts app for each one. You can also install them any time from
**Settings… › Install Shortcuts…**, or by hand:

```bash
open "Shortcuts/Lecture DND On.shortcut" "Shortcuts/Lecture DND Off.shortcut"
```

Keep the names exactly as they are. If a Shortcut with that name already exists,
Shortcuts adds the new one as "Lecture DND On 1". Delete the old one and
rename the new one. To check:

```bash
shortcuts list | grep "Lecture DND"
```

### 2. Keynote permission

The first time Lecture Mode is on while Keynote is open, macOS asks whether
**Lecture Mode** may control **Keynote**. Allow it. The app is ad-hoc signed,
so **macOS asks again after every rebuild**. If you clicked "Don't Allow", turn it
back on under System Settings › Privacy & Security › Automation › Lecture Mode.

### 3. Open at login (optional)

Settings… › **Open at login**. If macOS asks for approval, allow it in
System Settings › General › Login Items.

## Slide log format

```
timestamp,filename,slide_number,slide_title
2026-09-26T14:30:05+0200,"01.2 - LLM capabilities.key",1,"Lecture 1.2"
2026-09-26T14:31:40+0200,"01.2 - LLM capabilities.key",2,"Recap"
2026-09-26T14:52:10+0200,"01.2 - LLM capabilities.key",STOPPED,
```

Works with both Keynote from Apple Creator Studio (`com.apple.Keynote`) and
the older iWork Keynote (`com.apple.iWork.Keynote`). The CSV is created on the
first logged slide, so a session without a slideshow leaves no file.

## Testing aids

```bash
open build/LectureMode.app --args --start --settings
```

- `--start` turns lecture mode on at launch. This really changes DND and the
  screen saver delay on the Mac it runs on.
- `--settings` opens the Settings window.
- `LectureMode --render-icons <dir>` writes the menu bar icons as PNGs.

Unit tests for the core logic (log trimming, CSV rows, power assertion,
screen saver delay against a throwaway preferences domain):

```bash
swift test
```
