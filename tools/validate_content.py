#!/usr/bin/env python3
"""Validate a FoodSafe content bundle.

Usage: python3 -I tools/validate_content.py [bundle.json] [--selftest]

Checks I-01..I-10 and I-19 (CORE-API 3.1) and RC-01, RC-04, RC-05, RC-06, RC-07, RC-09, RC-13
(01-PRODUCT/RECIPE-CONTENT-SPEC.md), and that every art id is a file of
assets/art/art-manifest.json or an id of 04-CONTENT/art-pending.json.
Prints one line per problem and a last line `validate_content: OK` or `validate_content: FAILED (n)`.
"""
import json
import re
import sys
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
UNITS = {"g": "m", "ml": "v", "L": "v", "pcs": "p", "cloves": "c"}
ZONES = {"pantry", "fridge", "freezer"}
CATS = {"vegetables", "fruits", "dairy", "grains", "proteins", "others"}
ID = re.compile(r"^[a-z][a-z0-9-]{0,39}$")
ART = re.compile(r"^[a-z0-9-]+\.[a-z0-9-]+$")
DEC = re.compile(r"^[0-9]+(\.[0-9]{1,6})?$")
SCENES = {"prep", "pan", "pot", "oven", "plate"}
# RC-07: words that name a member of a swap cluster, and the cluster-free ones that still must not appear
MEMBER_WORDS = ["spinach", "kale", "basil", "parsley", "cilantro", "lemon", "lime", "cheddar", "mozzarella",
                "chickpea", "black bean"]


def dec(s, maxdec):
    if not isinstance(s, str) or not DEC.match(s):
        return None
    if "." in s and len(s.split(".")[1]) > maxdec:
        return None
    return Decimal(s)


def display_zero(amount, unit, n, base):
    v = Decimal(amount) * n / Decimal(base)
    if unit in ("pcs", "cloves"):
        return (v * 2).quantize(Decimal(1), rounding=ROUND_HALF_UP) / 2 == 0
    if unit in ("g", "ml"):
        r = v.quantize(Decimal(1), rounding=ROUND_HALF_UP) if v >= 10 else v.quantize(Decimal("0.1"), rounding=ROUND_HALF_UP)
        return r == 0
    return v == 0


def invariants(c):
    """I-01..I-10 and I-19. Returns a sorted list of invariant ids that fail."""
    bad = set()
    ings = {i["id"]: i for i in c["catalog"]}
    ids = [i["id"] for i in c["catalog"]]
    rids = [r["id"] for r in c["recipes"]]
    cids = [k["id"] for k in c["swapClusters"]]
    for lst in (ids, rids, cids):
        if len(set(lst)) != len(lst) or not all(ID.match(x) for x in lst):
            bad.add("I-01")
    clusters = {k["id"]: k for k in c["swapClusters"]}
    for i in c["catalog"]:
        d = dec(i["defaultQuantity"], 2)
        if (not i["name"].strip() or i["category"] not in CATS or i["defaultUnit"] not in UNITS
                or i["defaultZone"] not in ZONES or i["typicalShelfDays"] < 1 or d is None or d <= 0
                or any(not a.strip() for a in i["aliases"])
                or (i["clusterId"] is not None and i["clusterId"] not in clusters)):
            bad.add("I-02")
        if not ART.match(i["artId"]):
            bad.add("I-06")
    used_units = {}
    for r in c["recipes"]:
        seen = set()
        if (not r["title"].strip() or r["baseServings"] < 1 or r["totalMinutes"] < 1 or not r["steps"]
                or not any(not l["isOptional"] for l in r["ingredients"])):
            bad.add("I-04")
        if not ART.match(r["heroArtId"]):
            bad.add("I-06")
        for l in r["ingredients"]:
            d = dec(l["amount"], 2)
            if l["ingredientId"] not in ings or l["ingredientId"] in seen or d is None or d <= 0 or l["unit"] not in UNITS:
                bad.add("I-03")
            seen.add(l["ingredientId"])
            used_units.setdefault(l["ingredientId"], set()).add(l["unit"])
        for s in r["steps"]:
            sids = s["ingredientIds"]
            t = s.get("timerSeconds")
            if (not s["title"].strip() or not s["instruction"].strip() or len(set(sids)) != len(sids)
                    or any(x not in seen for x in sids) or ("timerSeconds" in s and (not isinstance(t, int) or t < 1))):
                bad.add("I-05")
            if not ART.match(s["pictureId"]):
                bad.add("I-06")
            if isinstance(t, int) and t >= 3600 and t % 60:
                bad.add("I-19")
    for k in c["swapClusters"]:
        m = k["memberIds"]
        if (len(m) < 2 or len(set(m)) != len(m) or any(x not in ings for x in m) or len(k["reasons"]) != 2
                or any(not t.strip() for t in k["reasons"])):
            bad.add("I-07")
        for i in c["catalog"]:
            if (i["clusterId"] == k["id"]) != (i["id"] in m):
                bad.add("I-08")
    triples = set()
    for f in c["swapFactors"]:
        a, b = f["fromId"], f["toId"]
        t = (a, f["fromUnit"], b)
        d = dec(f["toAmountPerFromUnit"], 6)
        ca = ings.get(a, {}).get("clusterId")
        cb = ings.get(b, {}).get("clusterId")
        if (a == b or ca is None or ca != cb or d is None or d <= 0 or f["toUnit"] not in UNITS
                or f["fromUnit"] not in UNITS or b not in ings
                or UNITS[f["toUnit"]] != UNITS[ings[b]["defaultUnit"]] or t in triples):
            bad.add("I-09")
        triples.add(t)
    for k in c["swapClusters"]:
        for a in k["memberIds"]:
            for u in used_units.get(a, ()):
                for m in k["memberIds"]:
                    if (m != a and a in ings and m in ings and UNITS[u] != UNITS[ings[m]["defaultUnit"]]
                            and (a, u, m) not in triples):
                        bad.add("I-10")
    return sorted(bad)


def recipe_rules(c):
    """RC-04, RC-05, RC-06, RC-07, RC-09, RC-13 and the title rule of RC-14."""
    problems = []
    ings = {i["id"]: i for i in c["catalog"]}
    for r in c["recipes"]:
        rid = r["id"]
        if not 1 <= r["baseServings"] <= 6:
            problems.append(f"RC-05 {rid}: base servings {r['baseServings']} is not 1 to 6")
        if len(r["title"]) > 40:
            problems.append(f"RC-14 {rid}: title longer than 40 characters")
        used = set()
        for l in r["ingredients"]:
            ing = ings.get(l["ingredientId"])
            if ing and UNITS.get(l["unit"]) != UNITS.get(ing["defaultUnit"]):
                problems.append(f"RC-04 {rid}/{l['ingredientId']}: unit {l['unit']} is not the kind of {ing['defaultUnit']}")
            for n in range(1, 7):
                if dec(l["amount"], 2) is not None and display_zero(l["amount"], l["unit"], n, r["baseServings"]):
                    problems.append(f"RC-05 {rid}/{l['ingredientId']}: reads 0 at {n} servings")
        ids = {l["ingredientId"] for l in r["ingredients"]}
        for s in r["steps"]:
            used.update(s["ingredientIds"])
            if s["pictureId"] not in {"scene." + x for x in SCENES}:
                problems.append(f"RC-13 {rid}/{s['title']}: picture {s['pictureId']} is not one of the five scenes")
            text = (s["title"] + " " + s["instruction"]).lower()
            for w in MEMBER_WORDS:
                if re.search(r"\b" + w, text):
                    problems.append(f"RC-07 {rid}/{s['title']}: names the swappable `{w}`")
            for w in ("milk", "cream"):
                if re.search(r"\b" + w + r"\b", text) and "coconut milk" not in text and "milk or cream" not in text:
                    problems.append(f"RC-07 {rid}/{s['title']}: names `{w}`")
            for m in re.finditer(r"\d+(?:\.\d+)?", s["instruction"]):
                tail = s["instruction"][m.end():m.end() + 14]
                head = s["instruction"][max(0, m.start() - 1):m.start()]
                if not re.search(r"minute|second|hour|°|to \d|-|min", tail) and head != "-":
                    problems.append(f"RC-06 {rid}/{s['title']}: number {m.group(0)} that is not a time or a temperature")
        for l in r["ingredients"]:
            if l["ingredientId"] not in used:
                problems.append(f"RC-09 {rid}: line {l['ingredientId']} is in no step")
        for s in r["steps"]:
            for x in s["ingredientIds"]:
                if x not in ids:
                    problems.append(f"RC-09 {rid}: step id {x} is not a line")
    return problems


def art_rules(c):
    problems = []
    manifest = json.loads((ROOT / "assets/art/art-manifest.json").read_text())
    have = set()
    for it in manifest["items"]:
        k, i = it["kind"], it["id"]
        if k == "dish":
            have.add("dish." + i)
        elif k == "ingredient":
            have.add("ingredient." + i)
        elif k in ("category", "spot", "texture"):
            have.add(k + "." + i)
    pending_path = ROOT / "04-CONTENT/art-pending.json"
    pending = set()
    if pending_path.exists():
        p = json.loads(pending_path.read_text())
        pending = {k + "." + i for k, v in p.items() for i in v}
    for i in c["catalog"]:
        if i["artId"] not in have and i["artId"] not in pending:
            problems.append(f"ART catalog {i['id']}: {i['artId']} is neither a file nor pending")
    for r in c["recipes"]:
        if r["heroArtId"] not in have and r["heroArtId"] not in pending:
            problems.append(f"ART recipe {r['id']}: {r['heroArtId']} is neither a file nor pending")
        for s in r["steps"]:
            if s["pictureId"] not in have and s["pictureId"] not in pending:
                problems.append(f"ART recipe {r['id']}: {s['pictureId']} is neither a file nor pending")
    for x in pending & have:
        problems.append(f"ART {x} is pending but its file exists: remove it from art-pending.json")
    return problems


def validate(path, strict=True):
    """strict is for the real bundle: it adds the content rules and the art check. A test content (a fixture)
    only has to satisfy the invariants."""
    raw = Path(path).read_text(encoding="utf-8")
    c = json.loads(raw)
    problems = [f"{i} fails" for i in invariants(c)]
    if strict:
        problems += recipe_rules(c)
        problems += art_rules(c)
    return raw, c, problems


def selftest():
    c = json.loads((ROOT / "04-CONTENT/content.json").read_text())

    def broken(fn):
        d = json.loads(json.dumps(c))
        fn(d)
        return d
    cases = [
        ("I-01", lambda d: d["catalog"][0].update(id="Bad Id")),
        ("I-02", lambda d: d["catalog"][0].update(defaultUnit="kg")),
        ("I-03", lambda d: d["recipes"][0]["ingredients"][0].update(amount="0")),
        ("I-04", lambda d: d["recipes"][0].update(steps=[])),
        ("I-05", lambda d: d["recipes"][0]["steps"][0].update(ingredientIds=["no-such-line"])),
        ("I-06", lambda d: d["recipes"][0].update(heroArtId="nodot")),
        ("I-07", lambda d: d["swapClusters"][0].update(reasons=["only one"])),
        ("I-08", lambda d: d["catalog"][0].update(clusterId=d["swapClusters"][0]["id"])),
        ("I-19", lambda d: d["recipes"][0]["steps"][0].update(timerSeconds=3601)),
    ]
    ok = True
    for inv, fn in cases:
        got = invariants(broken(fn))
        if inv not in got:
            print(f"selftest: {inv} was not found (got {got})")
            ok = False
    d = broken(lambda d: d["recipes"][0]["steps"][0].update(pictureId="scene.garden"))
    if not any(p.startswith("RC-13") for p in recipe_rules(d)):
        print("selftest: RC-13 was not found")
        ok = False
    d = broken(lambda d: d["recipes"][0]["steps"][0].update(instruction="Add the spinach."))
    if not any(p.startswith("RC-07") for p in recipe_rules(d)):
        print("selftest: RC-07 was not found")
        ok = False
    d = broken(lambda d: d["recipes"][0]["steps"][0].update(instruction="Add 200 grams now."))
    if not any(p.startswith("RC-06") for p in recipe_rules(d)):
        print("selftest: RC-06 was not found")
        ok = False
    return ok


def main(argv):
    if "--selftest" in argv:
        ok = selftest()
        print("validate_content selftest: " + ("OK" if ok else "FAILED"))
        return 0 if ok else 1
    args = [a for a in argv if not a.startswith("--")]
    path = args[0] if args else str(ROOT / "04-CONTENT/content.json")
    is_main = Path(path).resolve() == (ROOT / "04-CONTENT/content.json").resolve()
    raw, c, problems = validate(path, strict=is_main)
    if is_main:
        canon = json.dumps(c, indent=1, ensure_ascii=False, sort_keys=True) + "\n"
        if raw != canon:
            problems.append("RC-01 the file is not sorted keys, one space of indent and a final newline")
    for p in problems:
        print(p)
    print("validate_content: " + ("OK" if not problems else f"FAILED ({len(problems)})"))
    return 0 if not problems else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
