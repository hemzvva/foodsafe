#!/usr/bin/env bash
# Proves that tools/check_banned_api.sh finds every row of
# 03-ENGINEERING/CODING-STANDARDS.md §2 and lets a clean file pass.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHECK="$ROOT/tools/check_banned_api.sh"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/foodsafe-banned.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

fail() {
    echo "selftest: FAIL $*" >&2
    exit 1
}

core="$TMP/Packages/FoodSafeKit/Sources/FoodSafeCore"
data="$TMP/Packages/FoodSafeKit/Sources/FoodSafeData"
features="$TMP/Packages/FoodSafeKit/Sources/FoodSafeFeatures"
services="$TMP/Packages/FoodSafeKit/Sources/FoodSafeServices"
tests="$TMP/Packages/FoodSafeKit/Tests/FoodSafeCoreTests"
app="$TMP/App/Sources"
mkdir -p "$core" "$data" "$features" "$services" "$tests" "$app"

write() { # path, line
    printf '%s\n' "$2" > "$1"
}

# One file per rule, in a path that the rule covers.
write "$TMP/all-01.swift" 'let a = "DispatchQueue.main.async"'
mkdir -p "$TMP/Packages/FoodSafeKit/Sources/FoodSafeCore"
write "$core/X02.swift" 'func f() { Task.detached {} }'
write "$core/X03.swift" 'let d = Date()'
write "$features/X04.swift" 'let c = Calendar.current'
write "$core/X05.swift" 'let id = UUID()'
write "$core/X06.swift" 'let x = try! something()'
write "$core/X07.swift" 'let s = URLSession.shared'
write "$core/X08.swift" 'let u = UserDefaults.standard'
write "$core/X09.swift" 'let d = Decimal(string: "1")'
write "$features/X10.swift" 'let s = String(format: "%d", 1)'
write "$core/X11.swift" 'import Firebase'
write "$core/X12.swift" 'struct X: @unchecked Sendable {}'
write "$core/X13.swift" '@preconcurrency import Foundation'
write "$core/X14.swift" 'let r = a.localizedCompare(b)'
write "$core/X15.swift" 'print("x")'

for file in "$TMP"/*.swift; do
    mv "$file" "$app/$(basename "$file")"
done

OUT="$(bash "$CHECK" "$TMP" 2>&1)" && fail "the checker passed a root full of banned calls"
for id in X-01 X-02 X-03 X-04 X-05 X-06 X-07 X-08 X-09 X-10 X-11 X-12 X-13 X-14 X-15; do
    printf '%s\n' "$OUT" | grep -q "^$id " || fail "$id was not found"
done

CLEAN="$TMP/clean"
mkdir -p "$CLEAN/Packages/FoodSafeKit/Sources/FoodSafeCore" "$CLEAN/App/Sources"
write "$CLEAN/Packages/FoodSafeKit/Sources/FoodSafeCore/Clean.swift" 'struct Clean { let value = 1 }'
write "$CLEAN/App/Sources/CleanApp.swift" 'enum CleanApp {}'
bash "$CHECK" "$CLEAN" > /dev/null || fail "the checker failed a clean root"

EXEMPT="$TMP/exempt"
mkdir -p "$EXEMPT/Packages/FoodSafeKit/Sources/FoodSafeCore" \
    "$EXEMPT/Packages/FoodSafeKit/Sources/FoodSafeServices/Diagnostics" \
    "$EXEMPT/Packages/FoodSafeKit/Tests/FoodSafeCoreTests"
write "$EXEMPT/Packages/FoodSafeKit/Sources/FoodSafeCore/DecimalSupport.swift" 'let d = Decimal(string: "1")'
write "$EXEMPT/Packages/FoodSafeKit/Sources/FoodSafeServices/Diagnostics/MetricKitDiagnosticsSource.swift" 'final class M: @unchecked Sendable {}'
write "$EXEMPT/Packages/FoodSafeKit/Tests/FoodSafeCoreTests/Test.swift" 'let a = try! f(); print("x")'
bash "$CHECK" "$EXEMPT" > /dev/null || fail "an exemption was not honoured"

echo "selftest: OK"
