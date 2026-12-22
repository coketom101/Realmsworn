"""Draws the two Gilded item pictures in code (no AI art, $0): a gold-foil card on the game's dark ground.

    python tools/art/gilded_icons.py

Writes art/items/base--item_gilded.jpg (units, +1|+1: a star on the card) and
art/items/base--item_gilded_cost.jpg (spells/equipment/landmarks, cost 1 less: a coin on the card).
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SIZE = 512
GOLD_DARK = (122, 82, 18)
GOLD = (222, 172, 58)
GOLD_LIGHT = (255, 236, 160)


def _ground():
    im = Image.new("RGB", (SIZE, SIZE), (14, 12, 20))
    glow = Image.new("L", (SIZE, SIZE), 0)
    d = ImageDraw.Draw(glow)
    for r in range(240, 0, -8):
        d.ellipse((SIZE / 2 - r, SIZE / 2 - r, SIZE / 2 + r, SIZE / 2 + r), fill=int(150 * (1 - r / 240.0)))
    glow = glow.filter(ImageFilter.GaussianBlur(24))
    warm = Image.new("RGB", (SIZE, SIZE), (150, 96, 24))
    return Image.composite(warm, im, glow)


def _card(im):
    w, h = 250, 350
    x0, y0 = (SIZE - w) // 2, (SIZE - h) // 2
    card = Image.new("RGB", (w, h))
    px = card.load()
    for y in range(h):
        for x in range(w):
            # Foil: a diagonal gradient with a few bright bands.
            t = (x * 0.6 + y) / (w * 0.6 + h)
            band = 0.5 + 0.5 * math.sin(t * math.pi * 7.0)
            k = 0.35 + 0.65 * band ** 3
            px[x, y] = tuple(int(GOLD_DARK[i] + (GOLD_LIGHT[i] - GOLD_DARK[i]) * k) for i in range(3))
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), 22, fill=255)
    shadow = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(shadow).rounded_rectangle((x0 + 10, y0 + 16, x0 + w + 10, y0 + h + 16), 22, fill=170)
    shadow = shadow.filter(ImageFilter.GaussianBlur(14))
    im.paste((0, 0, 0), (0, 0), shadow)
    im.paste(card, (x0, y0), mask)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((x0, y0, x0 + w, y0 + h), 22, outline=GOLD_LIGHT, width=5)
    d.rounded_rectangle((x0 + 14, y0 + 14, x0 + w - 14, y0 + h - 14), 14, outline=GOLD_DARK, width=4)
    return (x0 + w // 2, y0 + h // 2)


def _star(d, c, r_out, r_in, fill, outline):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = r_out if i % 2 == 0 else r_in
        pts.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a)))
    d.polygon(pts, fill=fill, outline=outline)


def _sparkles(d):
    for (x, y, r) in [(120, 110, 16), (400, 150, 11), (390, 400, 18), (118, 380, 10)]:
        d.polygon([(x, y - r), (x + r * 0.25, y - r * 0.25), (x + r, y), (x + r * 0.25, y + r * 0.25),
                   (x, y + r), (x - r * 0.25, y + r * 0.25), (x - r, y), (x - r * 0.25, y - r * 0.25)], fill=GOLD_LIGHT)


def make(kind):
    im = _ground()
    c = _card(im)
    d = ImageDraw.Draw(im)
    if kind == "unit":
        _star(d, c, 78, 34, (120, 70, 10), GOLD_LIGHT)
        _star(d, c, 62, 26, GOLD_LIGHT, None)
    else:
        d.ellipse((c[0] - 72, c[1] - 72, c[0] + 72, c[1] + 72), fill=(120, 70, 10), outline=GOLD_LIGHT, width=5)
        d.ellipse((c[0] - 50, c[1] - 50, c[0] + 50, c[1] + 50), outline=GOLD_LIGHT, width=4)
        d.rectangle((c[0] - 26, c[1] - 6, c[0] + 26, c[1] + 6), fill=GOLD_LIGHT)   # a minus: costs 1 less
    _sparkles(d)
    return im


def main():
    out = os.path.join(ROOT, "art", "items")
    for kind, name in [("unit", "base--item_gilded.jpg"), ("cost", "base--item_gilded_cost.jpg")]:
        make(kind).save(os.path.join(out, name), quality=88)
        print("wrote", name)


if __name__ == "__main__":
    main()
