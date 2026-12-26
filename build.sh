#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=.build/NetworkSpeedBar.app
mkdir -p "$app/Contents/"{MacOS,Resources}
sed -e 's/$(EXECUTABLE_NAME)/NetworkSpeedBar/g' \
    -e 's/$(PRODUCT_BUNDLE_IDENTIFIER)/com.github.HDH666.NetworkSpeedBar/g' \
    NetworkSpeedBar/Resources/Info.plist > "$app/Contents/Info.plist"
cp NetworkSpeedBar/Resources/AppIcon.icns "$app/Contents/Resources/"
swiftc -O -whole-module-optimization -target "$(uname -m)-apple-macosx13.0" \
    NetworkSpeedBar/*.swift NetworkSpeedBar/*/*.swift -o "$app/Contents/MacOS/NetworkSpeedBar"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
