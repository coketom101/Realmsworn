#!/usr/bin/env python3
"""Painted battle-effect elements (src/ui/vfx/painted_fx.gd, assets/vfx/vfx.json): prompts, CSV and shrinking.

    python tools/art/vfx_art.py --csv /tmp/vfx.csv                      # the art list for openai_batch.py
    python tools/art/openai_batch.py --csv /tmp/vfx.csv --out /mnt/project-files/art/vfx/generated \
        --ledger /mnt/project-files/art/openai_run/vfx_ledger.jsonl --quality high --cap 35 --tag vfx
    python tools/art/vfx_art.py --shrink /mnt/project-files/art/vfx/generated   # -> assets/vfx/elements/<id>.webp
    python tools/art/vfx_art.py --check                                  # every painted element has a prompt

Every element is painted as light (or matter) on a pure black background: the game adds glowing ones onto the
board and uses the brightness of the others as their cover, so no transparent pictures are needed. Prompts describe
the effect only: no characters, no text, nothing from another game or film.
"""
import argparse
import csv
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LIB = os.path.join(ROOT, "assets", "vfx", "vfx.json")
OUT = os.path.join(ROOT, "assets", "vfx", "elements")
BUILTINS = {"soft", "ring", "streak", "streak_v", "spark", "shard", "smoke"}

STYLE = ("Hand-painted dark fantasy game visual effect, rich painterly brushwork with glowing highlights, "
         "isolated and centred on a pure flat black background (#000000) with nothing else in the picture, "
         "the effect fades fully to black well before every edge of the image.")
NEGATIVE = "text, letters, numbers, watermark, logo, frame, border, people, faces, hands, creatures, weapons held, scenery, ground, horizon, gradient background"
SHEET = ("A sprite sheet: a precise 4 by 4 grid of 16 equal square cells on a pure black background, no lines between "
         "cells, each cell shows the same effect at the next moment in time, read left to right then top to bottom, "
         "each frame centred in its own cell and never crossing into the next cell.")

# id -> (size, what to paint). Sheets say so in their text.
ELEMENTS = {
    "impact_burst": ("1024x1024", "A violent impact splash of white-hot and amber light bursting outward from the centre, jagged rays, flying embers and a ragged shock ring, like a heavy blow landing."),
    "slash_arc": ("1536x1024", "A single sweeping crescent slash of bright silver-white light, sharp at both tips and thickest in the middle, trailing fine sparks and a faint motion blur, curving from lower left to upper right."),
    "shatter_shards": ("1024x1024", "Dozens of jagged broken crystal and glass shards exploding outward from the centre, pale gold edges catching the light, small fragments and dust, painted with depth."),
    "smoke_puff": ("1024x1024", "A billowing round cloud of soft grey smoke and dust, curling wisps at the edges, lit faintly from above, painted in soft brushstrokes."),
    "rune_circle": ("1024x1024", "A glowing magic circle seen from straight above: concentric golden rings carved with invented angular runes and star points, thin radiant lines, soft light bloom, perfectly round and flat-on."),
    "light_pillar": ("1024x1536", "A tall vertical pillar of holy golden-white light pouring down from above, bright core, soft rays, floating motes of light, the beam narrowing and fading at the top and the bottom."),
    "flame_wisp": ("1024x1024", "A single tongue of fire rising upward, orange and gold with a white-hot base, curling flickering edges and a few rising embers."),
    "frost_burst": ("1024x1024", "A burst of ice crystals and frost spikes radiating from the centre, pale blue and white, glittering snowflake shards and cold mist."),
    "blast_sheet": ("1024x1024", SHEET + " The effect: a fiery magical explosion that starts as a tiny bright spark, swells into a large ball of orange and gold fire with a white core, then breaks into curling embers and fades to dark wisps in the last frames."),
}


def library():
    with open(LIB, encoding="utf-8") as f:
        return json.load(f)


def check():
    bad = []
    for el in library().get("elements", {}):
        if el not in ELEMENTS:
            bad.append("element %s has no prompt in tools/art/vfx_art.py ELEMENTS" % el)
    for el in ELEMENTS:
        if el not in library().get("elements", {}):
            bad.append("prompt %s is not an element in assets/vfx/vfx.json" % el)
    return bad


def write_csv(path, ids=None):
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["category", "id", "size", "prompt", "negative", "file"])
        w.writeheader()
        for el, (size, what) in ELEMENTS.items():
            if ids and el not in ids:
                continue
            w.writerow({"category": "vfx", "id": el, "size": size, "prompt": what + " " + STYLE,
                        "negative": NEGATIVE, "file": "vfx/%s.jpg" % el})
    print("wrote %s" % path)


def shrink(src_dir, ids=None):
    from PIL import Image, ImageOps
    os.makedirs(OUT, exist_ok=True)
    lib = library().get("elements", {})
    for el in ELEMENTS:
        if ids and el not in ids:
            continue
        src = os.path.join(src_dir, "vfx", el + ".jpg")
        if not os.path.exists(src):
            continue
        img = Image.open(src).convert("RGB")
        cols = int(lib.get(el, {}).get("frames", [1, 1])[0])
        longest = 1024 if cols > 1 else 512
        scale = longest / float(max(img.size))
        if scale < 1.0:
            img = img.resize((round(img.size[0] * scale), round(img.size[1] * scale)), Image.LANCZOS)
        # crush the near-black floor (JPEG noise would show as a faint square when added onto the board)
        img = img.point(lambda v: 0 if v < 10 else int((v - 10) * 255 / 245))
        # and darken the outer rim to black so no painted edge is cut by the quad
        mask = Image.new("L", img.size, 0)
        from PIL import ImageDraw, ImageFilter
        d = ImageDraw.Draw(mask)
        m = max(4, min(img.size) // 40)
        d.rectangle([m, m, img.size[0] - m, img.size[1] - m], fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(m))
        img = Image.composite(img, Image.new("RGB", img.size, (0, 0, 0)), mask) if cols == 1 else img
        out = os.path.join(OUT, el + ".webp")
        img.save(out, "WEBP", quality=85, method=6)
        print("%s %dx%d %d KB" % (el, img.size[0], img.size[1], os.path.getsize(out) // 1024))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--csv", default="")
    ap.add_argument("--shrink", default="")
    ap.add_argument("--ids", default="")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args(argv)
    ids = {x for x in args.ids.split(",") if x}
    if args.check:
        bad = check()
        for b in bad:
            print(b)
        return 1 if bad else 0
    if args.csv:
        write_csv(args.csv, ids)
    if args.shrink:
        shrink(args.shrink, ids)
    return 0


if __name__ == "__main__":
    sys.exit(main())
