#!/bin/bash
set -euo pipefail
if [[ $# -gt 1 ]]; then echo "Usage: ./scripts/package-dmg.sh [release.zip]" >&2; exit 2; fi
archive=""
if [[ $# == 1 ]]; then archive="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; fi
cd "$(dirname "$0")/.."
mkdir -p .build/release
stage=$(mktemp -d .build/dmg.XXXXXXXX)
trap 'rm -rf "$stage"' EXIT
if [[ -n "$archive" ]]; then
    ditto -x -k "$archive" "$stage/input"
    app="$stage/input/NetworkSpeedBar.app"
else
    ./scripts/build.sh
    app=.build/NetworkSpeedBar.app
fi

plist="$app/Contents/Info.plist"
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
bundle=$(plutil -extract CFBundleIdentifier raw "$plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Invalid app version" >&2; exit 1; }
[[ "$bundle" == "$(awk '$1 == "PRODUCT_BUNDLE_IDENTIFIER" {print $3}' App.xcconfig)" ]]
[[ "$(lipo -archs "$app/Contents/MacOS/NetworkSpeedBar")" == arm64 ]]
codesign --verify --deep --strict "$app"

tools=.build/dmg-tools
if [[ ! -x "$tools/bin/python" ]]; then python3 -m venv "$tools"; fi
"$tools/bin/python" -m pip install --disable-pip-version-check -q \
    dmgbuild==1.6.5 ds-store==1.3.4 mac-alias==2.2.4
name="NetworkSpeedBar-$version-arm64.dmg"
"$tools/bin/python" -m dmgbuild -s scripts/dmg.py -D "app=$PWD/$app" \
    NetworkSpeedBar "$stage/$name"
hdiutil verify -quiet "$stage/$name"
(cd "$stage" && shasum -a 256 "$name" > "$name.sha256")
mv "$stage/$name" "$stage/$name.sha256" .build/release/
echo "Created .build/release/$name"
