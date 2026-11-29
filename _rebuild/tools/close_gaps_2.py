#!/usr/bin/env python3
"""One-off patch, round 2: close the gaps that the second mutation run (_rebuild/evidence/mutation-run-2.jsonl) found in the rules oracle,
and remove the code that no input can reach. Each edit is (old text, new text); the old text must occur exactly once, or nothing is
written. Kept as evidence (DOUBT-LOG.md, section "Mutation check of the rules oracle"). Do not run it twice."""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TARGET = os.path.join(ROOT, "FoodSafe-Build-Kit", "tools", "rules_reference.py")

EDITS = []


def edit(old, new):
    EDITS.append((old, new))


# ---------------------------------------------------------------------------- the rule code: nothing that no input can reach
# dec: no rule writes a negative number, so the function refuses one instead of writing it
edit(r'''def dec(v: F) -> str:
    """Exact decimal string of a fraction whose denominator divides a power of ten."""
    n, d = v.numerator, v.denominator
    for k in range(0, 7):
        if (n * 10 ** k) % d == 0:
            x = n * 10 ** k // d
            s = str(abs(x)).rjust(k + 1, "0")
            ip, fp = (s[:-k], s[-k:]) if k else (s, "")
            return ("-" if x < 0 else "") + ip + ("." + fp if k else "")
    raise ValueError("not a short decimal: %s" % v)
''', r'''def dec(v: F) -> str:
    """Exact decimal string of a non-negative fraction whose denominator divides 10**6 (at most six decimals). A negative number or a
    longer decimal is a bug of the caller (no rule writes either), so the function refuses instead of writing something."""
    if v < 0:
        raise ValueError("a negative number is never written: %s" % v)
    n, d = v.numerator, v.denominator
    for k in range(0, 7):
        if (n * 10 ** k) % d == 0:
            s = str(n * 10 ** k // d).rjust(k + 1, "0")
            return s[:-k] + "." + s[-k:] if k else s
    raise ValueError("not a short decimal: %s" % v)
''')

# the number of lines that the person has is never used as a number
edit(r'''        return sum(1 for s, _ in self.status if s == "missingOptional")

    @property
    def n_have(self) -> int:
        return sum(1 for s, _ in self.status if s == "have")
''', r'''        return sum(1 for s, _ in self.status if s == "missingOptional")
''')

# the tier: the second and the third test had a part that the first test had already decided
edit(r'''    n_missing = sum(1 for s, _ in status if s == "missing")
    n_swap = sum(1 for s, _ in status if s == "swap")
    # D-X-69: an optional line never changes the tier; only required lines decide it
    if n_missing == 0 and n_swap == 0:
        tier = "readyNow"
    elif n_missing == 0 and n_swap >= 1:
        tier = "smartSwap"
    elif 1 <= n_missing <= K_MISSING:
        tier = "almostReady"
    else:
        tier = None
''', r'''    n_missing = sum(1 for s, _ in status if s == "missing")
    # D-X-69: an optional line never changes the tier; only required lines decide it
    if n_missing == 0:
        tier = "smartSwap" if any(s == "swap" for s, _ in status) else "readyNow"
    elif n_missing <= K_MISSING:
        tier = "almostReady"
    else:
        tier = None
''')

edit(r'''def cook_next(ordered: List[Match]) -> Optional[Match]:
    for m in ordered:
        if m.n_have >= 1:
            return m
    return None
''', r'''def cook_next(ordered: List[Match]) -> Optional[Match]:
    """B-21: the first recipe of the order that has at least one line the person already has."""
    for m in ordered:
        if any(s == "have" for s, _ in m.status):
            return m
    return None
''')

# the mockup has three tabs; a recipe that is in no tier has no tab and no heading (nothing in the mockup names one)
edit(r'''TIER_TITLE = {"readyNow": "Ready Now", "almostReady": "Almost Ready", "smartSwap": "Smart Swap", None: "Need a few things"}
''', r'''TIER_TITLE = {"readyNow": "Ready Now", "almostReady": "Almost Ready", "smartSwap": "Smart Swap"}  # the words of the three tabs of mockup 05
''')
edit(r'''    """B-09: the heading of a tier."""''', r'''    """B-09: the heading of one of the three tabs. A recipe in no tier (None) has no tab and no heading: asking for it is an error."""''')

# a default that no caller needs
edit(r'''def starter_item(ing: Ing, today: date, item_id: str, added: int = 0) -> Item:''', r'''def starter_item(ing: Ing, today: date, item_id: str, added: int) -> Item:''')
edit(r'''    spin = starter_item(content.ings["spinach"], t, "x")''', r'''    spin = starter_item(content.ings["spinach"], t, "x", 0)''')
edit(r'''        row = starter_item(content.ings[iid], t, "x")''', r'''        row = starter_item(content.ings[iid], t, "x", 0)''')

edit(r'''def event_line(epoch: int, code: str, detail: str = "") -> Optional[str]:''', r'''def event_line(epoch: int, code: str, detail: str) -> Optional[str]:''')
edit(r'''event_line(1776504067, "app.launch"), "2026-04-18T09:21:07Z app.launch")''', r'''event_line(1776504067, "app.launch", ""), "2026-04-18T09:21:07Z app.launch")''')
edit(r'''event_line(1776504067, "cook.explode"), None)''', r'''event_line(1776504067, "cook.explode", ""), None)''')
edit(r'''event_line(-1, "app.launch"), "unknown app.launch")''', r'''event_line(-1, "app.launch", ""), "unknown app.launch")''')

# ---------------------------------------------------------------------------- the self-test (hand-checked)
edit(r'''    c.eq("B-05 the decimal text of zero and of six decimals", [dec(F(0)), dec(F(1, 10 ** 6)), dec(F(-3, 2))], ["0", "0.000001", "-1.5"])
''', r'''    c.eq("B-05 the decimal text of zero, of a whole number, of two decimals and of six decimals",
         [dec(F(0)), dec(F(100)), dec(F(3, 2)), dec(F(1, 20)), dec(F(1, 10 ** 6))], ["0", "100", "1.5", "0.05", "0.000001"])
    c.raises("B-05 a negative number is never written", lambda: dec(F(-3, 2)), ValueError)
''')

edit(r'''("0.25", "cloves", "0.5")]:''', r'''("0.25", "cloves", "0.5"),
                             ("9.94", "ml", "9.9"), ("9.96", "ml", "10"), ("10.4", "ml", "10"), ("10.5", "ml", "11"), ("0.05", "ml", "0.1"), ("1.24", "pcs", "1")]:''')

edit(r'''            ("1.2 pieces are written 1: 1 is enough", "egg", "1.2", "pcs", "1", "pcs", True)]:''', r'''            ("1.2 pieces are written 1: 1 is enough", "egg", "1.2", "pcs", "1", "pcs", True),
            ("10.4 ml is written 10 ml: 10 ml are enough", "olive-oil", "10.4", "ml", "10", "ml", True),
            ("10.5 ml is written 11 ml: 10 ml are short", "olive-oil", "10.5", "ml", "10", "ml", False),
            ("9.94 ml is written 9.9 ml: 9.9 ml are enough", "olive-oil", "9.94", "ml", "9.9", "ml", True),
            ("9.94 ml is written 9.9 ml: 9.8 ml are short", "olive-oil", "9.94", "ml", "9.8", "ml", False),
            ("0.995 L is written 1 L: 1 L is enough", "olive-oil", "0.995", "L", "1", "L", True),
            ("0.995 L is written 1 L: 0.99 L are short", "olive-oil", "0.995", "L", "0.99", "L", False),
            ("0.994 L is written 0.99 L: 0.99 L are enough", "olive-oil", "0.994", "L", "0.99", "L", True)]:''')

edit(r'''    c.eq("B-09 the headings of the tiers", [tier_title(k_) for k_ in TIER_ORDER], ["Ready Now", "Almost Ready", "Smart Swap", "Need a few things"])
    c.eq("B-09 a tab reads the heading and the number in brackets",
         [tier_tab_text("readyNow", 2), tier_tab_text("almostReady", 0), tier_tab_text("smartSwap", 12), tier_tab_text(None, 1)],
         ["Ready Now (2)", "Almost Ready (0)", "Smart Swap (12)", "Need a few things (1)"])
''', r'''    c.eq("B-09 the headings of the three tabs, in tier order (the words of the mockup)", [tier_title(k_) for k_ in TIER_ORDER[:3]],
         ["Ready Now", "Almost Ready", "Smart Swap"])
    c.eq("B-09 a tab reads the heading and the number of recipes in brackets (mockup: Ready Now (2), Almost Ready (1), Smart Swap (1))",
         [tier_tab_text("readyNow", 2), tier_tab_text("almostReady", 1), tier_tab_text("smartSwap", 12)], ["Ready Now (2)", "Almost Ready (1)", "Smart Swap (12)"])
    c.raises("B-09 a recipe in no tier has no heading", lambda: tier_title(None), KeyError)
    # computed by hand: with only pasta every C4 recipe has one line that the person has (pasta) and one required line that is missing (salt),
    # so all three are Almost Ready; alpha-pasta comes first (equal missing count and minutes with zeta-pasta, the id decides, topped-pasta has two more missing lines)
    cn_pasta_ = cook_next(suggestions(c4_, rows4_[:1], t))
    c.eq("B-21 cook-next: one line that the person has is enough", None if cn_pasta_ is None else cn_pasta_.recipe.id, "alpha-pasta")
    c.eq("B-21 cook-next: in an empty kitchen no recipe has a line the person has", cook_next(suggestions(c4_, [], t)), None)
''')

edit(r'''    c.eq("B-26 the closed list has 21 event codes", len(EVENT_CODES), 21)
''', r'''    c.eq("B-26 the closed list has 21 event codes", len(EVENT_CODES), 21)
    c.eq("B-26 the closed list, in order", EVENT_CODE_NAMES,
         ["app.launch", "app.memory", "store.open.fail", "store.save.fail", "content.load.fail", "starter.apply", "cook.start", "cook.finish",
          "cook.discard", "timer.start", "timer.extend", "timer.finish", "alarm.auth", "alarm.schedule", "alarm.cancel", "digest.auth",
          "digest.schedule", "diag.received", "report.open", "report.mail", "state.invalid"])
''')

edit(r'''    c.eq("B-26 detail: a bar cannot enter a line", detail_text("a|b"), "a-b")
''', r'''    c.eq("B-26 detail: a bar cannot enter a line", detail_text("a|b"), "a-b")
    c.eq("B-26 detail: the characters next to the allowed ranges are not allowed", detail_text("/@[`{ ~+,;"), "-" * 10)
    c.eq("B-26 detail: a digit or a letter of another script is not allowed", detail_text("٣Ａ"), "--")
''')

edit(r'''    c.eq("B-25 the note: a lone CR is a line end", note_text("a\rb"), "a\nb")
''', r'''    c.eq("B-25 the note: a lone CR is a line end", note_text("a\rb"), "a\nb")
    c.eq("B-25 a fact: only spaces are trimmed, not other white space and not letters",
         [fact_text(" x "), fact_text(" x"), fact_text("ZxZ"), fact_text(" Z "), fact_text("Z")], [" x ", " x", "ZxZ", "Z", "Z"])
    c.eq("B-25 the note: only space, tab, line feed and carriage return are trimmed, not other white space and not letters",
         [note_text(" n "), note_text("\x0cn\x0c"), note_text("ZnZ"), note_text(" \tZ\n")], [" n ", "\x0cn\x0c", "ZnZ", "Z"])
''')

# ---------------------------------------------------------------------------- the vectors
edit(r'''("9.95", "g", 1, 1), ("9.94", "g", 1, 1), ("10.5", "g", 1, 1), ("0.05", "g", 1, 1),''', r'''("9.95", "g", 1, 1), ("9.94", "g", 1, 1), ("10.5", "g", 1, 1), ("0.05", "g", 1, 1),
                                          ("9.95", "ml", 1, 1), ("9.94", "ml", 1, 1), ("10.4", "ml", 1, 1), ("10.5", "ml", 1, 1), ("0.05", "ml", 1, 1),
                                          ("0.995", "L", 1, 1), ("0.994", "L", 1, 1), ("1.005", "L", 1, 1), ("1.25", "pcs", 1, 1), ("1.24", "pcs", 1, 1),
                                          ("0.25", "cloves", 1, 1), ("0.2", "cloves", 1, 1),''')

edit(r'''            ("1.2 pieces are written 1: 1 is enough", "egg", "1.2", "pcs", "1", "pcs")]:''', r'''            ("1.2 pieces are written 1: 1 is enough", "egg", "1.2", "pcs", "1", "pcs"),
            ("10.4 ml is written 10 ml: 10 ml are enough", "olive-oil", "10.4", "ml", "10", "ml"),
            ("10.5 ml is written 11 ml: 10 ml are short", "olive-oil", "10.5", "ml", "10", "ml"),
            ("9.94 ml is written 9.9 ml: 9.9 ml are enough", "olive-oil", "9.94", "ml", "9.9", "ml"),
            ("9.94 ml is written 9.9 ml: 9.8 ml are short", "olive-oil", "9.94", "ml", "9.8", "ml"),
            ("0.995 L is written 1 L: 1 L is enough", "olive-oil", "0.995", "L", "1", "L"),
            ("0.995 L is written 1 L: 0.99 L are short", "olive-oil", "0.995", "L", "0.99", "L"),
            ("0.994 L is written 0.99 L: 0.99 L are enough", "olive-oil", "0.994", "L", "0.99", "L")]:''')

edit(r'''    add("B-09", "the headings of the tiers, in tier order", {"kind": "tierTitles"}, [{"tier": k, "title": tier_title(k)} for k in TIER_ORDER])
    for tier_ in TIER_ORDER:
        for n_ in (0, 1, 2, 12):''', r'''    add("B-09", "the headings of the three tabs, in tier order", {"kind": "tierTitles"}, [{"tier": k, "title": tier_title(k)} for k in TIER_ORDER[:3]])
    for tier_ in TIER_ORDER[:3]:
        for n_ in (1, 2, 12):''')

edit(r'''"日本語", "\U0001F600", "x" * 100, "Z" * 64, "Z" * 65]:''', r'''"日本語", "\U0001F600", "x" * 100, "Z" * 64, "Z" * 65, "/@[`{ ~+,;", "٣Ａ", "ß"]:''')

edit(r'''"café", "\U0001F600 ok", "x" * 60, "x" * 61, "x" * 59 + " z", "x" * 100]:''', r'''"café", "\U0001F600 ok", "x" * 60, "x" * 61, "x" * 59 + " z", "x" * 100,
                 " iPhone ", " x", "Zebra Z", " Z "]:''')

edit(r'''"y" * 500, "y" * 501, "y" * 600, "y" * 499 + " z"]:''', r'''"y" * 500, "y" * 501, "y" * 600, "y" * 499 + " z",
                 " note ", "\x0cnote\x0c", "Zebra Z"]:''')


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
