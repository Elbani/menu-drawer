#!/bin/bash
# ./build.sh            build "build/Menu Drawer.app"
# ./build.sh install    build, copy to /Applications and open
#                       (macOS only keeps this app's own icon visible when it runs from there)
set -euo pipefail
cd "$(dirname "$0")"
TARGET="$(uname -m)-apple-macos27.0"
APP="build/Menu Drawer.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
xcrun clang -c -O2 -fobjc-arc -Wall -target "$TARGET" Sources/MenuBarConcealment.m -o build/concealment.o
xcrun swiftc -swift-version 5 -O -target "$TARGET" -import-objc-header Sources/MenuBarConcealment.h \
    Sources/*.swift build/concealment.o -o "$APP/Contents/MacOS/MenuDrawer"
cp Info.plist "$APP/Contents/"
xcrun swift Tools/make-icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == install ]]; then
    pkill -x MenuDrawer || true
    rm -rf "/Applications/Menu Drawer.app"
    ditto "$APP" "/Applications/Menu Drawer.app"
    open "/Applications/Menu Drawer.app"
fi
