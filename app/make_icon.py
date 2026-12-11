"""Draws app/icon.png (1024x1024), the app icon: the template's accent blue in the macOS
rounded square, with a white card showing a checked item and two lines, like the example app.
Only needed to change the icon's design or colors; build.sh just uses the PNG. Needs Pillow, which the
template doesn't install:  python make_icon.py icon.png   (from a Python that has Pillow)"""

import sys

from PIL import Image, ImageDraw, ImageFilter

S = 1024
TOP, BOTTOM = (79, 140, 240), (31, 86, 190)      # lighter and darker versions of --accent #2f6fdb
CARD = (255, 255, 255)
LINE = (205, 216, 235)
CHECK_BG = (47, 111, 219)

img = Image.new("RGBA", (S, S), (0, 0, 0, 0))

# macOS icon grid: the rounded square sits at 100..924, with a soft shadow under it.
pad, radius = 100, 185
shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(shadow).rounded_rectangle((pad, pad + 14, S - pad, S - pad + 14), radius, fill=(0, 0, 0, 110))
img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(18)))

grad = Image.new("RGBA", (S, S))
gd = ImageDraw.Draw(grad)
for y in range(S):
    t = y / (S - 1)
    gd.line((0, y, S, y), fill=tuple(round(a + (b - a) * t) for a, b in zip(TOP, BOTTOM)) + (255,))
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle((pad, pad, S - pad, S - pad), radius, fill=255)
img.paste(grad, (0, 0), mask)

# The card, with its own soft shadow.
cx0, cy0, cx1, cy1 = 250, 270, 774, 754
card_shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(card_shadow).rounded_rectangle((cx0, cy0 + 16, cx1, cy1 + 16), 56, fill=(10, 30, 80, 90))
img.alpha_composite(card_shadow.filter(ImageFilter.GaussianBlur(20)))
d = ImageDraw.Draw(img)
d.rounded_rectangle((cx0, cy0, cx1, cy1), 56, fill=CARD)

# Three rows: a checked box with a long line, then two empty boxes with shorter lines.
rows = [(366, True, 270), (512, False, 230), (658, False, 180)]
for y, checked, length in rows:
    bx0, by0, bx1, by1 = 318, y - 44, 406, y + 44
    if checked:
        d.rounded_rectangle((bx0, by0, bx1, by1), 22, fill=CHECK_BG)
        d.line([(bx0 + 22, y + 2), (bx0 + 41, y + 22), (bx1 - 18, by0 + 26)], fill=CARD, width=16, joint="curve")
    else:
        d.rounded_rectangle((bx0, by0, bx1, by1), 22, outline=LINE, width=12)
    d.rounded_rectangle((452, y - 16, 452 + length, y + 16), 16, fill=CHECK_BG if checked else LINE)

img.save(sys.argv[1])
print("saved", sys.argv[1])
