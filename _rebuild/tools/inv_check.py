import json, re, sys, hashlib
from decimal import Decimal

UNITS = {"g": "mass", "ml": "volume", "L": "volume", "pcs": "piece", "cloves": "clove"}
ZONES = {"pantry", "fridge", "freezer"}
CATS = {"vegetables", "fruits", "dairy", "grains", "proteins", "others"}
ID = re.compile(r"^[a-z][a-z0-9-]{0,39}$")
ART = re.compile(r"^[a-z0-9-]+\.[a-z0-9-]+$")
DEC = re.compile(r"^[0-9]+(\.[0-9]{1,6})?$")

def decs(s, maxdec):
    if not isinstance(s, str) or not DEC.match(s): return None
    d = Decimal(s)
    if len(s.split(".")[1]) > maxdec if "." in s else False: return None
    return d

def check(c):
    bad = set()
    ings = {i["id"]: i for i in c["catalog"]}
    ids = [i["id"] for i in c["catalog"]]; rids = [r["id"] for r in c["recipes"]]; cids = [k["id"] for k in c["swapClusters"]]
    for lst in (ids, rids, cids):
        if len(set(lst)) != len(lst) or not all(ID.match(x) for x in lst): bad.add("I-01")
    clusters = {k["id"]: k for k in c["swapClusters"]}
    for i in c["catalog"]:
        d = decs(i["defaultQuantity"], 2)
        if (not i["name"].strip() or i["category"] not in CATS or i["defaultUnit"] not in UNITS or i["defaultZone"] not in ZONES
                or i["typicalShelfDays"] < 1 or d is None or d <= 0 or any(not a.strip() for a in i["aliases"])
                or (i["clusterId"] is not None and i["clusterId"] not in clusters)):
            bad.add("I-02")
        if not ART.match(i["artId"]): bad.add("I-06")
    used_units = {}
    for r in c["recipes"]:
        seen = set()
        if not r["title"].strip() or r["baseServings"] < 1 or r["totalMinutes"] < 1 or not r["steps"] or not any(not l["isOptional"] for l in r["ingredients"]): bad.add("I-04")
        if not ART.match(r["heroArtId"]): bad.add("I-06")
        for l in r["ingredients"]:
            d = decs(l["amount"], 2)
            if l["ingredientId"] not in ings or l["ingredientId"] in seen or d is None or d <= 0 or l["unit"] not in UNITS: bad.add("I-03")
            seen.add(l["ingredientId"])
            used_units.setdefault(l["ingredientId"], set()).add(l["unit"])
        for s in r["steps"]:
            sids = s["ingredientIds"]
            if (not s["title"].strip() or not s["instruction"].strip() or len(set(sids)) != len(sids) or any(x not in seen for x in sids)
                    or ("timerSeconds" in s and (not isinstance(s["timerSeconds"], int) or s["timerSeconds"] < 1))): bad.add("I-05")
            if not ART.match(s["pictureId"]): bad.add("I-06")
            if "timerSeconds" in s and s["timerSeconds"] >= 3600 and s["timerSeconds"] % 60: bad.add("I-19")
    for k in c["swapClusters"]:
        m = k["memberIds"]
        if len(m) < 2 or len(set(m)) != len(m) or any(x not in ings for x in m) or len(k["reasons"]) != 2 or any(not t.strip() for t in k["reasons"]): bad.add("I-07")
        for i in c["catalog"]:
            if (i["clusterId"] == k["id"]) != (i["id"] in m): bad.add("I-08")
    triples = set()
    for f in c["swapFactors"]:
        a, b = f["fromId"], f["toId"]
        t = (a, f["fromUnit"], b)
        d = decs(f["toAmountPerFromUnit"], 6)
        ca = ings.get(a, {}).get("clusterId"); cb = ings.get(b, {}).get("clusterId")
        if (a == b or ca is None or ca != cb or d is None or d <= 0 or f["toUnit"] not in UNITS or f["fromUnit"] not in UNITS
                or b not in ings or UNITS[f["toUnit"]] != UNITS[ings[b]["defaultUnit"]] or t in triples): bad.add("I-09")
        triples.add(t)
    for k in c["swapClusters"]:
        for a in k["memberIds"]:
            for u in used_units.get(a, ()):
                for m in k["memberIds"]:
                    if m != a and a in ings and m in ings and UNITS[u] != UNITS[ings[m]["defaultUnit"]] and (a, u, m) not in triples:
                        bad.add("I-10")
    return sorted(bad)

contents = {}
c1 = json.load(open("/home/claude/foodsafe/FoodSafe-Build-Kit/03-ENGINEERING/fixtures/c1.json"))
contents["c1.json"] = c1
v = json.load(open("/home/claude/foodsafe/FoodSafe-Build-Kit/03-ENGINEERING/fixtures/rules-vectors.json"))
for rule, cases in v["rules"].items():
    for case in cases:
        i = case["input"]
        if isinstance(i, dict) and "content" in i:
            h = hashlib.sha1(json.dumps(i["content"], sort_keys=True).encode()).hexdigest()[:8]
            contents.setdefault("inline-" + h, i["content"])
            contents["inline-" + h + "-first-seen"] = rule + ": " + case["name"][:60] if ("inline-" + h + "-first-seen") not in contents else contents["inline-" + h + "-first-seen"]
for k, c in contents.items():
    if isinstance(c, dict) and "catalog" in c:
        print(k, "->", check(c) or "ok", "| recipes", len(c["recipes"]), "ings", len(c["catalog"]), "clusters", [(x["id"], x["memberIds"]) for x in c["swapClusters"]], "factors", len(c["swapFactors"]))
    else:
        print("   ", k, c)
