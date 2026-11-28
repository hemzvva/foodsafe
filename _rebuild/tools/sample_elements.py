#!/usr/bin/env python3
import json, sys, os, collections
from PIL import Image
import numpy as np
ref = "/home/claude/foodsafe/FoodSafe-Project/reference"
d = json.load(open(os.path.join(ref, "SCREEN-COORDINATE-MASTER.json")))
def hexc(rgb): return "#%02X%02X%02X" % tuple(int(round(v)) for v in rgb)
want_types = {"category-tile", "alert", "card", "pill", "chip", "button", "field", "banner", "tab", "status-pill"}
for s in d["screens"]:
    im = Image.open(os.path.join(ref, "rectified", s["id"] + ".jpg")).convert("RGB")
    a = np.asarray(im).astype(np.int32)
    for e in s["elements"]:
        t = e.get("type", "")
        txt = (e.get("text") or "")[:34]
        if t not in want_types and not any(w in (e["id"] or "") for w in ("pill", "badge", "tier", "primary", "cta", "button")):
            continue
        x, y, w, h = [int(round(v)) for v in e["bbox_pt"]]
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, 389), min(y + h, 843)
        if x1 - x0 < 6 or y1 - y0 < 6: continue
        reg = a[y0:y1, x0:x1].reshape(-1, 3)
        q = reg // 16
        key = q[:, 0] * 256 + q[:, 1] * 16 + q[:, 2]
        cnt = collections.Counter(key.tolist())
        top = cnt.most_common(2)
        parts = []
        for k, n in top:
            m = reg[key == k]
            parts.append("%s %2d%%" % (hexc(np.median(m, axis=0)), 100 * n // len(reg)))
        print("%-22s %-14s %-34s %s" % (s["id"][:22], t[:14], txt, "  ".join(parts)))
