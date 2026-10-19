#!/bin/bash
# Local verification gate: unsigned app build, localization parity, and pure logic tests.
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -project BLEUnlock.xcodeproj -scheme BLEUnlock -configuration Debug \
    -derivedDataPath build/check CODE_SIGNING_ALLOWED=NO -quiet build
python3 scripts/check-localization.py
./Tests/run.sh
if grep -En '(^|[^[:alnum:]_])print[[:space:]]*\(' BLEUnlock/*.swift; then
    echo "source guards: FAIL (use structured, non-sensitive diagnostics)" >&2
    exit 1
fi
if grep -En '^import ' BLEUnlock/*Policy.swift; then
    echo "source guards: FAIL (decision policies must use the Swift standard library only)" >&2
    exit 1
fi
echo "source guards: OK"
echo "check: OK"
