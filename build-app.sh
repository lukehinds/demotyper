#!/usr/bin/env bash
# Builds DemoTyper.app into ./build.
# Signing: uses $SIGN_IDENTITY if set, otherwise the first "Apple Development" identity,
# otherwise ad-hoc. A stable identity matters: macOS ties the Accessibility grant to the
# code signature, so ad-hoc builds lose the permission on every rebuild.
set -euo pipefail
cd "$(dirname "$0")"

APP=build/DemoTyper.app
swift build -c release
BIN="$(swift build -c release --show-bin-path)/DemoTyper"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/DemoTyper"
cp Resources/Info.plist "$APP/Contents/Info.plist"

if [[ ! -f build/AppIcon.icns || scripts/make-icon.swift -nt build/AppIcon.icns ]]; then
  rm -rf build/AppIcon.iconset
  swift scripts/make-icon.swift build/AppIcon.iconset
  iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns
fi
cp build/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

if [[ -z "${SIGN_IDENTITY:-}" ]]; then
  SIGN_IDENTITY=$(security find-identity -v -p codesigning \
    | awk -F'"' '/Apple Development/ {print $2; exit}')
fi
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
echo "Signing with: $SIGN_IDENTITY"
codesign --force --options runtime --sign "$SIGN_IDENTITY" "$APP"

echo "Built $APP"
