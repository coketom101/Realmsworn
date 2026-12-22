#!/usr/bin/env python3
"""The paintings of the Encroaching Dark (src/progression/encroaching_dark.gd): every place of the world map once more,
swallowed by the Dark, the Heart it comes from, the icons of its curses, and the dawn perks' icons.

    python tools/art/dark_art.py                    writes tools/art/art_list/dark.csv (the prompts)
    python tools/art/dark_art.py --cut <generated>  shrinks <generated>/dark/<place>.jpg to art/dark/<place>.jpg and the
                                                    curse icons to art/powers/base--dark_<curse>.jpg
    python tools/art/dark_art.py --perks            puts the dawn perks' icons together from the painted region crests
                                                    (art/region_crests; no picture is bought for them)
    python tools/art/dark_art.py --check            exits 1 when a place, a curse or a perk has no picture

Generate (Thomas approved the art of this feature, 2026-12-22, about $1.50):
    python tools/art/openai_batch.py --csv tools/art/art_list/dark.csv --out /mnt/project-files/art/generated \
        --quality medium --cap 1.50 --ledger /mnt/project-files/art/openai_run/dark_ledger.jsonl
(--quality low for the rows of category "powers": give their ids with --ids-file.)

The places are those of assets/maps/world_maps.json: a new place needs a LANDS row (or one in tools/art/region_art.py
for its region) and its painting. Our own lands only: no franchise places, names or styles in the prompts.
"""
import csv
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
import region_art  # noqa: E402

OUT = os.path.join(HERE, "art_list", "dark.csv")
WIDTH = 1152
ICON = 512
PERK = 384

# Places whose region has no row in region_art.REGIONS.
LANDS = {
    "ashfall_keep": "a huge black castle on a burnt hill above a plain of grey ash, broken gatehouses, five watchtowers and "
                    "an endless road of cinders leading to it",
    "the_rift": "a wide canyon where the earth has been torn open, floating slabs of rock, broken bridges and ancient stone rings "
                "around a glowing crack in the ground",
    "varrow_marches": "wild borderlands of windswept heath, lonely signposts, old earthworks, ruined border forts and long "
                      "wagon roads under a wide sky",
    "drake_clans": "a land of high cliffs and smoking mountain roosts, clan halls with carved dragon-head beams, huge nests of "
                   "stone and stormy skies crossed by winged drakes",
}
DARK = ("{land}, all of it being swallowed by a living darkness: a towering wall of black and deep violet fog rolling over it, tall "
        "thin shadow shapes standing in the fog, the sun a dim black disc with a thin violet rim, every light gone out except one "
        "small warm lantern far away, dead trees and cold colours, dread and silence")
FRAME = region_art.FRAME
NEGATIVE = region_art.NEGATIVE
HEART = ("the heart of a living darkness: a colossal hollow throne of black glass in the middle of a dead starless plain, an empty "
         "crown floating above it, rivers of black and violet fog flowing out of it in every direction towards tiny distant "
         "lands, one thin crack of golden dawn light on the horizon")
ICON_STYLE = ("dark fantasy game power icon, one clear subject filling the square, painted, black and deep violet with one "
              "cold accent light, strong silhouette, no text, no border")


def places():
    with open(os.path.join(ROOT, "assets", "maps", "world_maps.json"), encoding="utf-8") as f:
        return [p for m in json.load(f)["maps"] for p in m["places"]]


def land_of(place):
    if place["id"] in LANDS:
        return LANDS[place["id"]], region_art.STYLE
    return region_art.REGIONS[place["regions"][0]]


def looks():
    with open(os.path.join(HERE, "dark_looks.json"), encoding="utf-8") as f:
        return json.load(f)


def file_of(power_id):
    return os.path.join("powers", power_id.replace(":", "--") + ".jpg")


def rows():
    out = []
    for p in places():
        land, style = land_of(p)
        out.append(["dark", p["id"], p["name"] + " in the Dark", "dark/%s.jpg" % p["id"], "1536x1024",
                    ", ".join([DARK.format(land=land), FRAME, style]), NEGATIVE])
    out.append(["dark", "heart", "The Heart of the Dark", "dark/heart.jpg", "1536x1024",
                ", ".join([HEART, FRAME, region_art.STYLE]), NEGATIVE])
    for pid, look in looks().items():
        out.append(["powers", pid, pid, file_of(pid), "1024x1024", look + ", " + ICON_STYLE, NEGATIVE])
    return out


def write_csv():
    with open(OUT, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["category", "id", "name", "file", "size", "prompt", "negative"])
        w.writerows(rows())
    print("wrote", OUT)


def cut(src):
    from PIL import Image
    n = 0
    for cat, _id, _name, file, _size, _prompt, _neg in rows():
        path = os.path.join(src, file)
        if not os.path.exists(path):
            continue
        im = Image.open(path).convert("RGB")
        w = WIDTH if cat == "dark" else ICON
        out = os.path.join(ROOT, "art", file)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(out, quality=85, optimize=True)
        n += 1
    print("cut %d pictures" % n)


def dawn_perks():
    """[(power id, place id)] of the perks a freed place gives."""
    with open(os.path.join(ROOT, "assets", "dark", "dark.json"), encoding="utf-8") as f:
        return [(p["perk"], pid) for pid, p in json.load(f)["places"].items()]


# Places whose region has no painted crest: a round cut of the picture of their own road instead (file, middle x, y and
# half the side as parts of the picture's height).
MEDALLIONS = {"ashfall_keep": ("adventures/base--adv_crown_of_ash.jpg", 0.5, 0.45, 0.42),
              "the_rift": ("adventures/base--adv_rift_below.jpg", 0.5, 0.5, 0.45)}


def crest_of(place_id):
    from PIL import Image, ImageDraw
    if place_id not in MEDALLIONS:
        region = next(p for p in places() if p["id"] == place_id)["regions"][0]
        return Image.open(os.path.join(ROOT, "art", "region_crests", region_art.slug(region) + ".png")).convert("RGBA")
    file, x, y, half = MEDALLIONS[place_id]
    im = Image.open(os.path.join(ROOT, "art", file)).convert("RGB")
    r = half * im.height
    im = im.crop((round(x * im.width - r), round(y * im.height - r), round(x * im.width + r), round(y * im.height + r)))
    big = PERK * 2   # drawn at twice the size, so the rim is smooth
    im = im.resize((big, big), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).ellipse((8, 8, big - 8, big - 8), fill=255)
    im.putalpha(mask)
    ImageDraw.Draw(im).ellipse((8, 8, big - 8, big - 8), outline=(226, 184, 96, 255), width=26)
    return im


def make_perks():
    """A golden dawn behind the land's painted crest."""
    import math
    from PIL import Image, ImageChops, ImageDraw, ImageFilter
    for power, place_id in dawn_perks():
        size = PERK
        low = 96   # wide glows are drawn small and scaled up
        sky = Image.new("RGB", (low, low))
        d = ImageDraw.Draw(sky)
        for y in range(low):
            t = y / (low - 1.0)
            top, mid, bottom = (38, 28, 66), (214, 120, 62), (255, 214, 120)
            a, b, u = (top, mid, t / 0.62) if t < 0.62 else (mid, bottom, (t - 0.62) / 0.38)
            d.line([(0, y), (low, y)], fill=tuple(round(a[i] + (b[i] - a[i]) * u) for i in range(3)))
        rays = Image.new("L", (low, low), 0)
        rd = ImageDraw.Draw(rays)
        for k in range(14):
            ang = math.pi * (k + 0.5) / 14.0 + math.pi
            w = 0.05
            pts = [(low / 2, low * 0.86)] + [(low / 2 + math.cos(ang + s) * low * 1.3, low * 0.86 + math.sin(ang + s) * low * 1.3) for s in (-w, w)]
            rd.polygon(pts, fill=90)
        rays = rays.filter(ImageFilter.GaussianBlur(1.6))
        sky = ImageChops.screen(sky, Image.merge("RGB", (rays, rays.point(lambda v: round(v * 0.8)), rays.point(lambda v: round(v * 0.45)))))
        im = sky.resize((size, size), Image.BICUBIC).convert("RGBA")
        crest = crest_of(place_id)
        crest = crest.crop(crest.getchannel("A").getbbox())
        k = size * 0.78 / max(crest.size)
        crest = crest.resize((round(crest.width * k), round(crest.height * k)), Image.LANCZOS)
        pos = ((size - crest.width) // 2, (size - crest.height) // 2)
        glow = Image.new("L", (size, size), 0)
        glow.paste(crest.getchannel("A"), pos)
        glow = glow.resize((low, low)).filter(ImageFilter.GaussianBlur(5)).resize((size, size), Image.BICUBIC)
        im = Image.composite(Image.new("RGBA", (size, size), (255, 236, 170, 255)), im, glow.point(lambda v: round(v * 0.75)))
        im.alpha_composite(crest, pos)
        im.convert("RGB").save(os.path.join(ROOT, "art", file_of(power)), quality=86, optimize=True)
    print("made %d dawn perk icons" % len(dawn_perks()))


def check():
    want = [r[3] for r in rows()] + [file_of(p) for p, _place in dawn_perks()]
    return ["no picture: art/" + f for f in want if not os.path.exists(os.path.join(ROOT, "art", f))]


if __name__ == "__main__":
    if "--check" in sys.argv:
        problems = check()
        print("\n".join(problems) or "dark pictures ok")
        sys.exit(1 if problems else 0)
    elif "--cut" in sys.argv:
        cut(sys.argv[sys.argv.index("--cut") + 1])
    elif "--perks" in sys.argv:
        make_perks()
    else:
        write_csv()
