#!/usr/bin/env python3
"""Pictures of the spare star sets (tools/star_sets.py): a signature card and a painted battle effect for each set.

    python tools/art/star_set_art.py --csv /tmp/sets.csv [only=<champion id part>,...]
    python tools/art/openai_batch.py --csv /tmp/sets.csv --only cards --quality medium --cap 60 --tag star_sets \
        --out /mnt/project-files/art/star_sets/generated --ledger /mnt/project-files/art/openai_run/star_sets_ledger.jsonl
    ... the same with --only vfx --quality low
    python tools/art/star_set_art.py --shrink /mnt/project-files/art/star_sets/generated

The words of each picture are the look and the effect line of the design (tools/star_set_designs/). Thomas's budget for
all of it is $60 (2026-12-24). The star powers themselves use the pictures the champion already has.
"""
import csv
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import star_sets  # noqa: E402
import vfx_art  # noqa: E402
from make_art_list import STYLE, ANIME_STYLE, NEGATIVE  # noqa: E402

ROOT = star_sets.sr.ROOT


def effect_id(cid, number):
    return "set_%s_%d" % (cid.replace(":", "--").replace("champ_", ""), number)


def card_id(champs, cid, number):
    pack, short = champs[cid]["card"].split(":", 1)
    return "%s:set_%s_%d" % (pack, short, number)


def rows(only=()):
    designs = star_sets.read_designs()[0]
    champs = star_sets.sr._load("champions")
    for cid, sets in designs.items():
        if only and not any(o in cid for o in only):
            continue
        style = ANIME_STYLE if champs[cid].get("region") == "Hikari Academy" else STYLE
        for n, s in sorted(sets.items()):
            if s.card:
                yield {"category": "cards", "id": card_id(champs, cid, n), "size": "896x1152",
                       "prompt": s.card[-2] + ", " + style, "negative": NEGATIVE,
                       "file": "cards/%s.jpg" % card_id(champs, cid, n).replace(":", "--")}
            if s.effect:
                yield {"category": "vfx", "id": effect_id(cid, n), "size": "1024x1024",
                       "prompt": s.effect[:1].upper() + s.effect[1:] + ". " + vfx_art.STYLE, "negative": vfx_art.NEGATIVE,
                       "file": "vfx/%s.jpg" % effect_id(cid, n)}


EFFECT_PX = 384   # an effect is drawn 170 to 340 px wide; at 512 these 594 would add 9 MB to the phone's APK


def shrink(src, redo=False):
    """Cards at the art folder's display size, effects as battle elements (tools/art/vfx_art.py cleans their black)."""
    from PIL import Image, ImageDraw, ImageFilter
    import shrink_art
    made = len(shrink_art.shrink(src, "cards", {r["id"] for r in rows() if r["category"] == "cards"}, redo))
    for r in rows():
        path = os.path.join(src, "vfx", r["id"] + ".jpg")
        out = os.path.join(vfx_art.OUT, r["id"] + ".webp")
        if r["category"] != "vfx" or not os.path.exists(path) or os.path.exists(out) and not redo:
            continue
        img = Image.open(path).convert("RGB").resize((EFFECT_PX, EFFECT_PX), Image.LANCZOS)
        img = img.point(lambda v: 0 if v < 10 else int((v - 10) * 255 / 245))   # the JPEG's near-black floor
        mask = Image.new("L", img.size, 0)
        m = EFFECT_PX // 40
        ImageDraw.Draw(mask).rectangle([m, m, EFFECT_PX - m, EFFECT_PX - m], fill=255)
        img = Image.composite(img, Image.new("RGB", img.size), mask.filter(ImageFilter.GaussianBlur(m)))
        img.save(out, "WEBP", quality=80, method=6)
        made += 1
    vfx_art.lossy_imports()
    return made


def missing():
    """Every set's card and effect without a picture in the game."""
    return [r["id"] for r in rows() if not os.path.exists(
        os.path.join(ROOT, "art", r["file"]) if r["category"] == "cards" else os.path.join(vfx_art.OUT, r["id"] + ".webp"))]


def main(argv):
    if "--shrink" in argv:
        print("%d pictures written, %d still missing" % (shrink(argv[argv.index("--shrink") + 1], "--redo" in argv), len(missing())))
    only = [x for a in argv if a.startswith("only=") for x in a[5:].split(",")]
    if "--csv" in argv:
        with open(argv[argv.index("--csv") + 1], "w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=["category", "id", "size", "prompt", "negative", "file"])
            w.writeheader()
            todo = list(rows(only))
            w.writerows(todo)
        print("%d pictures" % len(todo))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
