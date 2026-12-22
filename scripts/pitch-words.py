#!/usr/bin/env python3
# Copyright © 2026 Jack Lusher. All rights reserved.
"""The pitch film's words beside the tank (scripts/pitch-film.sh), drawn with Pillow as this ffmpeg has no drawtext.

  pitch-words.py <heading> <line> <out.png>   transparent, 1920 x 1080
  pitch-words.py --disc <out.png>             black outside the glass, over a tank shot's 1040 x 1040
"""
import sys

from PIL import Image, ImageDraw, ImageFont

LEFT, WIDTH, MIDDLE = 1130, 720, 540
SERIF, SANS = "/System/Library/Fonts/NewYorkItalic.ttf", "/System/Library/Fonts/SFNS.ttf"


def wrap(text, font):
    out, line = [], ""
    for word in text.split():
        trial = f"{line} {word}".strip()
        if line and font.getlength(trial) > WIDTH:
            out.append(line)
            line = word
        else:
            line = trial
    return out + [line]


if sys.argv[1] == "--disc":
    mask = Image.new("L", (4160, 4160), 255)
    ImageDraw.Draw(mask).ellipse([4 * v for v in (520 - 481, 527 - 481, 520 + 481, 527 + 481)], fill=0)
    disc = Image.new("RGBA", (1040, 1040), (0, 0, 0, 255))
    disc.putalpha(mask.resize((1040, 1040), Image.LANCZOS))
    disc.save(sys.argv[2])
    sys.exit()

heading, line, path = sys.argv[1:]
head, body = ImageFont.truetype(SERIF, 72), ImageFont.truetype(SANS, 38)
rows = [(t, head, 86, (255, 255, 255)) for t in wrap(heading, head)]
rows += [(t, body, 54, (178, 180, 196)) for t in wrap(line, body)]
image = Image.new("RGBA", (1920, 1080), (0, 0, 0, 0))
draw = ImageDraw.Draw(image)
y = MIDDLE - (sum(r[2] for r in rows) + 24) / 2
for i, (text, font, high, ink) in enumerate(rows):
    if i and font is body and rows[i - 1][1] is head:
        y += 24
    draw.text((LEFT, y), text, font=font, fill=ink)
    y += high
image.save(path)
