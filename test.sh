#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
plutil -lint NetworkSpeedBar.xcodeproj/project.pbxproj
xmllint --noout NetworkSpeedBar.xcodeproj/xcshareddata/xcschemes/NetworkSpeedBar.xcscheme
./build.sh
sources=()
for file in NetworkSpeedBar/*.swift; do
    if [[ "$file" != NetworkSpeedBar/AppDelegate.swift ]]; then sources+=("$file"); fi
done
swiftc -D COMMAND_LINE_TESTS "${sources[@]}" Tests/Regression.swift Tests/main.swift -o .build/tests
.build/tests
bash Tests/Build.sh
