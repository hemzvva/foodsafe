#!/usr/bin/env python3
"""Sample dominant colours of the rectified mockup screens (390x844)."""
import sys, glob, os, collections
from PIL import Image
import numpy as np

root = sys.argv[1]
files = sorted(glob.glob(os.path.join(root, "*.jpg")))
def hexc(rgb): return "#%02X%02X%02X" % tuple(int(round(v)) for v in rgb)

allpix = []
for f in files:
    im = Image.open(f).convert("RGB")
    a = np.asarray(im).reshape(-1, 3).astype(np.int32)
    allpix.append(a)
    # bin to 8 levels per channel (32-step) and take the 6 most frequent bins, refine by median
    q = (a // 16)
    key = q[:,0]*256 + q[:,1]*16 + q[:,2]
    cnt = collections.Counter(key.tolist())
    top = cnt.most_common(6)
    out = []
    for k, n in top:
        m = a[key == k]
        out.append("%s %4.1f%%" % (hexc(np.median(m, axis=0)), 100.0*n/len(a)))
    print(os.path.basename(f), "|", "  ".join(out))
A = np.concatenate(allpix)
q = A // 16
key = q[:,0]*256 + q[:,1]*16 + q[:,2]
cnt = collections.Counter(key.tolist())
print("ALL SCREENS")
for k, n in cnt.most_common(12):
    m = A[key == k]
    print(" ", hexc(np.median(m, axis=0)), "mean", hexc(m.mean(axis=0)), "%.1f%%" % (100.0*n/len(A)))
