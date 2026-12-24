#!/bin/bash
# ./build.sh            build "build/Menu Drawer.app"
# ./build.sh install    build, copy to /Applications and open
#                       (macOS only keeps this app's own icon visible when it runs from there)
# ./build.sh release    build, sign with Developer ID, have Apple notarize it, and make a .dmg
#                       (needs a "Developer ID Application" certificate, and a login saved with
#                       "xcrun notarytool store-credentials menu-drawer")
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
if [[ "${1:-}" == release ]]; then
    codesign --force --options runtime --timestamp --sign "Developer ID Application" "$APP"
else
    codesign --force --sign - "$APP"
fi
echo "Built $APP"

notarize() { # <file to upload> <file to attach the approval to>
    xcrun notarytool submit "$1" --keychain-profile menu-drawer --wait | tee build/notarize.log
    grep -q "status: Accepted" build/notarize.log
    xcrun stapler staple "$2"
}

if [[ "${1:-}" == release ]]; then
    VERSION=$(plutil -extract CFBundleShortVersionString raw Info.plist)
    DMG="build/Menu-Drawer-$VERSION.dmg"
    # The app is approved on its own first, so it also opens offline once copied out of the .dmg.
    ditto -c -k --keepParent "$APP" build/notarize.zip
    notarize build/notarize.zip "$APP"
    rm -rf build/dmg "$DMG"
    mkdir build/dmg
    ditto "$APP" "build/dmg/Menu Drawer.app"
    ln -s /Applications build/dmg/Applications
    hdiutil create -quiet -volname "Menu Drawer" -srcfolder build/dmg -format UDZO "$DMG"
    codesign --timestamp --sign "Developer ID Application" "$DMG"
    notarize "$DMG" "$DMG"
    rm -rf build/dmg build/notarize.zip
    echo "Ready to publish: $DMG"
fi

if [[ "${1:-}" == install ]]; then
    pkill -x MenuDrawer || true
    rm -rf "/Applications/Menu Drawer.app"
    ditto "$APP" "/Applications/Menu Drawer.app"
    open "/Applications/Menu Drawer.app"
fi
