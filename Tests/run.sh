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
    xcrun swiftc -module-cache-path build/check/ModuleCache "${sources[@]}" "$test_file" -o "$binary"
    "$binary"
done
echo "test suites: ${#test_files[@]} passed"
