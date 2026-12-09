#!/usr/bin/env bash
# Banned-API check (CODING-STANDARDS §2). Prints `X-nn: file:line: text` for every hit and exits 1 when there is one.
# BANNED_ROOT overrides the repository root; the self-test uses it.
set -euo pipefail

ROOT="${BANNED_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
cd "$ROOT"

PKG=Packages/FoodSafeKit/Sources
CORE=$PKG/FoodSafeCore
DATA=$PKG/FoodSafeData
FEATURES=$PKG/FoodSafeFeatures
ALL=(Packages App)
SOURCES=($PKG App/Sources)
hits=0

# scan ID PATTERN EXCLUDE DIR...: greps the Swift files under the existing DIRs for an extended regex.
# EXCLUDE is a regex for lines to drop (empty for none).
scan() {
  local id="$1" pattern="$2" exclude="$3"
  shift 3
  local dirs=() d out
  for d in "$@"; do
    [ -d "$d" ] && dirs+=("$d")
  done
  [ "${#dirs[@]}" -gt 0 ] || return 0
  out=$(grep -rEn --include='*.swift' --exclude-dir=.build --exclude-dir=DerivedData -e "$pattern" "${dirs[@]}" || true)
  if [ -n "$exclude" ] && [ -n "$out" ]; then
    out=$(printf '%s\n' "$out" | grep -Ev "$exclude" || true)
  fi
  if [ -n "$out" ]; then
    printf '%s\n' "$out" | sed "s/^/$id: /"
    hits=$((hits + 1))
  fi
}

scan X-01 'DispatchQueue\.main\.async' '' "${ALL[@]}"
scan X-02 'Task\.detached' '' "${ALL[@]}"
scan X-03 '(^|[^A-Za-z0-9_])Date\(\)' '' "$CORE" "$DATA" "$FEATURES"
scan X-04 'Calendar\.current|TimeZone\.current|Locale\.current' '' "$CORE" "$DATA" "$FEATURES"
scan X-05 'UUID\(\)' '' "$CORE"
scan X-06 '(^|[^A-Za-z0-9_])try!|(^|[^A-Za-z0-9_])as!|fatalError\(|precondition\(|preconditionFailure\(|assert\(' '' "${SOURCES[@]}"
scan X-07 'URLSession|NWConnection|CFNetwork' '' "${ALL[@]}"
scan X-08 'UserDefaults|@AppStorage|@SceneStorage' '' "${ALL[@]}"
scan X-09 'Decimal\(string:' 'DecimalSupport\.swift' "$CORE"
scan X-10 'String\(format:|NumberFormatter|\.formatted\(' '' "$CORE" "$FEATURES"
scan X-11 'import[[:space:]]+(Alamofire|Firebase|Sentry|Crashlytics|Mixpanel|Amplitude)' '' "${ALL[@]}"
scan X-12 '@unchecked Sendable' 'MetricKitDiagnosticsSource\.swift' "${ALL[@]}"
scan X-13 'nonisolated\(unsafe\)|@preconcurrency' '' "${ALL[@]}"
scan X-14 '\.localizedCompare|\.localizedStandardCompare' '' "$CORE"
scan X-15 '(^|[^A-Za-z0-9_])(print|NSLog|os_log|Logger)\(' '' "${SOURCES[@]}"

if [ "$hits" -gt 0 ]; then
  echo "check_banned_api: FAILED, $hits rule(s) with hits" >&2
  exit 1
fi
echo "check_banned_api: OK"
