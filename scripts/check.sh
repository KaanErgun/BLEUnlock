#!/bin/bash
# Local verification gate: unsigned Debug build of the app (Launcher is embedded).
# There is no test target yet, so this proves compilation only.
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -project BLEUnlock.xcodeproj -scheme BLEUnlock -configuration Debug \
    -derivedDataPath build/check CODE_SIGNING_ALLOWED=NO -quiet build
echo "check: OK"
