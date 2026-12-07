#!/usr/bin/env python3
"""One-off patch, round 3: `1 cloves` is not English. The amount text writes `clove` when exactly one clove is written (D-041).
Each edit is (old, new); the old text must occur exactly once or nothing is written. Do not run it twice."""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TARGET = os.path.join(ROOT, "FoodSafe-Build-Kit", "tools", "rules_reference.py")
EDITS = []


def edit(old, new):
    EDITS.append((old, new))


edit(r'''def amount_text(v: F, unit: str) -> str:
    return "%s %s" % (number_text(v, unit), unit)
''', r'''def amount_text(v: F, unit: str) -> str:
    """`300 g`, `1.5 pcs`, `2 cloves`; exactly one clove reads `1 clove`. `pcs` is an abbreviation and stays `pcs`."""
    n = number_text(v, unit)
    return "%s %s" % (n, "clove" if unit == "cloves" and n == "1" else unit)
''')

edit(r'''    c.eq("B-06 250 ml is 0.25 L", convert(F(250), "ml", "L"), F(1, 4))
''', r'''    # computed by hand: the nearest half of 0.25 is 0.5, of 1.25 is 1.5; one clove is the only singular
    c.eq("B-05 the amount text of cloves: exactly one is singular",
         [amount_text(F(x), "cloves") for x in ("0", "0.25", "0.5", "1", "1.25", "1.5", "2")],
         ["0 cloves", "0.5 cloves", "0.5 cloves", "1 clove", "1.5 cloves", "1.5 cloves", "2 cloves"])
    c.eq("B-05 pieces stay abbreviated and one clove of a scaled recipe is singular",
         [amount_text(F(1), "pcs"), amount_text(F(1), "g"), amount_text(F(1), "L"), amount_text(scaled(F(2), 1, 2), "cloves"), amount_text(scaled(F(3), 1, 2), "cloves")],
         ["1 pcs", "1 g", "1 L", "1 clove", "1.5 cloves"])
    c.eq("B-27 you have one clove", you_have_text([Item("00000000-0000-4000-8000-000000000001", "garlic", "Garlic", F(1), F(1), "cloves", "pantry", D("2026-05-01"), 1)], "garlic"), "You have 1 clove")
    c.eq("B-06 250 ml is 0.25 L", convert(F(250), "ml", "L"), F(1, 4))
''')

edit(r'''("0.25", "cloves", 1, 1), ("0.2", "cloves", 1, 1),''', r'''("0.25", "cloves", 1, 1), ("0.2", "cloves", 1, 1),
                                          ("2", "cloves", 2, 1), ("1", "cloves", 1, 1), ("3", "cloves", 3, 1), ("3", "cloves", 2, 1), ("1", "cloves", 4, 1), ("1", "cloves", 6, 1),''')

edit(r'''            ("one expiry and one addedAt, the smaller id decides the unit", "olive-oil",''', r'''            ("exactly one clove is singular", "garlic", [orow(1, "garlic", 1, "cloves")]),
            ("one expiry and one addedAt, the smaller id decides the unit", "olive-oil",''')


def main():
    with open(TARGET, encoding="utf-8") as fh:
        text = fh.read()
    bad = []
    for i, (old, new) in enumerate(EDITS, 1):
        n = text.count(old)
        if n != 1:
            bad.append((i, n, old[:100].replace("\n", " | ")))
            continue
        text = text.replace(old, new, 1)
    if bad:
        for b in bad:
            print("EDIT %d matched %d times: %s" % b)
        print("nothing written")
        return 1
    with open(TARGET, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    print("applied %d edits" % len(EDITS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
