import json, re, sys
from decimal import Decimal, ROUND_HALF_UP
sys.path.insert(0, "/tmp/claude-0/-home-claude/0ab719c5-d1ab-5b3b-9e23-682620810c45/scratchpad/build")
from catalog import CATALOG, CLUSTERS
from recipes import RECIPES

OUT = sys.argv[1]
cat = []
for (i, n, c, q, u, z, d, src, st, cl, al) in CATALOG:
    cat.append(dict(id=i, name=n, category=c, defaultQuantity=q, defaultUnit=u, defaultZone=z, typicalShelfDays=d,
                    artId="ingredient." + ("broth" if i == "vegetable-broth" else i), clusterId=cl, starter=st, aliases=al))
rec = []
for r in RECIPES:
    lines = [dict(ingredientId=a, amount=b, unit=u, isOptional=bool(o)) for (a, b, u, o) in r["lines"]]
    steps = []
    for (t, ins, ids, scene, tm) in r["steps"]:
        s = dict(title=t, instruction=ins, ingredientIds=ids, pictureId="scene." + scene)
        if tm: s["timerSeconds"] = tm
        steps.append(s)
    rec.append(dict(id=r["id"], title=r["title"], baseServings=r["base"], totalMinutes=r["minutes"],
                    heroArtId="dish." + r["id"], ingredients=lines, steps=steps))
clusters = [dict(id=i, memberIds=m, reasons=rs) for (i, m, rs) in CLUSTERS]
bundle = dict(catalog=cat, recipes=rec, swapClusters=clusters, swapFactors=[])
json.dump(bundle, open(OUT, "w"), indent=1, ensure_ascii=False, sort_keys=True)
open(OUT, "a").write("\n")

# ---- own checks on top of inv_check
sys.path.insert(0, "/home/claude/foodsafe/_rebuild/tools")
import inv_check
bad = inv_check.check(bundle)
print("inv_check:", sorted(bad) if bad else "OK")
ings = {i["id"]: i for i in cat}
kind = {"g": "m", "ml": "v", "L": "v", "pcs": "p", "cloves": "c"}
problems = []
# lines use the catalog unit kind
for r in rec:
    for l in r["ingredients"]:
        if kind[l["unit"]] != kind[ings[l["ingredientId"]]["defaultUnit"]]:
            problems.append(f'{r["id"]}/{l["ingredientId"]}: unit {l["unit"]} vs catalog {ings[l["ingredientId"]]["defaultUnit"]}')
    ids = {l["ingredientId"] for l in r["ingredients"]}
    used = set()
    for s in r["steps"]:
        for x in s["ingredientIds"]:
            if x not in ids: problems.append(f'{r["id"]}: step id {x} not a line')
            used.add(x)
    for l in r["ingredients"]:
        if l["ingredientId"] not in used: problems.append(f'{r["id"]}: line {l["ingredientId"]} appears in no step')
    if r["baseServings"] > 6: problems.append(r["id"] + ": base > 6")
    # zero display at 1..6 servings
    for l in r["ingredients"]:
        for n in range(1, 7):
            v = Decimal(l["amount"]) * n / Decimal(r["baseServings"])
            if l["unit"] in ("pcs", "cloves"):
                disp = (v * 2).quantize(Decimal(1), rounding=ROUND_HALF_UP) / 2
            elif l["unit"] in ("g", "ml"):
                disp = v if v >= 10 else v.quantize(Decimal("0.1"), rounding=ROUND_HALF_UP)
                if v >= 10: disp = v.quantize(Decimal(1), rounding=ROUND_HALF_UP)
            else:
                disp = v
            if disp == 0: problems.append(f'{r["id"]}/{l["ingredientId"]} reads 0 at {n} servings')
# member names must not appear in step text
members = {"spinach": "spinach", "kale": "kale", "basil": "basil", "parsley": "parsley", "cilantro": "cilantro", "lemon": "lemon",
           "lime": "lime", "cheddar": "cheddar", "mozzarella": "mozzarella", "chickpea": "chickpea", "black bean": "black bean"}
for r in rec:
    for s in r["steps"]:
        txt = (s["title"] + " " + s["instruction"]).lower()
        for k in members:
            if re.search(r"\b" + k, txt): problems.append(f'{r["id"]}/{s["title"]}: names cluster member {k}')
        if re.search(r"\bmilk\b", txt) and "coconut milk" not in txt and "milk or cream" not in txt:
            problems.append(f'{r["id"]}/{s["title"]}: names milk')
        if re.search(r"\bcream\b", txt) and "milk or cream" not in txt:
            problems.append(f'{r["id"]}/{s["title"]}: names cream')
        # digits other than times, temperatures
        for m in re.finditer(r"\d+(?:\.\d+)?", s["instruction"]):
            ctx = s["instruction"][max(0, m.start() - 1): m.end() + 12]
            if not re.search(r"minute|second|hour|°|to \d|more minutes|-", ctx + s["instruction"][m.end():m.end() + 14]):
                problems.append(f'{r["id"]}/{s["title"]}: number {m.group(0)} in text')
# cluster members' units same kind across all their recipe lines and each other (I-10)
for c in clusters:
    ks = {kind[ings[m]["defaultUnit"]] for m in c["memberIds"]}
    if len(ks) != 1: problems.append("cluster " + c["id"] + " mixes kinds")
    for r in rec:
        for l in r["ingredients"]:
            if l["ingredientId"] in c["memberIds"] and kind[l["unit"]] not in ks:
                problems.append(f'I-10 {r["id"]}/{l["ingredientId"]}')
print("recipes:", len(rec), "catalog:", len(cat), "starters:", sum(1 for i in cat if i["starter"]))
print("problems:", len(problems))
for p in problems: print(" -", p)
