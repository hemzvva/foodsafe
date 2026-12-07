#!/usr/bin/env python3
"""Doubt test: which ingredient cutouts are pale against the card colour?

For each PNG with alpha, take the opaque pixels (alpha >= 200), compute
  - mean colour contrast against the card surface (WCAG ratio),
  - the share of opaque pixels whose contrast against the card is below 1.3 (nearly invisible),
  - the dark outline share: opaque pixels with contrast >= 3.0 (a drawn outline keeps the shape readable).
A cutout is 'pale' when its outline share is small. Stdlib + Pillow + numpy (working tool, not shipped).
"""
import sys, os, glob, json
from PIL import Image
import numpy as np

CARD = (0xFA, 0xF1, 0xDE)

def lin(c):
    c = c / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)

def lum(rgb):
    rgb = np.asarray(rgb, dtype=np.float64)
    return 0.2126 * lin(rgb[..., 0]) + 0.7152 * lin(rgb[..., 1]) + 0.0722 * lin(rgb[..., 2])

LC = float(lum(np.array(CARD)))

def contrast_vs_card(l):
    hi = np.maximum(l, LC); lo = np.minimum(l, LC)
    return (hi + 0.05) / (lo + 0.05)

def analyse(path):
    im = Image.open(path).convert("RGBA")
    a = np.asarray(im).astype(np.float64)
    mask = a[..., 3] >= 200
    n = int(mask.sum())
    if n == 0:
        return None
    rgb = a[..., :3][mask]
    c = contrast_vs_card(lum(rgb))
    return {
        "opaque_px": n,
        "mean_rgb": "#%02X%02X%02X" % tuple(int(round(v)) for v in rgb.mean(axis=0)),
        "median_contrast": round(float(np.median(c)), 2),
        "share_below_1.3": round(float((c < 1.3).mean()), 3),
        "outline_share_ge_3": round(float((c >= 3.0).mean()), 3),
        "p10_contrast": round(float(np.percentile(c, 10)), 2),
        "p90_contrast": round(float(np.percentile(c, 90)), 2),
    }

if __name__ == "__main__":
    root = sys.argv[1]
    rows = []
    for kind in ("ingredients", "categories", "spots"):
        for f in sorted(glob.glob(os.path.join(root, kind, "*.png"))):
            r = analyse(f)
            if r:
                r["file"] = os.path.relpath(f, root)
                rows.append(r)
    rows.sort(key=lambda r: r["outline_share_ge_3"])
    print("%-32s %8s %8s %8s %8s %8s" % ("file", "mean", "medC", "<1.3", "outl>=3", "p10"))
    for r in rows[:22]:
        print("%-32s %8s %8.2f %8.3f %8.3f %8.2f" % (r["file"], r["mean_rgb"], r["median_contrast"], r["share_below_1.3"], r["outline_share_ge_3"], r["p10_contrast"]))
    print("...")
    print("total files:", len(rows))
    json.dump(rows, open(sys.argv[2], "w"), indent=1) if len(sys.argv) > 2 else None
