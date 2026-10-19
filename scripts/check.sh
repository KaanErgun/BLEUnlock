#!/bin/bash
# Local verification gate: unsigned app build, localization parity, and pure logic tests.
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -project BLEUnlock.xcodeproj -scheme BLEUnlock -configuration Debug \
    -derivedDataPath build/check CODE_SIGNING_ALLOWED=NO -quiet build
python3 scripts/check-localization.py
./Tests/run.sh
echo "check: OK"
