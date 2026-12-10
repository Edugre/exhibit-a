"""Draws plinth_footprints.png: two dusty shoe prints, as if someone had stood on the plinth top.

HW5 change: P4 and P5 both needed a hint that the vault's plinths are for standing on. The prints go on the
vault plinths' tops as a Decal (vault_room.tscn). Transparent background; run from the repo root:

    python assets/plates/source/make_footprints.py
"""
import random

from PIL import Image, ImageDraw, ImageFilter

SIZE = 512
OUT = "assets/plates/plinth_footprints.png"
DUST = (96, 86, 74)  # grime: the plinths are pale marble, so light dust would vanish


def sole(draw: ImageDraw.ImageDraw, cx: float, cy: float, flip: bool) -> None:
    """One shoe print, toe up (towards -y in the image), centred on (cx, cy)."""
    lean = -14 if flip else 14  # the ball of the foot sits a little to the outside
    # ball of the foot
    draw.ellipse((cx - 52 + lean, cy - 150, cx + 52 + lean, cy - 10), fill=DUST + (150,))
    # heel
    draw.ellipse((cx - 40, cy + 40, cx + 40, cy + 140), fill=DUST + (150,))
    # tread: darker gaps across the ball and the heel, so it reads as a sole and not a blob
    for y in range(int(cy - 140), int(cy - 15), 16):
        draw.line((cx - 60 + lean, y, cx + 60 + lean, y), fill=(0, 0, 0, 0), width=5)
    for y in range(int(cy + 52), int(cy + 135), 16):
        draw.line((cx - 45, y, cx + 45, y), fill=(0, 0, 0, 0), width=5)


def main() -> None:
    random.seed(7)
    image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    sole(draw, SIZE * 0.36, SIZE * 0.52, flip=False)
    sole(draw, SIZE * 0.64, SIZE * 0.48, flip=True)
    image = image.filter(ImageFilter.GaussianBlur(2.5))
    # scuff it: knock random specks out of the dust so it looks trodden, not stamped
    pixels = image.load()
    for _ in range(9000):
        x, y = random.randrange(SIZE), random.randrange(SIZE)
        r, g, b, a = pixels[x, y]
        pixels[x, y] = (r, g, b, int(a * random.uniform(0.2, 0.8)))
    image.save(OUT)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
