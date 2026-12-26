#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
plutil -lint NetworkSpeedBar.xcodeproj/project.pbxproj
xmllint --noout NetworkSpeedBar.xcodeproj/xcshareddata/xcschemes/NetworkSpeedBar.xcscheme
./scripts/build.sh
[[ "$(lipo -archs .build/NetworkSpeedBar.app/Contents/MacOS/NetworkSpeedBar)" == arm64 ]]
sources=()
for file in NetworkSpeedBar/*.swift; do
    if [[ "$file" != NetworkSpeedBar/AppDelegate.swift ]]; then sources+=("$file"); fi
done
target=$(awk '$1 == "MACOSX_DEPLOYMENT_TARGET" {print $3}' App.xcconfig)
swiftc -target "arm64-apple-macosx$target" -D COMMAND_LINE_TESTS \
    "${sources[@]}" Tests/Regression.swift Tests/main.swift -o .build/tests
.build/tests

# Exercise clean builds and failure recovery in an isolated project copy.
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cp -R LICENSE App.xcconfig NetworkSpeedBar "$scratch/"
mkdir "$scratch/scripts"
cp scripts/build.sh "$scratch/scripts/"
cd "$scratch"
app=.build/NetworkSpeedBar.app
mkdir -p "$app/Contents/Resources"
touch "$app/Contents/Resources/obsolete.txt"
./scripts/build.sh
test ! -e "$app/Contents/Resources/obsolete.txt"
test -f "$app/Contents/Resources/AppIcon.icns"
# A failed rebuild must preserve the last verified bundle.
echo '#error("intentional failure")' >> NetworkSpeedBar/AppDelegate.swift
if ./scripts/build.sh > failure.log 2>&1; then exit 1; fi
grep -q 'intentional failure' failure.log
codesign --verify --strict "$app"
echo "Clean build and failed rebuild recovery passed."
