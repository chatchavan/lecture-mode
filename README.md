# Lecture Mode

A macOS menu bar app that toggles "lecture mode". While it's on:

- **The display stays awake** (an in-app power assertion, the same as `caffeinate -d`).
- **Do Not Disturb turns on** (by running a Shortcut you create once; see below).
- **Keynote slides are logged**: one CSV per session in `log/keynote/`, e.g.
  `2026-09-26-T1430-slide-log.csv`, one row each time the slide changes.

Turning it off releases the display lock, runs the "DND off" Shortcut and
writes a final `STOPPED` row if a slideshow was playing. Every toggle and its
results are logged to `log/lecture-mode.log`, which is kept under 1 MB by
dropping the oldest lines.

Menu: **Start/Stop Lecture Mode**, **Show Log Folder**, **Settings…** (Open at
login), **Quit Lecture Mode**.

## Build and run

Requires macOS 14 or later and **Xcode** (with the macOS 27 SDK, SwiftUI needs a compiler plugin that only ships with Xcode, not the command-line tools alone). `build.sh` uses `/Applications/Xcode.app` even if `xcode-select` points at the command-line tools.

```bash
./build.sh run
```

This builds `build/LectureMode.app` for both Apple Silicon and Intel, then launches it.
Logs go to the `log/` folder next to `build.sh`. That path is baked in at build
time, so rebuild if you move this folder.

## One-time setup

### 1. Do Not Disturb Shortcuts

macOS has no public API for Focus, so the app runs two Shortcuts by name.
Both are included in `Shortcuts/`. Install them with:

```bash
open "Shortcuts/Lecture DND On.shortcut" "Shortcuts/Lecture DND Off.shortcut"
```

(or double-click each file in Finder) and click **Add Shortcut** for each one.

The names must be exactly `Lecture DND On` and `Lecture DND Off`. If a
Shortcut with that name already exists, Shortcuts adds the new one as
"Lecture DND On 1". Delete the old one and rename the new one. To check:

```bash
shortcuts list | grep "Lecture DND"
```

If you'd rather build them by hand: each is a single **Set Focus** action
(*Do Not Disturb* → *Turn On* until *Turned Off*, and *Turn Off*).

If one is missing, the app shows a dialog once and logs
`dnd: FAILED ... not found`. Everything else keeps working.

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

- `--start` turns lecture mode on at launch.
- `--settings` opens the Settings window.
- `LectureMode --render-icons <dir>` writes the menu bar icons as PNGs.

Unit tests for the core logic (log trimming, CSV rows, power assertion):

```bash
swift test
```
