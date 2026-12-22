#!/usr/bin/env python3
"""The pictures of the heist modes (2026-12-22; src/adventure/heist.gd): one per piece of loot and one per mode.

    python tools/art/heist_art.py                     writes tools/art/art_list/heists.csv (the prompts)
    python tools/art/heist_art.py --shrink <dir>      shrinks the generated originals into art/heists and art/backgrounds
    python tools/art/heist_art.py --check             exits 1 when a piece or a mode has no row or no picture

Generate: tools/art/openai_batch.py --csv tools/art/art_list/heists.csv --out /mnt/project-files/art/generated
--quality medium (about $0.035 a picture). A new piece in assets/heists/heists.json needs a LOOT row and its picture
(tests/test_heists.py). Our own things only: no franchise objects, no names in prompts.
"""
import csv
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(HERE, "art_list", "heists.csv")
LOOT_W = 512
MODE_W = 1536

STYLE = ("rich painted dark fantasy illustration, digital oil painting, dramatic light, deep shadows, visible brushwork, "
         "cinematic, high detail, no text")
NEGATIVE = "text, letters, words, numbers, watermark, signature, logo, frame, border, user interface, modern objects"
STILL = ("one single treasure lit by a narrow beam of moonlight in a dark room of a rich old house, centred, seen close, "
         "filling most of the picture, no people, no hands")

LOOT = {
    "coin_purse": "a small soft leather coin purse with a drawstring, half open, a few old gold coins spilling onto dark velvet",
    "pearl_earrings": "a pair of pearl drop earrings with tiny silver leaves lying in an open jewel box lined with blue silk",
    "torn_diary": "a few loose torn pages of an old diary covered in faded ink sketches and unreadable scribbles, tied with a "
                  "black ribbon, on a writing desk beside a snuffed candle",
    "silver_candelabra": "a heavy branching silver candelabra with five burnt-down candles, gleaming on a long dining table",
    "jewelled_goblet": "a golden goblet set with rubies and emeralds standing on a stone shelf, red light glinting through the gems",
    "champions_medal": "a row of old bronze and gold war medals on coloured ribbons hung along a chain, in an open display case",
    "gilded_idol": "a squat gilded idol of a smiling round-bellied toad god, as big as a barrel, on a carved plinth",
    "lost_crown": "a delicate ancient queen's crown of white gold and dark sapphires resting on a worn purple cushion",
    "bronze_bust": "a heavy bronze bust of a proud helmeted warrior on a marble column, green patina in the folds",
    "uncut_gems": "a long roll of black velvet unrolled to show rows of rough uncut gems, violet, green and red, faintly glowing",
    "sealed_reliquary": "an ornate sealed iron and gold reliquary box wrapped in chains and wax seals, violet light leaking "
                        "from its seams, inside an open vault",
    "vault_heart": "a huge faceted crystal heart floating between three curved metal arms in the middle of a round treasure "
                   "vault, the only light in the room, gold piled in the shadows",
}

MODES = {
    "heist": "a hooded thief with a sack over the shoulder balancing along a moonlit slate rooftop of a grand old mansion, "
             "warm lit windows below, a guard with a lantern in the courtyard, a bell tower against a huge pale moon",
    "heist_grand": "the inside of a vast round treasure vault under a fortress, an enormous open vault door of gears and "
                   "locks, mountains of gold and relics, a small hooded thief on a rope coming down from a skylight in a "
                   "shaft of moonlight, red alarm lanterns glowing along the walls",
}


def rows():
    out = []
    names = {p["id"]: p["name"] for p in pieces()}
    for key, look in LOOT.items():
        out.append({"category": "heists", "what": "heist loot", "id": key, "name": names.get(key, key), "file": "heists/%s.jpg" % key,
                    "size": "1024x1024", "shown_as": "a piece of loot on its page and in the bag",
                    "prompt": ", ".join([look, STILL, STYLE]), "negative": NEGATIVE, "pack": "base"})
    for key, look in MODES.items():
        out.append({"category": "backgrounds", "what": "game mode picture", "id": key, "name": key, "file": "backgrounds/%s.jpg" % key,
                    "size": "1536x1024", "shown_as": "the mode's tile (cut to a wide strip around the middle)",
                    "prompt": ", ".join([look, "wide composition with the subject in the middle band of the picture", STYLE]),
                    "negative": NEGATIVE, "pack": "base"})
    return out


def pieces():
    with open(os.path.join(ROOT, "assets/heists/heists.json"), encoding="utf-8") as f:
        d = json.load(f)
    return d["loot"] + d["vault"]


def mode_pictures():
    out = set()
    for path in glob.glob(os.path.join(ROOT, "content/**/modes/*.json"), recursive=True) + glob.glob(os.path.join(ROOT, "content/**/modes.json"), recursive=True):
        with open(path, encoding="utf-8") as f:
            out |= {m.get("art", "heist") for m in json.load(f)["modes"] if m.get("kind") == "heist"}
    return out


def problems():
    ids = {p["id"] for p in pieces()}
    out = ["no LOOT row: " + i for i in sorted(ids - set(LOOT))] + ["LOOT row for a piece that is gone: " + i for i in sorted(set(LOOT) - ids)]
    want = ["heists/%s.jpg" % i for i in sorted(ids)] + ["backgrounds/%s.jpg" % i for i in sorted(mode_pictures())]
    return out + ["no picture: art/" + w for w in want if not os.path.exists(os.path.join(ROOT, "art", w))]


def shrink(src_dir):
    from PIL import Image
    done = 0
    for r in rows():
        src = os.path.join(src_dir, r["file"])
        if not os.path.exists(src):
            continue
        width = LOOT_W if r["category"] == "heists" else MODE_W
        im = Image.open(src).convert("RGB")
        im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)
        dest = os.path.join(ROOT, "art", r["file"])
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        im.save(dest, "JPEG", quality=85, optimize=True, progressive=True)
        done += 1
    print("shrunk %d pictures" % done)


def main(argv):
    if "--check" in argv:
        bad = problems()
        for b in bad:
            print(b)
        print("%d problems" % len(bad))
        return 1 if bad else 0
    if "--shrink" in argv:
        shrink(argv[argv.index("--shrink") + 1])
        return 0
    rs = rows()
    with open(OUT, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rs[0].keys()))
        w.writeheader()
        w.writerows(rs)
    print("wrote %d rows to %s" % (len(rs), OUT))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
