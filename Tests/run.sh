#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
shopt -s nullglob

test_files=(Tests/*/main.swift)
sources=(BLEUnlock/*Policy.swift BLEUnlock/*Logic.swift)
if [ "${#test_files[@]}" -eq 0 ]; then
    echo "tests: FAIL (no Tests/*/main.swift files)" >&2
    exit 1
fi
if [ "${#sources[@]}" -eq 0 ]; then
    echo "tests: FAIL (no pure Policy.swift or Logic.swift sources)" >&2
    exit 1
fi

mkdir -p build/check/tests build/check/ModuleCache
for test_file in "${test_files[@]}"; do
    suite="$(basename "$(dirname "$test_file")")"
    binary="build/check/tests/$suite"
    suite_sources=("${sources[@]}")
    if [ "$suite" = DeviceRuleStore ] || [ "$suite" = AppRuntime ]; then
        suite_sources+=("BLEUnlock/DeviceRuleStore.swift")
    fi
    case "$suite" in
        PasswordStore) suite_sources+=("BLEUnlock/PasswordStore.swift") ;;
        LEDeviceInfo) suite_sources+=("BLEUnlock/LEDeviceInfo.swift") ;;
        UpdateCheck) suite_sources+=("BLEUnlock/checkUpdate.swift") ;;
    esac
    if [ "$suite" = SafeZoneStore ] || [ "$suite" = SafeZoneMonitor ] || [ "$suite" = DeviceRuleStore ]; then
        suite_sources+=("BLEUnlock/SafeZoneStore.swift")
    fi
    if [ "$suite" = SafeZoneMonitor ]; then
        suite_sources+=("BLEUnlock/SafeZoneMonitor.swift")
    fi
    if [ "$suite" = AppRuntime ] || [ "$suite" = BLESampling ]; then
        python3 Tests/AppRuntime/extract.py "$suite"
        suite_sources+=("build/check/tests/${suite}Methods.swift")
    fi
    xcrun swiftc -module-cache-path build/check/ModuleCache "${suite_sources[@]}" "$test_file" -o "$binary"
    "$binary"
done
echo "test suites: ${#test_files[@]} passed"
