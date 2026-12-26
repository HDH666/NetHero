#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cp -R LICENSE App.xcconfig build.sh NetworkSpeedBar "$scratch/"
cd "$scratch"
app=.build/NetworkSpeedBar.app
mkdir -p "$app/Contents/Resources"
touch "$app/Contents/Resources/obsolete.txt"
./build.sh
test ! -e "$app/Contents/Resources/obsolete.txt"
test -f "$app/Contents/Resources/AppIcon.icns"
# A failed rebuild must preserve the last verified bundle.
echo '#error("intentional failure")' >> NetworkSpeedBar/AppDelegate.swift
if ./build.sh > failure.log 2>&1; then exit 1; fi
grep -q 'intentional failure' failure.log
codesign --verify --strict "$app"
echo "Clean build and failed rebuild recovery passed."
