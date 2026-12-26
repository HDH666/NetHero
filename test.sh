#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
plutil -lint NetworkSpeedBar.xcodeproj/project.pbxproj
xmllint --noout NetworkSpeedBar.xcodeproj/xcshareddata/xcschemes/NetworkSpeedBar.xcscheme
./build.sh
[[ "$(lipo -archs .build/NetworkSpeedBar.app/Contents/MacOS/NetworkSpeedBar)" == arm64 ]]
sources=()
for file in NetworkSpeedBar/*.swift; do
    if [[ "$file" != NetworkSpeedBar/AppDelegate.swift ]]; then sources+=("$file"); fi
done
target=$(awk '$1 == "MACOSX_DEPLOYMENT_TARGET" {print $3}' App.xcconfig)
swiftc -target "arm64-apple-macosx$target" -D COMMAND_LINE_TESTS \
    "${sources[@]}" Tests/Regression.swift Tests/main.swift -o .build/tests
.build/tests
bash Tests/Build.sh
