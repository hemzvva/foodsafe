def lin(c):
    c /= 255
    return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
def lum(h):
    h = h.lstrip("#"); r, g, b = (int(h[i:i+2], 16) for i in (0, 2, 4))
    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
def ratio(a, b):
    la, lb = lum(a), lum(b)
    if la < lb: la, lb = lb, la
    return (la + 0.05) / (lb + 0.05)
surf = dict(paper="#F6EAD7", card="#FAF1DE", cardSunk="#EDE4D3", green="#47705A",
            greenWash="#DCE4C4", coralWash="#F8D8CB", amberWash="#FBE6C7", blueWash="#DAE9EC")
text = dict(ink="#282E28", inkSoft="#6B604F", greenDeep="#2E6A4F", coralText="#9E4033", amberText="#8A5A14", blueText="#3A6680", onGreen="#FBF4E5")
lines = dict(lineStrong="#827460", lineSoft="#BFB19A", lineCategory="#B5A58D", greenStroke="#2E6A4F")
print("TEXT x SURFACE")
for t, th in text.items():
    print(f"{t:10s}", "  ".join(f"{s}:{ratio(th, sh):5.2f}" for s, sh in surf.items()))
print("LINES x SURFACE (non-text, 3:1 wanted for control boundaries)")
for t, th in lines.items():
    print(f"{t:13s}", "  ".join(f"{s}:{ratio(th, sh):5.2f}" for s, sh in surf.items() if s in ("paper","card","cardSunk")))
