#!/usr/bin/env bash
# Release check (BUILD-ENVIRONMENT §7). Usage: bash tools/release_check.sh <FoodSafe.app>
# Runs the checks in order and stops at the first problem, naming it, with exit 1.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1:?usage: release_check.sh <FoodSafe.app>}"
PLIST="$APP/Info.plist"

fail() {
  echo "release_check: FAILED at check $1: $2" >&2
  exit 1
}

# plist_value KEY: prints the value of a top-level key of the built Info.plist, or nothing when it is missing.
plist_value() {
  python3 -I -c '
import plistlib, sys
with open(sys.argv[1], "rb") as f:
    value = plistlib.load(f).get(sys.argv[2])
print("" if value is None else value)
' "$PLIST" "$1"
}

[ -f "$PLIST" ] || fail 1 "no Info.plist in $APP"

# 1. The three values of the owner's variables are present and not empty.
for key in FSSupportEmail FSPrivacyURL FSSupportURL; do
  [ -n "$(plist_value "$key")" ] || fail 1 "$key is missing or empty in Info.plist"
done

# 2. The alarm permission text is present and no other usage description is declared.
[ -n "$(plist_value NSAlarmKitUsageDescription)" ] || fail 2 "NSAlarmKitUsageDescription is missing or empty"
extra="$(python3 -I -c '
import plistlib, sys
with open(sys.argv[1], "rb") as f:
    keys = plistlib.load(f)
print(" ".join(k for k in keys if k.endswith("UsageDescription") and k != "NSAlarmKitUsageDescription"))
' "$PLIST")"
[ -z "$extra" ] || fail 2 "a usage description the privacy answers do not cover: $extra"

# 3. The privacy manifest is in the bundle. Its content is compared with 04-APP-STORE/ from T-21 on.
[ -f "$APP/PrivacyInfo.xcprivacy" ] || fail 3 "PrivacyInfo.xcprivacy is not in the bundle"

# 4. No entitlements file and no iCloud capability.
if find "$ROOT" -name '*.entitlements' -not -path '*/build/*' -not -path '*/.git/*' | grep -q .; then
  fail 4 "an entitlements file is in the repository"
fi
if grep -q 'CODE_SIGN_ENTITLEMENTS' "$ROOT/project.yml"; then
  fail 4 "project.yml sets an entitlements file"
fi

# 5. The test wiring is absent from the Release binary.
BIN="$APP/FoodSafe"
[ -f "$BIN" ] || fail 5 "the app binary is not in the bundle"
if grep -aq -e 'FoodSafeFakes' -e 'FoodSafeUITest' "$BIN"; then
  fail 5 "the test wiring is in the Release binary"
fi

# 6. The version and the build number are set, and the build number is higher than the last uploaded one.
version="$(plist_value CFBundleShortVersionString)"
build="$(plist_value CFBundleVersion)"
[ -n "$version" ] && [ -n "$build" ] || fail 6 "the marketing version or the build number is not set"
[[ "$build" =~ ^[0-9]+$ ]] || fail 6 "the build number is not a whole number: $build"
if [ -n "${LAST_UPLOADED_BUILD:-}" ] && [ "$build" -le "$LAST_UPLOADED_BUILD" ]; then
  fail 6 "build $build is not higher than the last uploaded build $LAST_UPLOADED_BUILD"
fi

# 7. The kit checks pass.
python3 -I "$ROOT/tools/kit_check.py" | tail -n 1 | grep -qx 'kit_check: OK' \
  || fail 7 "kit_check does not end with kit_check: OK"

echo "release_check: OK"
