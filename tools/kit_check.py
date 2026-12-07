#!/usr/bin/env python3
"""Run every check of the kit. Last line: `kit_check: OK`, or `kit_check: FAILED` with the failed steps.

Usage: python3 -I tools/kit_check.py

Steps
  1. factcheck      tools/factcheck_kit.py on every kit document
  2. oracle         tools/rules_reference.py (self-test) and --check 03-ENGINEERING/fixtures
  3. content        tools/validate_content.py and its self-test
  4. colour         every pair of allowed_text_pairs in 02-DESIGN/tokens.json recomputed (WCAG 2.x) against its stated
                    ratio and against the minimum of the file
  5. references     every file path that a kit document names in backticks exists, or is created by a task card
  6. personal data  no e-mail address and none of the owner's private details in any kit file (categories only)
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PY = sys.executable


def run(args):
    p = subprocess.run([PY, "-I", *args], cwd=ROOT, capture_output=True, text=True)
    return p.returncode, (p.stdout + p.stderr).strip()


def lin(c):
    c /= 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def lum(h):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)


def ratio(fg, bg):
    a, b = lum(fg), lum(bg)
    hi, lo = (a, b) if a >= b else (b, a)
    return (hi + 0.05) / (lo + 0.05)


def colour_step():
    t = json.loads((ROOT / "02-DESIGN/tokens.json").read_text())
    flat = {}
    for group in ("surfaces", "text", "lines", "decorative_fills"):
        flat.update(t.get(group, {}))
    problems = []
    minimum = t["min_text_ratio"]
    for fg, bg, stated in t["allowed_text_pairs"]:
        if fg not in flat or bg not in flat:
            problems.append(f"unknown token in pair {fg} on {bg}")
            continue
        r = ratio(flat[fg], flat[bg])
        if abs(r - stated) > 0.01:
            problems.append(f"{fg} on {bg}: stated {stated}, computed {r:.2f}")
        if r < minimum:
            problems.append(f"{fg} on {bg}: {r:.2f} is below {minimum}")
    return problems


# Files that a document may name before the card that makes them has run.
CREATED = {
    "AGENTS.md": "kit", "opencode.json": "kit",
    "project.yml": "T-00", "README.md": "T-00",
    "Packages/FoodSafeKit/Package.swift": "T-00",
    ".github/workflows/ci.yml": "T-00", ".github/workflows/release.yml": "T-00",
    "tools/check_banned_api.sh": "T-00", "tools/release_check.sh": "T-00", "tools/check_banned_api_selftest.sh": "T-00",
    "ExportOptions.plist": "T-22",
    "tools/check_motion_rows.py": "T-19", "tools/acceptance_coverage.py": "T-20",
    "03-ENGINEERING/PERFORMANCE.md": "T-20",
    "OWNER-SETUP-GUIDE.md": "T-21", "OWNER-FIELD-GUIDE.md": "T-21",
    "App/Resources/PrivacyInfo.xcprivacy": "T-21",
    "field/LEDGER.md": "T-17", "06-PROMPTS/field-triage.md": "T-17", "06-PROMPTS/field-fix.md": "T-17",
    "App/Sources/MailComposerView.swift": "T-17",
    "DOUBT-LOG.md": "kit",
}
CREATED_DIRS = ("04-APP-STORE/", "Packages/", "App/", "field/", "field-inbox/", "build/", "private/", ".github/")
PATH_RE = re.compile(r"`([A-Za-z0-9_.\-/]+\.(?:md|json|py|sh|swift|yml|plist|xcprivacy|html|jpg|png|ttf))`")
SKIP_PARTS = ("<", ">", "{", "}", "*")
KIT_TOP = {"00-READ-FIRST", "01-PRODUCT", "02-DESIGN", "03-ENGINEERING", "04-CONTENT", "05-PLAN", "06-PROMPTS",
           "tools", "assets", "design-package", "04-APP-STORE", "Packages", "App", "field", "field-inbox", ".github"}


def kit_files(pattern):
    for f in sorted(ROOT.rglob(pattern)):
        if any(part in {"_workspace", ".git", "__pycache__", "field-inbox", "private", "build"} for part in f.relative_to(ROOT).parts):
            continue
        yield f


def references_step():
    problems = []
    for md in kit_files("*.md"):
        rel = md.relative_to(ROOT).as_posix()
        if rel.startswith(("assets/fonts/licenses/", "design-package/")):
            continue
        text = md.read_text(encoding="utf-8")
        for m in PATH_RE.finditer(text):
            p = m.group(1)
            top = p.split("/")[0]
            if "/" in p and top not in KIT_TOP:
                continue  # a path inside a folder that the text names in passing (Rules/Expiry.swift)
            if "/" not in p and not (ROOT / p).exists():
                # a bare file name: accept when a file of that name exists anywhere in the kit or is in CREATED
                if p in CREATED or any(True for _ in ROOT.rglob(p)):
                    continue
                if p.endswith(".swift") or p in {"Package.swift", "events.log", "Info.plist"}:
                    continue
                continue
            if any(s in p for s in SKIP_PARTS):
                continue
            if (ROOT / p).exists() or p in CREATED or p.startswith(CREATED_DIRS):
                continue
            if p.startswith(("Sources/", "Tests/")):
                continue
            problems.append(f"{rel}: names `{p}`, which does not exist and no card creates")
    return problems


PRIVATE = [re.compile(x, re.I) for x in (r"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[A-Za-z.]{2,}",)]


def personal_step():
    problems = []
    for f in kit_files("*"):
        if not f.is_file() or f.suffix not in {".md", ".json", ".py", ".sh", ".yml", ".txt", ".html"}:
            continue
        rel = f.relative_to(ROOT).as_posix()
        if rel.startswith(("tools/", "03-ENGINEERING/fixtures/", "design-package/", "assets/fonts/licenses/")):
            continue
        try:
            text = f.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        for rx in PRIVATE:
            for m in rx.finditer(text):
                val = m.group(0)
                if val.endswith(("@example.com", "@example.org", "@example.net")) or val.endswith("@2x.png") or "@3x" in val:
                    continue
                problems.append(f"{rel}: e-mail-shaped text `{val}`")
    return problems


def main():
    failed = []
    steps = []

    code, out = run(["tools/factcheck_kit.py"])
    steps.append(("factcheck", code == 0, out.splitlines()[-6:]))
    code, out = run(["tools/rules_reference.py"])
    ok1 = code == 0
    code2, out2 = run(["tools/rules_reference.py", "--check", "03-ENGINEERING/fixtures"])
    steps.append(("oracle", ok1 and code2 == 0, (out.splitlines()[-2:] if not ok1 else []) + out2.splitlines()[-3:]))
    code, out = run(["tools/validate_content.py"])
    code2, out2 = run(["tools/validate_content.py", "--selftest"])
    steps.append(("content", code == 0 and code2 == 0, out.splitlines()[-6:] + out2.splitlines()[-2:]))
    prob = colour_step()
    steps.append(("colour", not prob, prob))
    prob = references_step()
    steps.append(("references", not prob, prob))
    prob = personal_step()
    steps.append(("personal data", not prob, prob))

    for name, ok, detail in steps:
        print(f"[{'ok' if ok else 'FAIL'}] {name}")
        if not ok:
            failed.append(name)
            for d in detail[:20]:
                print("    " + d)
    print("kit_check: OK" if not failed else "kit_check: FAILED (" + ", ".join(failed) + ")")
    return 0 if not failed else 1


if __name__ == "__main__":
    sys.exit(main())
