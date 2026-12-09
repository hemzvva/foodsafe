#!/usr/bin/env bash
# Self-test of check_banned_api.sh (CODING-STANDARDS §2). One file holds a line for each rule; the check must find
# every rule id. A clean file must pass.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
CHECK="$HERE/check_banned_api.sh"
CORE=Packages/FoodSafeKit/Sources/FoodSafeCore
TMP="$(mktemp -d)"
CLEAN="$(mktemp -d)"
trap 'rm -rf "$TMP" "$CLEAN"' EXIT

mkdir -p "$TMP/$CORE" "$CLEAN/$CORE"
cat > "$TMP/$CORE/Hits.swift" <<'SWIFT'
DispatchQueue.main.async {}
let t = Task.detached {}
let d = Date()
let c = Calendar.current
let u = UUID()
let v = try! parse()
let s = URLSession.shared
let p = UserDefaults.standard
let n = Decimal(string: "1")
let f = String(format: "%d", 1)
import Alamofire
final class Box: @unchecked Sendable {}
nonisolated(unsafe) var x = 1
let r = a.localizedCompare(b)
print("x")
SWIFT
echo 'let total = 1 + 1' > "$CLEAN/$CORE/Clean.swift"

failed=0
if out="$(BANNED_ROOT="$TMP" bash "$CHECK" 2>&1)"; then
  echo "selftest: the check passed a file with banned API"
  failed=1
fi
for n in $(seq -w 1 15); do
  id="X-$n"
  if ! grep -q "^$id: " <<<"$out"; then
    echo "selftest: $id was not found"
    failed=1
  fi
done

if ! BANNED_ROOT="$CLEAN" bash "$CHECK" > /dev/null; then
  echo "selftest: a clean file failed the check"
  failed=1
fi

if [ "$failed" -ne 0 ]; then
  echo "check_banned_api_selftest: FAILED" >&2
  exit 1
fi
echo "check_banned_api_selftest: OK"
