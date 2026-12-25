#!/bin/bash
# Copyright © 2026 Jack Lusher. All rights reserved.
# Usage: scripts/rings-covers.sh <offer>...   Shoots each offer's promoted-purchase image (`shots.sh promo-<offer>`,
# `PromoArt`) and cuts it to its bezel as the rings' cover, Sources/Assets.xcassets/RingsCover-<offer>.imageset: 300 px
# square, clear outside the disc. An offer is a pack's prefix or "everypack" (needs Pillow).
set -euo pipefail
cd "$(dirname "$0")/.."
[ $# -gt 0 ] || { sed -n '3,5s/^# //p' "$0" >&2; exit 2; }
python3 -c 'import PIL' 2>/dev/null || { echo "needs Pillow: python3 -m pip install Pillow" >&2; exit 1; }
for offer in "$@"; do
  scripts/shots.sh "promo-$offer"
  python3 -I - "$offer" <<'PY'
import json, os, sys
from PIL import Image, ImageDraw

offer = sys.argv[1]
im = Image.open(f"shots/promo-{offer}.png").convert("RGB")
w, h = im.size
# The bezel stands alone on black at the shot's middle; the status bar and home bar are left out.
mid = im.convert("L").point(lambda v: 255 if v > 30 else 0).crop((0, (h - w) // 2, w, (h + w) // 2))
l, t, r, b = mid.getbbox()
t, b = t + (h - w) // 2, b + (h - w) // 2
if abs((r - l) - (b - t)) > 4:
    sys.exit(f"rings-covers: {offer}'s bezel is not round in the shot: {r - l} x {b - t} px")
disc = im.crop((l, t, r, b)).resize((300, 300), Image.LANCZOS)
mask = Image.new("L", (1200, 1200), 0)
ImageDraw.Draw(mask).ellipse((2, 2, 1197, 1197), fill=255)
disc.putalpha(mask.resize((300, 300), Image.LANCZOS))
folder = f"Sources/Assets.xcassets/RingsCover-{offer}.imageset"
os.makedirs(folder, exist_ok=True)
disc.save(f"{folder}/cover.png", optimize=True)
with open(f"{folder}/Contents.json", "w") as f:
    json.dump({"images": [{"filename": "cover.png", "idiom": "universal"}], "info": {"author": "xcode", "version": 1}},
              f, indent=2, separators=(",", " : "))
    f.write("\n")
print(folder)
PY
done
