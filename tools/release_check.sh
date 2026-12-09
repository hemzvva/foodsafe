#!/usr/bin/env bash
# The seven release checks of 03-ENGINEERING/BUILD-ENVIRONMENT.md §7.
# Usage: bash tools/release_check.sh <path-to-FoodSafe.app>
#   LAST_UPLOADED_BUILD=<number>   the last build number uploaded (0 for the first)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_PATH="${1:-${APP_PATH:-}}"

fail() {
    local check="$1"
    shift
    printf 'release_check: %s/7 %s\n' "$check" "$*" >&2
    exit 1
}

[ -n "$APP_PATH" ] || fail 1 "no app path; pass the built FoodSafe.app as the first argument"
[ -d "$APP_PATH" ] || fail 1 "no app at $APP_PATH"
PLIST="$APP_PATH/Info.plist"
[ -f "$PLIST" ] || fail 1 "no Info.plist in $APP_PATH"

plist_value() {
    /usr/libexec/PlistBuddy -c "Print :$1" "$PLIST" 2>/dev/null || true
}

# 1. The three owner values are present, substituted and not empty.
for key in FSSupportEmail FSPrivacyURL FSSupportURL; do
    value="$(plist_value "$key")"
    [ -n "$value" ] || fail 1 "$key is empty in the built Info.plist"
    if printf '%s' "$value" | grep -qF '$('; then
        fail 1 "$key was not substituted in the built Info.plist: $value"
    fi
done

# 2. The alarm text is present and it is the only permission text.
alarm_text="$(plist_value NSAlarmKitUsageDescription)"
[ -n "$alarm_text" ] || fail 2 "NSAlarmKitUsageDescription is empty"
usage_keys="$(python3 -I - "$PLIST" <<'PY'
import plistlib
import sys

with open(sys.argv[1], "rb") as handle:
    info = plistlib.load(handle)
keys = sorted(key for key in info if key.endswith("UsageDescription"))
print("\n".join(keys))
PY
)"
[ "$usage_keys" = "NSAlarmKitUsageDescription" ] \
    || fail 2 "the usage descriptions are ${usage_keys//$'\n'/, } (expected only NSAlarmKitUsageDescription)"

# 3. The privacy manifest is in the bundle and matches the store pack.
manifest="$APP_PATH/PrivacyInfo.xcprivacy"
reference="$ROOT/04-APP-STORE/PrivacyInfo.xcprivacy"
[ -f "$manifest" ] || fail 3 "PrivacyInfo.xcprivacy is not in the app bundle"
[ -f "$reference" ] || fail 3 "04-APP-STORE/PrivacyInfo.xcprivacy is missing (written by card T-21)"
cmp -s "$manifest" "$reference" || fail 3 "the bundled privacy manifest differs from 04-APP-STORE/PrivacyInfo.xcprivacy"

# 4. The project declares no entitlements file and no iCloud capability.
if grep -InE 'CODE_SIGN_ENTITLEMENTS|com\.apple\.developer\.icloud|iCloud' "$ROOT/project.yml" > /dev/null; then
    fail 4 "project.yml declares an entitlements file or iCloud"
fi

# 5. The debug launch argument and the fakes are absent from the Release binary.
binary="$APP_PATH/FoodSafe"
[ -f "$binary" ] || fail 5 "no FoodSafe binary in $APP_PATH"
if strings "$binary" | grep -q -- '-FoodSafeUITest'; then
    fail 5 "the debug launch argument is in the Release binary"
fi
if strings "$binary" | grep -q 'FoodSafeFakes'; then
    fail 5 "FoodSafeFakes is in the Release binary"
fi

# 6. The version is set and the build number is higher than the last upload.
version="$(plist_value CFBundleShortVersionString)"
build="$(plist_value CFBundleVersion)"
[ -n "$version" ] || fail 6 "CFBundleShortVersionString is empty"
case "$build" in
    ''|*[!0-9]*) fail 6 "CFBundleVersion is not a whole number: $build" ;;
esac
last="${LAST_UPLOADED_BUILD:-}"
[ -n "$last" ] || fail 6 "LAST_UPLOADED_BUILD is not set (use 0 for the first upload)"
case "$last" in
    *[!0-9]*) fail 6 "LAST_UPLOADED_BUILD is not a whole number: $last" ;;
esac
[ "$build" -gt "$last" ] || fail 6 "build $build is not higher than the last uploaded build $last"

# 7. The kit is green.
kit_output="$(cd "$ROOT" && python3 -I tools/kit_check.py 2>&1)" || {
    fail 7 "kit_check failed: $(printf '%s\n' "$kit_output" | tail -1)"
}
last_line="$(printf '%s\n' "$kit_output" | tail -1)"
[ "$last_line" = "kit_check: OK" ] || fail 7 "kit_check's last line is: $last_line"

printf 'release_check: OK (7/7)\n'
