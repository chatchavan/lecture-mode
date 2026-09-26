#!/bin/bash
# Builds build/LectureMode.app (universal arm64 + x86_64, ad-hoc signed).
#
#   ./build.sh          build the app
#   ./build.sh run      build, quit any running copy, and launch it
#
# Needs only Apple's command-line tools (xcode-select --install), not Xcode.
# Logs go to <this folder>/log, baked into the app's Info.plist.

set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

VERSION="0.1.0"
BUILD="$(date +%Y%m%d%H%M)"
APP="$DIR/build/LectureMode.app"

# SwiftPM without Xcode can't build several arches in one go: build each, then lipo.
bins=()
for arch in arm64 x86_64; do
    swift build -c release --triple "${arch}-apple-macosx14.0" --scratch-path ".build/$arch"
    bins+=(".build/$arch/release/LectureMode")
done

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
lipo -create "${bins[@]}" -output "$APP/Contents/MacOS/LectureMode"

LOG_DIR_ESCAPED=$(printf '%s' "$DIR/log" | sed 's/[&#\\]/\\&/g')
sed -e "s#__VERSION__#$VERSION#" \
    -e "s#__BUILD__#$BUILD#" \
    -e "s#__LOG_DIR__#$LOG_DIR_ESCAPED#" \
    Resources/Info.plist.template > "$APP/Contents/Info.plist"
plutil -lint -s "$APP/Contents/Info.plist"

# Ad-hoc signature: macOS will re-ask for Keynote (Automation) permission
# after each rebuild, since the signature changes.
codesign --force --sign - "$APP"

echo "Built $APP ($(lipo -archs "$APP/Contents/MacOS/LectureMode"))"

if [ "${1:-}" = "run" ]; then
    pkill -x LectureMode 2>/dev/null && sleep 0.5 || true
    open "$APP"
fi
