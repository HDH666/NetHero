#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build
swiftc NetworkSpeedBar/Core/*.swift NetworkSpeedBar/Model/*.swift Tests/main.swift -o .build/tests
.build/tests
