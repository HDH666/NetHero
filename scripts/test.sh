#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
plutil -lint NetHero.xcodeproj/project.pbxproj
xmllint --noout NetHero.xcodeproj/xcshareddata/xcschemes/NetHero.xcscheme
./scripts/build.sh
[[ "$(lipo -archs .build/NetHero.app/Contents/MacOS/NetHero)" == arm64 ]]
sources=()
for file in NetHero/*.swift; do
    if [[ "$file" != NetHero/AppDelegate.swift ]]; then sources+=("$file"); fi
done
target=$(awk '$1 == "MACOSX_DEPLOYMENT_TARGET" {print $3}' App.xcconfig)
swiftc -target "arm64-apple-macosx$target" -D COMMAND_LINE_TESTS \
    "${sources[@]}" Tests/Regression.swift Tests/main.swift -o .build/tests
.build/tests

# Exercise clean builds and failure recovery in an isolated project copy.
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cp -R LICENSE App.xcconfig NetHero "$scratch/"
mkdir "$scratch/scripts"
cp scripts/build.sh "$scratch/scripts/"
cd "$scratch"
app=.build/NetHero.app
mkdir -p "$app/Contents/Resources"
touch "$app/Contents/Resources/obsolete.txt"
./scripts/build.sh
test ! -e "$app/Contents/Resources/obsolete.txt"
test -f "$app/Contents/Resources/AppIcon.icns"
# A failed rebuild must preserve the last verified bundle.
echo '#error("intentional failure")' >> NetHero/AppDelegate.swift
if ./scripts/build.sh > failure.log 2>&1; then exit 1; fi
grep -q 'intentional failure' failure.log
codesign --verify --strict "$app"
echo "Clean build and failed rebuild recovery passed."
