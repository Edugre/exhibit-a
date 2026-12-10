"""Draws grid_memo.png: a facilities memo pinned behind the lobby's ticket desk.

HW5 change: the Hall of Arms' grid switches are now hidden fuse boxes behind crates. This memo is the one
clue to them, small enough that it takes the zoom (hold right click) to read from the lobby floor. It never
says how to solve the room, only where the boxes are, so the jammer is still the easy way.
Typed in Courier New from the Windows fonts folder. Run from the repo root:

    python assets/interior/memo/source/make_grid_memo.py
"""
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 620, 877  # A4 proportions
OUT = "assets/interior/memo/grid_memo.png"
PAPER = (236, 230, 212)
INK = (38, 34, 30)
RED = (150, 30, 24)
FONT = "C:/Windows/Fonts/cour.ttf"
FONT_BOLD = "C:/Windows/Fonts/courbd.ttf"

LINES = [
    ("bold", "MEMO - FACILITIES"),
    ("", ""),
    ("", "To:   Night staff"),
    ("", "Re:   Hall of Arms laser grid"),
    ("", ""),
    ("", "The grid's two fuse boxes have"),
    ("", "been moved out of sight, behind"),
    ("", "the big crates on the right-hand"),
    ("", "wall as you go in. One each side"),
    ("", "of the grid."),
    ("", ""),
    ("", "Pull the lever DOWN and HOLD it"),
    ("", "to cut the power. Let go and the"),
    ("", "grid comes straight back on."),
    ("", ""),
    ("", "Do NOT leave them for visitors"),
    ("", "to find."),
    ("", ""),
    ("", "        - M. Daedalus, Facilities"),
]


def main() -> None:
    random.seed(3)
    image = Image.new("RGB", (W, H), PAPER)
    draw = ImageDraw.Draw(image)
    # paper grain and a coffee ring, so it reads as a real sheet and not a UI panel
    for _ in range(25000):
        x, y = random.randrange(W), random.randrange(H)
        shade = random.randint(-12, 6)
        r, g, b = image.getpixel((x, y))
        image.putpixel((x, y), (r + shade, g + shade, b + shade))
    draw.ellipse((40, 740, 170, 860), outline=(196, 170, 130), width=7)
    regular = ImageFont.truetype(FONT, 29)
    bold = ImageFont.truetype(FONT_BOLD, 38)
    y = 70
    for style, text in LINES:
        font = bold if style == "bold" else regular
        draw.text((48 + random.randint(-1, 1), y), text, font=font, fill=INK)
        y += 50 if style == "bold" else 36
    draw.line((48, 118, W - 48, 118), fill=INK, width=3)
    # red pencil under the important bit
    draw.line((44, 370, 596, 372), fill=RED, width=4)
    # the pin at the top
    draw.ellipse((W // 2 - 14, 18, W // 2 + 14, 46), fill=(170, 30, 30))
    image = image.filter(ImageFilter.GaussianBlur(0.5))
    image.save(OUT)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
