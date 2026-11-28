#!/usr/bin/env python3
"""WCAG 2.x contrast of text colours on every surface they can sit on (stdlib only).

Usage: python3 -I contrast_matrix.py
Prints the matrix for three token sets: the friend's plan, the test app, and the kit candidates.
"""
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

SETS = {
 "friend plan": {
   "surfaces": {"paper": "#F7EEDC", "card": "#FAF2E1", "cardSunk": "#EEE4CE",
                "greenWash": "#DCE4C4", "coralWash": "#F8D8CB", "amberWash": "#FBE6C7", "blueWash": "#DAE9EC"},
   "text": {"ink": "#282E28", "inkSoft": "#6B604F", "greenDeep": "#2E6A4F", "coralText": "#9E4033",
            "amberText": "#8A5A14", "blueText": "#3A6680"},
   "fills": {"green": ("#47705A", "#FBF4E5")},
 },
 "test app (light)": {
   "surfaces": {"paper": "#F3ECDC", "card": "#FBF7EE", "cardSunk": "#EEE6D3",
                "greenWash": "#DCE7D1", "coralWash": "#F7DBCE", "amberWash": "#F5E4C1", "blueWash": "#DCE5EA"},
   "text": {"ink": "#2C3830", "inkSoft": "#6F6B5D", "greenDeep": "#2F5A3D", "coral": "#C4523B",
            "amber": "#A86D17", "blue": "#4C6B83"},
   "fills": {"green": ("#3D6B4C", "#FBF7EE")},
 },
}

def show(name, s):
    print("=== " + name)
    names = list(s["surfaces"])
    print("%-11s" % "text" + "".join("%11s" % n for n in names))
    for tn, tv in s["text"].items():
        row = "%-11s" % tn
        for sn in names:
            r = ratio(tv, s["surfaces"][sn])
            row += "%8.2f %s" % (r, "ok" if r >= 4.5 else "--")
        print(row)
    for fn, (fill, label) in s["fills"].items():
        print("button label on %s: %.2f" % (fn, ratio(label, fill)))

if __name__ == "__main__":
    for n, s in SETS.items():
        show(n, s)
