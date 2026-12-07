#!/usr/bin/env python3
"""One-off patch: close the gaps that the first mutation run (_rebuild/evidence/mutation-run-1.jsonl) found in the rules oracle.
Each edit is (old text, new text); the old text must occur exactly once, or nothing is written. Kept as evidence of what was changed
and why (see DOUBT-LOG.md, section "Mutation check of the oracle"). Do not run it twice."""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TARGET = os.path.join(ROOT, "FoodSafe-Build-Kit", "tools", "rules_reference.py")

EDITS = []


def edit(old, new):
    EDITS.append((old, new))


# ---------------------------------------------------------------------------- the rule code
# dead property: nothing reads it
edit('''    @property
    def n_swap(self) -> int:
        return sum(1 for s, _ in self.status if s == "swap")

''', '')

# the tier headings had no function and no vector
edit('''TIER_TITLE = {"readyNow": "Ready Now", "almostReady": "Almost Ready", "smartSwap": "Smart Swap", None: "Need a few things"}
''', '''TIER_TITLE = {"readyNow": "Ready Now", "almostReady": "Almost Ready", "smartSwap": "Smart Swap", None: "Need a few things"}


def tier_title(tier: Optional[str]) -> str:
    """B-09: the heading of a tier."""
    return TIER_TITLE[tier]


def tier_tab_text(tier: Optional[str], count: int) -> str:
    """B-09: the label of a tier tab, the heading and the number of recipes in brackets: `Ready Now (2)`."""
    return "%s (%d)" % (TIER_TITLE[tier], count)
''')

# the stepper down for g and ml, written without the branch that can never fail (proved equal on a grid, see the self-test)
edit('''    if unit in ("g", "ml"):
        step = 10 if v >= 10 else 1
        if v - step > 0:
            return v - step
        if v - 1 > 0:
            return v - 1
        return None
    smallest = F(1, 10) if unit == "L" else F(1, 2)''', '''    if unit in ("g", "ml"):
        if v > 10:
            return v - 10
        return v - 1 if v > 1 else None  # 10 itself steps to 9; 1 and below have no step down
    smallest = F(1, 10) if unit == "L" else F(1, 2)''')

# C4: the ties that no real content has
edit('''def vectors() -> dict:
    content = build_c1()''', '''def build_c4() -> Content:
    """C4: a mini content for the ties that real content never has (a validator keeps names and titles unique): two recipes whose
    titles differ only in capital letters and whose minutes are equal (the id decides), a recipe with two optional lines that are
    missing, and three ingredients of which two have the same name apart from a capital letter (the id decides; capital letters do
    not order). Test content only, never shipped. The two same-title recipes are written with the later id first."""
    ings = [
        I("pasta", "Pasta", "grains", "g", "pantry", 365, 500, True),
        I("salt", "Salt", "others", "g", "pantry", 730, 500, True),
        I("basil", "Basil", "others", "g", "fridge", 7, 20, False),
        I("chili", "Chili", "vegetables", "pcs", "fridge", 7, 2, False),
        I("x1", "Banana", "fruits", "pcs", "fridge", 7, 6, False),
        I("x3", "Apple", "fruits", "pcs", "fridge", 14, 6, False),
        I("x2", "apple", "fruits", "pcs", "fridge", 14, 6, False),
    ]
    one_step = (S("Cook the pasta", "Boil the pasta in salted water until tender.", "technique.boil", 600, ("pasta", "salt")),)
    recipes = [
        Recipe("zeta-pasta", "plain Pasta", 20, 2, (L("pasta", 200, "g"), L("salt", 1, "g")), one_step),
        Recipe("alpha-pasta", "Plain pasta", 20, 2, (L("pasta", 200, "g"), L("salt", 1, "g")), one_step),
        Recipe("topped-pasta", "Topped Pasta", 25, 2, (L("pasta", 200, "g"), L("salt", 1, "g"), L("basil", 5, "g", True), L("chili", 1, "pcs", True)), one_step),
    ]
    return Content({i.id: i for i in ings}, recipes, {}, {})


def vectors() -> dict:
    content = build_c1()''')

# ---------------------------------------------------------------------------- the self-test (hand-checked)
edit('''    table = {-2: (True, True, "Expired"), 0: (True, True, "Soon"), 1: (True, True, "Soon"), 2: (False, True, "Soon"),
             3: (False, False, "Soon"), 4: (False, False, None), 5: (False, False, None)}''',
     '''    table = {-2: (True, True, "Expired"), -1: (True, True, "Expired"), 0: (True, True, "Soon"), 1: (True, True, "Soon"), 2: (False, True, "Soon"),
             3: (False, False, "Soon"), 4: (False, False, None), 5: (False, False, None), 30: (False, False, None)}''')

edit('''                     (-3, "Expired 3 days ago")]:
        c.eq("B-03 %d" % d_, expiry_text(d_), want)''', '''                     (-3, "Expired 3 days ago"), (89, "Exp: 2 months"), (179, "Exp: 5 months"), (729, "Exp: 1 year"), (1000, "Exp: 2 years")]:
        c.eq("B-03 %d" % d_, expiry_text(d_), want)''')

edit('''    c.eq("B-03 expires today", expires_in_text(0), "Expires today")
''', '''    c.eq("B-03 expires today", expires_in_text(0), "Expires today")
    c.eq("B-03 expires in, expired", [expires_in_text(-1), expires_in_text(-2), expires_in_text(-30, True)],
         ["Expired 1 day ago", "Expired 2 days ago", "Expired 30 days ago"])
''')

edit('''    c.raises("B-05 a third is not a short decimal", lambda: dec(F(1, 3)), ValueError)
''', '''    c.raises("B-05 a third is not a short decimal", lambda: dec(F(1, 3)), ValueError)
    c.eq("B-05 the decimal text of zero and of six decimals", [dec(F(0)), dec(F(1, 10 ** 6)), dec(F(-3, 2))], ["0", "0.000001", "-1.5"])
    c.raises("B-05 seven decimals are refused", lambda: dec(F(1, 10 ** 7)), ValueError)
    # the number that B-05 writes, as a number (B-07 and B-16 compare with it): computed by hand, at each edge of each unit
    for v_, unit_, want_ in [("10.4", "g", "10"), ("9.96", "g", "10"), ("9.95", "g", "10"), ("9.94", "g", "9.9"), ("10.5", "g", "11"),
                             ("9.5", "ml", "9.5"), ("0.995", "L", "1"), ("0.994", "L", "0.99"), ("1.004", "L", "1"), ("1.005", "L", "1.01"),
                             ("1.2", "pcs", "1"), ("1.25", "pcs", "1.5"), ("1.74", "pcs", "1.5"), ("1.75", "pcs", "2"), ("0.2", "cloves", "0"),
                             ("0.25", "cloves", "0.5")]:
        c.eq("B-05 the value that is written for %s %s" % (v_, unit_), dec(displayed(F(v_), unit_)), want_)
''')

edit('''    c.eq("B-06 250 ml is 0.25 L", convert(F(250), "ml", "L"), F(1, 4))
''', '''    c.eq("B-06 250 ml is 0.25 L", convert(F(250), "ml", "L"), F(1, 4))
    c.eq("B-06 the same unit changes nothing", [convert(F(7), "g", "g"), convert(F(3), "pcs", "pcs"), convert(F(2), "cloves", "cloves"),
                                               convert(F(1, 2), "L", "L"), convert(F(5), "ml", "ml")], [F(7), F(3), F(2), F(1, 2), F(5)])
    c.eq("B-06 1500 ml is 1.5 L", convert(F(1500), "ml", "L"), F(3, 2))
''')

edit('''    c.eq("B-07 no chicken in K6", available("chicken", F(200), "g", kit["K6"], t), False)
''', '''    c.eq("B-07 no chicken in K6", available("chicken", F(200), "g", kit["K6"], t), False)
    # the amount that is compared is the amount that is written (B-05), in every unit (computed by hand)
    for label_, ing_, amount_, unit_, qty_, qunit_, want_ in [
            ("cloves against cloves: 3 are enough for 2", "garlic", "2", "cloves", "3", "cloves", True),
            ("cloves against cloves: 1 is short of 2", "garlic", "2", "cloves", "1", "cloves", False),
            ("pieces against pieces: 1 is enough for 1", "egg", "1", "pcs", "1", "pcs", True),
            ("10.4 g is written 10 g: 10 g are enough", "tomato", "10.4", "g", "10", "g", True),
            ("10.5 g is written 11 g: 10 g are short", "tomato", "10.5", "g", "10", "g", False),
            ("9.5 g is written 9.5 g: 9.5 g are enough", "tomato", "9.5", "g", "9.5", "g", True),
            ("9.96 g is written 10 g: 10 g are enough", "tomato", "9.96", "g", "10", "g", True),
            ("1.2 pieces are written 1: 1 is enough", "egg", "1.2", "pcs", "1", "pcs", True)]:
        c.eq("B-07 " + label_, available(ing_, F(amount_), unit_, [_item(1, ing_, content, qty_, qunit_, content.ings[ing_].zone, D("2026-05-01"))], t), want_)
''')

edit('''    c.eq("B-09 fresh row still makes the line available", next(m for m in o_exp if m.recipe.id == "a").status[1], ("have", None))
''', '''    c.eq("B-09 fresh row still makes the line available", next(m for m in o_exp if m.recipe.id == "a").status[1], ("have", None))
    for days_, want_ in [(0, 1), (2, 1), (3, 0)]:  # use-first is 0 to 2 days left: today counts, 3 days do not
        o_uf = suggestions(cont2, [replace(spinach_soon, expiry=t + timedelta(days=days_)), pan, ri], t)
        c.eq("B-09 spinach with %d days left: %d rescued" % (days_, want_), [len(m.rescue) for m in o_uf if m.recipe.id == "a"], [want_])
''')

edit('''    c.eq("A-02-8 K2 cards", (h2.expiring, h2.low, h2.almost), (2, 4, 2))
''', '''    c.eq("A-02-8 K2 cards", (h2.expiring, h2.low, h2.almost), (2, 4, 2))
    c.eq("A-02-8 K1 cards: two rows are 1 day away and none is low", (h1.expiring, h1.low, h1.almost), (2, 0, 0))
    c.eq("K1 banner rows are the first three of four", h1.alert_rows, ["Ground Beef", "Spinach", "Mozzarella Cheese"])
''')

edit('''    c.eq("B-16 presence: an expired row is not in the stock line", stock_line(gp_, rows_, t), "You have 2 pcs")
''', '''    c.eq("B-16 presence: an expired row is not in the stock line", stock_line(gp_, rows_, t), "You have 2 pcs")
    # presence rows that tie, one row in another kind, a row that expires today (computed by hand)
    k7_rest_ = [r for r in kit["K7"] if r.ingredient != "garlic"]
    pa_ = replace(_item(4, "garlic", content, 1, "pcs", "pantry", D("2026-05-08")), added=9)
    pb_ = replace(_item(14, "garlic", content, 1, "pcs", "pantry", D("2026-05-08")), added=3)
    c.eq("B-16 presence: one expiry, the earlier addedAt is offered, although its id is larger",
         next(p for p in propose_deductions(content, pasta, 3, {}, k7_rest_ + [pa_, pb_], t) if p.kind == "presence").row, pb_.id)
    pc_, pd_ = replace(pa_, added=5), replace(pb_, added=5)
    c.eq("B-16 presence: one expiry and one addedAt, the smaller id is offered, whatever the order of the list",
         next(p for p in propose_deductions(content, pasta, 3, {}, k7_rest_ + [pd_, pc_], t) if p.kind == "presence").row, pc_.id)
    mixed_ = [_item(11, "tomato", content, 100, "g", "fridge", D("2026-04-25")), _item(12, "tomato", content, 2, "pcs", "fridge", D("2026-04-25"))]
    c.eq("B-16 100 g and 2 pcs against 300 g: one row in another kind makes a presence line, offered on the first row",
         [(p.kind, p.row, stock_line(p, mixed_, t)) for p in propose_deductions(content, one_line_, 3, {}, mixed_, t)],
         [("presence", mixed_[0].id, "You have 100 g and 2 pcs")])
    today_garlic_ = _item(3, "garlic", content, 2, "pcs", "pantry", D("2026-04-18"))
    rows_today_ = k7_rest_ + [today_garlic_]
    gp_today_ = next(p for p in propose_deductions(content, pasta, 3, {}, rows_today_, t) if p.kind == "presence")
    c.eq("B-16 presence: a row that expires today is offered and is in the stock line", (gp_today_.row, stock_line(gp_today_, rows_today_, t)),
         (today_garlic_.id, "You have 2 pcs"))
''')

edit('''    c.eq("B-17 one item makes three requests",''', '''    def named_row_(n, name, expiry):
        return Item("00000000-0000-4000-8000-%012d" % n, None, name, F(1), F(1), "pcs", "fridge", D(expiry), n)
    c.eq("B-17 the names of a day are ordered without regard to capital letters",
         [b for i, _, b in digest_schedule([named_row_(91, "Banana", "2026-04-19"), named_row_(92, "apple", "2026-04-19")], t, 540) if i == "digest-2026-04-19"],
         ["Close to their date: apple and Banana."])
    c.eq("B-17 two spellings of one name: the one with the capital letter is written, whatever the order of the list",
         [b for i, _, b in digest_schedule([named_row_(93, "milk", "2026-04-19"), named_row_(94, "Milk", "2026-04-19")], t, 540) if i == "digest-2026-04-19"],
         ["Close to its date: Milk."])
    c.eq("B-17 one item makes three requests",''')

edit('''    c.eq("B-22 idle 3600", idle_text(3600), "1 h")
''', '''    c.eq("B-22 idle 3600", idle_text(3600), "1 h")
    c.eq("B-22 idle at the minute edge", [idle_text(59), idle_text(60), idle_text(61), idle_text(119), idle_text(120)],
         ["59 sec", "1 min", "1 min 1 sec", "1 min 59 sec", "2 min"])
    c.eq("B-22 idle at the hour edge", [idle_text(3599), idle_text(3600), idle_text(3660), idle_text(7140), idle_text(86400)],
         ["59 min 59 sec", "1 h", "1 h 1 min", "1 h 59 min", "24 h"])
    c.eq("B-22 fill stays between 0 and 1, whatever the clock says", [fill(tm, 995), fill(tm, 1000), fill(tm, 1480), fill(tm, 3000)], [F(0), F(0), F(1), F(1)])
''')

edit('''    c.eq("B-24 pcs down at smallest", stepper_down(F(1, 2), "pcs"), None)
''', '''    c.eq("B-24 pcs down at smallest", stepper_down(F(1, 2), "pcs"), None)
    c.eq("B-24 g: above 10 down by 10, 10 itself down to 9, below 10 down by 1, 1 and below have no step down",
         [stepper_down(F(v), "g") for v in ("10.5", "11", "19", "20", "9.5", "2", "1", "0.5")],
         [F("0.5"), F(1), F(9), F(10), F("8.5"), F(1), None, None])
    c.eq("B-24 g: up from 9.5 and from 10.5", [stepper_up(F("9.5"), "g"), stepper_up(F("10.5"), "g")], [F("10.5"), F("20.5")])
    c.eq("B-24 L, pieces and cloves: the smallest step is 0.1 L and half",
         [stepper_down(F("0.2"), "L"), stepper_down(F("0.1"), "L"), stepper_down(F("1.5"), "pcs"), stepper_down(F(1), "pcs"),
          stepper_down(F("0.5"), "cloves"), stepper_down(F(1), "cloves")], [F(1, 10), None, F(1), F(1, 2), None, F(1, 2)])
    # the shorter form of the step down for g and ml is the same function as the first form (the long branches below are the old text)
    for k_ in range(0, 801):
        v_ = F(k_, 20)  # 0, 0.05, ... 40
        step_ = 10 if v_ >= 10 else 1
        old_ = v_ - step_ if v_ - step_ > 0 else (v_ - 1 if v_ - 1 > 0 else None)
        c.eq("B-24 the step down of %s g is the first form" % v_, stepper_down(v_, "g"), old_)
''')

edit('''    c.eq("B-25 the note: CRLF is one line end, the ends are trimmed", note_text("  hello\\r\\nworld \\r\\n"), "hello\\nworld")
''', '''    c.eq("B-25 the note: CRLF is one line end, the ends are trimmed", note_text("  hello\\r\\nworld \\r\\n"), "hello\\nworld")
    c.eq("B-25 a fact: a scalar below U+0020 and U+007F are spaces, U+0080 and above are kept",
         [fact_text("a\\x1fb"), fact_text("a\\x7fb"), fact_text("a\\x80b"), fact_text("a b")], ["a b", "a b", "a\\x80b", "a b"])
    c.eq("B-25 the note: a lone CR is a line end", note_text("a\\rb"), "a\\nb")
    c.eq("B-25 the closed list of channels", list(REPORT_CHANNELS), ["appstore", "testflight", "development"])
''')

edit('''                                 ({"reduceMotion": True}, 11, "Reduce Motion: on")]:''', '''                                 ({"reduceMotion": True}, 11, "Reduce Motion: on"), ({"tzOffsetMinutes": -720}, 6, "Time zone: UTC-12:00"),
                                 ({"tzOffsetMinutes": -721}, 6, "Time zone: unknown"), ({"tzOffsetMinutes": 840}, 6, "Time zone: UTC+14:00"),
                                 ({"tzOffsetMinutes": -1}, 6, "Time zone: UTC-00:01"), ({"tzOffsetMinutes": 59}, 6, "Time zone: UTC+00:59"),
                                 ({"reminderMinute": -1}, 9, "Reminder: unknown"), ({"freeMB": 0}, 13, "Storage free: 0 MB"),
                                 ({"freeMB": -1}, 13, "Storage free: unknown"), ({"items": 0}, 14, "Items: 0")]:''')

# the C4 hand-checked cases, after the C3 ones
edit('''    # B-26 the event log: the closed list, the date text, the lines
    c.eq("B-26 the closed list has 21 event codes", len(EVENT_CODES), 21)''', '''    # C4: the ties, the two optional lines, the headings of the tiers (computed by hand)
    c4_ = build_c4()
    rows4_ = [_item(1, "pasta", c4_, 500, "g", "pantry", D("2026-06-01")), _item(2, "salt", c4_, 500, "g", "pantry", D("2026-06-01"))]
    c.eq("B-09 C4 the same title in lower case and the same minutes: the id decides, whatever the authored order",
         [m.recipe.id for m in suggestions(c4_, rows4_, t)], ["alpha-pasta", "zeta-pasta", "topped-pasta"])
    c.eq("B-08 C4 two optional lines that are missing are both named",
         status_line(c4_, next(m for m in suggestions(c4_, rows4_, t) if m.recipe.id == "topped-pasta")), "Missing: basil (optional), chili (optional)")
    c.eq("B-27 C4 two names that differ only in a capital letter: the smaller id first; capital letters do not order",
         catalog_search(c4_, "a"), ["x2", "x3", "x1", "basil", "pasta", "salt"])
    c.eq("B-09 the headings of the tiers", [tier_title(k_) for k_ in TIER_ORDER], ["Ready Now", "Almost Ready", "Smart Swap", "Need a few things"])
    c.eq("B-09 a tab reads the heading and the number in brackets",
         [tier_tab_text("readyNow", 2), tier_tab_text("almostReady", 0), tier_tab_text("smartSwap", 12), tier_tab_text(None, 1)],
         ["Ready Now (2)", "Almost Ready (0)", "Smart Swap (12)", "Need a few things (1)"])
    for q_, want_ in [("\\r\\negg\\r\\n", ["egg"]), ("egg\\r", ["egg"]), ("\\u00a0egg", []), ("\\x0cegg", [])]:
        c.eq("B-27 only space, tab, line feed and carriage return are trimmed from a query: %r" % q_, catalog_search(content, q_), want_)
    c.eq("B-27 a custom row: the typed text is trimmed of the same four characters", [custom_item_name(content, "\\r\\nZzz\\r\\n"), custom_item_name(content, "\\u00a0Zzz")],
         ["Zzz", "\\u00a0Zzz"])
    c.eq("B-12 an inventory search trims the same four characters",
         [[r.id for r in search_items(kit["K1"], q_)] for q_ in ("\\r\\noil\\r\\n", "oil\\r", "\\u00a0oil")], [[kit["K1"][4].id], [kit["K1"][4].id], []])
    two_oils_ = [replace(owned(2, "olive-oil", 1, "L", "2026-05-01"), added=3), replace(owned(1, "olive-oil", 500, "ml", "2026-05-01"), added=9)]
    c.eq("B-27 you have: one expiry, the earlier addedAt decides the unit, although its id is larger", you_have_text(two_oils_, "olive-oil"), "You have 1.5 L")
    two_oils_ = [replace(owned(2, "olive-oil", 1, "L", "2026-05-01"), added=5), replace(owned(1, "olive-oil", 500, "ml", "2026-05-01"), added=5)]
    c.eq("B-27 you have: one expiry and addedAt, the smaller id decides the unit", you_have_text(two_oils_, "olive-oil"), "You have 1500 ml")

    # B-26 the event log: the closed list, the date text, the lines
    c.eq("B-26 the closed list has 21 event codes", len(EVENT_CODES), 21)''')

# ---------------------------------------------------------------------------- the vectors
edit('''        add("B-05", "scaled %s %s base %d servings %d" % (amount, unit, base, servings),
            {"amount": amount, "unit": unit, "baseServings": base, "servings": servings},
            amount_text(scaled(F(amount), servings, base), unit))''', '''        add("B-05", "scaled %s %s base %d servings %d" % (amount, unit, base, servings),
            {"kind": "text", "amount": amount, "unit": unit, "baseServings": base, "servings": servings},
            amount_text(scaled(F(amount), servings, base), unit))
        add("B-05", "written value of scaled %s %s base %d servings %d" % (amount, unit, base, servings),
            {"kind": "displayed", "amount": amount, "unit": unit, "baseServings": base, "servings": servings},
            dec(displayed(scaled(F(amount), servings, base), unit)))''')

edit('''            add("B-06", "comparable %s %s" % (a, b), {"a": a, "b": b}, comparable(a, b))
''', '''            add("B-06", "comparable %s %s" % (a, b), {"kind": "comparable", "a": a, "b": b}, comparable(a, b))
    for q_, a, b in [("7", "g", "g"), ("3", "pcs", "pcs"), ("2", "cloves", "cloves"), ("5", "ml", "ml"), ("0.5", "L", "L"), ("1", "L", "ml"),
                     ("0.25", "L", "ml"), ("250", "ml", "L"), ("1500", "ml", "L"), ("1", "ml", "L"), ("2.5", "L", "ml")]:
        add("B-06", "convert %s %s to %s" % (q_, a, b), {"kind": "convert", "quantity": q_, "from": a, "to": b}, dec(convert(F(q_), a, b)))
''')

edit('''    # B-16 cook-and-deduct
    pasta = next(r for r in content.recipes if r.id == "tomato-pasta")
''', '''    # B-07 with inline rows, the amount that is written is the amount that is needed, in every unit
    for label, ing_, amount_, unit_, qty_, qunit_ in [
            ("cloves against cloves: 3 are enough for 2", "garlic", "2", "cloves", "3", "cloves"),
            ("cloves against cloves: 1 is short of 2", "garlic", "2", "cloves", "1", "cloves"),
            ("pieces against pieces: 1 is enough for 1", "egg", "1", "pcs", "1", "pcs"),
            ("10.4 g is written 10 g: 10 g are enough", "tomato", "10.4", "g", "10", "g"),
            ("10.5 g is written 11 g: 10 g are short", "tomato", "10.5", "g", "10", "g"),
            ("9.5 g is written 9.5 g: 9.5 g are enough", "tomato", "9.5", "g", "9.5", "g"),
            ("9.96 g is written 10 g: 10 g are enough", "tomato", "9.96", "g", "10", "g"),
            ("1.2 pieces are written 1: 1 is enough", "egg", "1.2", "pcs", "1", "pcs")]:
        rows_ = [_item(1, ing_, content, qty_, qunit_, content.ings[ing_].zone, date(2026, 5, 1))]
        add("B-07", "inline " + label, {"kind": "rows", "today": _iso(t), "line": {"ingredientId": ing_, "amount": amount_, "unit": unit_}, "baseServings": 1,
                                        "servings": 1, "rows": [item_json(x) for x in rows_]},
            available(ing_, scaled(F(amount_), 1, 1), unit_, rows_, t))
    # B-16 cook-and-deduct
    pasta = next(r for r in content.recipes if r.id == "tomato-pasta")
''')

edit('''    b16("presence: the row that expires first is offered, and an expired row is not in the line",
        pasta, 3, [r for r in kit["K7"] if r.ingredient != "garlic"] + [garlic_a, garlic_b, garlic_x], presence_on=True)
''', '''    b16("presence: the row that expires first is offered, and an expired row is not in the line",
        pasta, 3, [r for r in kit["K7"] if r.ingredient != "garlic"] + [garlic_a, garlic_b, garlic_x], presence_on=True)
    k7_rest = [r for r in kit["K7"] if r.ingredient != "garlic"]
    pres_a = replace(_item(4, "garlic", content, 1, "pcs", "pantry", date(2026, 5, 8)), added=9)
    pres_b = replace(_item(14, "garlic", content, 1, "pcs", "pantry", date(2026, 5, 8)), added=3)
    b16("presence: one expiry, the earlier addedAt is offered, although its id is larger", pasta, 3, k7_rest + [pres_a, pres_b], presence_on=True)
    b16("presence: one expiry and one addedAt, the smaller id is offered, whatever the order of the list", pasta, 3,
        k7_rest + [replace(pres_b, added=5), replace(pres_a, added=5)], presence_on=True)
    b16("presence: a row that expires today is offered and is in the line", pasta, 3, k7_rest + [_item(3, "garlic", content, 2, "pcs", "pantry", date(2026, 4, 18))],
        presence_on=True)
    b16("100 g and 2 pcs against 300 g: one row in another kind makes a presence line, offered on the first row", one_line, 3,
        [_item(11, "tomato", content, 100, "g", "fridge", date(2026, 4, 25)), _item(12, "tomato", content, 2, "pcs", "fridge", date(2026, 4, 25))], presence_on=True)
    b16("one expiry and one addedAt: the row with the smaller id is reduced first, whatever the order of the list", one_line, 3,
        [replace(_item(22, "tomato", content, 200, "g", "fridge", date(2026, 4, 20)), added=9), replace(_item(21, "tomato", content, 250, "g", "fridge", date(2026, 4, 20)), added=9)])
''')

# B-08 inline cases with C3 (use-first edges) and C4
edit('''            ("the first member cannot be offered, the second can", c3nj, c3n, "lime-pasta", pantry3 + [c3row(3, "lemon", 2, "pcs")])]:''',
     '''            ("the first member cannot be offered, the second can", c3nj, c3n, "lime-pasta", pantry3 + [c3row(3, "lemon", 2, "pcs")]),
            ("an ingredient that expires today is use-first", c3j, c3, "plain-pasta", [c3row(1, "pasta", 500, "g", "2026-04-18"), pantry3[1]]),
            ("an ingredient with 2 days left is use-first", c3j, c3, "plain-pasta", [c3row(1, "pasta", 500, "g", "2026-04-20"), pantry3[1]]),
            ("an ingredient with 3 days left is not use-first", c3j, c3, "plain-pasta", [c3row(1, "pasta", 500, "g", "2026-04-21"), pantry3[1]])]:''')

edit('''    b16("swap: lemon replaced by vinegar", lemon_pasta, 2,''', '''    # C4: the ties, two optional lines that are missing, the headings of the tiers
    c4 = build_c4()
    c4j = content_json(c4)
    rows4 = [_item(1, "pasta", c4, 500, "g", "pantry", date(2026, 6, 1)), _item(2, "salt", c4, 500, "g", "pantry", date(2026, 6, 1))]
    m4 = match_recipe(c4, next(r for r in c4.recipes if r.id == "topped-pasta"), 2, rows4, t)
    add("B-08", "inline two optional lines that are missing are both named", {"kind": "inline", "content": c4j, "rows": [item_json(x) for x in rows4], "today": _iso(t),
                                                                              "recipeId": "topped-pasta", "servings": 2},
        {"tier": m4.tier, "lines": [st if sub is None else "swap:%s" % sub for st, sub in m4.status], "rescueCount": len(m4.rescue), "statusLine": status_line(c4, m4)})
    add("B-09", "inline: the same title in lower case and the same minutes: the id decides, whatever the authored order",
        {"kind": "inline", "content": c4j, "rows": [item_json(x) for x in rows4], "today": _iso(t)}, [m.recipe.id for m in suggestions(c4, rows4, t)])
    add("B-09", "the headings of the tiers, in tier order", {"kind": "tierTitles"}, [{"tier": k, "title": tier_title(k)} for k in TIER_ORDER])
    for tier_ in TIER_ORDER:
        for n_ in (0, 1, 2, 12):
            add("B-09", "tab label %s %d" % (tier_, n_), {"kind": "tierTab", "tier": tier_, "count": n_}, tier_tab_text(tier_, n_))
    add("B-27", "search 'a' with two names that differ only in a capital letter", {"kind": "search", "query": "a", "content": c4j}, catalog_search(c4, "a"))
    b16("swap: lemon replaced by vinegar", lemon_pasta, 2,''')

edit('''    for text, zone in [("oil", None), ("OIL", "pantry"), (" oil ", None), ("e", "fridge"), ("zzz", None), ("", "freezer"), ("   ", None)]:''',
     '''    for text, zone in [("oil", None), ("OIL", "pantry"), (" oil ", None), ("e", "fridge"), ("zzz", None), ("", "freezer"), ("   ", None),
                       ("\\r\\noil\\r\\n", None), ("oil\\r", "pantry"), ("\\u00a0oil", None)]:''')

edit('''    cn_rows = cook_next(suggestions(content, rescue_rows, t))''', '''    two_rows = [replace(r, expiry=t + timedelta(days=1)) if r.ingredient in ("pasta", "tomato") else r for r in kit["K5"]]
    cn_two = cook_next(suggestions(content, two_rows, t))
    add("B-21", "cook-next with two rescued ingredients", {"kind": "cookNextRows", "today": _iso(t), "rows": [item_json(x) for x in two_rows]},
        {"recipeId": cn_two.recipe.id, "line": cook_next_line(content, cn_two)})
    cn_rows = cook_next(suggestions(content, rescue_rows, t))''')

edit('''    add("B-17", "empty kitchen", {"kind": "kitchen", "kitchen": "EMPTY", "today": _iso(t), "nowMinuteOfDay": 540, "reminderMinuteOfDay": 1080}, digest_json([], 540))
''', '''    add("B-17", "empty kitchen", {"kind": "kitchen", "kitchen": "EMPTY", "today": _iso(t), "nowMinuteOfDay": 540, "reminderMinuteOfDay": 1080}, digest_json([], 540))
    add("B-17", "the reminder time of a new install", {"kind": "defaults"}, {"reminderMinuteOfDay": digest_schedule.__defaults__[0]})
''')

edit('''    custom_eggs = Item("00000000-0000-4000-8000-000000000099", None, "eggs", F(3), F(3), "pcs", "fridge", date(2026, 4, 19), 99)
    for label, rows_ in [
            ("names that differ only in case are one name",''', '''    custom_eggs = Item("00000000-0000-4000-8000-000000000099", None, "eggs", F(3), F(3), "pcs", "fridge", date(2026, 4, 19), 99)

    def named_row(n, name, expiry):
        return Item("00000000-0000-4000-8000-%012d" % n, None, name, F(1), F(1), "pcs", "fridge", date.fromisoformat(expiry), n)
    for label, rows_ in [
            ("the names of a day are ordered without regard to capital letters", [named_row(91, "Banana", "2026-04-19"), named_row(92, "apple", "2026-04-19")]),
            ("two spellings of one name: the one with the capital letter is written, whatever the order of the list",
             [named_row(93, "milk", "2026-04-19"), named_row(94, "Milk", "2026-04-19")]),
            ("names that differ only in case are one name",''')

edit('''    for seconds in [5, 45, 60, 90, 480, 600, 3599 - 59, 3600, 3900, 7200, 7500]:''',
     '''    for seconds in [5, 45, 59, 60, 61, 90, 119, 120, 480, 600, 3599 - 59, 3599, 3600, 3660, 3900, 7140, 7200, 7500, 86400]:''')

edit('''    for elapsed in [0, 1, 258, 479, 480, 481, 1000]:''', '''    for elapsed in [-5, 0, 1, 258, 479, 480, 481, 1000]:''')

edit('''    for unit, vals in [("g", ["1", "2", "9", "10", "11", "15", "500"]), ("ml", ["1", "9", "10", "250"]), ("L", ["0.1", "0.15", "0.2", "1", "1.05"]),
                       ("pcs", ["0.5", "0.7", "1", "2.5"]), ("cloves", ["0.5", "1", "3"])]:''',
     '''    for unit, vals in [("g", ["1", "2", "9", "9.5", "10", "10.5", "11", "15", "19", "20", "500"]), ("ml", ["1", "9", "10", "250"]),
                       ("L", ["0.1", "0.15", "0.2", "0.3", "1", "1.05"]), ("pcs", ["0.5", "0.7", "1", "1.5", "2.5"]), ("cloves", ["0.5", "1", "3"])]:''')

# queries of B-27 and the custom row
edit('''    for q_ in ["", "   ", "e", "egg", "EGG", "  egg\\n", "to", "s", "mi", "in", "mince", "minced", "beef", "ced", "shoyu", "ch", "pe", "zzz", "milk", "a"]:''',
     '''    for q_ in ["", "   ", "e", "egg", "EGG", "  egg\\n", "to", "s", "mi", "in", "mince", "minced", "beef", "ced", "shoyu", "ch", "pe", "zzz", "milk", "a",
               "\\r\\negg\\r\\n", "egg\\r", "\\u00a0egg", "\\x0cegg"]:''')

edit('''    for q_ in ["", "   ", "egg", "Eggs", "  eggs ", "mince", "MINCE", "shoyu", "zzz", "  Zzz  ", "Olive Oil", "olive oil ", "olive"]:''',
     '''    for q_ in ["", "   ", "egg", "Eggs", "  eggs ", "mince", "MINCE", "shoyu", "zzz", "  Zzz  ", "Olive Oil", "olive oil ", "olive", "\\r\\nZzz\\r\\n", "\\u00a0Zzz"]:''')

edit('''            ("one date and one instant: the earlier added row decides the unit", "olive-oil", [orow(2, "olive-oil", 1, "L"), orow(1, "olive-oil", 500, "ml")])]:''',
     '''            ("one date and one instant: the earlier added row decides the unit", "olive-oil", [orow(2, "olive-oil", 1, "L"), orow(1, "olive-oil", 500, "ml")]),
            ("one expiry, the earlier addedAt decides the unit, although its id is larger", "olive-oil",
             [replace(orow(2, "olive-oil", 1, "L", "2026-05-01"), added=3), replace(orow(1, "olive-oil", 500, "ml", "2026-05-01"), added=9)]),
            ("one expiry and one addedAt, the smaller id decides the unit", "olive-oil",
             [replace(orow(2, "olive-oil", 1, "L", "2026-05-01"), added=5), replace(orow(1, "olive-oil", 500, "ml", "2026-05-01"), added=5)])]:''')

edit('''    for raw_ in ["iPhone16,2", "  iPhone\\t16 \\n", "", None, "   ", "a\\u0000b", "a\\u007fb", "café", "\\U0001F600 ok", "x" * 60, "x" * 61, "x" * 59 + " z", "x" * 100]:''',
     '''    for raw_ in ["iPhone16,2", "  iPhone\\t16 \\n", "", None, "   ", "a\\u0000b", "a\\u001fb", "a\\u007fb", "a\\u0080b", "café", "\\U0001F600 ok", "x" * 60, "x" * 61, "x" * 59 + " z", "x" * 100]:''')

# the report cases: the edges of the zone, the reminder, the counts
edit('''        ("a boolean is not a count", dict(REPORT_EXAMPLE, items=True)),
    ]''', '''        ("a boolean is not a count", dict(REPORT_EXAMPLE, items=True)),
        ("a zone one minute past the west end reads unknown", dict(REPORT_EXAMPLE, tzOffsetMinutes=-721)),
        ("the zone at the east end", dict(REPORT_EXAMPLE, tzOffsetMinutes=840)),
        ("a zone of one minute west of UTC", dict(REPORT_EXAMPLE, tzOffsetMinutes=-1)),
        ("a zone of 59 minutes east of UTC", dict(REPORT_EXAMPLE, tzOffsetMinutes=59)),
        ("no offset from UTC", dict(REPORT_EXAMPLE, tzOffsetMinutes=0)),
        ("a reminder below zero reads unknown", dict(REPORT_EXAMPLE, reminderMinute=-1)),
        ("zero is a count and a size", dict(REPORT_EXAMPLE, items=0, freeMB=0)),
        ("a negative free space reads unknown", dict(REPORT_EXAMPLE, freeMB=-1)),
    ]''')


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
