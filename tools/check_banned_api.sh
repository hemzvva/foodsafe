#!/usr/bin/env bash
# Fails on a banned API of 03-ENGINEERING/CODING-STANDARDS.md §2.
# Usage: bash tools/check_banned_api.sh [repository-root]
set -euo pipefail

ROOT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

python3 -I - "$ROOT" <<'PY'
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
SOURCE_ROOTS = [
    "Packages/FoodSafeKit/Sources",
    "Packages/FoodSafeKit/Tests",
    "App/Sources",
    "App/AppTests",
    "App/UITests",
]
SKIP_PARTS = {".git", ".build", "build", "DerivedData", "xcuserdata", "_workspace", "design-package"}

# (id, pattern, scope)
RULES = [
    ("X-01", r"DispatchQueue\.main\.async", "all"),
    ("X-02", r"Task\.detached", "all"),
    ("X-03", r"\bDate\(\)", "core-data-features"),
    ("X-04", r"(Calendar|TimeZone|Locale)\.current", "core-data-features"),
    ("X-05", r"UUID\(\)", "core"),
    ("X-06", r"\btry!|\bas!|fatalError\(|precondition\(|assert\(", "sources"),
    ("X-07", r"URLSession|NWConnection|CFNetwork", "all"),
    ("X-08", r"UserDefaults|@AppStorage|@SceneStorage", "all"),
    ("X-09", r"Decimal\(string:", "core"),
    ("X-10", r"String\(format:|NumberFormatter|\.formatted\(", "core-features"),
    ("X-11", r"import\s+(Alamofire|Firebase|Sentry|Crashlytics|Mixpanel|Amplitude)", "all"),
    ("X-12", r"@unchecked Sendable", "all"),
    ("X-13", r"nonisolated\(unsafe\)|@preconcurrency", "all"),
    ("X-14", r"\.localizedCompare|\.localizedStandardCompare", "core"),
    ("X-15", r"\bprint\(|NSLog\(|os_log\(|Logger\(", "sources"),
]


def swift_files():
    for root in SOURCE_ROOTS:
        base = ROOT / root
        if not base.exists():
            continue
        for path in sorted(base.rglob("*.swift")):
            if SKIP_PARTS.isdisjoint(path.parts):
                yield path


def relative(path):
    return path.relative_to(ROOT).as_posix()


def in_scope(scope, path):
    if scope == "all":
        return True
    if scope == "sources":
        return path.startswith("Packages/FoodSafeKit/Sources/") or path.startswith("App/Sources/")
    if scope == "core":
        return path.startswith("Packages/FoodSafeKit/Sources/FoodSafeCore/")
    if scope == "core-features":
        return path.startswith(
            (
                "Packages/FoodSafeKit/Sources/FoodSafeCore/",
                "Packages/FoodSafeKit/Sources/FoodSafeFeatures/",
            )
        )
    if scope == "core-data-features":
        return path.startswith(
            (
                "Packages/FoodSafeKit/Sources/FoodSafeCore/",
                "Packages/FoodSafeKit/Sources/FoodSafeData/",
                "Packages/FoodSafeKit/Sources/FoodSafeFeatures/",
            )
        )
    return False


def exempt(rule_id, path):
    is_test = "/Tests/" in path or "/AppTests/" in path or "/UITests/" in path
    if rule_id in ("X-06", "X-15") and is_test:
        return True
    if rule_id == "X-09" and path.endswith("/DecimalSupport.swift"):
        return True
    if rule_id == "X-12" and path.endswith("/MetricKitDiagnosticsSource.swift"):
        return True
    return False


hits = 0
for file in swift_files():
    rel = relative(file)
    try:
        lines = file.read_text(encoding="utf-8").splitlines()
    except UnicodeDecodeError:
        continue
    for number, line in enumerate(lines, start=1):
        for rule_id, pattern, scope in RULES:
            if not in_scope(scope, rel) or exempt(rule_id, rel):
                continue
            if re.search(pattern, line):
                print(f"{rule_id} {rel}:{number}: {line.strip()}")
                hits += 1

if hits:
    print(f"banned API: {hits} hit(s)")
    sys.exit(1)
print("banned API: clean")
PY
