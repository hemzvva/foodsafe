#!/usr/bin/env python3
"""FoodSafe rule oracle: the business rules B-01..B-27 as pure Python, with hand-checked tests and the golden test vectors.

This file is the single source of truth for every rule that has a number, a sort order or a piece of text in it. The Swift
implementation (FoodSafeCore) must give the same answer for every vector in 03-ENGINEERING/fixtures/rules-vectors.json.
To change a rule: change this file and its hand-checked cases first, regenerate the fixtures, then change the Swift.

Usage (always with `python3 -I`; standard library only; Python 3.9 or newer):
  python3 -I tools/rules_reference.py                       run the hand-checked self-test
  python3 -I tools/rules_reference.py --emit DIR            self-test, then write the fixture files into DIR
  python3 -I tools/rules_reference.py --check DIR           self-test, then compare DIR and the generated document blocks with a fresh run
  python3 -I tools/rules_reference.py --update-docs         rewrite the generated blocks of the engineering documents
  python3 -I tools/rules_reference.py --print-fixtures      print the fixture tables (markdown)
  python3 -I tools/rules_reference.py --print-alarm-cases   print the table of alarm-plan cases (markdown)
  python3 -I tools/rules_reference.py --print-report-example  print the example problem report (markdown)
  python3 -I tools/rules_reference.py --print-event-codes   print the table of event codes (markdown)
  python3 -I tools/rules_reference.py --print-rule-tables   print the generated tables of BUSINESS-RULES.md (markdown)

Conventions the Swift twin follows (CORE-API.md, C-1..C-13): exact rational arithmetic (here `Fraction`, there `Decimal`), one
rounding rule (half up), no clock or locale reads, total orders, no traps.
"""
import json
import math
import os
import re
import sys
from dataclasses import dataclass, replace
from datetime import date, datetime, timedelta, timezone
from fractions import Fraction as F
from typing import Dict, List, Optional, Tuple

HERE = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.dirname(HERE)
TODAY = date(2026, 4, 18)  # the fixed test date of BUSINESS-RULES.md

# B-02: the policy numbers (days left)
EXPIRING_SOON_CARD_MAX_DAYS = 1
ALERT_MAX_DAYS = 2
SOON_BADGE_MAX_DAYS = 3
K_MISSING = 1  # B-08: the number of missing required lines an "Almost Ready" recipe may have
DIGEST_DAYS = 14  # B-17: the days ahead, today included, that the daily reminder covers
DEFAULT_REMINDER_MINUTE = 1080  # B-17: the minute of the day (18:00) of the reminder of a new install
TIMER_EXTEND_SECONDS = 60  # B-22: what `+1 min` adds to a timer
SESSION_IDLE_SECONDS = 6 * 3600  # B-22: a cooking session untouched for longer than this, with no running timer, is discarded
QUERY_TRIM = " \t\n\r"  # B-12, B-27: the four characters trimmed from both ends of a typed query

# ----------------------------------------------------------------------------- units (B-06)
KIND = {"g": "mass", "ml": "volume", "L": "volume", "pcs": "piece", "cloves": "clove"}
TO_BASE = {"g": F(1), "ml": F(1), "L": F(1000), "pcs": F(1), "cloves": F(1)}


def comparable(a: str, b: str) -> bool:
    return KIND[a] == KIND[b]


def convert(q: F, u_from: str, u_to: str) -> F:
    assert comparable(u_from, u_to), (u_from, u_to)
    return q * TO_BASE[u_from] / TO_BASE[u_to]


def rhu(x: F) -> int:
    """Round half up (ties go up). Only non-negative values are used."""
    return math.floor(x + F(1, 2))


def q2(x: F) -> F:
    """Keep at most two decimals (round half up)."""
    return F(rhu(x * 100), 100)


def dec(v: F) -> str:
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


# ----------------------------------------------------------------------------- B-05 writing an amount
def _trim(n: int, digits: int) -> str:
    whole, frac = divmod(n, 10 ** digits)
    s = "%d.%0*d" % (whole, digits, frac)
    return s.rstrip("0").rstrip(".")


def number_text(v: F, unit: str) -> str:
    if unit in ("g", "ml"):
        if v >= 10:
            return str(rhu(v))
        return _trim(rhu(v * 10), 1)
    if unit == "L":
        return _trim(rhu(v * 100), 2)
    if unit in ("pcs", "cloves"):
        n = rhu(v * 2)
        whole, odd = divmod(n, 2)
        return "%d.5" % whole if odd else str(whole)
    raise ValueError(unit)


def amount_text(v: F, unit: str) -> str:
    """`300 g`, `1.5 pcs`, `2 cloves`; exactly one clove reads `1 clove`. `pcs` is an abbreviation and stays `pcs`."""
    n = number_text(v, unit)
    return "%s %s" % (n, "clove" if unit == "cloves" and n == "1" else unit)


def displayed(v: F, unit: str) -> F:
    """The numeric value that B-05 writes (what the person reads)."""
    if unit in ("g", "ml"):
        return F(rhu(v)) if v >= 10 else F(rhu(v * 10), 10)
    if unit == "L":
        return F(rhu(v * 100), 100)
    return F(rhu(v * 2), 2)


# ----------------------------------------------------------------------------- B-01, B-02, B-03
def days_left(expiry: date, today: date) -> int:
    return (expiry - today).days


def badge(d: int) -> Optional[str]:
    if d < 0:
        return "Expired"
    if d <= SOON_BADGE_MAX_DAYS:
        return "Soon"
    return None


def in_expiring_card(d: int) -> bool:
    return d <= EXPIRING_SOON_CARD_MAX_DAYS


def in_alert(d: int) -> bool:
    return d <= ALERT_MAX_DAYS


def _plural(n: int, one: str, many: str) -> str:
    return one if n == 1 else many


def expiry_text(d: int, estimate: bool = False) -> str:
    t = "~" if estimate else ""
    if d < 0:
        return "Expired %d %s ago" % (-d, _plural(-d, "day", "days"))
    if d == 0:
        return "Exp: today"
    if d == 1:
        return "Exp: %s1 day" % t
    if d < 60:
        return "Exp: %s%d days" % (t, d)
    if d < 365:
        return "Exp: %s%d months" % (t, d // 30)
    n = d // 365
    return "Exp: %s%d %s" % (t, n, _plural(n, "year", "years"))


def expires_in_text(d: int, estimate: bool = False) -> str:
    t = "~" if estimate else ""
    if d < 0:
        return "Expired %d %s ago" % (-d, _plural(-d, "day", "days"))
    if d == 0:
        return "Expires today"
    return "Expires in %s%d %s" % (t, d, _plural(d, "day", "days"))


# ----------------------------------------------------------------------------- entities
@dataclass(frozen=True)
class Item:
    id: str
    ingredient: Optional[str]  # None = custom item
    name: str
    qty: F
    start: F
    unit: str
    zone: str
    expiry: date
    added: int = 0
    estimate: bool = False


@dataclass(frozen=True)
class Ing:
    id: str
    name: str
    category: str
    unit: str
    zone: str
    shelf: int
    qty: F
    starter: bool
    cluster: Optional[str] = None
    aliases: Tuple[str, ...] = ()


@dataclass(frozen=True)
class Line:
    ing: str
    amount: F
    unit: str
    optional: bool = False


@dataclass(frozen=True)
class Step:
    title: str
    instruction: str
    picture: str
    timer: Optional[int] = None
    ings: Tuple[str, ...] = ()


@dataclass(frozen=True)
class Recipe:
    id: str
    title: str
    minutes: int
    base: int
    lines: Tuple[Line, ...]
    steps: Tuple[Step, ...]


@dataclass
class Content:
    ings: Dict[str, Ing]
    recipes: List[Recipe]
    clusters: Dict[str, List[str]]  # cluster id -> member ids in authored order
    factors: Dict[Tuple[str, str, str], Tuple[F, str]]  # (from, fromUnit, to) -> (amount per from unit, to unit)

    def cluster_of(self, ing: str) -> Optional[List[str]]:
        c = self.ings[ing].cluster
        return self.clusters[c] if c else None


# ----------------------------------------------------------------------------- B-04 scaling
def scaled(amount: F, servings: int, base: int) -> F:
    return amount * servings / base


# ----------------------------------------------------------------------------- B-07 availability
def rows_of(ing: str, items: List[Item], today: date) -> List[Item]:
    return [r for r in items if r.ingredient == ing and days_left(r.expiry, today) >= 0]


def available(ing: str, amount: F, unit: str, items: List[Item], today: date) -> bool:
    rows = rows_of(ing, items, today)
    if not rows:
        return False
    if any(not comparable(r.unit, unit) for r in rows):
        return True
    stock = sum((convert(r.qty, r.unit, unit) for r in rows), F(0))
    return stock >= displayed(amount, unit)


# ----------------------------------------------------------------------------- B-10 substitute amount
def substitute_amount(content: Content, from_ing: str, from_unit: str, amount: F, sub: str) -> Optional[Tuple[F, str]]:
    """B-10. None when the units differ in kind and no factor exists (invariant I-10 makes that unreachable with valid content)."""
    if KIND[from_unit] == KIND[content.ings[sub].unit]:
        return amount, from_unit
    found = content.factors.get((from_ing, from_unit, sub))
    if found is None:
        return None
    per, to_unit = found
    return amount * per, to_unit


# ----------------------------------------------------------------------------- B-08 / B-09 match and order
@dataclass
class Match:
    recipe: Recipe
    servings: int
    status: List[Tuple[str, Optional[str]]]  # ("have"|"swap"|"missing"|"missingOptional", substitute id)
    tier: Optional[str]
    rescue: List[str]

    @property
    def n_missing(self) -> int:
        return sum(1 for s, _ in self.status if s == "missing")

    @property
    def n_optional(self) -> int:
        return sum(1 for s, _ in self.status if s == "missingOptional")


def use_first_ingredients(items: List[Item], today: date) -> set:
    return {r.ingredient for r in items
            if r.ingredient and 0 <= days_left(r.expiry, today) <= ALERT_MAX_DAYS}


def match_recipe(content: Content, r: Recipe, servings: int, items: List[Item], today: date) -> Match:
    status: List[Tuple[str, Optional[str]]] = []
    for ln in r.lines:
        amt = scaled(ln.amount, servings, r.base)
        if available(ln.ing, amt, ln.unit, items, today):
            status.append(("have", None))
            continue
        if ln.optional:
            status.append(("missingOptional", None))
            continue
        found = None
        members = content.cluster_of(ln.ing)
        if members:
            for s in members:
                if s == ln.ing:
                    continue
                sub_amt = substitute_amount(content, ln.ing, ln.unit, amt, s)
                if sub_amt is None:
                    continue  # no factor: this member is not offered
                samt, sunit = sub_amt
                if available(s, samt, sunit, items, today):
                    found = s
                    break
        status.append(("swap", found) if found else ("missing", None))
    n_missing = sum(1 for s, _ in status if s == "missing")
    # D-X-69: an optional line never changes the tier; only required lines decide it
    if n_missing == 0:
        tier = "smartSwap" if any(s == "swap" for s, _ in status) else "readyNow"
    elif n_missing <= K_MISSING:
        tier = "almostReady"
    else:
        tier = None
    uf = use_first_ingredients(items, today)
    eff: List[str] = []
    for (s, sub), ln in zip(status, r.lines):
        if s == "have":
            eff.append(ln.ing)
        elif s == "swap":
            eff.append(sub)
    rescue = [e for e in dict.fromkeys(eff) if e in uf]
    return Match(r, servings, status, tier, rescue)


TIER_ORDER = ["readyNow", "almostReady", "smartSwap", None]
TIER_TITLE = {"readyNow": "Ready Now", "almostReady": "Almost Ready", "smartSwap": "Smart Swap"}  # the words of the three tabs of mockup 05


def tier_title(tier: Optional[str]) -> str:
    """B-09: the heading of one of the three tabs. A recipe in no tier (None) has no tab and no heading: asking for it is an error."""
    return TIER_TITLE[tier]


def tier_tab_text(tier: Optional[str], count: int) -> str:
    """B-09: the label of a tier tab, the heading and the number of recipes in brackets: `Ready Now (2)`."""
    return "%s (%d)" % (TIER_TITLE[tier], count)


def order_matches(matches: List[Match]) -> List[Match]:
    def key(m: Match):
        missing = m.n_missing if m.tier is None else m.n_missing + m.n_optional
        return (TIER_ORDER.index(m.tier), -len(m.rescue), missing, m.recipe.minutes, m.recipe.title.lower(), m.recipe.id)
    return sorted(matches, key=key)


def suggestions(content: Content, items: List[Item], today: date, servings: Optional[Dict[str, int]] = None) -> List[Match]:
    servings = servings or {}
    ms = [match_recipe(content, r, servings.get(r.id, r.base), items, today) for r in content.recipes]
    return order_matches(ms)


def cook_next(ordered: List[Match]) -> Optional[Match]:
    """B-21: the first recipe of the order that the person can cook now, which is Ready Now or Smart Swap. Almost Ready misses a required
    line and a recipe in no tier misses more, so neither is offered as the next thing to cook; with none that can be cooked there is no card."""
    for m in ordered:
        if m.tier in ("readyNow", "smartSwap"):
            return m
    return None


def _names(content: Content, ids: List[str]) -> List[str]:
    return [content.ings[i].name.lower() for i in ids]


def status_line(content: Content, m: Match) -> str:
    r = m.recipe
    if m.tier == "readyNow":
        left_out = [content.ings[ln.ing].name.lower() + " (optional)" for (s, _), ln in zip(m.status, r.lines) if s == "missingOptional"]
        return "Missing: " + ", ".join(left_out) if left_out else "All ingredients available"
    if m.tier == "smartSwap":
        pairs = ["%s → %s" % (content.ings[ln.ing].name.lower(), content.ings[sub].name.lower())
                 for (s, sub), ln in zip(m.status, r.lines) if s == "swap"]
        return "Swap: " + ", ".join(pairs)
    req = [content.ings[ln.ing].name.lower() for (s, _), ln in zip(m.status, r.lines) if s == "missing"]
    opt = [content.ings[ln.ing].name.lower() + " (optional)" for (s, _), ln in zip(m.status, r.lines) if s == "missingOptional"]
    if m.tier == "almostReady":
        return "Missing: " + ", ".join(req + opt)
    names = req
    if len(names) > 3:
        return "Missing: %s and %d more" % (", ".join(names[:3]), len(names) - 3)
    return "Missing: " + ", ".join(names)


def cook_next_line(content: Content, m: Match) -> str:
    if not m.rescue:
        return status_line(content, m)
    names = _names(content, m.rescue)
    if len(names) == 1:
        return "Uses your %s" % names[0]
    if len(names) == 2:
        return "Uses your %s and %s" % (names[0], names[1])
    return "Uses your %s, %s and %d more" % (names[0], names[1], len(names) - 2)


# ----------------------------------------------------------------------------- B-11 low stock
def stock_state(qty: F, start: F) -> Optional[str]:
    if qty * 5 <= start:
        return "Almost Empty"
    if qty * 2 <= start:
        return "Low Stock"
    return None


# ----------------------------------------------------------------------------- B-12 orders and search
def sort_items(items: List[Item], today: date) -> List[Item]:
    return sorted(items, key=lambda r: (days_left(r.expiry, today), r.name.lower(), r.added, r.id))


def search_items(items: List[Item], text: str, zone: Optional[str] = None) -> List[Item]:
    t = text.strip(QUERY_TRIM).lower()
    return [r for r in items if (not t or t in r.name.lower()) and (zone is None or r.zone == zone)]


# ----------------------------------------------------------------------------- B-27 add picker (S-15) and owned text (S-03, S-15)

def about_text(shelf_days: int) -> str:
    """`about 5 days`, `about 2 months`, `about 1 year`: the thresholds of B-03; a value below 1 is read as 1."""
    d = max(1, shelf_days)
    if d < 60:
        return "about %d %s" % (d, _plural(d, "day", "days"))
    if d < 365:
        return "about %d months" % (d // 30)
    n = d // 365
    return "about %d %s" % (n, _plural(n, "year", "years"))


def _name_key(i: "Ing"):
    return (i.name.lower(), i.id.lower())


def catalog_search(content: "Content", query: str) -> List[str]:
    """Ids of the matching ingredients, in the order the list shows them."""
    q = query.strip(QUERY_TRIM).lower()
    if not q:
        return []
    groups: List[List["Ing"]] = [[], [], []]
    for i in content.ings.values():
        name = i.name.lower()
        if name.startswith(q):
            groups[0].append(i)
        elif q in name:
            groups[1].append(i)
        elif any(q in a.lower() for a in i.aliases):
            groups[2].append(i)
    out: List[str] = []
    for g in groups:
        out += [i.id for i in sorted(g, key=_name_key)]
    return out


def catalog_category(content: "Content", category: str) -> List[str]:
    return [i.id for i in sorted((i for i in content.ings.values() if i.category == category), key=_name_key)]


def custom_item_name(content: "Content", query: str) -> Optional[str]:
    """The text of the last row `Add "{query}" as your own item`; None when no such row is offered."""
    t = query.strip(QUERY_TRIM)
    q = t.lower()
    if not q:
        return None
    for i in content.ings.values():
        if i.name.lower() == q or any(a.lower() == q for a in i.aliases):
            return None
    return t


def you_have_text(items: List[Item], ingredient_id: str) -> Optional[str]:
    """The line `You have 450 g`; None when the person owns no row of the ingredient. Expired rows count."""
    rows = sorted((r for r in items if r.ingredient == ingredient_id), key=lambda r: (r.expiry, r.added, r.id.lower()))
    groups: List[list] = []  # [unit of the first row of a kind, the total of that kind in that unit]
    for r in rows:
        for g in groups:
            if comparable(g[0], r.unit):
                g[1] += convert(r.qty, r.unit, g[0])
                break
        else:
            groups.append([r.unit, r.qty])
    if not groups:
        return None
    parts = [amount_text(total, unit) for unit, total in groups]
    return "You have " + (parts[0] if len(parts) == 1 else ", ".join(parts[:-1]) + " and " + parts[-1])


# ----------------------------------------------------------------------------- B-21 Home
@dataclass
class Home:
    alert_count: int
    alert_rows: List[str]
    expiring: int
    low: int
    almost: int


def home_model(items: List[Item], today: date) -> Home:
    srt = sort_items(items, today)
    alert = [r for r in srt if in_alert(days_left(r.expiry, today))]
    return Home(
        len(alert),
        [r.name for r in alert[:3]],
        sum(1 for r in items if in_expiring_card(days_left(r.expiry, today))),
        sum(1 for r in items if stock_state(r.qty, r.start) == "Low Stock"),
        sum(1 for r in items if stock_state(r.qty, r.start) == "Almost Empty"),
    )


# ----------------------------------------------------------------------------- B-16 cook-and-deduct
@dataclass
class Proposal:
    line: int
    ingredient: str
    kind: str            # "amount" | "presence"
    amount: F            # in the line's unit (amount proposals)
    unit: str
    stock: F             # in the line's unit (amount proposals)
    row: Optional[str] = None  # first matching row id (presence proposals)


@dataclass
class Event:
    outcome: str
    source: str
    ingredient: Optional[str]
    name: str
    qty: F
    unit: str
    zone: str
    days_left: int


def stock_line(p: Proposal, items: List[Item], today: date) -> str:
    """S-16: `You have 450 g`. An amount proposal states its stock in the unit of the line; a presence proposal states what the
    matching rows hold, as B-27 does, over the rows that B-16 can take from (daysLeft >= 0). The empty text is unreachable."""
    if p.kind == "amount":
        return "You have " + amount_text(p.stock, p.unit)
    return you_have_text([r for r in items if days_left(r.expiry, today) >= 0], p.ingredient) or ""


def propose_deductions(content: Content, r: Recipe, servings: int, swaps: Dict[int, str],
                       items: List[Item], today: date) -> List[Proposal]:
    out: List[Proposal] = []
    for i, ln in enumerate(r.lines):
        base_amt = scaled(ln.amount, servings, r.base)
        if i in swaps:
            e = swaps[i]
            sub_amt = substitute_amount(content, ln.ing, ln.unit, base_amt, e)
            if sub_amt is None:
                continue  # no factor: the line gets no deduction
            amt, unit = sub_amt
        else:
            e, amt, unit = ln.ing, base_amt, ln.unit
        line_amt = displayed(amt, unit)
        rows = sorted(rows_of(e, items, today), key=lambda x: (x.expiry, x.added, x.id))
        if not rows:
            continue
        if any(not comparable(x.unit, unit) for x in rows):
            out.append(Proposal(i, e, "presence", F(0), unit, F(0), rows[0].id))
            continue
        stock = sum((convert(x.qty, x.unit, unit) for x in rows), F(0))
        out.append(Proposal(i, e, "amount", min(line_amt, stock), unit, stock))
    return out


def apply_deductions(items: List[Item], proposals: List[Proposal], presence_on: List[str], today: date) -> Tuple[List[Item], List[Event]]:
    rows = list(items)
    events: List[Event] = []

    def remove(item: Item):
        events.append(Event("used", "cook", item.ingredient, item.name, item.qty, item.unit, item.zone, days_left(item.expiry, today)))
        rows.remove(item)

    for p in proposals:
        if p.kind == "presence":
            if p.row in presence_on:
                gone = next((x for x in rows if x.id == p.row), None)  # an earlier proposal may have removed it
                if gone is not None:
                    remove(gone)
            continue
        remaining = p.amount
        order = sorted(rows_of(p.ingredient, rows, today), key=lambda x: (x.expiry, x.added, x.id))
        for row in order:
            if remaining <= 0:
                break
            remaining_in_row_unit = convert(remaining, p.unit, row.unit)
            take = min(remaining_in_row_unit, row.qty)
            new_qty = q2(row.qty - take)
            remaining -= convert(take, row.unit, p.unit)
            idx = rows.index(row)
            if new_qty == 0:
                remove(row)
            else:
                rows[idx] = replace(row, qty=new_qty)
    return rows, events


# ----------------------------------------------------------------------------- B-17 daily reminder
def digest_schedule(items: List[Item], today: date, now_minute: int, reminder_minute: int = DEFAULT_REMINDER_MINUTE) -> List[Tuple[str, str, str]]:
    out = []
    for k in range(DIGEST_DAYS):
        d = today + timedelta(days=k)
        if k == 0 and now_minute >= reminder_minute:
            continue
        u = [(days_left(r.expiry, d), r.name) for r in items if 0 <= days_left(r.expiry, d) <= ALERT_MAX_DAYS]
        if not u:
            continue
        u.sort(key=lambda t: (t[0], t[1].lower(), t[1]))
        names: List[str] = []
        seen: set = set()
        for _, n in u:
            if n.lower() not in seen:
                seen.add(n.lower())
                names.append(n)
        if len(names) == 1:
            body = "Close to its date: %s." % names[0]
        elif len(names) == 2:
            body = "Close to their date: %s and %s." % (names[0], names[1])
        elif len(names) == 3:
            body = "Close to their date: %s, %s and %s." % tuple(names)
        else:
            body = "Close to their date: %s, %s, %s and %d more." % (names[0], names[1], names[2], len(names) - 3)
        out.append(("digest-%s" % d.isoformat(), "Use these first", body))
    return out


# ----------------------------------------------------------------------------- B-18 tally
def tally(events: List[Tuple[str, int, datetime]], now: datetime) -> Tuple[int, int]:
    """events: (outcome, daysLeftAtEvent, at). Returns (usedInTime, thrownAway) for the month of now."""
    month = [e for e in events if (e[2].year, e[2].month) == (now.year, now.month)]
    return (sum(1 for o, d, _ in month if o == "used" and d >= 0), sum(1 for o, _, _ in month if o == "thrownAway"))


# ----------------------------------------------------------------------------- B-19 / B-20 estimates and starters
def starter_item(ing: Ing, today: date, item_id: str, added: int) -> Item:
    return Item(item_id, ing.id, ing.name, ing.qty, ing.qty, ing.unit, ing.zone, today + timedelta(days=ing.shelf), added, True)


# ----------------------------------------------------------------------------- B-22 timers
@dataclass(frozen=True)
class Timer:
    started: int   # epoch seconds
    duration: int  # seconds
    ends: int


def start_timer(now: int, seconds: int) -> Timer:
    return Timer(now, seconds, now + seconds)


def plus_minute(t: Timer) -> Timer:
    return Timer(t.started, t.duration + TIMER_EXTEND_SECONDS, t.ends + TIMER_EXTEND_SECONDS)


def remaining(t: Timer, now) -> F:
    return max(F(0), F(t.ends) - F(now))


def fill(t: Timer, now) -> F:
    return max(F(0), min(F(1), (F(now) - F(t.started)) / t.duration))


def timer_label(t: Timer, now) -> str:
    rem = remaining(t, now)
    if rem == 0:
        return "Time's up"
    r = math.ceil(rem)
    h, rest = divmod(r, 3600)
    m, s = divmod(rest, 60)
    return "%d:%02d:%02d left" % (h, m, s) if h else "%02d:%02d left" % (m, s)


def idle_text(seconds: int) -> str:
    if seconds < 60:
        return "%d sec" % seconds
    if seconds < 3600:
        m, s = divmod(seconds, 60)
        return "%d min" % m if s == 0 else "%d min %d sec" % (m, s)
    h, rest = divmod(seconds, 3600)
    assert rest % 60 == 0, "I-19: timers of an hour or more are whole minutes"
    m = rest // 60
    return "%d h" % h if m == 0 else "%d h %d min" % (h, m)


def session_discarded(now: int, last_touched: int, timers: List[Timer]) -> bool:
    return now - last_touched > SESSION_IDLE_SECONDS and not any(t.ends > now for t in timers)


# ----------------------------------------------------------------------------- B-22 alarm plan
# 03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md section 5. The plan says which calls to make so that the
# system's set of alarms equals the set of running timers. It performs no call itself.
@dataclass(frozen=True)
class AlarmTimer:
    step: int              # StepTimer.stepPosition
    ends: F                # endsAt, epoch seconds
    alarm: Optional[str]   # StepTimer.alarmId, lower-case text, or None
    title: str


@dataclass(frozen=True)
class SysAlarm:
    id: str                # lower-case text
    fire: Optional[F]      # the fixed fire date in epoch seconds; None when the alarm has no fixed date


ALARM_SYNC_TOLERANCE_SECONDS = 1  # a system alarm whose fire date is this far or farther from endsAt is stale

PERMISSION_WORDS = ("authorized", "denied", "notDetermined")  # the three states of a system permission (alarms, notifications)


def alarm_title(step_title: str, recipe_title: str) -> str:
    """The title of the system alarm of a timed step: the step, a middle dot, the recipe."""
    return "%s · %s" % (step_title, recipe_title)


def alarm_plan(timers: List[AlarmTimer], now: F, system: List[SysAlarm], authorization: str) -> List[tuple]:
    """B-22: the calls that make the system's set of alarms equal the set of running timers. The plan is a list of steps, always in
    this order: ("request",); ("cancel", id) by id; ("forget", stepPosition) by step; ("schedule", stepPosition, fireDate, title) by step.

    A timer is running when endsAt is after now, finished otherwise. A timer owns the alarm its alarmId names when the system has that
    alarm and no timer with a lower step position owns it already.
    - A running timer whose owned alarm has a fixed fire date less than ALARM_SYNC_TOLERANCE_SECONDS from endsAt needs no call. Any
      other running timer gets its owned alarm (if it has one) cancelled and, unless authorization is `denied`, a new alarm scheduled
      at endsAt; when authorization is `denied`, the alarmId it carries is forgotten.
    - A finished timer keeps the alarm it owns (the alarm is alerting or about to); an alarmId that names no alarm is forgotten.
    - Every system alarm that no timer owns is cancelled.
    - `request` comes first when authorization is `notDetermined` and at least one schedule is planned. The caller drops every
      schedule when the answer is not `authorized`, and forgets the alarmId of those timers.
    The plan performs no call itself; the schedule step carries the step position so that the new alarm id can be stored."""
    if authorization not in PERMISSION_WORDS:
        raise ValueError(authorization)
    by_id = {a.id: a for a in system}
    owned: set = set()
    cancels: set = set()
    forgets: List[int] = []
    schedules: List[tuple] = []
    for tm in sorted(timers, key=lambda x: x.step):
        alarm = None
        if tm.alarm is not None and tm.alarm not in owned and tm.alarm in by_id:
            owned.add(tm.alarm)
            alarm = by_id[tm.alarm]
        if tm.ends <= now:
            if tm.alarm is not None and alarm is None:
                forgets.append(tm.step)
            continue
        if alarm is not None and alarm.fire is not None and abs(alarm.fire - tm.ends) < ALARM_SYNC_TOLERANCE_SECONDS:
            continue
        if alarm is not None:
            cancels.add(alarm.id)
        if authorization == "denied":
            if tm.alarm is not None:
                forgets.append(tm.step)
        else:
            schedules.append(("schedule", tm.step, tm.ends, tm.title))
    cancels |= {a.id for a in system if a.id not in owned}
    plan: List[tuple] = []
    if authorization == "notDetermined" and schedules:
        plan.append(("request",))
    plan += [("cancel", i) for i in sorted(cancels)]
    plan += [("forget", s) for s in sorted(forgets)]
    return plan + schedules


def _aid(n: int) -> str:
    return "00000000-0000-4000-9000-%012d" % n


_A1, _A2, _A9 = _aid(1), _aid(2), _aid(9)
_PASTA = alarm_title("Cook the pasta", "Tomato Pasta")
_SAUTE = alarm_title("Sauté", "Lentil Soup")
_LENTIL = alarm_title("Add lentils & broth", "Lentil Soup")


def _t(step: int, ends, alarm: Optional[str], title: str) -> AlarmTimer:
    return AlarmTimer(step, F(ends), alarm, title)


def _s(alarm_id: str, fire) -> SysAlarm:
    return SysAlarm(alarm_id, None if fire is None else F(fire))


# (name, now, running timers, system alarms, authorization, the plan): the plan is typed by hand, never taken from alarm_plan
ALARM_CASES = [
    ("nothing running and nothing scheduled", 1000, [], [], "authorized", []),
    ("a new timer gets an alarm at endsAt", 1000, [_t(2, 1480, None, _PASTA)], [], "authorized",
     [("schedule", 2, F(1480), _PASTA)]),
    ("an alarm at endsAt needs no call", 1000, [_t(2, 1480, _A1, _PASTA)], [_s(_A1, 1480)], "authorized", []),
    ("an alarm half a second off is in sync", 1000, [_t(2, 1480, _A1, _PASTA)], [_s(_A1, "1480.5")], "authorized", []),
    ("an alarm one second late is stale", 1000, [_t(2, 1480, _A1, _PASTA)], [_s(_A1, 1481)], "authorized",
     [("cancel", _A1), ("schedule", 2, F(1480), _PASTA)]),
    ("an alarm one second early is stale", 1000, [_t(2, 1480, _A1, _PASTA)], [_s(_A1, 1479)], "authorized",
     [("cancel", _A1), ("schedule", 2, F(1480), _PASTA)]),
    ("one minute added: the old alarm is replaced", 1258, [_t(2, 1540, _A1, _PASTA)], [_s(_A1, 1480)], "authorized",
     [("cancel", _A1), ("schedule", 2, F(1540), _PASTA)]),
    ("the alarm is gone from the system: scheduled again", 1000, [_t(2, 1480, _A1, _PASTA)], [], "authorized",
     [("schedule", 2, F(1480), _PASTA)]),
    ("an alarm without a fixed date is replaced", 1000, [_t(2, 1480, _A1, _PASTA)], [_s(_A1, None)], "authorized",
     [("cancel", _A1), ("schedule", 2, F(1480), _PASTA)]),
    ("an alarm that no timer names is cancelled", 1000, [], [_s(_A9, 2000)], "authorized", [("cancel", _A9)]),
    ("a finished timer whose alarm is gone forgets its alarm id", 1500, [_t(2, 1480, _A1, _PASTA)], [], "authorized",
     [("forget", 2)]),
    ("a finished timer whose alarm is still there is left alone", 1500, [_t(2, 1480, _A1, _PASTA)], [_s(_A1, 1480)], "authorized", []),
    ("a timer that ends exactly now is finished", 1480, [_t(2, 1480, None, _PASTA)], [], "authorized", []),
    ("a timer that ends exactly now with a lost alarm forgets its alarm id", 1480, [_t(2, 1480, _A1, _PASTA)], [], "authorized",
     [("forget", 2)]),
    ("half a second before the end the timer still runs", "1479.5", [_t(2, 1480, None, _PASTA)], [], "authorized",
     [("schedule", 2, F(1480), _PASTA)]),
    ("two timers: one in sync, one new", 1000, [_t(2, 1480, _A1, _PASTA), _t(5, 2200, None, _SAUTE)], [_s(_A1, 1480)], "authorized",
     [("schedule", 5, F(2200), _SAUTE)]),
    ("schedules are made in step order", 1000, [_t(5, 2200, None, _SAUTE), _t(2, 1480, None, _PASTA)], [], "authorized",
     [("schedule", 2, F(1480), _PASTA), ("schedule", 5, F(2200), _SAUTE)]),
    ("cancels by id come before schedules", 1000, [_t(1, 1300, None, _PASTA)], [_s(_A9, 5000), _s(_A2, 6000)], "authorized",
     [("cancel", _A2), ("cancel", _A9), ("schedule", 1, F(1300), _PASTA)]),
    ("two timers name one alarm: the lower step keeps it", 1000, [_t(2, 1480, _A1, _PASTA), _t(5, 2200, _A1, _SAUTE)], [_s(_A1, 1480)],
     "authorized", [("schedule", 5, F(2200), _SAUTE)]),
    ("a finished and a running timer, both alarms in sync", 1500, [_t(2, 1480, _A1, _PASTA), _t(5, 2200, _A2, _SAUTE)],
     [_s(_A1, 1480), _s(_A2, 2200)], "authorized", []),
    ("two timers of one recipe", 1000, [_t(2, 1300, None, _SAUTE), _t(3, 2800, None, _LENTIL)], [], "authorized",
     [("schedule", 2, F(1300), _SAUTE), ("schedule", 3, F(2800), _LENTIL)]),
    ("denied: nothing is scheduled", 1000, [_t(2, 1480, None, _PASTA)], [], "denied", []),
    ("denied: a stale alarm is cancelled and its alarm id forgotten", 1000, [_t(2, 1540, _A1, _PASTA)], [_s(_A1, 1480)], "denied",
     [("cancel", _A1), ("forget", 2)]),
    ("denied: cancels first, then forgets by step", 1000, [_t(5, 2200, _A2, _SAUTE), _t(2, 1540, _A1, _PASTA)],
     [_s(_A1, 1480), _s(_A9, 7000)], "denied", [("cancel", _A1), ("cancel", _A9), ("forget", 2), ("forget", 5)]),
    ("not asked yet: ask first, then schedule", 1000, [_t(2, 1480, None, _PASTA)], [], "notDetermined",
     [("request",), ("schedule", 2, F(1480), _PASTA)]),
    ("not asked yet and nothing to schedule: no question", 1000, [], [], "notDetermined", []),
    ("not asked yet and only a cancel: no question", 1000, [], [_s(_A9, 2000)], "notDetermined", [("cancel", _A9)]),
]

ALARM_TITLE_CASES = [
    ("Cook the pasta", "Tomato Pasta", "Cook the pasta · Tomato Pasta"),
    ("Sauté", "Lentil Soup", "Sauté · Lentil Soup"),
    ("Add lentils & broth", "Lentil Soup", "Add lentils & broth · Lentil Soup"),
    ("Simmer", "Vegetable Curry", "Simmer · Vegetable Curry"),
]
def _num(x: F):
    return int(x) if x.denominator == 1 else float(x)


def _step_json(s: tuple) -> dict:
    if s[0] == "cancel":
        return {"op": "cancel", "id": s[1]}
    if s[0] == "forget":
        return {"op": "forget", "stepPosition": s[1]}
    if s[0] == "request":
        return {"op": "requestAuthorization"}
    return {"op": "schedule", "stepPosition": s[1], "fireDate": _num(s[2]), "title": s[3]}


def alarm_case_input_json(now, timers, system, auth) -> dict:
    return {"kind": "alarmPlan", "now": _num(F(now)), "authorization": auth,
            "timers": [{"stepPosition": t.step, "endsAt": _num(t.ends), "alarmId": t.alarm, "title": t.title} for t in timers],
            "system": [{"id": a.id, "fireDate": None if a.fire is None else _num(a.fire)} for a in system]}


ALARM_BEGIN = "<!-- BEGIN GENERATED ALARM CASES (python3 tools/rules_reference.py --print-alarm-cases) -->"
ALARM_END = "<!-- END GENERATED ALARM CASES -->"


def alarm_cases_markdown() -> str:
    short = {_A1: "A1", _A2: "A2", _A9: "A9"}
    def ident(i):
        return "none" if i is None else short.get(i, i)

    def step_text(s):
        if s[0] == "request":
            return "request the permission"
        if s[0] == "cancel":
            return "cancel %s" % ident(s[1])
        if s[0] == "forget":
            return "forget the alarm id of step %d" % s[1]
        return "schedule step %d at %s: %s" % (s[1], dec(s[2]), s[3])

    out = [ALARM_BEGIN, "",
           "Times are epoch seconds. Alarm ids are written A1 = `%s`, A2 = `%s` and A9 = `%s`. A plan lists its calls in the order they are made; `-` is an empty list." % (_A1, _A2, _A9), "",
           "| # | Case | Now | Running timers: step, endsAt, alarm id | System alarms: id, fire date | Permission | Plan |",
           "|---|---|---|---|---|---|---|"]
    for n, (name, now_, timers_, system_, auth_, _want) in enumerate(ALARM_CASES, 1):
        t_text = "<br>".join("step %d, %s, %s" % (x.step, dec(x.ends), ident(x.alarm)) for x in timers_) or "-"
        s_text = "<br>".join("%s, %s" % (ident(a.id), "no fixed date" if a.fire is None else dec(a.fire)) for a in system_) or "-"
        p_text = "<br>".join("%d. %s" % (k, step_text(s)) for k, s in enumerate(alarm_plan(timers_, F(now_), system_, auth_), 1)) or "-"
        out.append("| %d | %s | %s | %s | %s | %s | %s |" % (n, name, dec(F(now_)), t_text, s_text, auth_, p_text))
    out += ["", "The title of an alarm is the step title, ` · `, the recipe title:", "",
            "| Step title | Recipe title | Alarm title |", "|---|---|---|"]
    for st_, rt_, want_ in ALARM_TITLE_CASES:
        out.append("| %s | %s | %s |" % (st_, rt_, want_))
    out += ["", ALARM_END]
    return "\n".join(out)


# ----------------------------------------------------------------------------- B-23 share text
def share_text(content: Content, r: Recipe, servings: int, shown: List[str]) -> Optional[str]:
    """shown: per line, the status the screen currently shows: have|swap|missing|missingOptional."""
    body = []
    for ln, st in zip(r.lines, shown):
        if st in ("missing", "missingOptional"):
            amt = amount_text(scaled(ln.amount, servings, r.base), ln.unit)
            body.append("• %s — %s%s" % (content.ings[ln.ing].name, amt, " (optional)" if st == "missingOptional" else ""))
    if not body:
        return None
    head = "For %s (%d %s):" % (r.title, servings, _plural(servings, "serving", "servings"))
    return "\n".join([head] + body)


# ----------------------------------------------------------------------------- B-24 stepper
def stepper_up(v: F, unit: str) -> F:
    if unit in ("g", "ml"):
        return v + (10 if v >= 10 else 1)
    if unit == "L":
        return q2(v + F(1, 10))
    return q2(v + F(1, 2))


def stepper_down(v: F, unit: str) -> Optional[F]:
    if unit in ("g", "ml"):
        if v > 10:
            return v - 10
        return v - 1 if v > 1 else None  # 10 itself steps to 9; 1 and below have no step down
    smallest = F(1, 10) if unit == "L" else F(1, 2)
    w = q2(v - smallest)
    return w if w >= smallest else None


# ----------------------------------------------------------------------------- B-25 / B-26 problem report and event log
# The text a person can send from S-19 and the event log it reads (03-ENGINEERING/FIELD-QUALITY.md). Everything here is integer
# arithmetic and string handling on Unicode scalars, so that the Swift twin can match it byte for byte.
REPORT_FIRST_LINE = "FOODSAFE-REPORT 1"
REPORT_ATTACHMENT_MAX_BYTES = 262144  # 256 KiB: what the report attaches at most
REPORT_EVENT_LINES = 40               # the newest event lines a report carries
REPORT_NOTE_MAX = 500                 # scalars of the note
REPORT_FACT_MAX = 60                  # scalars of a fact
LOG_MAX_LINES = 200                   # the newest lines the log on the phone keeps
EVENT_DETAIL_MAX = 64                 # scalars of the detail of an event
REPORT_CHANNELS = ("appstore", "testflight", "development")

# B-26: the closed list of event codes: (code, written when, detail). A code outside this list is never written.
EVENT_CODES = [
    ("app.launch", "the app process started and the first scene became active", "none"),
    ("app.memory", "the system sent a memory warning", "none"),
    ("store.open.fail", "the data store could not be opened (S-18 is shown)", "the error domain, a colon and the error code"),
    ("store.save.fail", "saving a change failed", "the operation word, a colon, the error domain, a colon and the error code"),
    ("content.load.fail", "the bundled recipe data failed to load or to validate (S-18 is shown)", "the name of the `ContentError` case"),
    ("starter.apply", "the starter list added rows", "`n=` and the number of rows"),
    ("cook.start", "a cooking session opened", "the recipe id"),
    ("cook.finish", "cook-complete was confirmed", "`used=` and the number of rows that were reduced or removed"),
    ("cook.discard", "a cooking session was dropped by the six-hour rule", "none"),
    ("timer.start", "a step timer started", "the step number"),
    ("timer.extend", "a step timer got one more minute", "the step number"),
    ("timer.finish", "the app saw a step timer reach zero", "the step number"),
    ("alarm.auth", "the alarm permission was read or asked", "`authorized`, `denied` or `notDetermined`"),
    ("alarm.schedule", "a system alarm was scheduled", "`ok`, or the error domain, a colon and the error code"),
    ("alarm.cancel", "a system alarm was cancelled", "`ok`, or the error domain, a colon and the error code"),
    ("digest.auth", "the notification permission was read or asked", "`authorized`, `denied` or `notDetermined`"),
    ("digest.schedule", "the requests of the daily reminder were replaced", "`n=` and the number of requests, or the error domain, a colon and the error code"),
    ("diag.received", "MetricKit delivered a diagnostic payload and it was saved", "`crash=`, `hang=`, `cpu=` or `disk=` and the count"),
    ("report.open", "S-19 was opened", "none"),
    ("report.mail", "the mail composer closed", "`sent`, `saved`, `cancelled`, `failed` or `unavailable`"),
    ("state.invalid", "the code met a state that the rules say cannot exist", "a short word that names the check that failed"),
]
EVENT_CODE_NAMES = [c_[0] for c_ in EVENT_CODES]
_DETAIL_OK = frozenset("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._:=-")


def utc_text(epoch: int) -> str:
    """B-26: epoch seconds as `2026-04-18T09:21:07Z` (UTC). Valid from 0 to 253402300799 (the year 9999); any other value reads `unknown`."""
    if not 0 <= epoch <= 253402300799:
        return "unknown"
    t = datetime(1970, 1, 1, tzinfo=timezone.utc) + timedelta(seconds=epoch)
    return "%04d-%02d-%02dT%02d:%02d:%02dZ" % (t.year, t.month, t.day, t.hour, t.minute, t.second)


def detail_text(raw: str) -> str:
    """B-26: the detail of an event keeps ASCII letters, digits and `. _ : = -`; every other scalar becomes `-`; at most 64 scalars."""
    return "".join(ch if ch in _DETAIL_OK else "-" for ch in raw)[:EVENT_DETAIL_MAX]


def event_line(epoch: int, code: str, detail: str) -> Optional[str]:
    """B-26: one line of the log, `2026-04-18T09:21:07Z alarm.schedule ok`. None for a code outside the closed list: nothing is written."""
    if code not in EVENT_CODE_NAMES:
        return None
    d = detail_text(detail)
    return "%s %s%s" % (utc_text(epoch), code, " " + d if d else "")


def log_keep(lines: List[str], n: int = LOG_MAX_LINES) -> List[str]:
    """B-26: the log keeps its newest n lines (200 on the phone)."""
    return lines[len(lines) - n:] if len(lines) > n else list(lines)


def fact_text(raw: Optional[str]) -> str:
    """B-25: a fact of the report. Control scalars (below U+0020, and U+007F) become spaces, spaces are trimmed from both ends, at most
    60 scalars are kept; an empty result reads `unknown`."""
    s = "".join(" " if (ord(ch) < 32 or ord(ch) == 127) else ch for ch in (raw or "")).strip(" ")[:REPORT_FACT_MAX]
    return s if s else "unknown"


def note_text(raw: Optional[str]) -> str:
    """B-25: the note of the person. CRLF and CR become LF, space, tab, LF and CR are trimmed from both ends, at most 500 scalars are
    kept; an empty result reads `none`."""
    s = (raw or "").replace("\r\n", "\n").replace("\r", "\n").strip(QUERY_TRIM)[:REPORT_NOTE_MAX]
    return s if s else "none"


def attachment_plan(sizes: List[int], limit: int = REPORT_ATTACHMENT_MAX_BYTES) -> Tuple[str, int, int]:
    """B-25: which saved diagnostic files the report attaches. `sizes` lists the files in bytes, newest first. Files are taken in that
    order while their total stays within `limit`; the first file that does not fit ends the selection (an older, smaller file never
    takes its room). Returns (state, number of files, total bytes): `none` without files, `too-large` when the newest file alone does
    not fit, otherwise `included`."""
    if not sizes:
        return "none", 0, 0
    total, n = 0, 0
    for s in sizes:
        if total + s > limit:
            break
        total += s
        n += 1
    if n == 0:
        return "too-large", 0, 0
    return "included", n, total


def _word(v, allowed) -> str:
    return v if v in allowed else "unknown"


def _on_off(v) -> str:
    return "on" if v is True else "off" if v is False else "unknown"


def _whole(v, low: int, high: Optional[int] = None) -> Optional[int]:
    """An integer that is not a boolean and lies in [low, high]; None otherwise."""
    if type(v) is not int or v < low or (high is not None and v > high):
        return None
    return v


def build_report(r: dict) -> str:
    """B-25: the text of the problem report, format 1. `r` is the record of FIELD-QUALITY.md; every key may be missing, and a missing
    or invalid value reads `unknown`. One fact per line in a fixed order, then the newest 40 event lines, then the note."""
    minute = r.get("reminderMinute")
    reminder = "off" if minute is None else ("on %02d:%02d" % divmod(minute, 60) if _whole(minute, 0, 1439) is not None else "unknown")
    tz = _whole(r.get("tzOffsetMinutes"), -720, 840)
    if tz is None:
        zone = "unknown"
    else:
        zone = "UTC%s%02d:%02d" % ("-" if tz < 0 else "+", abs(tz) // 60, abs(tz) % 60)
    free = _whole(r.get("freeMB"), 0)
    items = _whole(r.get("items"), 0)
    sizes = [x for x in (r.get("diagnosticSizes") or [])]
    state, n_files, n_bytes = attachment_plan(sizes)
    if state == "none":
        diag = "none"
    elif state == "included":
        diag = "included (%d %s, %d bytes)" % (n_files, _plural(n_files, "file", "files"), n_bytes)
    else:
        diag = "too large (%d bytes)" % sizes[0]
    lines = list(r.get("eventLines") or [])
    shown = log_keep(lines, REPORT_EVENT_LINES)
    head = "Events: %d" % len(shown) if len(shown) == len(lines) else "Events: %d of %d" % (len(shown), len(lines))
    out = [REPORT_FIRST_LINE,
           "App: %s (%s)" % (fact_text(r.get("appVersion")), fact_text(r.get("build"))),
           "Channel: " + _word(r.get("channel"), REPORT_CHANNELS),
           "Device: " + fact_text(r.get("deviceModel")),
           "System: iOS %s (%s)" % (fact_text(r.get("osVersion")), fact_text(r.get("osBuild"))),
           "Calendar: " + fact_text(r.get("calendar")),
           "Time zone: " + zone,
           "Notifications: " + _word(r.get("notifications"), PERMISSION_WORDS),
           "Alarms: " + _word(r.get("alarms"), PERMISSION_WORDS),
           "Reminder: " + reminder,
           "Text size: " + fact_text(r.get("textSize")),
           "Reduce Motion: " + _on_off(r.get("reduceMotion")),
           "Low Power Mode: " + _on_off(r.get("lowPower")),
           "Storage free: " + ("unknown" if free is None else "%d MB" % free),
           "Items: " + ("unknown" if items is None else str(items)),
           "Diagnostics: " + diag,
           head] + shown + ["Note: " + note_text(r.get("note"))]
    return "\n".join(out)


REPORT_EXAMPLE = {
    "appVersion": "1.0.0", "build": "57", "channel": "testflight", "deviceModel": "iPhone16,2", "osVersion": "26.1", "osBuild": "23B85",
    "calendar": "gregorian", "tzOffsetMinutes": 60, "notifications": "authorized", "alarms": "denied", "reminderMinute": 1080,
    "textSize": "large", "reduceMotion": False, "lowPower": True, "freeMB": 812, "items": 23, "diagnosticSizes": [18432, 9000],
    "eventLines": ["2026-04-18T09:21:07Z app.launch", "2026-04-18T09:21:09Z alarm.auth denied", "2026-04-18T09:22:31Z timer.finish 2"],
    "note": "The timer did not ring.",
}


def report_cases() -> List[Tuple[str, dict]]:
    """The records of the B-25 vectors: the full example, the empty record, the limits and every `unknown` path."""
    many = ["2026-04-18T09:%02d:00Z app.launch" % k for k in range(55)]
    return [
        ("a full report", REPORT_EXAMPLE),
        ("an empty record reads unknown", {}),
        ("55 event lines: the newest 40 are carried", dict(REPORT_EXAMPLE, eventLines=many)),
        ("exactly 40 event lines are all carried", dict(REPORT_EXAMPLE, eventLines=many[:40])),
        ("no event line", dict(REPORT_EXAMPLE, eventLines=[])),
        ("the newest diagnostic file does not fit", dict(REPORT_EXAMPLE, diagnosticSizes=[300000, 10])),
        ("the newest two files fill the limit exactly", dict(REPORT_EXAMPLE, diagnosticSizes=[200000, 62144, 1])),
        ("one file only", dict(REPORT_EXAMPLE, diagnosticSizes=[5])),
        ("no diagnostic file", dict(REPORT_EXAMPLE, diagnosticSizes=[])),
        ("control characters and a long value in a fact", dict(REPORT_EXAMPLE, deviceModel="  iPhone\t16,2\n", textSize="x" * 100)),
        ("a note of 600 scalars with CRLF line ends is cut at 500", dict(REPORT_EXAMPLE, note="  line one\r\nline two\r" + "y" * 600)),
        ("an empty note reads none", dict(REPORT_EXAMPLE, note="  \r\n ")),
        ("words outside the closed lists read unknown", dict(REPORT_EXAMPLE, channel="beta", notifications="provisional", alarms="yes")),
        ("a reminder at midnight and a zone west of UTC", dict(REPORT_EXAMPLE, reminderMinute=0, tzOffsetMinutes=-210)),
        ("the last minute of the day and a zone with 45 minutes", dict(REPORT_EXAMPLE, reminderMinute=1439, tzOffsetMinutes=345)),
        ("a reminder and a zone out of range", dict(REPORT_EXAMPLE, reminderMinute=1440, tzOffsetMinutes=841)),
        ("a reminder that is off and the zone at the west end", dict(REPORT_EXAMPLE, reminderMinute=None, tzOffsetMinutes=-720)),
        ("a negative count and a fractional size read unknown", dict(REPORT_EXAMPLE, items=-1, freeMB=1.5)),
        ("a boolean is not a count", dict(REPORT_EXAMPLE, items=True)),
        ("a zone one minute past the west end reads unknown", dict(REPORT_EXAMPLE, tzOffsetMinutes=-721)),
        ("the zone at the east end", dict(REPORT_EXAMPLE, tzOffsetMinutes=840)),
        ("a zone of one minute west of UTC", dict(REPORT_EXAMPLE, tzOffsetMinutes=-1)),
        ("a zone of 59 minutes east of UTC", dict(REPORT_EXAMPLE, tzOffsetMinutes=59)),
        ("no offset from UTC", dict(REPORT_EXAMPLE, tzOffsetMinutes=0)),
        ("a reminder below zero reads unknown", dict(REPORT_EXAMPLE, reminderMinute=-1)),
        ("zero is a count and a size", dict(REPORT_EXAMPLE, items=0, freeMB=0)),
        ("a negative free space reads unknown", dict(REPORT_EXAMPLE, freeMB=-1)),
    ]


REPORT_BEGIN = "<!-- BEGIN GENERATED REPORT EXAMPLE (python3 tools/rules_reference.py --print-report-example) -->"
REPORT_END = "<!-- END GENERATED REPORT EXAMPLE -->"
CODES_BEGIN = "<!-- BEGIN GENERATED EVENT CODES (python3 tools/rules_reference.py --print-event-codes) -->"
CODES_END = "<!-- END GENERATED EVENT CODES -->"


def report_example_markdown() -> str:
    return "\n".join([REPORT_BEGIN, "", "```text", build_report(REPORT_EXAMPLE), "```", "", REPORT_END])


def event_codes_markdown() -> str:
    out = [CODES_BEGIN, "", "| Code | Written when | Detail |", "|---|---|---|"]
    out += ["| `%s` | %s | %s |" % c_ for c_ in EVENT_CODES]
    out += ["", CODES_END]
    return "\n".join(out)


def I(code, name, cat, unit, zone, shelf, qty, starter, cluster=None, aliases=()):
    return Ing(code, name, cat, unit, zone, shelf, F(str(qty)), starter, cluster, tuple(aliases))


def L(ing, amount, unit, optional=False):
    return Line(ing, F(str(amount)), unit, optional)


def S(title, instruction, picture, timer=None, ings=()):
    return Step(title, instruction, picture, timer, tuple(ings))


def build_c1() -> Content:
    """C1: the mini content of the tests. It reproduces what the mockup shows (DEBUG fixture);
    it is not release content (the release recipes are authored under RECIPE-CONTENT-SPEC.md)."""
    ings = [
        I("tomato", "Tomatoes", "vegetables", "g", "fridge", 7, 500, True),
        I("spinach", "Spinach", "vegetables", "g", "fridge", 5, 250, True),
        I("onion", "Onion", "vegetables", "pcs", "pantry", 21, 3, True),
        I("carrot", "Carrots", "vegetables", "pcs", "fridge", 21, 5, True),
        I("broccoli", "Broccoli", "vegetables", "g", "fridge", 7, 300, False),
        I("potato", "Potatoes", "vegetables", "g", "pantry", 30, 1000, True),
        I("garlic", "Garlic", "vegetables", "pcs", "pantry", 30, 2, True),
        I("egg", "Eggs", "proteins", "pcs", "fridge", 28, 6, True),
        I("chicken", "Chicken Breast", "proteins", "g", "fridge", 3, 400, True, "protein"),
        I("lentil", "Lentils", "proteins", "g", "pantry", 365, 500, False, "protein"),
        I("ground-beef", "Ground Beef", "proteins", "g", "fridge", 2, 300, False, None, ("mince", "minced beef")),
        I("mozzarella", "Mozzarella Cheese", "dairy", "g", "fridge", 14, 125, False),
        I("pasta", "Pasta", "grains", "g", "pantry", 365, 500, True),
        I("rice", "Rice", "grains", "g", "pantry", 365, 500, True),
        I("olive-oil", "Olive Oil", "others", "L", "pantry", 365, 1, True),
        I("salt", "Salt", "others", "g", "pantry", 730, 500, True),
        I("pepper", "Pepper", "others", "g", "pantry", 730, 50, True),
        I("basil", "Basil", "others", "g", "fridge", 7, 20, False),
        I("soy-sauce", "Soy Sauce", "others", "ml", "pantry", 365, 250, False, None, ("shoyu",)),
        I("coconut-milk", "Coconut Milk", "others", "ml", "pantry", 365, 400, False),
        I("vegetable-broth", "Vegetable Broth", "others", "ml", "pantry", 365, 1000, False),
    ]
    steps_pasta = (
        S("Prep the ingredients", "Chop the garlic and the tomatoes. Tear the basil.", "technique.chop", None, ("garlic", "tomato", "basil")),
        S("Cook the pasta", "Bring a large pot of salted water to a boil. Add pasta and cook for 8-10 minutes (or according to package instructions).", "technique.boil", 480, ("pasta", "salt")),
        S("Warm the oil", "Warm the olive oil in a wide pan over medium heat.", "technique.heat", None, ("olive-oil",)),
        S("Cook the garlic", "Add the garlic and cook until it smells sweet.", "technique.saute", None, ("garlic",)),
        S("Simmer the tomatoes", "Add the tomatoes and the salt. Simmer until saucy.", "technique.simmer", None, ("tomato", "salt")),
        S("Toss together", "Drain the pasta and toss it with the sauce.", "technique.toss", None, ("pasta",)),
        S("Season and serve", "Add the pepper and the basil. Serve warm.", "technique.season", None, ("pepper", "basil")),
    )
    recipes = [
        Recipe("tomato-pasta", "Tomato Pasta", 15, 3, (
            L("pasta", 300, "g"), L("tomato", 400, "g"), L("olive-oil", 30, "ml"), L("garlic", 2, "cloves"),
            L("basil", 10, "g", True), L("salt", 1, "g"), L("pepper", 2, "g")), steps_pasta),
        Recipe("chicken-stir-fry", "Chicken Stir-fry", 25, 2, (
            L("chicken", 300, "g"), L("rice", 150, "g"), L("broccoli", 200, "g"), L("garlic", 2, "cloves"),
            L("olive-oil", 15, "ml"), L("soy-sauce", 30, "ml", True)), (
            S("Cook the rice", "Rinse the rice and cook it until tender.", "technique.boil", 720, ("rice",)),
            S("Brown the chicken", "Cut the chicken into strips and brown it in oil.", "technique.saute", None, ("chicken", "olive-oil")),
            S("Add the vegetables", "Add the broccoli and the garlic. Stir until bright green.", "technique.stir", None, ("broccoli", "garlic")),
            S("Finish", "Add the soy sauce and serve over the rice.", "technique.season", None, ("soy-sauce", "rice")))),
        Recipe("vegetable-curry", "Vegetable Curry", 35, 3, (
            L("potato", 400, "g"), L("tomato", 300, "g"), L("onion", 1, "pcs"), L("garlic", 2, "cloves"),
            L("coconut-milk", 200, "ml", True)), (
            S("Prep vegetables", "Cube the potatoes. Chop the onion and the tomatoes.", "technique.chop", None, ("potato", "onion", "tomato")),
            S("Soften the onion", "Cook the onion and the garlic until soft.", "technique.saute", None, ("onion", "garlic")),
            S("Simmer", "Add the potatoes, the tomatoes and the coconut milk. Simmer until the potatoes are tender.", "technique.simmer", 1500, ("potato", "tomato", "coconut-milk")))),
        Recipe("lentil-soup", "Lentil Soup", 40, 4, (
            L("chicken", 200, "g"), L("onion", 1, "pcs"), L("carrot", 2, "pcs"), L("vegetable-broth", 800, "ml"),
            L("salt", 2, "g"), L("pepper", 1, "g")), (
            S("Prep vegetables", "Chop onion, carrot, celery.", "technique.chop", None, ("onion", "carrot")),
            S("Sauté", "Cook in olive oil for 5 minutes.", "technique.saute", 300, ("chicken",)),
            S("Add lentils & broth", "Simmer for 25 minutes.", "technique.simmer", 1500, ("vegetable-broth",)),
            S("Season", "Add salt, pepper, herbs.", "technique.season", None, ("salt", "pepper")))),
    ]
    clusters = {"protein": ["chicken", "lentil"]}
    return Content({i.id: i for i in ings}, recipes, clusters, {})


def _item(n: int, ing: str, content: Content, qty, unit, zone, expiry: date, start=None) -> Item:
    q = F(str(qty))
    return Item("00000000-0000-4000-8000-%012d" % n, ing, content.ings[ing].name, q, F(str(start)) if start is not None else q,
                unit, zone, expiry, n)


def build_kitchens(content: Content) -> Dict[str, List[Item]]:
    t = TODAY
    d = lambda days: t + timedelta(days=days)

    def k1(tomato_days=2):
        rows = [
            (1, "tomato", 500, "g", "fridge", d(tomato_days)),
            (2, "egg", 6, "pcs", "fridge", d(5)),
            (3, "spinach", 250, "g", "fridge", d(1)),
            (4, "pasta", 500, "g", "pantry", d(180)),
            (5, "olive-oil", 1, "L", "pantry", d(365)),
            (6, "chicken", 400, "g", "fridge", d(3)),
            (7, "ground-beef", 300, "g", "fridge", d(1)),
            (8, "mozzarella", 125, "g", "fridge", d(2)),
        ]
        return [_item(n, i, content, q, u, z, e) for n, i, q, u, z, e in rows]

    K1 = k1()
    K3 = K1[:6]
    quantities = {"egg": 2, "pasta": 200, "olive-oil": "0.4", "chicken": 100, "ground-beef": 50, "mozzarella": 20}
    K2 = []
    for r in k1(tomato_days=4):
        if r.ingredient in quantities:
            r = replace(r, qty=F(str(quantities[r.ingredient])))
        K2.append(r)
    far = d(365)
    K5 = [_item(n, i, content, q, u, z, far) for n, i, q, u, z in [
        (1, "pasta", 500, "g", "pantry"), (2, "tomato", 450, "g", "fridge"), (3, "olive-oil", 1, "L", "pantry"),
        (4, "garlic", 2, "pcs", "pantry"), (5, "basil", 20, "g", "fridge"), (6, "salt", 500, "g", "pantry"),
        (7, "pepper", 50, "g", "pantry"), (8, "chicken", 400, "g", "fridge"), (9, "rice", 500, "g", "pantry"),
        (10, "broccoli", 300, "g", "fridge")]]
    K6 = [_item(n, i, content, q, u, z, far) for n, i, q, u, z in [
        (1, "lentil", 500, "g", "pantry"), (2, "onion", 2, "pcs", "pantry"), (3, "carrot", 4, "pcs", "fridge"),
        (4, "vegetable-broth", 1000, "ml", "pantry"), (5, "salt", 500, "g", "pantry"), (6, "pepper", 50, "g", "pantry")]]
    K7 = [_item(n, i, content, q, u, z, d(25)) for n, i, q, u, z in [
        (1, "pasta", 500, "g", "pantry"), (2, "tomato", 450, "g", "fridge"), (3, "olive-oil", 1, "L", "pantry"),
        (4, "garlic", 1, "pcs", "pantry"), (5, "basil", 20, "g", "fridge"), (6, "salt", 500, "g", "pantry"),
        (7, "pepper", 50, "g", "pantry")]]
    K8 = [r for r in K5 if r.ingredient not in ("basil", "pepper")]  # D-X-69: one required line (pepper) and one optional line (basil) of Tomato Pasta are missing
    return {"K1": K1, "K2": K2, "K3": K3, "K5": K5, "K6": K6, "K7": K7, "K8": K8}


# ============================================================================= SELF-TEST
class Checks:
    def __init__(self):
        self.n = 0

    def eq(self, label, actual, expected):
        self.n += 1
        if actual != expected:
            raise AssertionError("%s\n  document says: %r\n  model says:    %r" % (label, expected, actual))

    def raises(self, label, fn, exc):
        self.n += 1
        try:
            fn()
        except exc:
            return
        except Exception as e:
            raise AssertionError("%s\n  expected %s, got %s: %s" % (label, exc.__name__, type(e).__name__, e))
        raise AssertionError("%s\n  expected %s, nothing was raised" % (label, exc.__name__))


def selftest() -> int:
    c = Checks()
    t = TODAY
    D = lambda s: date.fromisoformat(s)
    content = build_c1()
    kit = build_kitchens(content)

    # B-01
    for exp, want in [("2026-04-20", 2), ("2026-04-18", 0), ("2026-04-17", -1), ("2026-05-18", 30), ("2027-04-18", 365)]:
        c.eq("B-01 %s" % exp, days_left(D(exp), t), want)

    # B-02 table
    table = {-2: (True, True, "Expired"), -1: (True, True, "Expired"), 0: (True, True, "Soon"), 1: (True, True, "Soon"), 2: (False, True, "Soon"),
             3: (False, False, "Soon"), 4: (False, False, None), 5: (False, False, None), 30: (False, False, None)}
    for d_, (card, alert, bdg) in table.items():
        c.eq("B-02 card %d" % d_, in_expiring_card(d_), card)
        c.eq("B-02 alert %d" % d_, in_alert(d_), alert)
        c.eq("B-02 badge %d" % d_, badge(d_), bdg)

    # B-03
    for d_, want in [(2, "Exp: 2 days"), (60, "Exp: 2 months"), (364, "Exp: 12 months"), (365, "Exp: 1 year"),
                     (730, "Exp: 2 years"), (-1, "Expired 1 day ago"), (0, "Exp: today"), (1, "Exp: 1 day"), (59, "Exp: 59 days"),
                     (-3, "Expired 3 days ago"), (89, "Exp: 2 months"), (179, "Exp: 5 months"), (729, "Exp: 1 year"), (1000, "Exp: 2 years")]:
        c.eq("B-03 %d" % d_, expiry_text(d_), want)
    c.eq("B-03 estimate 2", expiry_text(2, True), "Exp: ~2 days")
    c.eq("B-03 estimate 180", expiry_text(180, True), "Exp: ~6 months")
    c.eq("B-03 estimate today unchanged", expiry_text(0, True), "Exp: today")
    c.eq("B-03 estimate expired unchanged", expiry_text(-2, True), "Expired 2 days ago")
    c.eq("B-03 expires in 1", expires_in_text(1), "Expires in 1 day")
    c.eq("B-03 expires in 2", expires_in_text(2), "Expires in 2 days")
    c.eq("B-03 expires in ~2", expires_in_text(2, True), "Expires in ~2 days")
    c.eq("B-03 expires today", expires_in_text(0), "Expires today")
    c.eq("B-03 expires in, expired", [expires_in_text(-1), expires_in_text(-2), expires_in_text(-30, True)],
         ["Expired 1 day ago", "Expired 2 days ago", "Expired 30 days ago"])

    # B-04 / B-05 table for Tomato Pasta
    pasta = next(r for r in content.recipes if r.id == "tomato-pasta")
    want = {
        4: ["400 g", "533 g", "40 ml", "2.5 cloves", "13 g", "1.3 g", "2.7 g"],
        3: ["300 g", "400 g", "30 ml", "2 cloves", "10 g", "1 g", "2 g"],
        2: ["200 g", "267 g", "20 ml", "1.5 cloves", "6.7 g", "0.7 g", "1.3 g"],
    }
    for servings_, texts_ in want.items():
        c.eq("B-04 B-05 Tomato Pasta for %d servings" % servings_,
             [amount_text(scaled(ln.amount, servings_, pasta.base), ln.unit) for ln in pasta.lines], texts_)
    # B-04: multiply first, divide last; the amount that is written is the exact value rounded half up
    c.eq("B-04 10 g x 4 / 3 is 13.33 and is written 13 g", amount_text(scaled(F(10), 4, 3), "g"), "13 g")
    c.eq("B-04 the base servings change nothing", scaled(F("3.25"), 3, 3), F("3.25"))
    c.eq("B-04 one serving of three is a third", scaled(F(300), 1, 3), F(100))
    # B-05: a tie goes up at the last digit that is written (computed by hand, one case for each unit)
    for v_, unit_, want_ in [("3.25", "g", "3.3 g"), ("0.25", "g", "0.3 g"), ("9.95", "g", "10 g"), ("9.94", "g", "9.9 g"),
                             ("10.5", "g", "11 g"), ("10.4", "g", "10 g"), ("0.05", "g", "0.1 g"), ("250", "ml", "250 ml"),
                             ("0.125", "L", "0.13 L"), ("0.97", "L", "0.97 L"), ("1", "L", "1 L"), ("1.25", "pcs", "1.5 pcs"),
                             ("2.25", "pcs", "2.5 pcs"), ("2.75", "pcs", "3 pcs"), ("2.24", "pcs", "2 pcs"), ("2.5", "cloves", "2.5 cloves")]:
        c.eq("B-05 %s %s" % (v_, unit_), amount_text(F(v_), unit_), want_)
    c.eq("B-05 3.25 g x 3 / 3 is exactly 3.25, a tie, and goes up (dividing first would give 3.2 g)", amount_text(scaled(F("3.25"), 3, 3), "g"), "3.3 g")
    c.eq("B-05 the decimal text of a short fraction", [dec(F(5, 4)), dec(F(7)), dec(F(1, 8))], ["1.25", "7", "0.125"])
    c.raises("B-05 a third is not a short decimal", lambda: dec(F(1, 3)), ValueError)
    c.eq("B-05 the decimal text of zero, of a whole number, of two decimals and of six decimals",
         [dec(F(0)), dec(F(100)), dec(F(3, 2)), dec(F(1, 20)), dec(F(1, 10 ** 6))], ["0", "100", "1.5", "0.05", "0.000001"])
    c.raises("B-05 a negative number is never written", lambda: dec(F(-3, 2)), ValueError)
    c.raises("B-05 a negative number between minus one and zero is never written", lambda: dec(F(-1, 2)), ValueError)
    c.raises("B-05 minus one is never written", lambda: dec(F(-1)), ValueError)
    c.raises("B-05 seven decimals are refused", lambda: dec(F(1, 10 ** 7)), ValueError)
    # the number that B-05 writes, as a number (B-07 and B-16 compare with it): computed by hand, at each edge of each unit
    for v_, unit_, want_ in [("10.4", "g", "10"), ("9.96", "g", "10"), ("9.95", "g", "10"), ("9.94", "g", "9.9"), ("10.5", "g", "11"),
                             ("9.5", "ml", "9.5"), ("0.995", "L", "1"), ("0.994", "L", "0.99"), ("1.004", "L", "1"), ("1.005", "L", "1.01"),
                             ("1.2", "pcs", "1"), ("1.25", "pcs", "1.5"), ("1.74", "pcs", "1.5"), ("1.75", "pcs", "2"), ("0.2", "cloves", "0"),
                             ("0.25", "cloves", "0.5"),
                             ("9.94", "ml", "9.9"), ("9.96", "ml", "10"), ("10.4", "ml", "10"), ("10.5", "ml", "11"), ("0.05", "ml", "0.1"), ("1.24", "pcs", "1")]:
        c.eq("B-05 the value that is written for %s %s" % (v_, unit_), dec(displayed(F(v_), unit_)), want_)

    # B-06
    c.eq("B-06 grams and millilitres are not comparable", comparable("g", "ml"), False)
    c.eq("B-06 millilitres and litres are", comparable("ml", "L"), True)
    c.eq("B-06 pieces and cloves are not", comparable("pcs", "cloves"), False)
    c.eq("B-06 1 L is 1000 ml", convert(F(1), "L", "ml"), F(1000))
    # computed by hand: the nearest half of 0.25 is 0.5, of 1.25 is 1.5; one clove is the only singular
    c.eq("B-05 the amount text of cloves: exactly one is singular",
         [amount_text(F(x), "cloves") for x in ("0", "0.25", "0.5", "1", "1.25", "1.5", "2")],
         ["0 cloves", "0.5 cloves", "0.5 cloves", "1 clove", "1.5 cloves", "1.5 cloves", "2 cloves"])
    c.eq("B-05 pieces stay abbreviated and one clove of a scaled recipe is singular",
         [amount_text(F(1), "pcs"), amount_text(F(1), "g"), amount_text(F(1), "L"), amount_text(scaled(F(2), 1, 2), "cloves"), amount_text(scaled(F(3), 1, 2), "cloves")],
         ["1 pcs", "1 g", "1 L", "1 clove", "1.5 cloves"])
    c.eq("B-27 you have one clove", you_have_text([Item("00000000-0000-4000-8000-000000000001", "garlic", "Garlic", F(1), F(1), "cloves", "pantry", D("2026-05-01"), 1)], "garlic"), "You have 1 clove")
    c.eq("B-06 250 ml is 0.25 L", convert(F(250), "ml", "L"), F(1, 4))
    c.eq("B-06 the same unit changes nothing", [convert(F(7), "g", "g"), convert(F(3), "pcs", "pcs"), convert(F(2), "cloves", "cloves"),
                                               convert(F(1, 2), "L", "L"), convert(F(5), "ml", "ml")], [F(7), F(3), F(2), F(1, 2), F(5)])
    c.eq("B-06 1500 ml is 1.5 L", convert(F(1500), "ml", "L"), F(3, 2))
    c.raises("B-06 grams to millilitres is refused", lambda: convert(F(1), "g", "ml"), AssertionError)

    # B-07: the line is tomatoes 400 g of a recipe for 3 servings (computed by hand; 400 x 4 / 3 = 533.33 is written 533 g)
    def tomato_row(n, q, u, exp="2026-04-25"):
        return _item(60 + n, "tomato", content, q, u, "fridge", D(exp))
    custom_tomatoes_ = Item("00000000-0000-4000-8000-000000000098", None, "Tomatoes", F(500), F(500), "g", "fridge", D("2026-04-25"), 98)
    for label_, rows_, servings_, want_ in [
            ("450 g, 3 servings: 400 g are needed", [tomato_row(1, 450, "g")], 3, True),
            ("450 g, 4 servings: 533 g are needed", [tomato_row(1, 450, "g")], 4, False),
            ("533 g, 4 servings: exactly what is written", [tomato_row(1, 533, "g")], 4, True),
            ("532 g, 4 servings: one gram short", [tomato_row(1, 532, "g")], 4, False),
            ("two rows, 200 g and 250 g, add up", [tomato_row(1, 200, "g"), tomato_row(2, 250, "g")], 3, True),
            ("a row that expired yesterday does not count", [tomato_row(1, 450, "g", "2026-04-17")], 3, False),
            ("a row that expires today counts", [tomato_row(1, 450, "g", "2026-04-18")], 3, True),
            ("a row in pieces makes the line present", [tomato_row(1, 2, "pcs")], 3, True),
            ("100 g and 2 pcs: the row in another kind makes the line present", [tomato_row(1, 100, "g"), tomato_row(2, 2, "pcs")], 3, True),
            ("a custom row named Tomatoes is not the ingredient", [custom_tomatoes_], 3, False),
            ("no row", [], 3, False)]:
        c.eq("B-07 " + label_, available("tomato", scaled(F(400), servings_, 3), "g", rows_, t), want_)
    c.eq("B-07 450.01 g is written 450 g, so 450 g in stock is enough", available("tomato", F("450.01"), "g", kit["K7"], t), True)
    c.eq("B-07 1001 ml against 1 L: 1000 ml are short", available("olive-oil", F(1001), "ml", kit["K7"], t), False)
    c.eq("B-07 1000 ml against 1 L is enough", available("olive-oil", F(1000), "ml", kit["K7"], t), True)
    c.eq("B-07 garlic in pieces answers a line in cloves", available("garlic", F(2), "cloves", kit["K7"], t), True)
    c.eq("B-07 no chicken in K6", available("chicken", F(200), "g", kit["K6"], t), False)
    # the amount that is compared is the amount that is written (B-05), in every unit (computed by hand)
    for label_, ing_, amount_, unit_, qty_, qunit_, want_ in [
            ("cloves against cloves: 3 are enough for 2", "garlic", "2", "cloves", "3", "cloves", True),
            ("cloves against cloves: 1 is short of 2", "garlic", "2", "cloves", "1", "cloves", False),
            ("pieces against pieces: 1 is enough for 1", "egg", "1", "pcs", "1", "pcs", True),
            ("10.4 g is written 10 g: 10 g are enough", "tomato", "10.4", "g", "10", "g", True),
            ("10.5 g is written 11 g: 10 g are short", "tomato", "10.5", "g", "10", "g", False),
            ("9.5 g is written 9.5 g: 9.5 g are enough", "tomato", "9.5", "g", "9.5", "g", True),
            ("9.96 g is written 10 g: 10 g are enough", "tomato", "9.96", "g", "10", "g", True),
            ("1.2 pieces are written 1: 1 is enough", "egg", "1.2", "pcs", "1", "pcs", True),
            ("10.4 ml is written 10 ml: 10 ml are enough", "olive-oil", "10.4", "ml", "10", "ml", True),
            ("10.5 ml is written 11 ml: 10 ml are short", "olive-oil", "10.5", "ml", "10", "ml", False),
            ("9.94 ml is written 9.9 ml: 9.9 ml are enough", "olive-oil", "9.94", "ml", "9.9", "ml", True),
            ("9.94 ml is written 9.9 ml: 9.8 ml are short", "olive-oil", "9.94", "ml", "9.8", "ml", False),
            ("0.995 L is written 1 L: 1 L is enough", "olive-oil", "0.995", "L", "1", "L", True),
            ("0.995 L is written 1 L: 0.99 L are short", "olive-oil", "0.995", "L", "0.99", "L", False),
            ("0.994 L is written 0.99 L: 0.99 L are enough", "olive-oil", "0.994", "L", "0.99", "L", True)]:
        c.eq("B-07 " + label_, available(ing_, F(amount_), unit_, [_item(1, ing_, content, qty_, qunit_, content.ings[ing_].zone, D("2026-05-01"))], t), want_)

    # B-08 on the kitchens (computed by hand from the recipes and rows of C1; a swap is written swap:<ingredient>)
    def shape(m_):
        return m_.tier, [s_ if sub_ is None else "swap:%s" % sub_ for s_, sub_ in m_.status], status_line(content, m_)

    def match_of(kname_, rid_, servings_=None):
        r_ = next(x for x in content.recipes if x.id == rid_)
        return match_recipe(content, r_, servings_ or r_.base, kit[kname_], t)
    for kname_, rid_, want_ in [
            ("K5", "tomato-pasta", ("readyNow", ["have"] * 7, "All ingredients available")),
            ("K5", "chicken-stir-fry", ("readyNow", ["have"] * 5 + ["missingOptional"], "Missing: soy sauce (optional)")),
            ("K5", "vegetable-curry", (None, ["missing", "have", "missing", "have", "missingOptional"], "Missing: potatoes, onion")),
            ("K5", "lentil-soup", (None, ["have", "missing", "missing", "missing", "have", "have"], "Missing: onion, carrots, vegetable broth")),
            ("K6", "tomato-pasta", (None, ["missing"] * 4 + ["missingOptional", "have", "have"], "Missing: pasta, tomatoes, olive oil and 1 more")),
            ("K6", "chicken-stir-fry", (None, ["swap:lentil"] + ["missing"] * 4 + ["missingOptional"], "Missing: rice, broccoli, garlic and 1 more")),
            ("K6", "vegetable-curry", (None, ["missing", "missing", "have", "missing", "missingOptional"], "Missing: potatoes, tomatoes, garlic")),
            ("K6", "lentil-soup", ("smartSwap", ["swap:lentil"] + ["have"] * 5, "Swap: chicken breast → lentils")),
            ("K7", "tomato-pasta", ("readyNow", ["have"] * 7, "All ingredients available")),
            ("K7", "chicken-stir-fry", (None, ["missing"] * 3 + ["have", "have", "missingOptional"], "Missing: chicken breast, rice, broccoli")),
            ("K7", "vegetable-curry", (None, ["missing", "have", "missing", "have", "missingOptional"], "Missing: potatoes, onion")),
            ("K7", "lentil-soup", (None, ["missing"] * 4 + ["have", "have"], "Missing: chicken breast, onion, carrots and 1 more")),
            ("K8", "tomato-pasta", ("almostReady", ["have"] * 4 + ["missingOptional", "have", "missing"], "Missing: pepper, basil (optional)")),
            ("K8", "chicken-stir-fry", ("readyNow", ["have"] * 5 + ["missingOptional"], "Missing: soy sauce (optional)"))]:
        c.eq("B-08 %s %s" % (kname_, rid_), shape(match_of(kname_, rid_)), want_)
    c.eq("B-08 K5 tomato pasta for 4 servings: 533 g of tomatoes are not there", shape(match_of("K5", "tomato-pasta", 4)),
         ("almostReady", ["have", "missing"] + ["have"] * 5, "Missing: tomatoes"))
    c.eq("B-08 K5 tomato pasta for 2 servings", match_of("K5", "tomato-pasta", 2).tier, "readyNow")
    c.eq("B-08 an optional line never changes the tier (D-X-69)", (match_of("K8", "chicken-stir-fry").tier, match_of("K8", "chicken-stir-fry").n_optional), ("readyNow", 1))
    c.eq("B-08 one missing required line is Almost Ready, two are not", (match_of("K8", "tomato-pasta").n_missing, match_of("K5", "vegetable-curry").n_missing),
         (1, 2))
    lentil_soup = next(r for r in content.recipes if r.id == "lentil-soup")

    # B-09 order examples
    def mk(rid, title, minutes, lines, kitchen):
        return Recipe(rid, title, minutes, 1, tuple(lines), ())
    spinach_soon = _item(1, "spinach", content, 100, "g", "fridge", D("2026-04-19"))
    pan = _item(2, "pasta", content, 500, "g", "pantry", D("2027-01-01"))
    ri = _item(3, "rice", content, 500, "g", "pantry", D("2027-01-01"))
    A = Recipe("a", "A pasta", 25, 1, (L("pasta", 100, "g"), L("spinach", 50, "g")), ())
    B = Recipe("b", "B rice", 15, 1, (L("rice", 100, "g"),), ())
    # none uses a use-first ingredient: 15 min before 25 min
    far_spinach = replace(spinach_soon, expiry=D("2027-01-01"))
    cont2 = Content(content.ings, [A, B], content.clusters, {})
    o = suggestions(cont2, [far_spinach, pan, ri], t)
    c.eq("B-09 faster first", [m.recipe.title for m in o], ["B rice", "A pasta"])
    o = suggestions(cont2, [spinach_soon, pan, ri], t)
    c.eq("B-09 rescue first", [m.recipe.title for m in o], ["A pasta", "B rice"])
    c.eq("B-09 rescue count", [len(m.rescue) for m in o], [1, 0])
    # an expired row never makes an ingredient use-first (B-09), the fresh row alone decides
    two_spinach = [_item(50, "spinach", content, 100, "g", "fridge", D("2026-04-17")), _item(51, "spinach", content, 200, "g", "fridge", D("2026-05-30")), pan, ri]
    o_exp = suggestions(cont2, two_spinach, t)
    c.eq("B-09 expired row is not use-first", [len(m.rescue) for m in o_exp], [0, 0])
    c.eq("B-09 fresh row still makes the line available", next(m for m in o_exp if m.recipe.id == "a").status[1], ("have", None))
    for days_, want_ in [(0, 1), (2, 1), (3, 0)]:  # use-first is 0 to 2 days left: today counts, 3 days do not
        o_uf = suggestions(cont2, [replace(spinach_soon, expiry=t + timedelta(days=days_)), pan, ri], t)
        c.eq("B-09 spinach with %d days left: %d rescued" % (days_, want_), [len(m.rescue) for m in o_uf if m.recipe.id == "a"], [want_])
    # almost ready and smart swap follow ready now regardless of minutes
    # B-09 sort inside need-a-few-things uses required lines only
    # Home Cook-next line
    c.eq("B-21 cook-next line", cook_next_line(content, next(m for m in o if m.recipe.id == "a")), "Uses your spinach")
    many = Match(A, 1, [("have", None)] * 2, "readyNow", ["spinach", "egg", "onion"])
    c.eq("B-21 cook-next line, three", cook_next_line(content, many), "Uses your spinach, eggs and 1 more")
    many2 = Match(A, 1, [("have", None)] * 2, "readyNow", ["spinach", "egg"])
    c.eq("B-21 cook-next line, two", cook_next_line(content, many2), "Uses your spinach and eggs")

    # B-10 illustration
    lemon_content = Content({**content.ings, "lemon": I("lemon", "Lemon", "fruits", "pcs", "fridge", 14, 2, False, "acid"),
                             "lime": I("lime", "Lime", "fruits", "pcs", "fridge", 14, 2, False, "acid"),
                             "vinegar": I("vinegar", "Vinegar", "others", "ml", "pantry", 365, 500, False, "acid")},
                            [], {"acid": ["lemon", "lime", "vinegar"]}, {("lemon", "pcs", "vinegar"): (F(15), "ml")})
    c.eq("B-10 lemon -> vinegar", substitute_amount(lemon_content, "lemon", "pcs", F(2), "vinegar"), (F(30), "ml"))
    c.eq("B-10 lemon -> lime", substitute_amount(lemon_content, "lemon", "pcs", F(2), "lime"), (F(2), "pcs"))

    # B-10, B-08 and B-16 with C2, computed by hand: pieces to millilitres, litres to millilitres, cloves to grams, no factor
    c2_, c2n_ = build_c2(), build_c2(False)
    c.eq("B-10 C2 lemon -> lime keeps pcs", substitute_amount(c2_, "lemon", "pcs", F(2), "lime"), (F(2), "pcs"))
    c.eq("B-10 C2 2 lemons -> 2 x 15 ml", substitute_amount(c2_, "lemon", "pcs", F(2), "vinegar"), (F(30), "ml"))
    c.eq("B-10 C2 half a lemon -> 7.5 ml", substitute_amount(c2_, "lemon", "pcs", F(1, 2), "vinegar"), (F(15, 2), "ml"))
    c.eq("B-10 C2 2 limes -> 2 x 10 ml", substitute_amount(c2_, "lime", "pcs", F(2), "vinegar"), (F(20), "ml"))
    c.eq("B-10 C2 0.5 L milk -> oat drink keeps the litre", substitute_amount(c2_, "milk", "L", F(1, 2), "oat-drink"), (F(1, 2), "L"))
    c.eq("B-10 C2 3 cloves -> 1.5 g", substitute_amount(c2_, "garlic", "cloves", F(3), "garlic-powder"), (F(3, 2), "g"))
    c.eq("B-10 C2 2.67 pcs -> 40.05 ml, not rounded", substitute_amount(c2_, "lemon", "pcs", F("2.67"), "vinegar"), (F("40.05"), "ml"))
    c.eq("B-10 C2 no factor gives None", substitute_amount(c2n_, "lemon", "pcs", F(2), "vinegar"), None)
    lp_ = c2_.recipes[0]

    def lrow(n, ing, q, u, exp="2026-06-01", cont=c2_):
        return _item(n, ing, cont, q, u, cont.ings[ing].zone, D(exp))
    base_ = [lrow(1, "pasta", 500, "g"), lrow(2, "salt", 500, "g")]
    m_ = match_recipe(c2_, lp_, 2, base_ + [lrow(3, "vinegar", 250, "ml")], t)
    c.eq("B-08 C2 vinegar replaces the lemon", (m_.tier, m_.status[1]), ("smartSwap", ("swap", "vinegar")))
    c.eq("B-08 C2 swap line", status_line(c2_, m_), "Swap: lemons → white vinegar")
    m_ = match_recipe(c2_, lp_, 2, base_ + [lrow(3, "vinegar", 30, "ml")], t)
    c.eq("B-08 C2 30 ml is exactly enough", (m_.tier, m_.status[1]), ("smartSwap", ("swap", "vinegar")))
    m_ = match_recipe(c2_, lp_, 2, base_ + [lrow(3, "vinegar", 29, "ml")], t)
    c.eq("B-08 C2 29 ml is below 30 ml", (m_.tier, m_.status[1]), ("almostReady", ("missing", None)))
    c.eq("B-08 C2 almost ready line", status_line(c2_, m_), "Missing: lemons")
    m_ = match_recipe(c2_, lp_, 3, base_ + [lrow(3, "vinegar", 44, "ml")], t)
    c.eq("B-08 C2 three servings need 3 x 15 = 45 ml, 44 is short", m_.tier, "almostReady")
    m_ = match_recipe(c2_, lp_, 3, base_ + [lrow(3, "vinegar", 45, "ml")], t)
    c.eq("B-08 C2 three servings, 45 ml", m_.tier, "smartSwap")
    m_ = match_recipe(c2_, lp_, 2, base_ + [lrow(3, "lime", 2, "pcs"), lrow(4, "vinegar", 250, "ml")], t)
    c.eq("B-08 C2 the lime comes first in the cluster", m_.status[1], ("swap", "lime"))
    m_ = match_recipe(c2n_, lp_, 2, base_ + [lrow(3, "vinegar", 250, "ml", cont=c2n_)], t)
    c.eq("B-08 C2 without a factor nothing is offered", (m_.tier, m_.status[1]), ("almostReady", ("missing", None)))
    m_ = match_recipe(c2_, lp_, 2, base_ + [lrow(3, "vinegar", 250, "ml", "2026-04-19")], t)
    c.eq("B-08 C2 rescue counts the substitute", m_.rescue, ["vinegar"])
    rows_ = base_ + [lrow(3, "vinegar", 250, "ml")]
    props_ = propose_deductions(c2_, lp_, 2, {1: "vinegar"}, rows_, t)
    c.eq("B-16 C2 swapped line deducts the vinegar", [(p.line, p.ingredient, p.kind, p.amount, p.unit) for p in props_],
         [(0, "pasta", "amount", F(200), "g"), (1, "vinegar", "amount", F(30), "ml"), (2, "salt", "amount", F(1), "g")])
    after_, ev_ = apply_deductions(rows_, props_, [], t)
    c.eq("B-16 C2 vinegar 250 -> 220 ml", sorted((r.ingredient, r.qty) for r in after_), [("pasta", F(300)), ("salt", F(499)), ("vinegar", F(220))])

    # B-16 total order and a vanished presence row, computed by hand
    tie_a = replace(_item(21, "tomato", content, 100, "g", "fridge", D("2026-04-20")), added=7)
    tie_b = replace(_item(20, "tomato", content, 100, "g", "fridge", D("2026-04-20")), added=7)  # same expiry and instant, smaller id, listed second
    one_tomato = replace(c2_.recipes[0], lines=(L("tomato", 100, "g"),), base=1)
    tie_content = Content(dict(content.ings), [one_tomato], content.clusters, content.factors)
    tie_props = propose_deductions(tie_content, one_tomato, 1, {}, [tie_a, tie_b], t)
    tie_after, tie_events = apply_deductions([tie_a, tie_b], tie_props, [], t)
    c.eq("B-16 rows that tie on expiry and instant are taken by the smaller id first", [r.id for r in tie_after], [tie_a.id])
    c.eq("B-16 the removed row of the tie is the smaller id", [(e.qty, e.unit) for e in tie_events], [(F(100), "g")])
    gone_props = [Proposal(0, "garlic", "presence", F(0), "cloves", F(0), tie_a.id), Proposal(1, "garlic", "presence", F(0), "cloves", F(0), tie_a.id)]
    gone_after, gone_events = apply_deductions([tie_a], gone_props, [tie_a.id], t)
    c.eq("B-16 a presence row that is already gone is skipped, not an error", (gone_after, len(gone_events)), ([], 1))
    c.eq("B-16 C2 no event while rows remain", ev_, [])
    k7_props = propose_deductions(content, next(r for r in content.recipes if r.id == "tomato-pasta"), 3, {}, kit["K7"], t)
    c.eq("B-16 the S-16 stock lines of K7 (A-16-1): the stock is written in the unit of the line, so 1 L of olive oil reads 1000 ml",
         [stock_line(p, kit["K7"], t) for p in k7_props],
         ["You have 500 g", "You have 450 g", "You have 1000 ml", "You have 1 pcs", "You have 20 g", "You have 500 g", "You have 50 g"])
    c.eq("B-16 a presence line names what the rows hold, not a converted stock",
         [stock_line(p, kit["K7"], t) for p in k7_props if p.kind == "presence"], ["You have 1 pcs"])
    gone_ = [_item(1, "tomato", content, 450, "g", "fridge", D("2026-04-17")), _item(2, "tomato", content, 100, "g", "fridge", D("2026-04-25"))]
    c.eq("B-16 an expired row is not in the stock line", [stock_line(p, gone_, t) for p in propose_deductions(content, next(r for r in content.recipes if r.id == "tomato-pasta"), 3, {}, gone_, t)],
         ["You have 100 g"])
    props_ = propose_deductions(c2_, lp_, 2, {1: "vinegar"}, base_ + [lrow(3, "vinegar", 10, "ml")], t)
    c.eq("B-16 C2 stock below the amount", [(p.amount, p.stock) for p in props_ if p.line == 1], [(F(10), F(10))])
    after_, ev_ = apply_deductions(base_ + [lrow(3, "vinegar", 10, "ml")], props_, [], t)
    c.eq("B-16 C2 the emptied row is removed with one event", [(e.ingredient, e.qty, e.unit) for e in ev_], [("vinegar", F(10), "ml")])
    props_ = propose_deductions(c2n_, lp_, 2, {1: "vinegar"}, base_ + [lrow(3, "vinegar", 250, "ml", cont=c2n_)], t)
    c.eq("B-16 C2 no factor, no proposal for the line", [p.line for p in props_], [0, 2])
    soup_ = next(r for r in content.recipes if r.id == "lentil-soup")
    props_ = propose_deductions(content, soup_, 4, {0: "lentil"}, [_item(1, "lentil", content, 500, "g", "pantry", D("2026-06-01"))], t)
    c.eq("B-16 chicken swapped for lentils, same kind", [(p.line, p.ingredient, p.amount, p.unit) for p in props_], [(0, "lentil", F(200), "g")])

    # B-11
    for q_, s_, want_ in [(500, 500, None), (250, 500, "Low Stock"), (251, 500, None), (100, 500, "Almost Empty"), (101, 500, "Low Stock"), (600, 600, None)]:
        c.eq("B-11 %s/%s" % (q_, s_), stock_state(F(q_), F(s_)), want_)

    # B-12 order and K1 / K2 (A-04-1, A-02-1, A-02-8, A-04-5)
    c.eq("A-04-1 K1 order", [r.name for r in sort_items(kit["K1"], t)],
         ["Ground Beef", "Spinach", "Mozzarella Cheese", "Tomatoes", "Chicken Breast", "Eggs", "Pasta", "Olive Oil"])
    h1 = home_model(kit["K1"], t)
    c.eq("K1 banner count (tomatoes 2 days)", h1.alert_count, 4)
    h2 = home_model(kit["K2"], t)
    c.eq("A-02-1 K2 banner", h2.alert_count, 3)
    c.eq("A-02-1 K2 rows", h2.alert_rows, ["Ground Beef", "Spinach", "Mozzarella Cheese"])
    c.eq("A-02-8 K2 cards", (h2.expiring, h2.low, h2.almost), (2, 4, 2))
    c.eq("A-02-8 K1 cards: two rows are 1 day away and none is low", (h1.expiring, h1.low, h1.almost), (2, 0, 0))
    c.eq("K1 banner rows are the first three of four", h1.alert_rows, ["Ground Beef", "Spinach", "Mozzarella Cheese"])
    c.eq("A-04-5 K2 rows", len(kit["K2"]), 8)
    c.eq("A-04-6 search", [r.name for r in search_items(kit["K1"], "OIL", "pantry")], ["Olive Oil"])
    c.eq("K3 has the six mockup rows", [r.name for r in kit["K3"]], ["Tomatoes", "Eggs", "Spinach", "Pasta", "Olive Oil", "Chicken Breast"])
    c.eq("K3 expiry lines", [expiry_text(days_left(r.expiry, t)) for r in kit["K3"]],
         ["Exp: 2 days", "Exp: 5 days", "Exp: 1 day", "Exp: 6 months", "Exp: 1 year", "Exp: 3 days"])
    c.eq("K3 badges", [badge(days_left(r.expiry, t)) for r in kit["K3"]], ["Soon", None, "Soon", None, None, "Soon"])
    c.eq("A-12-1 K2 lines", [expires_in_text(days_left(r.expiry, t)) for r in sort_items(kit["K2"], t)[:3]],
         ["Expires in 1 day", "Expires in 1 day", "Expires in 2 days"])

    # B-16 kitchen K7
    k7 = kit["K7"]
    props = propose_deductions(content, pasta, 3, {}, k7, t)
    got = [(p.kind, amount_text(p.amount, p.unit) if p.kind == "amount" else "Used up? off") for p in props]
    c.eq("A-16-1 proposals", got, [("amount", "300 g"), ("amount", "400 g"), ("amount", "30 ml"), ("presence", "Used up? off"),
                                    ("amount", "10 g"), ("amount", "1 g"), ("amount", "2 g")])
    after, events = apply_deductions(k7, props, [], t)
    got_after = {r.ingredient: amount_text(r.qty, r.unit) for r in after}
    c.eq("A-16-1 after apply", got_after, {"pasta": "200 g", "tomato": "50 g", "olive-oil": "0.97 L", "garlic": "1 pcs",
                                          "basil": "10 g", "salt": "499 g", "pepper": "48 g"})
    c.eq("A-16-1 no event", events, [])
    c.eq("A-16-1 starting quantity unchanged", {r.ingredient: dec(r.start) for r in after}["pasta"], "500")
    # tomatoes 300 g in stock -> proposal 300 g, row removed, one event of 300 g
    t300 = [replace(r, qty=F(300), start=F(300)) if r.ingredient == "tomato" else r for r in k7]
    props = propose_deductions(content, pasta, 3, {}, t300, t)
    tp = next(p for p in props if p.ingredient == "tomato")
    c.eq("A-16-2 proposal", amount_text(tp.amount, tp.unit), "300 g")
    after, events = apply_deductions(t300, props, [], t)
    c.eq("A-16-2 row removed", any(r.ingredient == "tomato" for r in after), False)
    c.eq("A-16-2 event", [(e.outcome, e.source, amount_text(e.qty, e.unit)) for e in events], [("used", "cook", "300 g")])
    # two rows 200 g (04-20) and 250 g (04-25), line 300 g
    two = [r for r in k7 if r.ingredient != "tomato"] + [
        _item(11, "tomato", content, 200, "g", "fridge", D("2026-04-20")), _item(12, "tomato", content, 250, "g", "fridge", D("2026-04-25"))]
    props = propose_deductions(content, replace(pasta, lines=(L("tomato", 300, "g"),)), 3, {}, two, t)
    after, events = apply_deductions(two, props, [], t)
    tom = sorted([(r.id, amount_text(r.qty, r.unit)) for r in after if r.ingredient == "tomato"])
    c.eq("A-16-3 rows after", tom, [("00000000-0000-4000-8000-000000000012", "150 g")])
    c.eq("A-16-3 event", [(e.outcome, amount_text(e.qty, e.unit)) for e in events], [("used", "200 g")])
    # rows are used by earliest expiry first, not by the order they were added; ties go to the earlier addedAt
    rev = [r for r in k7 if r.ingredient != "tomato"] + [
        _item(12, "tomato", content, 200, "g", "fridge", D("2026-04-20")), _item(11, "tomato", content, 250, "g", "fridge", D("2026-04-25"))]
    props = propose_deductions(content, replace(pasta, lines=(L("tomato", 300, "g"),)), 3, {}, rev, t)
    after, events = apply_deductions(rev, props, [], t)
    c.eq("B-16 earliest expiry first", sorted((r.id[-2:], amount_text(r.qty, r.unit)) for r in after if r.ingredient == "tomato"), [("11", "150 g")])
    tie = [_item(22, "tomato", content, 200, "g", "fridge", D("2026-04-20")), _item(21, "tomato", content, 250, "g", "fridge", D("2026-04-20"))]
    props = propose_deductions(content, replace(pasta, lines=(L("tomato", 300, "g"),)), 3, {}, tie, t)
    after, events = apply_deductions(tie, props, [], t)
    c.eq("B-16 tie goes to the earlier addedAt", sorted((r.id[-2:], amount_text(r.qty, r.unit)) for r in after if r.ingredient == "tomato"), [("22", "150 g")])
    # expired row never reduced
    exp_rows = [_item(1, "tomato", content, 450, "g", "fridge", D("2026-04-17"))]
    c.eq("A-16-4 expired never proposes", propose_deductions(content, pasta, 3, {}, exp_rows, t), [])
    # presence proposal switched on removes the row and writes an event
    props = propose_deductions(content, pasta, 3, {}, k7, t)
    gp = next(p for p in props if p.kind == "presence")
    after, events = apply_deductions(k7, props, [gp.row], t)
    c.eq("B-16 presence on", ([r.ingredient for r in after if r.ingredient == "garlic"], [e.ingredient for e in events]), ([], ["garlic"]))

    # B-17 digest K2 (now 09:00)
    dg = digest_schedule(kit["K2"], t, 9 * 60)
    want_dg = [
        ("digest-2026-04-18", "Close to their date: Ground Beef, Spinach and Mozzarella Cheese."),
        ("digest-2026-04-19", "Close to their date: Ground Beef, Spinach, Mozzarella Cheese and 1 more."),
        ("digest-2026-04-20", "Close to their date: Mozzarella Cheese, Chicken Breast and Tomatoes."),
        ("digest-2026-04-21", "Close to their date: Chicken Breast, Tomatoes and Eggs."),
        ("digest-2026-04-22", "Close to their date: Tomatoes and Eggs."),
        ("digest-2026-04-23", "Close to its date: Eggs."),
    ]
    c.eq("B-17 K2 digest", [(i, b) for i, _, b in dg], want_dg)
    c.eq("B-17 title", {tt for _, tt, _ in dg}, {"Use these first"})
    c.eq("B-17 after 18:00 today is skipped", [i for i, _, _ in digest_schedule(kit["K2"], t, 18 * 60)][:1], ["digest-2026-04-19"])
    dup = kit["K2"] + [_item(20, "tomato", content, 100, "g", "fridge", D("2026-04-22"))]
    c.eq("B-17 distinct names", [b for i, _, b in digest_schedule(dup, t, 9 * 60) if i == "digest-2026-04-22"],
         ["Close to their date: Tomatoes and Eggs."])
    def named_row_(n, name, expiry):
        return Item("00000000-0000-4000-8000-%012d" % n, None, name, F(1), F(1), "pcs", "fridge", D(expiry), n)
    c.eq("B-17 the names of a day are ordered without regard to capital letters",
         [b for i, _, b in digest_schedule([named_row_(91, "Banana", "2026-04-19"), named_row_(92, "apple", "2026-04-19")], t, 540) if i == "digest-2026-04-19"],
         ["Close to their date: apple and Banana."])
    c.eq("B-17 two spellings of one name: the one with the capital letter is written, whatever the order of the list",
         [b for i, _, b in digest_schedule([named_row_(93, "milk", "2026-04-19"), named_row_(94, "Milk", "2026-04-19")], t, 540) if i == "digest-2026-04-19"],
         ["Close to its date: Milk."])
    c.eq("B-17 one item makes three requests", len(digest_schedule([_item(30, "egg", content, 1, "pcs", "fridge", D("2026-06-01"))], D("2026-05-30"), 0)), 3)
    staggered = [_item(40 + k, "egg", content, 1, "pcs", "fridge", t + timedelta(days=k)) for k in range(16)]
    c.eq("B-17 at most 14 requests", len(digest_schedule(staggered, t, 0)), 14)
    c.eq("B-17 14 requests end on day 13", digest_schedule(staggered, t, 0)[-1][0], "digest-%s" % (t + timedelta(days=13)).isoformat())
    c.eq("B-17 a passed reminder time removes today only", len(digest_schedule(staggered, t, 1080)), 13)
    c.eq("B-17 the reminder time itself counts as passed", [i for i, _, _ in digest_schedule(kit["K2"], t, 1080)][:1], ["digest-2026-04-19"])
    c.eq("B-17 one minute before the reminder time keeps today", [i for i, _, _ in digest_schedule(kit["K2"], t, 1079)][:1], ["digest-2026-04-18"])
    shout = [_item(50, "egg", content, 6, "pcs", "fridge", D("2026-04-19")),
             Item("00000000-0000-4000-8000-000000000099", None, "eggs", F(3), F(3), "pcs", "fridge", D("2026-04-19"), 99),
             _item(51, "tomato", content, 1, "g", "fridge", D("2026-04-20"))]
    c.eq("B-17 names that differ only in case are one name, the capital letter first",
         [b for i, _, b in digest_schedule(shout, t, 9 * 60) if i == "digest-2026-04-18"], ["Close to their date: Eggs and Tomatoes."])
    c.eq("B-17 a name shared by two rows takes the place of its earliest row",
         [b for i, _, b in digest_schedule([_item(52, "tomato", content, 1, "g", "fridge", D("2026-04-18")), _item(53, "egg", content, 1, "pcs", "fridge", D("2026-04-19")),
                                            _item(54, "tomato", content, 1, "g", "fridge", D("2026-04-20"))], t, 9 * 60) if i == "digest-2026-04-18"],
         ["Close to their date: Tomatoes and Eggs."])
    c.eq("B-12 the typed text is trimmed", [r.id for r in search_items(kit["K1"], " oil ")], [r.id for r in search_items(kit["K1"], "oil")])
    c.eq("B-12 spaces alone show every row", len(search_items(kit["K1"], "   ")), len(kit["K1"]))

    # B-18 tally
    now = datetime(2026, 4, 18, 12, 0)
    ev = [("used", 1, datetime(2026, 4, 3)), ("used", -1, datetime(2026, 4, 4)), ("thrownAway", -2, datetime(2026, 4, 5)),
          ("used", 0, datetime(2026, 3, 31)), ("used", 2, datetime(2026, 4, 17))]
    c.eq("B-18 tally", tally(ev, now), (2, 1))

    # B-20 starter default
    spin = starter_item(content.ings["spinach"], t, "x", 0)
    c.eq("B-20 starter row", (dec(spin.qty), dec(spin.start), spin.unit, spin.zone, spin.expiry.isoformat(), spin.estimate),
         ("250", "250", "g", "fridge", "2026-04-23", True))

    # B-22 timers
    tm = start_timer(1000, 480)
    c.eq("B-22 start", (tm.started, tm.duration, tm.ends), (1000, 480, 1480))
    now2 = 1000 + 258
    c.eq("B-22 remaining", remaining(tm, now2), F(222))
    c.eq("B-22 label 03:42", timer_label(tm, now2), "03:42 left")
    c.eq("B-22 fill 0.5375", fill(tm, now2), F(5375, 10000))
    tp1 = plus_minute(tm)
    c.eq("B-22 +1 min duration", (tp1.duration, remaining(tp1, now2)), (540, F(282)))
    c.eq("B-22 +1 min label", timer_label(tp1, now2), "04:42 left")
    c.eq("B-22 +1 min fill", round(float(fill(tp1, now2)), 4), 0.4778)
    c.eq("B-22 idle 480", "Start timer · " + idle_text(480), "Start timer · 8 min")
    c.eq("B-22 idle 90", "Start timer · " + idle_text(90), "Start timer · 1 min 30 sec")
    c.eq("B-22 idle 3900", "Start timer · " + idle_text(3900), "Start timer · 1 h 5 min")
    c.eq("B-22 idle 45", idle_text(45), "45 sec")
    c.eq("B-22 idle 3600", idle_text(3600), "1 h")
    c.eq("B-22 idle at the minute edge", [idle_text(59), idle_text(60), idle_text(61), idle_text(119), idle_text(120)],
         ["59 sec", "1 min", "1 min 1 sec", "1 min 59 sec", "2 min"])
    c.eq("B-22 idle at the hour edge", [idle_text(3599), idle_text(3600), idle_text(3660), idle_text(7140), idle_text(86400)],
         ["59 min 59 sec", "1 h", "1 h 1 min", "1 h 59 min", "24 h"])
    c.eq("B-22 fill stays between 0 and 1, whatever the clock says", [fill(tm, 995), fill(tm, 1000), fill(tm, 1480), fill(tm, 3000)], [F(0), F(0), F(1), F(1)])
    c.eq("B-22 label at an hour", timer_label(start_timer(0, 3600), 0), "1:00:00 left")
    c.eq("B-22 label below an hour", timer_label(start_timer(0, 3600), 1), "59:59 left")
    c.eq("B-22 label rounds seconds up", timer_label(start_timer(0, 10), F(99, 10)), "00:01 left")
    c.eq("B-22 label at zero", timer_label(tm, 1480), "Time's up")
    c.eq("B-22 label after end", timer_label(tm, 2000), "Time's up")
    c.eq("D-07-6 discard after 6 h", session_discarded(100000, 100000 - 6 * 3600 - 1, []), True)
    c.eq("D-07-6 kept while a timer runs", session_discarded(100000, 100000 - 6 * 3600 - 1, [Timer(0, 1, 100001)]), False)
    c.eq("D-07-6 kept at exactly 6 h", session_discarded(100000, 100000 - 6 * 3600, []), False)

    # B-22 alarm plan: the typed expectations of ALARM_CASES against the function
    for name, now_, timers_, system_, auth_, want_ in ALARM_CASES:
        c.eq("B-22 alarm plan: " + name, alarm_plan(timers_, F(now_), system_, auth_), want_)
    for st_, rt_, want_ in ALARM_TITLE_CASES:
        c.eq("B-22 alarm title: " + st_, alarm_title(st_, rt_), want_)
    c.eq("B-22 alarm title uses the middle dot", alarm_title("a", "b"), "a · b")
    # the example of the document: the timer of SS1 (480 s) started at 1000 is extended by one minute at 1258
    pasta_timer = start_timer(1000, 480)
    extended = plus_minute(pasta_timer)
    c.eq("B-22 alarm after +1 min: old alarm is stale, a new one is scheduled at endsAt + 60",
         alarm_plan([AlarmTimer(2, F(extended.ends), _A1, _PASTA)], F(1258), [SysAlarm(_A1, F(pasta_timer.ends))], "authorized"),
         [("cancel", _A1), ("schedule", 2, F(1540), _PASTA)])

    # B-23 share text
    shown = ["have", "missing", "have", "have", "missingOptional", "have", "have"]
    c.eq("B-23 / A-06-4", share_text(content, pasta, 3, shown), "For Tomato Pasta (3 servings):\n• Tomatoes — 400 g\n• Basil — 10 g (optional)")
    c.eq("B-23 one serving", share_text(content, pasta, 1, shown).splitlines()[0], "For Tomato Pasta (1 serving):")
    c.eq("B-23 nothing to share", share_text(content, pasta, 3, ["have"] * 7), None)
    c.eq("B-23 swapped line not included", share_text(content, lentil_soup, 4, ["swap", "have", "have", "have", "have", "have"]), None)
    c.eq("B-23 kept original is included", share_text(content, lentil_soup, 4, ["missing", "have", "have", "have", "have", "have"]),
         "For Lentil Soup (4 servings):\n• Chicken Breast — 200 g")

    # B-24 stepper
    for v, unit, up, down in [(500, "g", 510, 490), (10, "g", 20, 9), (9, "g", 10, 8), (1, "g", 2, None), (15, "ml", 25, 5)]:
        c.eq("B-24 up %s%s" % (v, unit), stepper_up(F(v), unit), F(up))
        c.eq("B-24 down %s%s" % (v, unit), stepper_down(F(v), unit), None if down is None else F(down))
    c.eq("B-24 L up", stepper_up(F(1), "L"), F(11, 10))
    c.eq("B-24 L down at smallest", stepper_down(F(1, 10), "L"), None)
    c.eq("B-24 L down", stepper_down(F(1), "L"), F(9, 10))
    c.eq("B-24 pcs up", stepper_up(F(2), "pcs"), F(5, 2))
    c.eq("B-24 pcs down at smallest", stepper_down(F(1, 2), "pcs"), None)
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

    # B-27 the add picker (S-15, A-15-1, A-15-4, A-15-6, A-15-7), the owned line (S-03) and the shelf text
    for d_, want_ in [(0, "about 1 day"), (1, "about 1 day"), (2, "about 2 days"), (5, "about 5 days"), (59, "about 59 days"), (60, "about 2 months"),
                      (89, "about 2 months"), (90, "about 3 months"), (364, "about 12 months"), (365, "about 1 year"), (729, "about 1 year"),
                      (730, "about 2 years")]:
        c.eq("B-27 about %d" % d_, about_text(d_), want_)
    c.eq("B-27 egg finds Eggs (A-15-1)", catalog_search(content, "egg"), ["egg"])
    c.eq("B-27 an empty query finds nothing", catalog_search(content, ""), [])
    c.eq("B-27 spaces alone find nothing", catalog_search(content, " \t\n "), [])
    c.eq("B-27 case does not matter", catalog_search(content, "EGG"), catalog_search(content, "egg"))
    c.eq("B-27 the ends of the query are trimmed", catalog_search(content, "  egg\n"), ["egg"])
    c.eq("B-27 a space inside the query is kept", catalog_search(content, "olive oil"), ["olive-oil"])
    c.eq("B-27 an alias finds its ingredient (A-15-6)", catalog_search(content, "mince"), ["ground-beef"])
    c.eq("B-27 a name and its own alias are one result", catalog_search(content, "beef"), ["ground-beef"])
    c.eq("B-27 an alias is found by a part of it", catalog_search(content, "ced"), ["ground-beef"])
    c.eq("B-27 starts with, then contains, then alias", catalog_search(content, "mi"), ["coconut-milk", "ground-beef"])
    c.eq("B-27 starts with first, each group A to Z", catalog_search(content, "s")[:3], ["salt", "soy-sauce", "spinach"])
    c.eq("B-27 the group of names that contain", catalog_search(content, "ch"), ["chicken", "mozzarella", "spinach"])
    c.eq("B-27 a category lists A to Z", catalog_category(content, "vegetables"), ["broccoli", "carrot", "garlic", "onion", "potato", "spinach", "tomato"])
    c.eq("B-27 a category without ingredients", catalog_category(content, "fruits"), [])
    c.eq("B-27 egg offers the custom row (no name equals egg)", custom_item_name(content, "egg"), "egg")
    c.eq("B-27 a name that equals the query offers no custom row", custom_item_name(content, "  EGGS "), None)
    c.eq("B-27 an alias that equals the query offers no custom row", custom_item_name(content, "Mince"), None)
    c.eq("B-27 zzz offers the custom row with the typed case (A-15-4)", custom_item_name(content, "  Zzz  "), "Zzz")
    c.eq("B-27 an empty query offers no custom row", custom_item_name(content, "   "), None)

    def owned(n, ing, qty, unit, expiry="2026-04-25"):
        return _item(70 + n, ing, content, qty, unit, content.ings[ing].zone, D(expiry))
    c.eq("B-27 no row, no line", you_have_text([], "tomato"), None)
    c.eq("B-27 one row (A-15-7)", you_have_text([owned(1, "tomato", 500, "g")], "tomato"), "You have 500 g")
    c.eq("B-27 two rows add up", you_have_text([owned(1, "tomato", 200, "g"), owned(2, "tomato", 250, "g")], "tomato"), "You have 450 g")
    c.eq("B-27 litres first", you_have_text([owned(1, "olive-oil", 1, "L", "2026-05-01"), owned(2, "olive-oil", 250, "ml", "2026-06-01")], "olive-oil"), "You have 1.25 L")
    c.eq("B-27 millilitres first", you_have_text([owned(1, "olive-oil", 1, "L", "2026-06-01"), owned(2, "olive-oil", 250, "ml", "2026-05-01")], "olive-oil"), "You have 1250 ml")
    c.eq("B-27 two kinds", you_have_text([owned(1, "garlic", 2, "pcs", "2026-05-01"), owned(2, "garlic", 4, "cloves", "2026-06-01")], "garlic"), "You have 2 pcs and 4 cloves")
    c.eq("B-27 three kinds", you_have_text([owned(1, "tomato", 100, "g", "2026-05-01"), owned(2, "tomato", 50, "ml", "2026-05-02"), owned(3, "tomato", 2, "pcs", "2026-05-03")], "tomato"),
         "You have 100 g, 50 ml and 2 pcs")
    c.eq("B-27 an expired row counts", you_have_text([owned(1, "tomato", 450, "g", "2026-04-17")], "tomato"), "You have 450 g")

    # The cases that close the holes found by the mistake check. Each is computed by hand and fails when its rule is written wrongly.
    # B-12: the whole order, (days left, the name without regard to capital letters, addedAt, id)
    def crow_(n, name, expiry, added):
        return Item("00000000-0000-4000-8000-%012d" % n, None, name, F(1), F(1), "pcs", "pantry", D(expiry), added)
    for label_, rows_, want_ in [
            ("names are ordered without regard to capital letters",
             [crow_(31, "cherries", "2026-05-01", 1), crow_(32, "Banana", "2026-05-01", 2), crow_(33, "apple", "2026-05-01", 3)], [33, 32, 31]),
            ("the same name and day: the earlier addedAt first, even with the larger id",
             [crow_(40, "Eggs", "2026-05-01", 9), crow_(41, "eggs", "2026-05-01", 5)], [41, 40]),
            ("the same name, day and addedAt: the smaller id first",
             [crow_(51, "eggs", "2026-05-01", 7), crow_(50, "eggs", "2026-05-01", 7)], [50, 51]),
            ("fewer days left first, so an expired row comes before today's rows",
             [crow_(61, "Apple", "2026-04-18", 1), crow_(62, "Zucchini", "2026-04-17", 2), crow_(63, "banana", "2026-04-18", 3)], [62, 61, 63])]:
        c.eq("B-12 " + label_, [int(r.id[-12:]) for r in sort_items(rows_, t)], want_)

    # B-27: "in" is inside Spinach (a name that contains), and inside the alias "mince" of Ground Beef (an alias that contains)
    c.eq("B-27 a name that contains comes before an alias that contains", catalog_search(content, "in"), ["spinach", "ground-beef"])

    # B-24: below the smallest step there is no way down
    c.eq("B-24 0.15 L has no step down", stepper_down(F("0.15"), "L"), None)
    c.eq("B-24 0.2 L steps down to the smallest", stepper_down(F("0.2"), "L"), F(1, 10))
    c.eq("B-24 0.7 pcs has no step down", stepper_down(F("0.7"), "pcs"), None)
    c.eq("B-24 0.15 L steps up to 0.25 L", stepper_up(F("0.15"), "L"), F(1, 4))
    c.eq("B-24 0.7 pcs steps up to 1.2 pcs", stepper_up(F("0.7"), "pcs"), F(6, 5))

    # B-17: the plan covers 14 days; a row 15 days away is in the text of the last planned day only
    far_egg = [_item(1, "egg", content, 1, "pcs", "fridge", D("2026-05-03"))]
    c.eq("B-17 a row 15 days away: one request, on day 13", digest_schedule(far_egg, t, 540),
         [("digest-2026-05-01", "Use these first", "Close to its date: Eggs.")])

    # B-18: the last second of April counts April of this year only; used on the last day counts as in time
    now_end_ = datetime(2026, 4, 30, 23, 59, 59)
    ev_end_ = [("used", 0, datetime(2026, 4, 1, 0, 0, 0)), ("used", 1, datetime(2025, 4, 15, 10, 0, 0)), ("thrownAway", -1, datetime(2025, 4, 15, 11, 0, 0)),
               ("thrownAway", 5, datetime(2026, 4, 30, 23, 59, 0)), ("used", -1, datetime(2026, 4, 12, 9, 0, 0)), ("used", 2, datetime(2026, 3, 31, 23, 59, 59))]
    c.eq("B-18 the last second of April", tally(ev_end_, now_end_), (1, 1))

    # B-21: three rescued ingredients are named as two and "1 more"
    rescue_rows_ = [replace(r, expiry=t + timedelta(days=1)) if r.ingredient in ("pasta", "tomato", "garlic") else r for r in kit["K5"]]
    cn_ = cook_next(suggestions(content, rescue_rows_, t))
    c.eq("B-21 cook next with three rescued ingredients", (cn_.recipe.id, cook_next_line(content, cn_)), ("tomato-pasta", "Uses your pasta, tomatoes and 1 more"))
    # computed by hand: only the tomatoes are use-first; Tomato Pasta uses them and Chicken Stir-fry does not, both are Ready Now, and the recipe that rescues more comes first
    one_rescued_ = [replace(r, expiry=t + timedelta(days=1)) if r.ingredient == "tomato" else r for r in kit["K5"]]
    cn_one_ = cook_next(suggestions(content, one_rescued_, t))
    c.eq("B-21 cook next with one rescued ingredient: it is named alone",
         None if cn_one_ is None else (cn_one_.recipe.id, cook_next_line(content, cn_one_)), ("tomato-pasta", "Uses your tomatoes"))

    # B-16: four servings of a three-serving recipe propose 533 g; rows with one expiry go by addedAt before id; presence takes the soonest row
    four_ = replace(pasta, lines=(L("tomato", 400, "g"),))
    row600_ = [_item(1, "tomato", content, 600, "g", "fridge", D("2026-05-20"))]
    props_ = propose_deductions(content, four_, 4, {}, row600_, t)
    c.eq("B-16 four servings: 533 g are proposed, not 533.33 g", [(p.amount, p.stock) for p in props_], [(F(533), F(600))])
    after_, ev_ = apply_deductions(row600_, props_, [], t)
    c.eq("B-16 four servings: 67 g are left and the starting quantity is unchanged", [(r.qty, r.start) for r in after_], [(F(67), F(600))])
    one_line_ = replace(pasta, lines=(L("tomato", 300, "g"),))
    tie_x_ = replace(_item(22, "tomato", content, 200, "g", "fridge", D("2026-04-20")), added=3)
    tie_y_ = replace(_item(21, "tomato", content, 250, "g", "fridge", D("2026-04-20")), added=9)
    props_ = propose_deductions(content, one_line_, 3, {}, [tie_y_, tie_x_], t)
    after_, ev_ = apply_deductions([tie_y_, tie_x_], props_, [], t)
    c.eq("B-16 one expiry: the earlier addedAt is used first, although its id is larger", ([(r.id[-2:], r.qty) for r in after_], [(e.qty, e.unit) for e in ev_]),
         ([("21", F(150))], [(F(200), "g")]))
    garlic_rows_ = [_item(4, "garlic", content, 1, "pcs", "pantry", D("2026-05-18")), _item(14, "garlic", content, 1, "pcs", "pantry", D("2026-05-08")),
                    _item(3, "garlic", content, 3, "pcs", "pantry", D("2026-04-17"))]
    rows_ = [r for r in kit["K7"] if r.ingredient != "garlic"] + garlic_rows_
    props_ = propose_deductions(content, pasta, 3, {}, rows_, t)
    gp_ = next(p for p in props_ if p.kind == "presence")
    c.eq("B-16 presence: the row that expires first is offered", gp_.row, garlic_rows_[1].id)
    c.eq("B-16 presence: an expired row is not in the stock line", stock_line(gp_, rows_, t), "You have 2 pcs")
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

    # B-22: fractional seconds, long durations, and a timer that ends exactly now
    c.eq("B-22 0.75 s left reads one second", timer_label(start_timer(1000, 480), F("1479.25")), "00:01 left")
    c.eq("B-22 379.5 s left reads 06:20", timer_label(start_timer(1000, 480), F("1100.5")), "06:20 left")
    c.eq("B-22 an hour and a half", timer_label(start_timer(0, 5400), 0), "1:30:00 left")
    c.eq("B-22 two hours", timer_label(start_timer(0, 7200), 0), "2:00:00 left")
    c.eq("B-22 a timer that ends exactly now does not keep the session", session_discarded(0, -7 * 3600, [Timer(0, 1, 0)]), True)
    c.raises("B-22 alarm plan: a permission word outside the list is refused", lambda: alarm_plan([], F(0), [], "maybe"), ValueError)

    # B-23: a swapped line is never in the share text
    c.eq("B-23 a swapped line is not listed", share_text(content, pasta, 3, ["have", "swap", "have", "have", "missingOptional", "have", "have"]),
         "For Tomato Pasta (3 servings):\n• Basil — 10 g (optional)")
    c.eq("B-23 nothing but a swapped line: nothing to share", share_text(content, pasta, 3, ["have", "swap"] + ["have"] * 5), None)

    # B-08 and B-09 on C3 (the recipes and rows are in the generated tables of TESTING.md)
    c3_, c3n_ = build_c3(), build_c3(False)

    def c3row_(n, ing, qty, unit, expiry="2026-06-01"):
        return _item(n, ing, c3_, qty, unit, c3_.ings[ing].zone, D(expiry))
    pantry3_ = [c3row_(1, "pasta", 500, "g"), c3row_(2, "salt", 500, "g")]

    def c3shape(cont, rid_, rows_):
        m_ = match_recipe(cont, next(r for r in cont.recipes if r.id == rid_), 2, rows_, t)
        return m_.tier, [s_ if sub_ is None else "swap:%s" % sub_ for s_, sub_ in m_.status], len(m_.rescue), status_line(cont, m_)
    c.eq("B-08 C3 two lines swapped to one use-first vinegar: it is rescued once",
         c3shape(c3_, "sour-pasta", pantry3_ + [c3row_(3, "vinegar", 250, "ml", "2026-04-19")]),
         ("smartSwap", ["have", "swap:vinegar", "swap:vinegar", "have"], 1, "Swap: lemons → white vinegar, limes → white vinegar"))
    c.eq("B-08 C3 an expired row does not make the pasta use-first; the fresh row has the line",
         c3shape(c3_, "plain-pasta", [c3row_(1, "pasta", 500, "g", "2026-04-17"), c3row_(4, "pasta", 500, "g")] + pantry3_[1:]),
         ("readyNow", ["have", "have"], 0, "All ingredients available"))
    c.eq("B-08 C3 without factors the first member (vinegar) is skipped and the second (lemon) is offered",
         c3shape(c3n_, "lime-pasta", pantry3_ + [c3row_(3, "lemon", 2, "pcs")]), ("smartSwap", ["have", "swap:lemon", "have"], 0, "Swap: limes → lemons"))
    c.eq("B-09 C3 titles are compared in lower case, and a missing optional line counts as a missing line",
         [m.recipe.id for m in suggestions(c3_, pantry3_, t)],
         ["fresh-pasta", "plain-pasta", "herb-pasta", "lemon-pasta", "lime-pasta", "garlic-pasta", "sour-pasta"])
    c.eq("B-09 C3 Almost Ready comes before Smart Swap",
         [m.recipe.id for m in suggestions(c3_, pantry3_ + [c3row_(3, "vinegar", 250, "ml")], t)],
         ["fresh-pasta", "plain-pasta", "herb-pasta", "garlic-pasta", "lemon-pasta", "lime-pasta", "sour-pasta"])

    # C4: the ties, the two optional lines, the headings of the tiers (computed by hand)
    c4_ = build_c4()
    rows4_ = [_item(1, "pasta", c4_, 500, "g", "pantry", D("2026-06-01")), _item(2, "salt", c4_, 500, "g", "pantry", D("2026-06-01"))]
    c.eq("B-09 C4 the same title in lower case and the same minutes: the id decides, whatever the authored order",
         [m.recipe.id for m in suggestions(c4_, rows4_, t)], ["alpha-pasta", "zeta-pasta", "topped-pasta"])
    c.eq("B-08 C4 two optional lines that are missing are both named",
         status_line(c4_, next(m for m in suggestions(c4_, rows4_, t) if m.recipe.id == "topped-pasta")), "Missing: basil (optional), chili (optional)")
    c.eq("B-27 C4 two names that differ only in a capital letter: the smaller id first; capital letters do not order",
         catalog_search(c4_, "a"), ["x2", "x3", "x1", "basil", "pasta", "salt"])
    c.eq("B-09 the headings of the three tabs, in tier order (the words of the mockup)", [tier_title(k_) for k_ in TIER_ORDER[:3]],
         ["Ready Now", "Almost Ready", "Smart Swap"])
    c.eq("B-09 a tab reads the heading and the number of recipes in brackets (mockup: Ready Now (2), Almost Ready (1), Smart Swap (1))",
         [tier_tab_text("readyNow", 2), tier_tab_text("almostReady", 1), tier_tab_text("smartSwap", 12)], ["Ready Now (2)", "Almost Ready (1)", "Smart Swap (12)"])
    c.raises("B-09 a recipe in no tier has no heading", lambda: tier_title(None), KeyError)
    # computed by hand: with only pasta every C4 recipe misses one required line (salt), so all three are Almost Ready and none can be cooked now
    c.eq("B-21 cook-next: Almost Ready is not offered", cook_next(suggestions(c4_, rows4_[:1], t)), None)
    # computed by hand: with pasta and salt all three C4 recipes are Ready Now (an optional line that is missing never changes the tier);
    # alpha-pasta comes first (nothing missing, 20 minutes and the same lower-case title as zeta-pasta, so the id decides; topped-pasta has two optional lines missing and 25 minutes)
    cn_both_ = cook_next(suggestions(c4_, rows4_, t))
    c.eq("B-21 cook-next: the first Ready Now recipe of the order", None if cn_both_ is None else cn_both_.recipe.id, "alpha-pasta")
    c.eq("B-21 cook-next: in an empty kitchen nothing can be cooked", cook_next(suggestions(c4_, [], t)), None)
    # computed by hand: K1 and K2 lack garlic, salt and pepper (and more), so every C1 recipe misses at least two required lines and has no tier
    c.eq("B-21 cook-next: a recipe in no tier is not offered, although the person has some of its lines (K1, K2)",
         [cook_next(suggestions(content, kit[k_], t)) for k_ in ("K1", "K2")], [None, None])
    # computed by hand: K6 has lentils and no chicken, and every other line of Lentil Soup, so the recipe is Smart Swap with the pair chicken breast -> lentils
    cn_k6_ = cook_next(suggestions(content, kit["K6"], t))
    c.eq("B-21 cook-next: Smart Swap can be cooked now (K6)",
         None if cn_k6_ is None else (cn_k6_.recipe.id, cook_next_line(content, cn_k6_)), ("lentil-soup", "Swap: chicken breast → lentils"))
    for q_, want_ in [("\r\negg\r\n", ["egg"]), ("egg\r", ["egg"]), ("\u00a0egg", []), ("\x0cegg", [])]:
        c.eq("B-27 only space, tab, line feed and carriage return are trimmed from a query: %r" % q_, catalog_search(content, q_), want_)
    c.eq("B-27 a custom row: the typed text is trimmed of the same four characters", [custom_item_name(content, "\r\nZzz\r\n"), custom_item_name(content, "\u00a0Zzz")],
         ["Zzz", "\u00a0Zzz"])
    c.eq("B-12 an inventory search trims the same four characters",
         [[r.id for r in search_items(kit["K1"], q_)] for q_ in ("\r\noil\r\n", "oil\r", "\u00a0oil")], [[kit["K1"][4].id], [kit["K1"][4].id], []])
    two_oils_ = [replace(owned(2, "olive-oil", 1, "L", "2026-05-01"), added=3), replace(owned(1, "olive-oil", 500, "ml", "2026-05-01"), added=9)]
    c.eq("B-27 you have: one expiry, the earlier addedAt decides the unit, although its id is larger", you_have_text(two_oils_, "olive-oil"), "You have 1.5 L")
    two_oils_ = [replace(owned(2, "olive-oil", 1, "L", "2026-05-01"), added=5), replace(owned(1, "olive-oil", 500, "ml", "2026-05-01"), added=5)]
    c.eq("B-27 you have: one expiry and addedAt, the smaller id decides the unit", you_have_text(two_oils_, "olive-oil"), "You have 1500 ml")

    # B-26 the event log: the closed list, the date text, the lines
    c.eq("B-26 the closed list has 21 event codes", len(EVENT_CODES), 21)
    c.eq("B-26 the closed list, in order", EVENT_CODE_NAMES,
         ["app.launch", "app.memory", "store.open.fail", "store.save.fail", "content.load.fail", "starter.apply", "cook.start", "cook.finish",
          "cook.discard", "timer.start", "timer.extend", "timer.finish", "alarm.auth", "alarm.schedule", "alarm.cancel", "digest.auth",
          "digest.schedule", "diag.received", "report.open", "report.mail", "state.invalid"])
    c.eq("B-26 event codes are unique", len(set(EVENT_CODE_NAMES)), len(EVENT_CODE_NAMES))
    c.eq("B-26 event codes are lowercase words joined by dots", all(re.fullmatch(r"[a-z]+(\.[a-z]+)+", n_) is not None for n_ in EVENT_CODE_NAMES), True)
    for epoch_, want_ in [(0, "1970-01-01T00:00:00Z"), (86399, "1970-01-01T23:59:59Z"), (951782400, "2000-02-29T00:00:00Z"),
                          (1709164800, "2024-02-29T00:00:00Z"), (1776504067, "2026-04-18T09:21:07Z"), (4107542399, "2100-02-28T23:59:59Z"),
                          (4107542400, "2100-03-01T00:00:00Z"), (253402300799, "9999-12-31T23:59:59Z"), (-1, "unknown"),
                          (253402300800, "unknown")]:
        c.eq("B-26 date text of %d" % epoch_, utc_text(epoch_), want_)
    c.eq("B-26 detail keeps letters, digits and . _ : = -", detail_text("NSCocoaErrorDomain:134030"), "NSCocoaErrorDomain:134030")
    c.eq("B-26 detail: a space and a line feed become one - each", detail_text("a b\nc"), "a-b-c")
    c.eq("B-26 detail: a letter with an accent is one scalar and becomes one -", detail_text("café"), "caf-")
    c.eq("B-26 detail: a bar cannot enter a line", detail_text("a|b"), "a-b")
    c.eq("B-26 detail: the characters next to the allowed ranges are not allowed", detail_text("/@[`{ ~+,;"), "-" * 10)
    c.eq("B-26 detail: a digit or a letter of another script is not allowed", detail_text("٣Ａ"), "--")
    c.eq("B-26 detail is cut at 64 scalars", len(detail_text("x" * 100)), 64)
    c.eq("B-26 an event line", event_line(1776504067, "alarm.schedule", "ok"), "2026-04-18T09:21:07Z alarm.schedule ok")
    c.eq("B-26 an event line without a detail has no space at its end", event_line(1776504067, "app.launch", ""), "2026-04-18T09:21:07Z app.launch")
    c.eq("B-26 an event line with a cleaned detail", event_line(1776504067, "cook.finish", "used=7"), "2026-04-18T09:21:07Z cook.finish used=7")
    c.eq("B-26 a code outside the list is not written", event_line(1776504067, "cook.explode", ""), None)
    c.eq("B-26 a date outside the range reads unknown", event_line(-1, "app.launch", ""), "unknown app.launch")
    c.eq("B-26 the log keeps its newest lines", log_keep(["a", "b", "c", "d", "e"], 3), ["c", "d", "e"])
    c.eq("B-26 a short log is kept whole", log_keep(["a", "b"], 3), ["a", "b"])
    c.eq("B-26 the log of the phone keeps 200 lines", (len(log_keep(["l%d" % k for k in range(250)])), log_keep(["l%d" % k for k in range(250)])[0]), (200, "l50"))

    # B-25 the problem report: the facts, the limits, the attachment
    c.eq("B-25 a fact: control characters become spaces, the ends are trimmed", fact_text("  iPhone\t16 \n"), "iPhone 16")
    c.eq("B-25 an empty fact reads unknown", [fact_text(""), fact_text(None), fact_text("   ")], ["unknown"] * 3)
    c.eq("B-25 a fact is cut at 60 scalars", len(fact_text("x" * 100)), 60)
    c.eq("B-25 the note: CRLF is one line end, the ends are trimmed", note_text("  hello\r\nworld \r\n"), "hello\nworld")
    c.eq("B-25 a fact: a scalar below U+0020 and U+007F are spaces, U+0080 and above are kept",
         [fact_text("a\x1fb"), fact_text("a\x7fb"), fact_text("a\x80b"), fact_text("a b")], ["a b", "a b", "a\x80b", "a b"])
    c.eq("B-25 the note: a lone CR is a line end", note_text("a\rb"), "a\nb")
    c.eq("B-25 a fact: only spaces are trimmed, not other white space and not letters",
         [fact_text(" x "), fact_text(" x"), fact_text("ZxZ"), fact_text(" Z "), fact_text("Z")], [" x ", " x", "ZxZ", "Z", "Z"])
    c.eq("B-25 the note: only space, tab, line feed and carriage return are trimmed, not other white space and not letters",
         [note_text(" n "), note_text("\x0cn\x0c"), note_text("ZnZ"), note_text(" \tZ\n")], [" n ", "\x0cn\x0c", "ZnZ", "Z"])
    c.eq("B-25 the closed list of channels", list(REPORT_CHANNELS), ["appstore", "testflight", "development"])
    c.eq("B-25 an empty note reads none", [note_text(""), note_text(None), note_text("\r"), note_text(" \t\n ")], ["none"] * 4)
    c.eq("B-25 the note is cut at 500 scalars", len(note_text("y" * 600)), 500)
    for sizes_, limit_, want_ in [([], 100, ("none", 0, 0)), ([100], 100, ("included", 1, 100)), ([101], 100, ("too-large", 0, 0)),
                                  ([60, 40, 30], 100, ("included", 2, 100)), ([60, 50, 10], 100, ("included", 1, 60)),
                                  ([0], 0, ("included", 1, 0)), ([200000, 62144, 1], REPORT_ATTACHMENT_MAX_BYTES, ("included", 2, 262144))]:
        c.eq("B-25 attachment %r within %d" % (sizes_, limit_), attachment_plan(sizes_, limit_), want_)
    c.eq("B-25 the limit is 256 KiB", REPORT_ATTACHMENT_MAX_BYTES, 256 * 1024)
    c.eq("B-25 the full example report", build_report(REPORT_EXAMPLE), "\n".join([
        "FOODSAFE-REPORT 1", "App: 1.0.0 (57)", "Channel: testflight", "Device: iPhone16,2", "System: iOS 26.1 (23B85)", "Calendar: gregorian",
        "Time zone: UTC+01:00", "Notifications: authorized", "Alarms: denied", "Reminder: on 18:00", "Text size: large", "Reduce Motion: off",
        "Low Power Mode: on", "Storage free: 812 MB", "Items: 23", "Diagnostics: included (2 files, 27432 bytes)", "Events: 3",
        "2026-04-18T09:21:07Z app.launch", "2026-04-18T09:21:09Z alarm.auth denied", "2026-04-18T09:22:31Z timer.finish 2",
        "Note: The timer did not ring."]))
    c.eq("B-25 the empty record: every fact reads unknown", build_report({}), "\n".join([
        "FOODSAFE-REPORT 1", "App: unknown (unknown)", "Channel: unknown", "Device: unknown", "System: iOS unknown (unknown)", "Calendar: unknown",
        "Time zone: unknown", "Notifications: unknown", "Alarms: unknown", "Reminder: off", "Text size: unknown", "Reduce Motion: unknown",
        "Low Power Mode: unknown", "Storage free: unknown", "Items: unknown", "Diagnostics: none", "Events: 0", "Note: none"]))
    many_ = ["2026-04-18T09:%02d:00Z app.launch" % k for k in range(55)]
    text_ = build_report(dict(REPORT_EXAMPLE, eventLines=many_)).split("\n")
    c.eq("B-25 55 event lines: the newest 40 are carried and the head says so", (text_[16], text_[17], text_[56], len(text_)),
         ("Events: 40 of 55", "2026-04-18T09:15:00Z app.launch", "2026-04-18T09:54:00Z app.launch", 58))
    c.eq("B-25 diagnostics that do not fit say so", build_report(dict(REPORT_EXAMPLE, diagnosticSizes=[300000, 10])).split("\n")[15],
         "Diagnostics: too large (300000 bytes)")
    c.eq("B-25 one file reads file, not files", build_report(dict(REPORT_EXAMPLE, diagnosticSizes=[5])).split("\n")[15], "Diagnostics: included (1 file, 5 bytes)")
    for extra_, line_, want_ in [({"tzOffsetMinutes": -210}, 6, "Time zone: UTC-03:30"), ({"tzOffsetMinutes": 345}, 6, "Time zone: UTC+05:45"),
                                 ({"tzOffsetMinutes": 0}, 6, "Time zone: UTC+00:00"), ({"tzOffsetMinutes": 841}, 6, "Time zone: unknown"),
                                 ({"reminderMinute": 0}, 9, "Reminder: on 00:00"), ({"reminderMinute": 1439}, 9, "Reminder: on 23:59"),
                                 ({"reminderMinute": 1440}, 9, "Reminder: unknown"), ({"reminderMinute": None}, 9, "Reminder: off"),
                                 ({"channel": "beta"}, 2, "Channel: unknown"), ({"notifications": "provisional"}, 7, "Notifications: unknown"),
                                 ({"items": True}, 14, "Items: unknown"), ({"items": -1}, 14, "Items: unknown"), ({"freeMB": 1.5}, 13, "Storage free: unknown"),
                                 ({"reduceMotion": True}, 11, "Reduce Motion: on"), ({"tzOffsetMinutes": -720}, 6, "Time zone: UTC-12:00"),
                                 ({"tzOffsetMinutes": -721}, 6, "Time zone: unknown"), ({"tzOffsetMinutes": 840}, 6, "Time zone: UTC+14:00"),
                                 ({"tzOffsetMinutes": -1}, 6, "Time zone: UTC-00:01"), ({"tzOffsetMinutes": 59}, 6, "Time zone: UTC+00:59"),
                                 ({"reminderMinute": -1}, 9, "Reminder: unknown"), ({"freeMB": 0}, 13, "Storage free: 0 MB"),
                                 ({"freeMB": -1}, 13, "Storage free: unknown"), ({"items": 0}, 14, "Items: 0")]:
        c.eq("B-25 %r" % extra_, build_report(dict(REPORT_EXAMPLE, **extra_)).split("\n")[line_], want_)
    return c.n
# ============================================================================= EMISSION (golden files)
def _iso(d: date) -> str:
    return d.isoformat()


def item_json(r: Item) -> dict:
    out = {"id": r.id, "ingredientId": r.ingredient, "quantity": dec(r.qty), "startingQuantity": dec(r.start), "unit": r.unit,
           "zone": r.zone, "expiryDate": _iso(r.expiry), "expiryIsEstimate": r.estimate, "notes": "",
           "addedAt": "2026-04-10T%02d:%02d:00Z" % (8 + r.added // 60, r.added % 60)}  # r.added minutes after 08:00, so no minute is above 59
    if r.ingredient is None:
        out["customName"] = r.name
    return out


C1_REASONS = ["Both are a main protein in this fixture.", "Both cook in the same pot."]


def content_json(c: Content, reasons: Optional[Dict[str, List[str]]] = None) -> dict:
    return {
        "catalog": [{"id": i.id, "name": i.name, "category": i.category, "defaultUnit": i.unit, "defaultZone": i.zone,
                     "typicalShelfDays": i.shelf, "artId": "ingredient.%s" % i.id, "clusterId": i.cluster,
                     "defaultQuantity": dec(i.qty), "starter": i.starter, "aliases": list(i.aliases)} for i in c.ings.values()],
        "recipes": [{"id": r.id, "title": r.title, "heroArtId": "recipe.%s" % r.id, "totalMinutes": r.minutes, "baseServings": r.base,
                     "ingredients": [{"ingredientId": ln.ing, "amount": dec(ln.amount), "unit": ln.unit, "isOptional": ln.optional} for ln in r.lines],
                     "steps": [dict({"title": s.title, "instruction": s.instruction, "pictureId": s.picture, "ingredientIds": list(s.ings)},
                                    **({"timerSeconds": s.timer} if s.timer else {})) for s in r.steps]} for r in c.recipes],
        "swapClusters": [{"id": k, "memberIds": v, "reasons": (reasons or {}).get(k, C1_REASONS)} for k, v in c.clusters.items()],
        "swapFactors": [{"fromId": a, "fromUnit": u, "toId": b, "toUnit": tu, "toAmountPerFromUnit": dec(p)} for (a, u, b), (p, tu) in c.factors.items()],
    }


C2_REASONS = {"acid": ["Both add sourness in this fixture.", "Both are used in small amounts."],
              "milk": ["Both are a pourable drink in this fixture.", "Both go into the same dishes."],
              "garlic": ["Both give a garlic taste in this fixture.", "Both are used in small amounts."]}


def build_c2(with_factors: bool = True) -> Content:
    """C2: a second mini content for the swap cases that C1 cannot show. C1 has one cluster whose members share a UnitKind,
    so no SwapFactor of B-10 is ever used with C1. C2 has clusters that differ in kind (pieces and millilitres, cloves and grams)
    and one that does not (litres and millilitres). Test content only, never shipped; the factors are fixture numbers and make
    no cooking claim. build_c2(False) is the same content without any factor (the case invariant I-10 forbids)."""
    ings = [
        I("lemon", "Lemons", "fruits", "pcs", "fridge", 21, 4, False, "acid"),
        I("lime", "Limes", "fruits", "pcs", "fridge", 21, 4, False, "acid"),
        I("vinegar", "White Vinegar", "others", "ml", "pantry", 365, 500, False, "acid"),
        I("milk", "Milk", "dairy", "L", "fridge", 7, 1, True, "milk"),
        I("oat-drink", "Oat Drink", "others", "ml", "pantry", 180, 1000, False, "milk"),
        I("garlic", "Garlic", "vegetables", "pcs", "pantry", 30, 2, True, "garlic"),
        I("garlic-powder", "Garlic Powder", "others", "g", "pantry", 730, 50, False, "garlic"),
        I("pasta", "Pasta", "grains", "g", "pantry", 365, 500, True),
        I("salt", "Salt", "others", "g", "pantry", 730, 500, True),
    ]
    recipes = [Recipe("lemon-pasta", "Lemon Pasta", 20, 2, (L("pasta", 200, "g"), L("lemon", 2, "pcs"), L("salt", 1, "g")), (
        S("Cook the pasta", "Boil the pasta in salted water until tender.", "technique.boil", 600, ("pasta", "salt")),
        S("Add the lemon", "Squeeze the lemon over the pasta and serve.", "technique.season", None, ("lemon",))))]
    clusters = {"acid": ["lemon", "lime", "vinegar"], "milk": ["milk", "oat-drink"], "garlic": ["garlic", "garlic-powder"]}
    factors = {("lemon", "pcs", "vinegar"): (F(15), "ml"), ("lime", "pcs", "vinegar"): (F(10), "ml"),
               ("garlic", "cloves", "garlic-powder"): (F(1, 2), "g")} if with_factors else {}
    return Content({i.id: i for i in ings}, recipes, clusters, factors)


def build_c3(with_factors: bool = True) -> Content:
    """C3: C2 with six more recipes, for the cases of B-08 and B-09 that need several recipes at once: the order of the list (a
    title that begins with a small letter, an optional line that is missing, Almost Ready next to Smart Swap), two lines that end on
    the same rescued ingredient, and a cluster whose first member cannot be offered. The `acid` cluster is written with the vinegar
    first. Test content only, never shipped; the factors are fixture numbers and make no cooking claim. build_c3(False) is the same
    content without any factor (the case that invariant I-10 forbids)."""
    base = build_c2(with_factors)
    one_step = (S("Cook the pasta", "Boil the pasta in salted water until tender.", "technique.boil", 600, ("pasta", "salt")),)
    recipes = list(base.recipes) + [
        Recipe("lime-pasta", "Lime Pasta", 20, 2, (L("pasta", 200, "g"), L("lime", 2, "pcs"), L("salt", 1, "g")), one_step),
        Recipe("sour-pasta", "Sour Pasta", 20, 2, (L("pasta", 200, "g"), L("lemon", 1, "pcs"), L("lime", 1, "pcs"), L("salt", 1, "g")), one_step),
        Recipe("plain-pasta", "Plain Pasta", 20, 2, (L("pasta", 200, "g"), L("salt", 1, "g")), one_step),
        Recipe("fresh-pasta", "fresh Pasta", 20, 2, (L("pasta", 200, "g"), L("salt", 1, "g")), one_step),
        Recipe("herb-pasta", "Herb Pasta", 10, 2, (L("pasta", 200, "g"), L("salt", 1, "g"), L("garlic", 2, "cloves", True)), one_step),
        Recipe("garlic-pasta", "Wild Garlic Pasta", 20, 2, (L("pasta", 200, "g"), L("salt", 1, "g"), L("garlic", 2, "cloves")), one_step),
    ]
    clusters = dict(base.clusters)
    clusters["acid"] = ["vinegar", "lemon", "lime"]
    return Content(dict(base.ings), recipes, clusters, dict(base.factors))


def build_c4() -> Content:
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
    content = build_c1()
    kit = build_kitchens(content)
    t = TODAY
    V: Dict[str, list] = {}

    def add(rule, name, inp, expected):
        V.setdefault(rule, []).append({"name": name, "input": inp, "expected": expected})

    for exp in ["2026-04-20", "2026-04-18", "2026-04-17", "2026-05-18", "2027-04-18", "2026-12-31"]:
        add("B-01", "daysLeft " + exp, {"today": _iso(t), "expiry": exp}, days_left(date.fromisoformat(exp), t))
    for d_ in [-2, -1, 0, 1, 2, 3, 4, 5]:
        add("B-02", "policy %d" % d_, {"daysLeft": d_}, {"expiringSoonCard": in_expiring_card(d_), "alert": in_alert(d_), "badge": badge(d_)})
    for d_ in [-3, -1, 0, 1, 2, 59, 60, 179, 180, 364, 365, 729, 730, 1000]:
        add("B-03", "expiry line %d" % d_, {"kind": "expLine", "daysLeft": d_, "estimate": False}, expiry_text(d_))
    for d_ in [2, 180, 365, 0, -1]:
        add("B-03", "estimated line %d" % d_, {"kind": "expLine", "daysLeft": d_, "estimate": True}, expiry_text(d_, True))
    for d_ in [-2, -1, 0, 1, 2]:
        for est in (False, True):
            add("B-03", "expires-in line %d %s" % (d_, est), {"kind": "expiresIn", "daysLeft": d_, "estimate": est}, expires_in_text(d_, est))
    for amount, unit, base, servings in [("300", "g", 3, 4), ("400", "g", 3, 4), ("30", "ml", 3, 4), ("2", "cloves", 3, 4), ("10", "g", 3, 4),
                                          ("1", "g", 3, 4), ("2", "g", 3, 4), ("400", "g", 3, 2), ("10", "g", 3, 2), ("1", "g", 3, 2),
                                          ("2", "g", 3, 2), ("2", "cloves", 3, 2), ("1", "L", 1, 1), ("0.97", "L", 1, 1), ("2.25", "pcs", 1, 1),
                                          ("2.75", "pcs", 1, 1), ("9.95", "g", 1, 1), ("9.94", "g", 1, 1), ("10.5", "g", 1, 1), ("0.05", "g", 1, 1),
                                          ("9.95", "ml", 1, 1), ("9.94", "ml", 1, 1), ("10.4", "ml", 1, 1), ("10.5", "ml", 1, 1), ("0.05", "ml", 1, 1),
                                          ("0.995", "L", 1, 1), ("0.994", "L", 1, 1), ("1.005", "L", 1, 1), ("1.25", "pcs", 1, 1), ("1.24", "pcs", 1, 1),
                                          ("0.25", "cloves", 1, 1), ("0.2", "cloves", 1, 1),
                                          ("2", "cloves", 2, 1), ("1", "cloves", 1, 1), ("3", "cloves", 3, 1), ("3", "cloves", 2, 1), ("1", "cloves", 4, 1), ("1", "cloves", 6, 1),
                                          ("3.25", "g", 3, 3)]:  # the last: 3.25 x 3 / 3 is exactly 3.25, a tie that goes up to 3.3 g; dividing first or rounding half to even would give 3.2 g
        add("B-05", "scaled %s %s base %d servings %d" % (amount, unit, base, servings),
            {"kind": "text", "amount": amount, "unit": unit, "baseServings": base, "servings": servings},
            amount_text(scaled(F(amount), servings, base), unit))
        add("B-05", "written value of scaled %s %s base %d servings %d" % (amount, unit, base, servings),
            {"kind": "displayed", "amount": amount, "unit": unit, "baseServings": base, "servings": servings},
            dec(displayed(scaled(F(amount), servings, base), unit)))
    kinds = ["g", "ml", "L", "pcs", "cloves"]
    for a in kinds:
        for b in kinds:
            add("B-06", "comparable %s %s" % (a, b), {"kind": "comparable", "a": a, "b": b}, comparable(a, b))
    for q_, a, b in [("7", "g", "g"), ("3", "pcs", "pcs"), ("2", "cloves", "cloves"), ("5", "ml", "ml"), ("0.5", "L", "L"), ("1", "L", "ml"),
                     ("0.25", "L", "ml"), ("250", "ml", "L"), ("1500", "ml", "L"), ("1", "ml", "L"), ("2.5", "L", "ml")]:
        add("B-06", "convert %s %s to %s" % (q_, a, b), {"kind": "convert", "quantity": q_, "from": a, "to": b}, dec(convert(F(q_), a, b)))
    # B-07: availability against kitchens
    for kname, ing, amount, unit in [("K7", "tomato", "400", "g"), ("K7", "tomato", "450", "g"), ("K7", "tomato", "450.01", "g"),
                                      ("K7", "garlic", "2", "cloves"), ("K7", "olive-oil", "30", "ml"), ("K7", "olive-oil", "1001", "ml"),
                                      ("K7", "chicken", "100", "g"), ("K6", "chicken", "200", "g"), ("K6", "lentil", "200", "g")]:
        add("B-07", "%s %s %s %s" % (kname, ing, amount, unit), {"kind": "kitchen", "kitchen": kname, "today": _iso(t), "ingredientId": ing, "amount": amount, "unit": unit},
            available(ing, F(amount), unit, kit[kname], t))
    # B-08 / B-09 / status lines: every recipe against K5, K6, K7, K8, K2, K1 and an empty kitchen
    for kname in ["K1", "K2", "K5", "K6", "K7", "K8", "EMPTY"]:
        items = kit.get(kname, [])
        for m in suggestions(content, items, t):
            add("B-08", "%s %s" % (kname, m.recipe.id), {"kind": "kitchen", "kitchen": kname, "today": _iso(t), "recipeId": m.recipe.id, "servings": m.servings},
                {"tier": m.tier, "lines": [s if sub is None else "swap:%s" % sub for s, sub in m.status], "rescueCount": len(m.rescue),
                 "statusLine": status_line(content, m)})
        add("B-09", "%s order" % kname, {"kind": "kitchen", "kitchen": kname, "today": _iso(t)}, [m.recipe.id for m in suggestions(content, items, t)])
        o = suggestions(content, items, t)
        cn = cook_next(o)
        add("B-21", "%s cook-next" % kname, {"kind": "cookNext", "kitchen": kname, "today": _iso(t)},
            None if cn is None else {"recipeId": cn.recipe.id, "line": cook_next_line(content, cn)})
    for q_, s_ in [(500, 500), (250, 500), (251, 500), (100, 500), (101, 500), (0.4, 1), (200, 500), (20, 125), (50, 300), (2, 6), (100, 400)]:
        add("B-11", "stock %s of %s" % (q_, s_), {"quantity": str(q_), "startingQuantity": str(s_)}, stock_state(F(str(q_)), F(str(s_))))
    for kname in ["K1", "K2", "K3"]:
        add("B-12", "%s order" % kname, {"kind": "order", "kitchen": kname, "today": _iso(t)}, [r.id for r in sort_items(kit[kname], t)])
    for kname in ["K1", "K2"]:
        h = home_model(kit[kname], t)
        add("B-21", "%s counts" % kname, {"kind": "counts", "kitchen": kname, "today": _iso(t)},
            {"alertCount": h.alert_count, "alertRows": h.alert_rows, "expiringSoon": h.expiring, "lowStock": h.low, "almostEmpty": h.almost})
    rescue_rows = [replace(r, expiry=t + timedelta(days=1)) if r.ingredient in ("pasta", "tomato", "garlic") else r for r in kit["K5"]]
    one_row = [replace(r, expiry=t + timedelta(days=1)) if r.ingredient == "tomato" else r for r in kit["K5"]]
    cn_one = cook_next(suggestions(content, one_row, t))
    add("B-21", "cook-next with one rescued ingredient", {"kind": "cookNextRows", "today": _iso(t), "rows": [item_json(x) for x in one_row]},
        {"recipeId": cn_one.recipe.id, "line": cook_next_line(content, cn_one)})
    two_rows = [replace(r, expiry=t + timedelta(days=1)) if r.ingredient in ("pasta", "tomato") else r for r in kit["K5"]]
    cn_two = cook_next(suggestions(content, two_rows, t))
    add("B-21", "cook-next with two rescued ingredients", {"kind": "cookNextRows", "today": _iso(t), "rows": [item_json(x) for x in two_rows]},
        {"recipeId": cn_two.recipe.id, "line": cook_next_line(content, cn_two)})
    cn_rows = cook_next(suggestions(content, rescue_rows, t))
    add("B-21", "cook-next with three rescued ingredients", {"kind": "cookNextRows", "today": _iso(t), "rows": [item_json(x) for x in rescue_rows]},
        {"recipeId": cn_rows.recipe.id, "line": cook_next_line(content, cn_rows)})
    for text, zone in [("oil", None), ("OIL", "pantry"), (" oil ", None), ("e", "fridge"), ("zzz", None), ("", "freezer"), ("   ", None),
                       ("\r\noil\r\n", None), ("oil\r", "pantry"), ("\u00a0oil", None)]:
        add("B-12", "search %r %r" % (text, zone), {"kind": "search", "kitchen": "K1", "text": text, "zone": zone}, [r.id for r in search_items(kit["K1"], text, zone)])
    # B-12 with inline rows: the whole order (days left, the name without regard to capital letters, addedAt, id)
    def crow(n, name, expiry, added, qty=1, unit="pcs", zone="pantry"):
        return Item("00000000-0000-4000-8000-%012d" % n, None, name, F(qty), F(qty), unit, zone, date.fromisoformat(expiry), added)
    for label, rows_ in [
            ("names are ordered without regard to capital letters", [crow(31, "cherries", "2026-05-01", 1), crow(32, "Banana", "2026-05-01", 2), crow(33, "apple", "2026-05-01", 3)]),
            ("the same name and day: the earlier addedAt first, even with the larger id", [crow(40, "Eggs", "2026-05-01", 9), crow(41, "eggs", "2026-05-01", 5)]),
            ("the same name, day and addedAt: the smaller id first", [crow(51, "eggs", "2026-05-01", 7), crow(50, "eggs", "2026-05-01", 7)]),
            ("fewer days left first, whatever the name", [crow(61, "Apple", "2026-04-18", 1), crow(62, "Zucchini", "2026-04-17", 2), crow(63, "banana", "2026-04-18", 3)])]:
        add("B-12", "orderRows: " + label, {"kind": "orderRows", "today": _iso(t), "rows": [item_json(x) for x in rows_]}, [r.id for r in sort_items(rows_, t)])
    # B-07 with inline rows (the table of BUSINESS-RULES.md: line tomatoes 400 g, base 3 servings)
    def trow(n, q, u, exp="2026-04-25"):
        return _item(60 + n, "tomato", content, q, u, "fridge", date.fromisoformat(exp))
    custom_tomatoes = Item("00000000-0000-4000-8000-000000000098", None, "Tomatoes", F(500), F(500), "g", "fridge", date(2026, 4, 25), 98)
    for label, rows_, servings in [("450 g, 3 servings", [trow(1, 450, "g")], 3), ("450 g, 4 servings", [trow(1, 450, "g")], 4),
                                   ("533 g, 4 servings", [trow(1, 533, "g")], 4), ("two rows 200 g + 250 g", [trow(1, 200, "g"), trow(2, 250, "g")], 3),
                                   ("450 g expired yesterday", [trow(1, 450, "g", "2026-04-17")], 3), ("2 pcs against grams", [trow(1, 2, "pcs")], 3),
                                   ("no row", [], 3), ("expires today still counts", [trow(1, 450, "g", "2026-04-18")], 3),
                                   ("100 g and 2 pcs: one row in another kind makes the line present", [trow(1, 100, "g"), trow(2, 2, "pcs")], 3),
                                   ("a custom row named Tomatoes never matches", [custom_tomatoes], 3)]:
        add("B-07", "inline " + label, {"kind": "rows", "today": _iso(t), "line": {"ingredientId": "tomato", "amount": "400", "unit": "g"}, "baseServings": 3,
                                        "servings": servings, "rows": [item_json(x) for x in rows_]},
            available("tomato", scaled(F(400), servings, 3), "g", rows_, t))
    # B-07 with inline rows, the amount that is written is the amount that is needed, in every unit
    for label, ing_, amount_, unit_, qty_, qunit_ in [
            ("cloves against cloves: 3 are enough for 2", "garlic", "2", "cloves", "3", "cloves"),
            ("cloves against cloves: 1 is short of 2", "garlic", "2", "cloves", "1", "cloves"),
            ("pieces against pieces: 1 is enough for 1", "egg", "1", "pcs", "1", "pcs"),
            ("10.4 g is written 10 g: 10 g are enough", "tomato", "10.4", "g", "10", "g"),
            ("10.5 g is written 11 g: 10 g are short", "tomato", "10.5", "g", "10", "g"),
            ("9.5 g is written 9.5 g: 9.5 g are enough", "tomato", "9.5", "g", "9.5", "g"),
            ("9.96 g is written 10 g: 10 g are enough", "tomato", "9.96", "g", "10", "g"),
            ("1.2 pieces are written 1: 1 is enough", "egg", "1.2", "pcs", "1", "pcs"),
            ("10.4 ml is written 10 ml: 10 ml are enough", "olive-oil", "10.4", "ml", "10", "ml"),
            ("10.5 ml is written 11 ml: 10 ml are short", "olive-oil", "10.5", "ml", "10", "ml"),
            ("9.94 ml is written 9.9 ml: 9.9 ml are enough", "olive-oil", "9.94", "ml", "9.9", "ml"),
            ("9.94 ml is written 9.9 ml: 9.8 ml are short", "olive-oil", "9.94", "ml", "9.8", "ml"),
            ("0.995 L is written 1 L: 1 L is enough", "olive-oil", "0.995", "L", "1", "L"),
            ("0.995 L is written 1 L: 0.99 L are short", "olive-oil", "0.995", "L", "0.99", "L"),
            ("0.994 L is written 0.99 L: 0.99 L are enough", "olive-oil", "0.994", "L", "0.99", "L")]:
        rows_ = [_item(1, ing_, content, qty_, qunit_, content.ings[ing_].zone, date(2026, 5, 1))]
        add("B-07", "inline " + label, {"kind": "rows", "today": _iso(t), "line": {"ingredientId": ing_, "amount": amount_, "unit": unit_}, "baseServings": 1,
                                        "servings": 1, "rows": [item_json(x) for x in rows_]},
            available(ing_, scaled(F(amount_), 1, 1), unit_, rows_, t))
    # B-16 cook-and-deduct
    pasta = next(r for r in content.recipes if r.id == "tomato-pasta")

    def b16(name, recipe, servings, rows_, presence_on=None, swaps=None, cont=None, cont_json=None):
        use = cont or content
        by_line = {}
        for orig, sub in (swaps or []):
            by_line[next(i for i, ln in enumerate(recipe.lines) if ln.ing == orig)] = sub
        props = propose_deductions(use, recipe, servings, by_line, rows_, t)
        presence = [p.row for p in props if p.kind == "presence"] if presence_on else []
        after, events = apply_deductions(rows_, props, presence, t)
        inp = {"today": _iso(t), "baseServings": recipe.base, "servings": servings,
               "lines": [{"ingredientId": ln.ing, "amount": dec(ln.amount), "unit": ln.unit, "isOptional": ln.optional} for ln in recipe.lines],
               "rows": [item_json(x) for x in rows_], "presenceOn": presence}
        if swaps:
            inp["swaps"] = [{"ingredientId": o, "substituteId": s_} for o, s_ in swaps]
        if cont_json is not None:
            inp["content"] = cont_json
        add("B-16", name, inp,
            {"proposals": [{"line": p.line, "kind": p.kind, "amount": dec(p.amount) if p.kind == "amount" else None, "unit": p.unit,
                            "youHave": stock_line(p, rows_, t)} for p in props],
             "after": sorted([{"id": r.id, "quantity": dec(r.qty), "startingQuantity": dec(r.start), "unit": r.unit} for r in after], key=lambda x: x["id"]),
             "events": [{"outcome": e.outcome, "source": e.source, "ingredientId": e.ingredient, "quantity": dec(e.qty), "unit": e.unit,
                         "daysLeftAtEvent": e.days_left} for e in events]})
    b16("K7 tomato pasta x3", pasta, 3, kit["K7"])
    b16("K7 garlic used up", pasta, 3, kit["K7"], presence_on=True)
    b16("tomatoes 300 g in stock", pasta, 3, [replace(r, qty=F(300), start=F(300)) if r.ingredient == "tomato" else r for r in kit["K7"]])
    one_line = replace(pasta, lines=(L("tomato", 300, "g"),))
    b16("two tomato rows", one_line, 3, [_item(11, "tomato", content, 200, "g", "fridge", date(2026, 4, 20)), _item(12, "tomato", content, 250, "g", "fridge", date(2026, 4, 25))])
    b16("earliest expiry first", one_line, 3, [_item(12, "tomato", content, 200, "g", "fridge", date(2026, 4, 20)), _item(11, "tomato", content, 250, "g", "fridge", date(2026, 4, 25))])
    b16("expired row is never reduced", pasta, 3, [_item(1, "tomato", content, 450, "g", "fridge", date(2026, 4, 17))])
    four = replace(pasta, lines=(L("tomato", 400, "g"),))
    b16("four servings of a three-serving recipe: 533 g is proposed, not 533.33 g", four, 4, [_item(1, "tomato", content, 600, "g", "fridge", date(2026, 5, 20))])
    tie_x = replace(_item(22, "tomato", content, 200, "g", "fridge", date(2026, 4, 20)), added=3)
    tie_y = replace(_item(21, "tomato", content, 250, "g", "fridge", date(2026, 4, 20)), added=9)
    b16("rows with the same expiry: the earlier addedAt first, even with the larger id", one_line, 3, [tie_y, tie_x])
    garlic_a = _item(4, "garlic", content, 1, "pcs", "pantry", date(2026, 5, 18))
    garlic_b = _item(14, "garlic", content, 1, "pcs", "pantry", date(2026, 5, 8))
    garlic_x = _item(3, "garlic", content, 3, "pcs", "pantry", date(2026, 4, 17))
    b16("presence: the row that expires first is offered, and an expired row is not in the line",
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
    # C2 and the swap cases: C1 has no SwapFactor, so the cross-kind branch of B-10 is shown only by these cases
    c2, c2n = build_c2(), build_c2(False)
    c2j, c2nj = content_json(c2, C2_REASONS), content_json(c2n, C2_REASONS)
    lemon_pasta = c2.recipes[0]

    def c2row(n, ing, qty, unit, expiry="2026-06-01", cont=c2):
        return _item(n, ing, cont, qty, unit, cont.ings[ing].zone, date.fromisoformat(expiry))
    base_rows = [c2row(1, "pasta", 500, "g"), c2row(2, "salt", 500, "g")]
    for label, cj, cc, frm, unit, amount, sub in [
            ("lemon to lime keeps the unit", c2j, c2, "lemon", "pcs", "2", "lime"),
            ("lemon to vinegar uses the factor", c2j, c2, "lemon", "pcs", "2", "vinegar"),
            ("half a lemon to vinegar", c2j, c2, "lemon", "pcs", "0.5", "vinegar"),
            ("lime to vinegar uses its own factor", c2j, c2, "lime", "pcs", "2", "vinegar"),
            ("litres to a millilitre substitute keep the litre", c2j, c2, "milk", "L", "0.5", "oat-drink"),
            ("cloves to garlic powder", c2j, c2, "garlic", "cloves", "3", "garlic-powder"),
            ("the amount is not rounded", c2j, c2, "lemon", "pcs", "2.67", "vinegar"),
            ("no factor gives no amount", c2nj, c2n, "lemon", "pcs", "2", "vinegar")]:
        got = substitute_amount(cc, frm, unit, F(amount), sub)
        add("B-10", label, {"content": cj, "fromIngredientId": frm, "fromUnit": unit, "amount": amount, "substituteId": sub},
            None if got is None else {"amount": dec(got[0]), "unit": got[1]})
    for label, cj, cc, rows_, servings in [
            ("lemon in stock", c2j, c2, base_rows + [c2row(3, "lemon", 2, "pcs")], 2),
            ("vinegar 250 ml replaces the lemon", c2j, c2, base_rows + [c2row(3, "vinegar", 250, "ml")], 2),
            ("vinegar 30 ml is exactly enough", c2j, c2, base_rows + [c2row(3, "vinegar", 30, "ml")], 2),
            ("vinegar 29 ml is not enough", c2j, c2, base_rows + [c2row(3, "vinegar", 29, "ml")], 2),
            ("three servings need 45 ml: 44 ml is not enough", c2j, c2, base_rows + [c2row(3, "vinegar", 44, "ml")], 3),
            ("three servings need 45 ml: 45 ml is enough", c2j, c2, base_rows + [c2row(3, "vinegar", 45, "ml")], 3),
            ("the lime comes before the vinegar", c2j, c2, base_rows + [c2row(3, "lime", 2, "pcs"), c2row(4, "vinegar", 250, "ml")], 2),
            ("without a factor the vinegar is not offered", c2nj, c2n, base_rows + [c2row(3, "vinegar", 250, "ml", cont=c2n)], 2),
            ("the use-first vinegar counts as rescued", c2j, c2, base_rows + [c2row(3, "vinegar", 250, "ml", "2026-04-19")], 2)]:
        m = match_recipe(cc, lemon_pasta, servings, rows_, t)
        add("B-08", "inline " + label, {"kind": "inline", "content": cj, "rows": [item_json(x) for x in rows_], "today": _iso(t),
                                          "recipeId": "lemon-pasta", "servings": servings},
            {"tier": m.tier, "lines": [st if sub is None else "swap:%s" % sub for st, sub in m.status], "rescueCount": len(m.rescue),
             "statusLine": status_line(cc, m)})
    # C3: the cases that need several recipes at once (the order of the list, a rescued ingredient shared by two lines)
    c3, c3n = build_c3(), build_c3(False)
    c3j, c3nj = content_json(c3, C2_REASONS), content_json(c3n, C2_REASONS)

    def c3row(n, ing, qty, unit, expiry="2026-06-01"):
        return _item(n, ing, c3, qty, unit, c3.ings[ing].zone, date.fromisoformat(expiry))
    pantry3 = [c3row(1, "pasta", 500, "g"), c3row(2, "salt", 500, "g")]
    for label, cj, cc, rid, rows_ in [
            ("two lines swapped to one vinegar that is use-first: it is rescued once", c3j, c3, "sour-pasta", pantry3 + [c3row(3, "vinegar", 250, "ml", "2026-04-19")]),
            ("an expired row does not make the pasta use-first, the fresh row has the line", c3j, c3, "plain-pasta",
             [c3row(1, "pasta", 500, "g", "2026-04-17"), c3row(4, "pasta", 500, "g")] + pantry3[1:]),
            ("the first member cannot be offered, the second can", c3nj, c3n, "lime-pasta", pantry3 + [c3row(3, "lemon", 2, "pcs")]),
            ("an ingredient that expires today is use-first", c3j, c3, "plain-pasta", [c3row(1, "pasta", 500, "g", "2026-04-18"), pantry3[1]]),
            ("an ingredient with 2 days left is use-first", c3j, c3, "plain-pasta", [c3row(1, "pasta", 500, "g", "2026-04-20"), pantry3[1]]),
            ("an ingredient with 3 days left is not use-first", c3j, c3, "plain-pasta", [c3row(1, "pasta", 500, "g", "2026-04-21"), pantry3[1]])]:
        m = match_recipe(cc, next(r for r in cc.recipes if r.id == rid), 2, rows_, t)
        add("B-08", "inline " + label, {"kind": "inline", "content": cj, "rows": [item_json(x) for x in rows_], "today": _iso(t), "recipeId": rid, "servings": 2},
            {"tier": m.tier, "lines": [st if sub is None else "swap:%s" % sub for st, sub in m.status], "rescueCount": len(m.rescue),
             "statusLine": status_line(cc, m)})
    for label, rows_ in [
            ("the titles are compared in lower case and a missing optional line counts", pantry3),
            ("Almost Ready comes before Smart Swap", pantry3 + [c3row(3, "vinegar", 250, "ml")])]:
        add("B-09", "inline: " + label, {"kind": "inline", "content": c3j, "rows": [item_json(x) for x in rows_], "today": _iso(t)},
            [m.recipe.id for m in suggestions(c3, rows_, t)])
    # C4: the ties, two optional lines that are missing, the headings of the tiers
    c4 = build_c4()
    c4j = content_json(c4)
    rows4 = [_item(1, "pasta", c4, 500, "g", "pantry", date(2026, 6, 1)), _item(2, "salt", c4, 500, "g", "pantry", date(2026, 6, 1))]
    m4 = match_recipe(c4, next(r for r in c4.recipes if r.id == "topped-pasta"), 2, rows4, t)
    add("B-08", "inline two optional lines that are missing are both named", {"kind": "inline", "content": c4j, "rows": [item_json(x) for x in rows4], "today": _iso(t),
                                                                              "recipeId": "topped-pasta", "servings": 2},
        {"tier": m4.tier, "lines": [st if sub is None else "swap:%s" % sub for st, sub in m4.status], "rescueCount": len(m4.rescue), "statusLine": status_line(c4, m4)})
    add("B-09", "inline: the same title in lower case and the same minutes: the id decides, whatever the authored order",
        {"kind": "inline", "content": c4j, "rows": [item_json(x) for x in rows4], "today": _iso(t)}, [m.recipe.id for m in suggestions(c4, rows4, t)])
    add("B-09", "the headings of the three tabs, in tier order", {"kind": "tierTitles"}, [{"tier": k, "title": tier_title(k)} for k in TIER_ORDER[:3]])
    for tier_ in TIER_ORDER[:3]:
        for n_ in (1, 2, 12):
            add("B-09", "tab label %s %d" % (tier_, n_), {"kind": "tierTab", "tier": tier_, "count": n_}, tier_tab_text(tier_, n_))
    add("B-27", "search 'a' with two names that differ only in a capital letter", {"kind": "search", "query": "a", "content": c4j}, catalog_search(c4, "a"))
    b16("swap: lemon replaced by vinegar", lemon_pasta, 2, base_rows + [c2row(3, "vinegar", 250, "ml")], swaps=[("lemon", "vinegar")], cont=c2, cont_json=c2j)
    b16("swap: the vinegar stock is below the amount", lemon_pasta, 2, base_rows + [c2row(3, "vinegar", 10, "ml")], swaps=[("lemon", "vinegar")], cont=c2, cont_json=c2j)
    b16("swap: no factor, no deduction for the line", lemon_pasta, 2, base_rows + [c2row(3, "vinegar", 250, "ml", cont=c2n)], swaps=[("lemon", "vinegar")], cont=c2n, cont_json=c2nj)
    soup = next(r for r in content.recipes if r.id == "lentil-soup")
    b16("swap: chicken replaced by lentils, same kind", soup, 4, [_item(1, "lentil", content, 500, "g", "pantry", date(2026, 6, 1))], swaps=[("chicken", "lentil")])
    # B-18 and B-20
    now = datetime(2026, 4, 18, 12, 0)
    ev = [("used", 1, datetime(2026, 4, 3)), ("used", -1, datetime(2026, 4, 4)), ("thrownAway", -2, datetime(2026, 4, 5)),
          ("used", 0, datetime(2026, 3, 31)), ("used", 2, datetime(2026, 4, 17))]
    used, thrown = tally(ev, now)
    add("B-18", "April tally", {"now": "2026-04-18T12:00:00", "events": [{"outcome": o, "daysLeftAtEvent": d_, "at": a.isoformat()} for o, d_, a in ev]},
        {"usedInTime": used, "thrownAway": thrown})
    now_end = datetime(2026, 4, 30, 23, 59, 59)
    ev_end = [("used", 0, datetime(2026, 4, 1, 0, 0, 0)), ("used", 1, datetime(2025, 4, 15, 10, 0, 0)), ("thrownAway", -1, datetime(2025, 4, 15, 11, 0, 0)),
              ("thrownAway", 5, datetime(2026, 4, 30, 23, 59, 0)), ("used", -1, datetime(2026, 4, 12, 9, 0, 0)), ("used", 2, datetime(2026, 3, 31, 23, 59, 59))]
    used_end, thrown_end = tally(ev_end, now_end)
    add("B-18", "last second of April: the first instant, the year before, the month before, used on its last day",
        {"now": now_end.isoformat(), "events": [{"outcome": o, "daysLeftAtEvent": d_, "at": a.isoformat()} for o, d_, a in ev_end]},
        {"usedInTime": used_end, "thrownAway": thrown_end})
    for iid in ["spinach", "olive-oil", "egg", "garlic"]:
        row = starter_item(content.ings[iid], t, "x", 0)
        add("B-20", "starter row " + iid, {"today": _iso(t), "ingredientId": iid},
            {"quantity": dec(row.qty), "startingQuantity": dec(row.start), "unit": row.unit, "zone": row.zone, "expiryDate": _iso(row.expiry), "expiryIsEstimate": row.estimate})
    # B-17
    def digest_json(rows_, now_minute, reminder_minute=1080):
        return [{"identifier": i, "title": tt, "body": b} for i, tt, b in digest_schedule(rows_, t, now_minute, reminder_minute)]
    for kname in ["K1", "K2"]:
        add("B-17", "%s digest at 09:00" % kname, {"kind": "kitchen", "kitchen": kname, "today": _iso(t), "nowMinuteOfDay": 540, "reminderMinuteOfDay": 1080},
            digest_json(kit[kname], 540))
    add("B-17", "K2 digest at 19:00", {"kind": "kitchen", "kitchen": "K2", "today": _iso(t), "nowMinuteOfDay": 1140, "reminderMinuteOfDay": 1080},
        digest_json(kit["K2"], 1140))
    add("B-17", "K2 digest one minute before the reminder time", {"kind": "kitchen", "kitchen": "K2", "today": _iso(t), "nowMinuteOfDay": 1079, "reminderMinuteOfDay": 1080},
        digest_json(kit["K2"], 1079))
    add("B-17", "K2 digest at the reminder time", {"kind": "kitchen", "kitchen": "K2", "today": _iso(t), "nowMinuteOfDay": 1080, "reminderMinuteOfDay": 1080},
        digest_json(kit["K2"], 1080))
    add("B-17", "K2 digest, reminder at 08:00, now 09:00", {"kind": "kitchen", "kitchen": "K2", "today": _iso(t), "nowMinuteOfDay": 540, "reminderMinuteOfDay": 480},
        digest_json(kit["K2"], 540, 480))
    add("B-17", "empty kitchen", {"kind": "kitchen", "kitchen": "EMPTY", "today": _iso(t), "nowMinuteOfDay": 540, "reminderMinuteOfDay": 1080}, digest_json([], 540))
    add("B-17", "the reminder time of a new install", {"kind": "defaults"}, {"reminderMinuteOfDay": digest_schedule.__defaults__[0]})

    def drow(n, ing, expiry):
        return _item(80 + n, ing, content, 1, content.ings[ing].unit, content.ings[ing].zone, date.fromisoformat(expiry))
    custom_eggs = Item("00000000-0000-4000-8000-000000000099", None, "eggs", F(3), F(3), "pcs", "fridge", date(2026, 4, 19), 99)

    def named_row(n, name, expiry):
        return Item("00000000-0000-4000-8000-%012d" % n, None, name, F(1), F(1), "pcs", "fridge", date.fromisoformat(expiry), n)
    for label, rows_ in [
            ("the names of a day are ordered without regard to capital letters", [named_row(91, "Banana", "2026-04-19"), named_row(92, "apple", "2026-04-19")]),
            ("two spellings of one name: the one with the capital letter is written, whatever the order of the list",
             [named_row(93, "milk", "2026-04-19"), named_row(94, "Milk", "2026-04-19")]),
            ("names that differ only in case are one name", [drow(1, "egg", "2026-04-19"), custom_eggs, drow(2, "tomato", "2026-04-20")]),
            ("a name shared by two rows is written once, at its earliest place", [drow(1, "tomato", "2026-04-18"), drow(2, "egg", "2026-04-19"), drow(3, "tomato", "2026-04-20")]),
            ("an expired row is never in the text", [drow(1, "tomato", "2026-04-17"), drow(2, "egg", "2026-04-19")]),
            ("the day of the date is the last day the row is in the text", [drow(1, "spinach", "2026-04-18")]),
            ("a row 15 days away is in the text of the last planned day only", [drow(1, "egg", "2026-05-03")])]:
        add("B-17", "inline: " + label, {"kind": "rows", "today": _iso(t), "nowMinuteOfDay": 540, "reminderMinuteOfDay": 1080, "rows": [item_json(x) for x in rows_]},
            digest_json(rows_, 540))
    # B-22
    for seconds in [5, 45, 59, 60, 61, 90, 119, 120, 480, 600, 3599 - 59, 3599, 3600, 3660, 3900, 7140, 7200, 7500, 86400]:
        add("B-22", "idle %d" % seconds, {"kind": "idle", "seconds": seconds}, idle_text(seconds))
    for elapsed in [-5, 0, 1, 258, 479, 480, 481, 1000]:
        tm = start_timer(1000, 480)
        add("B-22", "timer 480 at +%d" % elapsed, {"kind": "reading", "startedAt": 1000, "durationSeconds": 480, "plusMinutes": 0, "now": 1000 + elapsed},
            {"label": timer_label(tm, 1000 + elapsed), "remaining": int(remaining(tm, 1000 + elapsed)), "fill": float(fill(tm, 1000 + elapsed))})
        tp1 = plus_minute(tm)
        add("B-22", "timer 480 +1 min at +%d" % elapsed, {"kind": "reading", "startedAt": 1000, "durationSeconds": 480, "plusMinutes": 1, "now": 1000 + elapsed},
            {"label": timer_label(tp1, 1000 + elapsed), "remaining": int(remaining(tp1, 1000 + elapsed)), "fill": float(fill(tp1, 1000 + elapsed))})
    for duration, elapsed in [(480, F("479.25")), (480, F("100.5")), (3600, 0), (3600, 1), (5400, 0), (7200, 0)]:
        tm = start_timer(1000, duration)
        add("B-22", "timer %d at +%s" % (duration, _num(F(elapsed))),
            {"kind": "reading", "startedAt": 1000, "durationSeconds": duration, "plusMinutes": 0, "now": _num(1000 + F(elapsed))},
            {"label": timer_label(tm, 1000 + F(elapsed)), "remaining": _num(remaining(tm, 1000 + F(elapsed))), "fill": float(fill(tm, 1000 + F(elapsed)))})
    for secs, last, ends_in in [(0, 6 * 3600, None), (1, 6 * 3600, None), (0, 6 * 3600 + 1, None), (0, 6 * 3600 + 1, 10), (0, 7 * 3600, -10), (0, 7 * 3600, 0)]:
        timers = [] if ends_in is None else [Timer(0, 1, ends_in)]
        add("B-22", "discard last touched %d s ago, timer ends in %s" % (last, ends_in),
            {"kind": "discard", "now": 0, "lastTouchedAt": -last, "timerEndsAt": ends_in}, session_discarded(0, -last, timers))
    for name, now_, timers_, system_, auth_, _want in ALARM_CASES:
        add("B-22", "alarm plan: " + name, alarm_case_input_json(now_, timers_, system_, auth_),
            [_step_json(x) for x in alarm_plan(timers_, F(now_), system_, auth_)])
    for st_, rt_, want_ in ALARM_TITLE_CASES:
        add("B-22", "alarm title: " + st_, {"kind": "alarmTitle", "stepTitle": st_, "recipeTitle": rt_}, alarm_title(st_, rt_))
    # B-23
    add("B-23", "pasta 3 servings", {"recipeId": "tomato-pasta", "servings": 3, "shown": ["have", "missing", "have", "have", "missingOptional", "have", "have"]},
        share_text(content, pasta, 3, ["have", "missing", "have", "have", "missingOptional", "have", "have"]))
    add("B-23", "pasta 1 serving", {"recipeId": "tomato-pasta", "servings": 1, "shown": ["missing"] + ["have"] * 6},
        share_text(content, pasta, 1, ["missing"] + ["have"] * 6))
    add("B-23", "nothing", {"recipeId": "tomato-pasta", "servings": 3, "shown": ["have"] * 7}, None)
    swap_shown = ["have", "swap", "have", "have", "missingOptional", "have", "have"]
    add("B-23", "a swapped line is not listed", {"recipeId": "tomato-pasta", "servings": 3, "shown": swap_shown}, share_text(content, pasta, 3, swap_shown))
    add("B-23", "nothing but a swapped line: nothing to share", {"recipeId": "tomato-pasta", "servings": 3, "shown": ["have", "swap"] + ["have"] * 5},
        share_text(content, pasta, 3, ["have", "swap"] + ["have"] * 5))
    # B-24
    for unit, vals in [("g", ["1", "2", "9", "9.5", "10", "10.5", "11", "15", "19", "20", "500"]), ("ml", ["1", "9", "10", "250"]),
                       ("L", ["0.1", "0.15", "0.2", "0.3", "1", "1.05"]), ("pcs", ["0.5", "0.7", "1", "1.5", "2.5"]), ("cloves", ["0.5", "1", "3"])]:
        for v in vals:
            down = stepper_down(F(v), unit)
            add("B-24", "stepper %s %s" % (v, unit), {"value": v, "unit": unit}, {"up": dec(stepper_up(F(v), unit)), "down": None if down is None else dec(down)})
    # B-27: the add picker, the owned line and the shelf text (S-15, S-03); the catalog is C1
    for q_ in ["", "   ", "e", "egg", "EGG", "  egg\n", "to", "s", "mi", "in", "mince", "minced", "beef", "ced", "shoyu", "ch", "pe", "zzz", "milk", "a",
               "\r\negg\r\n", "egg\r", "\u00a0egg", "\x0cegg"]:
        add("B-27", "search %r" % q_, {"kind": "search", "query": q_}, catalog_search(content, q_))
    for cat_ in ["vegetables", "fruits", "dairy", "grains", "proteins", "others"]:
        add("B-27", "category " + cat_, {"kind": "category", "category": cat_}, catalog_category(content, cat_))
    for q_ in ["", "   ", "egg", "Eggs", "  eggs ", "mince", "MINCE", "shoyu", "zzz", "  Zzz  ", "Olive Oil", "olive oil ", "olive", "\r\nZzz\r\n", "\u00a0Zzz"]:
        add("B-27", "custom row %r" % q_, {"kind": "custom", "query": q_}, custom_item_name(content, q_))
    for d_ in [0, 1, 2, 5, 59, 60, 89, 90, 364, 365, 729, 730, 1095]:
        add("B-27", "about %d days" % d_, {"kind": "about", "shelfDays": d_}, about_text(d_))

    def orow(n, ing, qty, unit, expiry="2026-04-25"):
        return _item(70 + n, ing, content, qty, unit, content.ings[ing].zone, date.fromisoformat(expiry))
    custom_row = Item("00000000-0000-4000-8000-000000000099", None, "Tomatoes", F(5), F(5), "pcs", "fridge", date(2026, 4, 25), 99)
    for label, ing, rows_ in [
            ("no row", "tomato", []),
            ("one row", "tomato", [orow(1, "tomato", 450, "g")]),
            ("two rows add up", "tomato", [orow(1, "tomato", 200, "g"), orow(2, "tomato", 250, "g")]),
            ("an expired row still counts", "tomato", [orow(1, "tomato", 450, "g", "2026-04-17")]),
            ("another ingredient is ignored", "tomato", [orow(1, "spinach", 100, "g")]),
            ("a custom row never matches", "tomato", [custom_row]),
            ("litres first", "olive-oil", [orow(1, "olive-oil", 1, "L", "2026-05-01"), orow(2, "olive-oil", 250, "ml", "2026-06-01")]),
            ("millilitres first", "olive-oil", [orow(1, "olive-oil", 1, "L", "2026-06-01"), orow(2, "olive-oil", 250, "ml", "2026-05-01")]),
            ("two kinds", "garlic", [orow(1, "garlic", 2, "pcs", "2026-05-01"), orow(2, "garlic", 4, "cloves", "2026-06-01")]),
            ("two kinds, the other order", "garlic", [orow(1, "garlic", 2, "pcs", "2026-06-01"), orow(2, "garlic", 4, "cloves", "2026-05-01")]),
            ("three kinds", "tomato", [orow(1, "tomato", 100, "g", "2026-05-01"), orow(2, "tomato", 50, "ml", "2026-05-02"), orow(3, "tomato", 2, "pcs", "2026-05-03")]),
            ("the total is written by B-05", "tomato", [orow(1, "tomato", "9.95", "g"), orow(2, "tomato", "0.05", "g")]),
            ("pieces to the nearest half", "egg", [orow(1, "egg", "2.25", "pcs"), orow(2, "egg", "0.5", "pcs")]),
            ("one date and one instant: the earlier added row decides the unit", "olive-oil", [orow(2, "olive-oil", 1, "L"), orow(1, "olive-oil", 500, "ml")]),
            ("one expiry, the earlier addedAt decides the unit, although its id is larger", "olive-oil",
             [replace(orow(2, "olive-oil", 1, "L", "2026-05-01"), added=3), replace(orow(1, "olive-oil", 500, "ml", "2026-05-01"), added=9)]),
            ("exactly one clove is singular", "garlic", [orow(1, "garlic", 1, "cloves")]),
            ("one expiry and one addedAt, the smaller id decides the unit", "olive-oil",
             [replace(orow(2, "olive-oil", 1, "L", "2026-05-01"), added=5), replace(orow(1, "olive-oil", 500, "ml", "2026-05-01"), added=5)])]:
        add("B-27", "you have: " + label, {"kind": "owned", "ingredientId": ing, "rows": [item_json(x) for x in rows_]}, you_have_text(rows_, ing))

    # B-26 the event log: dates, details, lines, the closed list, the newest lines, the limits
    for epoch_ in [0, 86399, 951782400, 1709164800, 1776504067, 4107542399, 4107542400, 253402300799, 253402300800, -1]:
        add("B-26", "date text %d" % epoch_, {"kind": "utc", "epoch": epoch_}, utc_text(epoch_))
    for raw_ in ["NSCocoaErrorDomain:134030", "a b\nc", "café", "café", "a|b", "", "ok", "n=3", "a=b-c_d.e:f", "tab\there",
                 "日本語", "\U0001F600", "x" * 100, "Z" * 64, "Z" * 65, "/@[`{ ~+,;", "٣Ａ", "ß"]:
        add("B-26", "detail %r (%d scalars)" % (raw_[:12], len(raw_)), {"kind": "detail", "raw": raw_}, detail_text(raw_))
    for epoch_, code_, det_ in [(1776504067, "alarm.schedule", "ok"), (1776504067, "app.launch", ""), (1776504067, "cook.finish", "used=7"),
                                (1776504067, "cook.explode", ""), (-1, "app.launch", ""), (0, "app.memory", ""),
                                (1776504067, "store.save.fail", "update:NSCocoaErrorDomain:134030"), (1776504067, "alarm.schedule", "my error!"),
                                (1776504067, "", "x"), (1776504067, "APP.LAUNCH", ""), (253402300800, "state.invalid", "step-order")]:
        add("B-26", "event line %s %s" % (code_ or "(empty code)", epoch_), {"kind": "eventLine", "epoch": epoch_, "code": code_, "detail": det_},
            event_line(epoch_, code_, det_))
    add("B-26", "the closed list of event codes", {"kind": "eventCodes"}, list(EVENT_CODE_NAMES))
    for n_lines_, keep_ in [(0, 3), (2, 3), (3, 3), (5, 3), (4, 0), (1, 1), (250, 200), (200, 200), (201, 200)]:
        lines_ = ["l%d" % k for k in range(n_lines_)]
        add("B-26", "log keep %d lines, newest %d" % (n_lines_, keep_), {"kind": "logKeep", "lines": lines_, "max": keep_}, log_keep(lines_, keep_))
    add("B-26", "the limits of the log", {"kind": "limits"}, {"logMaxLines": LOG_MAX_LINES, "detailMax": EVENT_DETAIL_MAX})

    # B-25 the problem report: facts, notes, attachments, the limits, the whole text
    for raw_ in ["iPhone16,2", "  iPhone\t16 \n", "", None, "   ", "a\u0000b", "a\u001fb", "a\u007fb", "a\u0080b", "café", "\U0001F600 ok", "x" * 60, "x" * 61, "x" * 59 + " z", "x" * 100,
                 " iPhone ", " x", "Zebra Z", " Z "]:
        add("B-25", "fact %r (%d scalars)" % (None if raw_ is None else raw_[:12], 0 if raw_ is None else len(raw_)), {"kind": "fact", "raw": raw_}, fact_text(raw_))
    for raw_ in ["hello", "  hello\r\nworld \r\n", "", None, "\r", " \t\n ", "a\rb", "a\r\nb\r\n\r\nc", "line one\n\nline two", "tab\there",
                 "y" * 500, "y" * 501, "y" * 600, "y" * 499 + " z",
                 " note ", "\x0cnote\x0c", "Zebra Z"]:
        add("B-25", "note %r (%d scalars)" % (None if raw_ is None else raw_[:12], 0 if raw_ is None else len(raw_)), {"kind": "note", "raw": raw_}, note_text(raw_))
    for sizes_, limit_ in [([], 262144), ([300000, 10], 262144), ([262144], 262144), ([262145], 262144), ([200000, 62144, 1], 262144),
                           ([200000, 62144], 262144), ([5], 262144), ([0, 0], 10), ([100, 200, 300], 250), ([100, 200, 300], 300), ([100, 200, 300], 600),
                           ([10, 300000, 5], 262144)]:
        state_, n_files_, n_bytes_ = attachment_plan(sizes_, limit_)
        add("B-25", "attachments %r within %d" % (sizes_, limit_), {"kind": "attachment", "sizes": sizes_, "limit": limit_},
            {"state": state_, "files": n_files_, "bytes": n_bytes_})
    add("B-25", "the limits and words of the report", {"kind": "limits"}, {
        "firstLine": REPORT_FIRST_LINE, "attachmentMaxBytes": REPORT_ATTACHMENT_MAX_BYTES, "eventLines": REPORT_EVENT_LINES,
        "noteMax": REPORT_NOTE_MAX, "factMax": REPORT_FACT_MAX, "channels": list(REPORT_CHANNELS), "permissionWords": list(PERMISSION_WORDS)})
    for name_, rec_ in report_cases():
        add("B-25", "report: " + name_, {"kind": "report", "report": rec_}, {"text": build_report(rec_)})
    return V


def emit_files() -> Dict[str, str]:
    content = build_c1()
    kit = build_kitchens(content)
    pasta = next(r for r in content.recipes if r.id == "tomato-pasta")
    ss1 = {"id": "SS1", "recipeId": "tomato-pasta", "servings": 3, "currentStep": 1, "appliedSwaps": [], "stepTimers": [],
           "note": "Opened from Start Cooking at the fixed test date; step 2 has timerSeconds 480; 7 steps."}
    assert len(pasta.steps) == 7 and pasta.steps[1].timer == 480
    files = {
        "c1.json": content_json(content),
        "kitchens.json": {"today": _iso(TODAY), "kitchens": {k: [item_json(r) for r in v] for k, v in kit.items()}},
        "session-ss1.json": ss1,
        "rules-vectors.json": {"schema": 1, "today": _iso(TODAY), "rules": vectors()},
    }
    return {name: json.dumps(obj, indent=2, sort_keys=True, ensure_ascii=False) + "\n" for name, obj in files.items()}


BEGIN_MARK = "<!-- BEGIN GENERATED FIXTURES (python3 tools/rules_reference.py --print-fixtures) -->"
END_MARK = "<!-- END GENERATED FIXTURES -->"

KITCHEN_TITLES = {
    "K1": "the six rows of mockup 04 plus Ground Beef and Mozzarella Cheese; every quantity equals its starting quantity",
    "K2": "K1 with Tomatoes at 4 days left and six reduced quantities (the kitchen of the Home examples)",
    "K3": "exactly the six rows of mockup 04, for the look of the row",
    "K5": "Tomato Pasta complete; only soy sauce is missing for Chicken Stir-fry",
    "K6": "Lentil Soup is possible only by swapping chicken for lentils",
    "K7": "the cook-and-deduct kitchen: garlic is held in pcs while the recipe asks cloves",
    "K8": "K5 without pepper and without basil: Tomato Pasta misses one required line and one optional line; Chicken Stir-fry is still Ready Now",
}


def fixtures_markdown() -> str:
    content = build_c1()
    kit = build_kitchens(content)
    t = TODAY
    out = [BEGIN_MARK, "", "Fixed test date: `%s`. Row ids are `00000000-0000-4000-8000-` followed by the number `#` padded to twelve digits." % t.isoformat(), ""]
    for k in ["K1", "K2", "K3", "K5", "K6", "K7", "K8"]:
        out += ["#### %s: %s" % (k, KITCHEN_TITLES[k]), "",
                "| # | Ingredient id | Name | Quantity | Starting | Unit | Zone | Expiry | Days left |", "|---|---|---|---|---|---|---|---|---|"]
        for r in kit[k]:
            out.append("| %d | `%s` | %s | %s | %s | %s | %s | `%s` | %d |" % (
                r.added, r.ingredient, r.name, dec(r.qty), dec(r.start), r.unit, r.zone, r.expiry.isoformat(), days_left(r.expiry, t)))
        out.append("")
    out += ["#### C1: the catalog", "", "| Id | Name | Category | Unit | Zone | Shelf days | Default quantity | Starter | Cluster |", "|---|---|---|---|---|---|---|---|---|"]
    for i in content.ings.values():
        out.append("| `%s` | %s | %s | %s | %s | %d | %s | %s | %s |" % (i.id, i.name, i.category, i.unit, i.zone, i.shelf, dec(i.qty), "yes" if i.starter else "no", i.cluster or "none"))
    out += ["", "#### C1: the recipes (`*` marks an optional line)", "", "| Recipe | Base servings | Minutes | Lines |", "|---|---|---|---|"]
    for r in content.recipes:
        lines = "; ".join("%s %s `%s`%s" % (dec(ln.amount), ln.unit, ln.ing, " *" if ln.optional else "") for ln in r.lines)
        out.append("| %s (`%s`) | %d | %d | %s |" % (r.title, r.id, r.base, r.minutes, lines))
    out += ["", "#### C1: the steps", "", "| Recipe | # | Title | Timer (s) | Ingredient ids |", "|---|---|---|---|---|"]
    for r in content.recipes:
        for n, st in enumerate(r.steps, 1):
            out.append("| `%s` | %d | %s | %s | %s |" % (r.id, n, st.title, st.timer if st.timer else "none", ", ".join("`%s`" % x for x in st.ings)))
    out += ["", "#### C1: the swap cluster", "", "| Cluster | Members in authored order |", "|---|---|"]
    for k, v in content.clusters.items():
        out.append("| `%s` | %s |" % (k, ", ".join("`%s`" % m for m in v)))
    c2 = build_c2()
    out += ["", "#### C2: the swap content that C1 cannot show (inline in the cases of B-08, B-10 and B-16; test content, never shipped)", "",
            "| Id | Name | Unit | Cluster |", "|---|---|---|---|"]
    for i in c2.ings.values():
        out.append("| `%s` | %s | %s | %s |" % (i.id, i.name, i.unit, i.cluster or "none"))
    out += ["", "| Cluster | Members in authored order |", "|---|---|"]
    for k, v in c2.clusters.items():
        out.append("| `%s` | %s |" % (k, ", ".join("`%s`" % m for m in v)))
    out += ["", "| Swap factor (from, unit, to) | Meaning |", "|---|---|"]
    for (a, u, b), (per, tu) in c2.factors.items():
        out.append("| `%s`, `%s`, `%s` | 1 %s `%s` = %s %s `%s` |" % (a, u, b, u, a, dec(per), tu, b))
    rec = c2.recipes[0]
    out += ["", "One recipe, `%s` (%d servings, %d minutes): %s. The factors are fixture numbers and make no cooking claim. A case that needs no factor uses the same content with the factor list empty (the situation that invariant I-10 forbids in shipped content)." % (
        rec.id, rec.base, rec.minutes, "; ".join("%s %s `%s`" % (dec(ln.amount), ln.unit, ln.ing) for ln in rec.lines))]
    out += ["", END_MARK]
    return "\n".join(out)




# ============================================================================= DOCUMENT BLOCKS AND COMMAND LINE
# The generated blocks of the engineering documents: (path from the kit root, begin marker, end marker, the function that writes the block,
# markers included). A document that does not exist yet is skipped; a document that exists must hold each of its markers exactly once.
def _table_marks(tag: str) -> Tuple[str, str]:
    return ("<!-- BEGIN GENERATED TABLE %s (python3 tools/rules_reference.py --print-rule-tables) -->" % tag, "<!-- END GENERATED TABLE %s -->" % tag)


def _table_block(tag: str, header: List[str], rows: List[List[str]]) -> str:
    begin, end = _table_marks(tag)
    out = [begin, "", "| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    out += ["| " + " | ".join(r) + " |" for r in rows]
    return "\n".join(out + ["", end])


def table_policy() -> str:
    def row(rule, name, value, meaning):
        return [rule, "`%s`" % name, value, meaning]
    hh, mm = divmod(DEFAULT_REMINDER_MINUTE, 60)
    rows = [
        row("B-02", "EXPIRING_SOON_CARD_MAX_DAYS", str(EXPIRING_SOON_CARD_MAX_DAYS), "days left at or below this: the item counts on the Home card `Expiring Soon`"),
        row("B-02", "ALERT_MAX_DAYS", str(ALERT_MAX_DAYS), "days left from 0 to this: the item is in the Home banner, in the daily reminder and in the use-first set of the recipe order"),
        row("B-03", "SOON_BADGE_MAX_DAYS", str(SOON_BADGE_MAX_DAYS), "days left from 0 to this: the row carries the badge `Soon`; below 0 it carries `Expired`"),
        row("B-08", "K_MISSING", str(K_MISSING), "the most required lines that may be missing in an `Almost Ready` recipe"),
        row("B-12, B-27", "QUERY_TRIM", "space, tab, line feed, carriage return", "the four characters trimmed from both ends of a typed query; no other white space is trimmed"),
        row("B-17", "DIGEST_DAYS", str(DIGEST_DAYS), "the days, today included, that the daily reminder covers; one request for each day that has something to say"),
        row("B-17", "DEFAULT_REMINDER_MINUTE", "%d (%02d:%02d)" % (DEFAULT_REMINDER_MINUTE, hh, mm), "the minute of the day of the reminder of a new install"),
        row("B-22", "TIMER_EXTEND_SECONDS", str(TIMER_EXTEND_SECONDS), "what `+1 min` adds to a timer"),
        row("B-22", "SESSION_IDLE_SECONDS", "%d (%d h)" % (SESSION_IDLE_SECONDS, SESSION_IDLE_SECONDS // 3600), "a cooking session untouched for longer than this, with no running timer, is discarded"),
        row("B-22", "ALARM_SYNC_TOLERANCE_SECONDS", str(ALARM_SYNC_TOLERANCE_SECONDS), "a system alarm whose fire date is this far or farther from the end of its timer is stale"),
        row("B-25", "REPORT_ATTACHMENT_MAX_BYTES", "%d (%d KiB)" % (REPORT_ATTACHMENT_MAX_BYTES, REPORT_ATTACHMENT_MAX_BYTES // 1024), "the most the report attaches"),
        row("B-25", "REPORT_EVENT_LINES", str(REPORT_EVENT_LINES), "the newest event lines a report carries"),
        row("B-25", "REPORT_NOTE_MAX", str(REPORT_NOTE_MAX), "the most scalars of the note"),
        row("B-25", "REPORT_FACT_MAX", str(REPORT_FACT_MAX), "the most scalars of a fact"),
        row("B-26", "LOG_MAX_LINES", str(LOG_MAX_LINES), "the newest lines that the log on the phone keeps"),
        row("B-26", "EVENT_DETAIL_MAX", str(EVENT_DETAIL_MAX), "the most scalars of the detail of an event"),
    ]
    return _table_block("policy", ["Rule", "Name", "Value", "Meaning"], rows)


def table_expiry() -> str:
    rows = [[str(d), badge(d) or "-", expiry_text(d), expiry_text(d, True), expires_in_text(d), expires_in_text(d, True)]
            for d in (-30, -3, -2, -1, 0, 1, 2, 3, 4, 5, 29, 30, 59, 60, 89, 90, 179, 364, 365, 729, 730)]
    return _table_block("expiry", ["Days left", "Badge", "Row text", "Row text, estimated", "Detail text", "Detail text, estimated"], rows)


def table_amounts() -> str:
    units = ["g", "ml", "L", "pcs", "cloves"]
    rows = [[v] + [amount_text(F(v), u) for u in units]
            for v in ("0.04", "0.05", "0.24", "0.25", "0.74", "0.75", "0.994", "0.995", "1", "1.24", "1.25", "9.94", "9.95", "10", "10.4", "10.5", "99.5", "250", "1234.5")]
    return _table_block("amounts", ["Exact value"] + ["In %s" % u for u in units], rows)


def table_timer_label() -> str:
    t = start_timer(0, 100000)
    rows = [[s, timer_label(t, F(100000) - F(s))] for s in ("0", "0.5", "1", "59", "59.5", "60", "61", "599", "3599", "3600", "3601", "7200")]
    return _table_block("timer-label", ["Seconds left (exact)", "Label"], rows)


def table_idle() -> str:
    rows = [[str(s), idle_text(s)] for s in (0, 1, 59, 60, 61, 119, 120, 3599, 3600, 3660, 7140, 7200, 86400)]
    return _table_block("idle", ["Seconds", "Text"], rows)


def table_stepper() -> str:
    rows = []
    for unit, vals in [("g", ["1", "2", "9", "10", "10.5", "11", "20", "500"]), ("ml", ["1", "10", "11"]), ("L", ["0.1", "0.2", "1"]),
                       ("pcs", ["0.5", "1", "1.5"]), ("cloves", ["0.5", "1"])]:
        for v in vals:
            down = stepper_down(F(v), unit)
            rows.append([unit, v, dec(stepper_up(F(v), unit)), "none" if down is None else dec(down)])
    return _table_block("stepper", ["Unit", "Value", "Up", "Down"], rows)


RULE_TABLES = [("policy", table_policy), ("expiry", table_expiry), ("amounts", table_amounts), ("timer-label", table_timer_label),
               ("idle", table_idle), ("stepper", table_stepper)]


def rule_tables_markdown() -> str:
    return "\n\n".join(write() for _, write in RULE_TABLES)


DOC_BLOCKS = [
    ("03-ENGINEERING/TESTING.md", BEGIN_MARK, END_MARK, fixtures_markdown),
    ("03-ENGINEERING/COOKING-TIMERS-AND-ALARMS.md", ALARM_BEGIN, ALARM_END, alarm_cases_markdown),
    ("03-ENGINEERING/FIELD-QUALITY.md", REPORT_BEGIN, REPORT_END, report_example_markdown),
    ("03-ENGINEERING/FIELD-QUALITY.md", CODES_BEGIN, CODES_END, event_codes_markdown),
] + [("01-PRODUCT/BUSINESS-RULES.md", _table_marks(tag)[0], _table_marks(tag)[1], write) for tag, write in RULE_TABLES]


def doc_blocks() -> List[Tuple[str, str, str, str]]:
    """The generated blocks, written fresh: (path, begin marker, end marker, text from the begin marker to the end marker)."""
    return [(path, begin, end, write()) for path, begin, end, write in DOC_BLOCKS]


def _splice(doc: str, begin: str, end: str, block: str) -> Optional[str]:
    """`doc` with the text from `begin` to the end of `end` replaced by `block`; None when the markers are not there once each, in order."""
    if doc.count(begin) != 1 or doc.count(end) != 1:
        return None
    i, j = doc.index(begin), doc.index(end)
    if j < i:
        return None
    return doc[:i] + block + doc[j + len(end):]


def _doc_path(rel: str) -> str:
    return os.path.join(KIT, *rel.split("/"))


def _spliced_docs() -> Tuple[Dict[str, str], Dict[str, str], List[str], List[str]]:
    """Returns (documents as they are, documents with fresh blocks, paths not written yet, problems)."""
    before: Dict[str, str] = {}
    after: Dict[str, str] = {}
    absent: List[str] = []
    problems: List[str] = []
    for path, begin, end, block in doc_blocks():
        full = _doc_path(path)
        if not os.path.exists(full):
            if path not in absent:
                absent.append(path)
            continue
        if path not in before:
            with open(full, encoding="utf-8") as fh:
                before[path] = after[path] = fh.read()
        new = _splice(after[path], begin, end, block)
        if new is None:
            problems.append("%s: the marker pair %s ... %s is missing, repeated or out of order" % (path, begin[:48], end[:32]))
        else:
            after[path] = new
    return before, after, absent, problems


def update_docs() -> int:
    """Rewrite the generated blocks of the engineering documents that exist. Returns the number of documents changed."""
    before, after, absent, problems = _spliced_docs()
    if problems:
        for p in problems:
            print("ERROR:", p)
        raise SystemExit(1)
    changed = 0
    for path in absent:
        print("skipped %s: the document is not written yet" % path)
    for path in sorted(after):
        if after[path] != before[path]:
            with open(_doc_path(path), "w", encoding="utf-8", newline="\n") as fh:
                fh.write(after[path])
            changed += 1
            print("updated %s" % path)
    print("update-docs: %d document%s changed" % (changed, "" if changed == 1 else "s"))
    return changed


def check_docs() -> List[str]:
    """The problems of the generated blocks: a marker pair that is wrong, or a block that is out of date."""
    before, after, absent, problems = _spliced_docs()
    for path in absent:
        print("note: %s is not written yet" % path)
    for path in sorted(after):
        if after[path] != before[path]:
            problems.append("%s: a generated block is out of date (run --update-docs)" % path)
    return problems


def check_dir(directory: str) -> List[str]:
    """The problems of a fixtures folder: a file that is missing or differs from a fresh run."""
    problems: List[str] = []
    for name, want in sorted(emit_files().items()):
        full = os.path.join(directory, name)
        if not os.path.exists(full):
            problems.append("%s: missing" % name)
            continue
        with open(full, encoding="utf-8", newline="") as fh:
            if fh.read() != want:
                problems.append("%s: differs from a fresh run (run --emit)" % name)
    return problems


def _resolve(directory: str) -> str:
    """A relative folder is read from the kit root, so the command works from any current folder."""
    return directory if os.path.isabs(directory) else os.path.join(KIT, directory)


def main(argv: List[str]) -> int:
    import argparse
    ap = argparse.ArgumentParser(prog="rules_reference.py", allow_abbrev=False, description=__doc__.split("\n")[0])
    ap.add_argument("--emit", metavar="DIR", help="after the self-test, write the fixture files into DIR (relative to the kit root)")
    ap.add_argument("--check", metavar="DIR", help="after the self-test, compare DIR and the generated blocks of the documents with a fresh run")
    ap.add_argument("--update-docs", action="store_true", help="rewrite the generated blocks of the engineering documents")
    ap.add_argument("--print-fixtures", action="store_true", help="print the fixture tables (markdown)")
    ap.add_argument("--print-alarm-cases", action="store_true", help="print the table of alarm-plan cases (markdown)")
    ap.add_argument("--print-report-example", action="store_true", help="print the example problem report (markdown)")
    ap.add_argument("--print-event-codes", action="store_true", help="print the table of event codes (markdown)")
    ap.add_argument("--print-rule-tables", action="store_true", help="print the generated tables of BUSINESS-RULES.md (markdown)")
    args = ap.parse_args(argv)
    printers = [(args.print_fixtures, fixtures_markdown), (args.print_alarm_cases, alarm_cases_markdown),
                (args.print_report_example, report_example_markdown), (args.print_event_codes, event_codes_markdown),
                (args.print_rule_tables, rule_tables_markdown)]
    asked = [write for flag, write in printers if flag]
    if asked:
        for write in asked:
            print(write())
        return 0
    try:
        n = selftest()
    except AssertionError as e:
        print("SELF-TEST FAILED: %s" % e)
        print("rules_reference: FAILED")
        return 1
    print("self-test: %d hand-checked cases passed" % n)
    failed = False
    if args.emit:
        folder = _resolve(args.emit)
        os.makedirs(folder, exist_ok=True)
        files = emit_files()
        for name, text in sorted(files.items()):
            with open(os.path.join(folder, name), "w", encoding="utf-8", newline="\n") as fh:
                fh.write(text)
        rules = vectors()
        print("emit: wrote %d files into %s; %d vectors for %d rules" % (len(files), folder, sum(len(v) for v in rules.values()), len(rules)))
    if args.update_docs:
        update_docs()
    if args.check:
        problems = check_dir(_resolve(args.check)) + check_docs()
        for p in problems:
            print("CHECK FAILED:", p)
        if problems:
            failed = True
        else:
            print("check: the fixture files and the generated blocks match a fresh run")
    print("rules_reference: %s (%d hand-checked cases)" % ("FAILED" if failed else "OK", n))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
