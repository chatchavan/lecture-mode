#!/bin/bash
# Builds build/LectureMode.app (ad-hoc signed).
#
#   ./build.sh                  universal app (arm64 + x86_64)
#   ./build.sh --arch native    only this Mac's architecture (faster)
#   ./build.sh --arch arm64     only arm64 (or x86_64)
#   ./build.sh run              build, quit any running copy, and launch it
#
# Options can be combined: ./build.sh --arch native run
# Needs Xcode (the macOS 27 SDK's SwiftUI macros aren't in the command-line tools).

set -euo pipefail

ARCHS=(arm64 x86_64)
RUN=0
while [ $# -gt 0 ]; do
    case "$1" in
        --arch)
            [ $# -ge 2 ] || { echo "--arch needs a value: arm64, x86_64, native or universal" >&2; exit 1; }
            case "$2" in
                arm64|x86_64) ARCHS=("$2") ;;
                native) ARCHS=("$(uname -m)") ;;
                universal) ARCHS=(arm64 x86_64) ;;
                *) echo "Unknown arch '$2' (use arm64, x86_64, native or universal)" >&2; exit 1 ;;
            esac
            shift 2 ;;
        run) RUN=1; shift ;;
        -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
        *) echo "Unknown option '$1' (see ./build.sh --help)" >&2; exit 1 ;;
    esac
done

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

# Newer SDKs need SwiftUI's macro plugin, which only ships with Xcode. If
# Xcode is installed but the command-line tools are selected, use Xcode.
if [ -z "${DEVELOPER_DIR:-}" ] && [[ "$(xcode-select -p 2>/dev/null)" == *CommandLineTools* ]] \
    && [ -d /Applications/Xcode.app/Contents/Developer ]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
echo "Using toolchain: ${DEVELOPER_DIR:-$(xcode-select -p)}"

VERSION="0.1.0"
BUILD="$(date +%Y%m%d%H%M)"
APP="$DIR/build/LectureMode.app"

# Build each arch separately, then lipo (SwiftPM's multi-arch build needs xcbuild).
bins=()
for arch in "${ARCHS[@]}"; do
    swift build -c release --triple "${arch}-apple-macosx14.0" --scratch-path ".build/$arch"
    bins+=(".build/$arch/release/LectureMode")
done

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Shortcuts"
lipo -create "${bins[@]}" -output "$APP/Contents/MacOS/LectureMode"
# DND Shortcuts, offered for install when missing.
cp Shortcuts/*.shortcut "$APP/Contents/Resources/Shortcuts/"

sed -e "s#__VERSION__#$VERSION#" \
    -e "s#__BUILD__#$BUILD#" \
    Resources/Info.plist.template > "$APP/Contents/Info.plist"
plutil -lint -s "$APP/Contents/Info.plist"

# Ad-hoc signature: macOS will re-ask for Keynote (Automation) permission
# after each rebuild, since the signature changes.
codesign --force --sign - "$APP"

echo "Built $APP ($(lipo -archs "$APP/Contents/MacOS/LectureMode"))"

if [ "$RUN" = 1 ]; then
    pkill -x LectureMode 2>/dev/null && sleep 0.5 || true
    open "$APP"
fi
