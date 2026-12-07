#!/usr/bin/env python3
"""Assemble FoodSafe-Build-Kit/tools/rules_reference.py from the recovered pieces, as in _rebuild/STAGE1-STITCH-PLAN.md.

Usage (python3 -I):  python3 -I _rebuild/tools/stitch_oracle.py [--out PATH] [--no-edits] [--report] [--force]
Working tool, not shipped in the kit. Standard library only.
It refuses to overwrite a file that exists unless --force is given: the oracle in the kit has been changed many times since the stitch
(rules added, tables generated, tests closed), and the stitched text is only its first version.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
REC = os.path.join(ROOT, "_rebuild", "rec", "oracle_partial.txt")
EDITS = os.path.join(ROOT, "_rebuild", "rec", "edits.txt")
SEGS = os.path.join(ROOT, "_rebuild", "segs")
DEFAULT_OUT = os.path.join(ROOT, "FoodSafe-Build-Kit", "tools", "rules_reference.py")

# the plan, in order: ("seg", name) or ("rec", first, last)
PLAN = [
    ("seg", "seg_header.py"),
    ("rec", 48, 713),
    ("seg", "seg_alarm.py"),
    ("rec", 812, 812),
    ("rec", 815, 840),
    ("seg", "seg_alarm_md.py"),
    ("rec", 868, 905),
    ("seg", "seg_report.py"),
    ("rec", 1689, 1873),
    ("seg", "seg_selftest_mid.py"),
    ("rec", 1951, 2269),
    ("seg", "seg_selftest_tail.py"),
    ("rec", 2468, 2764),
    ("seg", "seg_vectors_tail.py"),
    ("rec", 2775, 2848),
    ("seg", "seg_main.py"),
]

REPLACEMENTS = [
    ('("1.75", "pcs", 3, 3)]:  # the last: 1.75 x 3 / 3 is exactly 1.75, and 1.75 / 3 is not a short decimal',
     '("3.25", "g", 3, 3)]:  # the last: 3.25 x 3 / 3 is exactly 3.25, a tie that goes up to 3.3 g; '
     'dividing first or rounding half to even would give 3.2 g'),
    ('Recipe("garlic-pasta", "Garlic Pasta"', 'Recipe("garlic-pasta", "Wild Garlic Pasta"'),
]


def load_rec():
    rec = {}
    with open(REC, encoding="utf-8") as fh:
        for raw in fh:
            raw = raw.rstrip("\n")
            num, _, text = raw.partition("\t")
            if num.isdigit():
                rec[int(num)] = text
    return rec


def load_edits():
    text = open(EDITS, encoding="utf-8").read()
    pat = re.compile(r"=== idx (\d+) Edit .*?\n--- OLD:\n(.*?)\n--- NEW:\n(.*?)\n\n(?==== idx|\Z)", re.S)
    return [(int(m.group(1)), m.group(2), m.group(3)) for m in pat.finditer(text)]


def main(argv):
    out = DEFAULT_OUT
    do_edits = "--no-edits" not in argv
    if "--out" in argv:
        out = argv[argv.index("--out") + 1]
    rec = load_rec()
    parts = []
    notes = []
    for item in PLAN:
        if item[0] == "seg":
            path = os.path.join(SEGS, item[1])
            if not os.path.exists(path):
                notes.append("MISSING SEGMENT %s (skipped)" % item[1])
                continue
            body = open(path, encoding="utf-8").read()
            parts.append(body if body.endswith("\n") else body + "\n")
        else:
            _, a, b = item
            missing = [n for n in range(a, b + 1) if n not in rec]
            if missing:
                notes.append("REC %d-%d has %d missing line numbers, first %s" % (a, b, len(missing), missing[:5]))
            parts.append("".join(rec[n] + "\n" for n in range(a, b + 1) if n in rec))
    text = "".join(parts)
    failed = []
    if do_edits:
        for idx, old, new in load_edits():
            n = text.count(old)
            if n != 1:
                failed.append((idx, n, old[:90].replace("\n", " | ")))
                continue
            text = text.replace(old, new, 1)
        for old, new in REPLACEMENTS:
            n = text.count(old)
            if n != 1:
                failed.append(("replace", n, old[:90]))
                continue
            text = text.replace(old, new, 1)
    if os.path.exists(out) and "--force" not in argv:
        print("REFUSED: %s exists; the stitch would replace the current oracle with its first version. Use --out PATH, or --force to overwrite." % out)
        return 2
    with open(out, "w", encoding="utf-8") as fh:
        fh.write(text)
    print("wrote %s (%d lines)" % (out, text.count("\n")))
    for n in notes:
        print("NOTE:", n)
    for f in failed:
        print("EDIT NOT APPLIED: idx %s matched %s times: %s" % f)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
