#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build
stage=$(mktemp -d .build/stage.XXXXXXXX)
trap 'rm -rf "$stage"' EXIT
app="$stage/NetworkSpeedBar.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
# Read the same simple key/value settings used by the Xcode target.
setting() {
    awk -v key="$1" '$1 == key && $2 == "=" && NF == 3 {print $3; found=1} END {exit !found}' App.xcconfig
}
target=$(setting MACOSX_DEPLOYMENT_TARGET)
bundle=$(setting PRODUCT_BUNDLE_IDENTIFIER)
build=$(setting CURRENT_PROJECT_VERSION)
version=$(setting MARKETING_VERSION)
swift=$(setting SWIFT_VERSION)
plist="$app/Contents/Info.plist"
cp NetworkSpeedBar/Resources/Info.plist "$plist"
plutil -replace CFBundleExecutable -string NetworkSpeedBar "$plist"
plutil -replace CFBundleIdentifier -string "$bundle" "$plist"
plutil -replace CFBundleVersion -string "$build" "$plist"
plutil -replace CFBundleShortVersionString -string "$version" "$plist"
plutil -replace LSMinimumSystemVersion -string "$target" "$plist"
cp NetworkSpeedBar/Resources/AppIcon.icns "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/"
binary="$app/Contents/MacOS/NetworkSpeedBar"
compile() {
    swiftc -swift-version "$swift" -O -whole-module-optimization \
        -target "$1-apple-macosx$target" NetworkSpeedBar/*.swift -o "$2"
}
case "${1:-}" in
    "") compile "$(uname -m)" "$binary" ;;
    --universal)
        compile arm64 "$stage/arm64"
        compile x86_64 "$stage/x86_64"
        lipo -create "$stage/arm64" "$stage/x86_64" -output "$binary"
        ;;
    *) echo "Usage: ./build.sh [--universal]" >&2; exit 2 ;;
esac
codesign --force --sign - "$app"
codesign --verify --strict "$app"

# Keep the previous bundle intact until its replacement passes verification.
dest=.build/NetworkSpeedBar.app
if [[ -e "$dest" ]]; then mv "$dest" "$stage/previous.app"; fi
if ! mv "$app" "$dest"; then
    if [[ -d "$stage/previous.app" ]]; then mv "$stage/previous.app" "$dest"; fi
    exit 1
fi
