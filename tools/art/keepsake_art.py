#!/usr/bin/env python3
"""The pictures of the expeditions' keepsakes (tools/expeditions.py KEEPSAKES): nine small things on one painted sheet,
three places a sheet, cut into one strip of three squares per place, art/keepsakes/<place>.jpg.

    python tools/art/keepsake_art.py                    writes tools/art/art_list/keepsakes.csv (the prompts)
    python tools/art/keepsake_art.py --cut <generated>  cuts <generated>/keepsakes/sheet_<n>.jpg into the strips
    python tools/art/keepsake_art.py --check            exits 1 when a place has no strip or a keepsake no look

Generate (Thomas approved the art of this batch, 2026-12-22; about $0.50):
    python tools/art/openai_batch.py --csv tools/art/art_list/keepsakes.csv --out /mnt/project-files/art/generated \\
        --quality medium --cap 0.80 --ledger /mnt/project-files/art/openai_run/keepsakes_ledger.jsonl
A new place adds a sheet of its own at the end (fill the other rows with a few of its things again): never move a place
to another sheet, or its old picture is cut for the wrong one.
"""
import csv
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import expeditions  # noqa: E402

OUT = os.path.join(HERE, "art_list", "keepsakes.csv")
CELL = 224
SHEET = 3   # places on one sheet

LOOKS = {
    "frostmere": ["a small hand bell carved from blue ice", "a single old ice skate with a bone blade", "a frosted iron lantern with a frozen blue flame inside"],
    "starweald": ["a round brass lens with a crack across it and stars inside", "a half unfolded midnight blue star map", "a squat glass inkwell of glowing deep blue ink"],
    "cinderholt": ["a tiny blacksmith hammer", "a glowing orange coal resting in a stone bowl", "a pair of worn black iron tongs"],
    "ashfall_keep": ["a big rusted iron key with a tower shaped handle", "a paper crown with burnt edges", "a raven figurine carved from charred wood"],
    "thornwild": ["a large stubborn acorn with a green ribbon", "a face mask made of tree bark and leaves", "a wooden flute wrapped in thorny vine"],
    "iron_dominion": ["a plain iron medal on a red ribbon", "a polished brass whistle on a cord", "a little painted tin soldier in red and black"],
    "gearhaven": ["a small brass clockwork mouse with a winding key", "a pair of fogged brass goggles", "a copper teapot with gears and a puff of steam"],
    "the_rift": ["a jagged mirror shard with violet light inside", "an old leather boot floating upside down with little motes", "a brass compass with a bent needle and violet glow"],
    "hollowfen": ["a crooked green wax candle with a pale green flame", "a long crooked wooden spoon", "a small plump toad with a bow tie sitting politely"],
    "crimson_reach": ["a red glass rose with sharp thorns", "a chipped silver goblet with dark red wine", "an open red silk folding fan with three small cuts"],
    "saltspire": ["a spiral pink sea shell", "a small sailing ship inside a glass bottle", "an old gold coin crusted with barnacles"],
    "starfall": ["a glowing teal seed in a cracked meteorite", "a small friendly green slime with two dot eyes in a jar", "a bent metal antenna with a blinking bulb"],
    "moonward_isles": ["a dark tea bowl mended with veins of gold", "a round glowing paper lantern", "a white porcelain fox charm with a red cord"],
    "hikari_academy": ["a small enamel school badge with a star", "an open lunch box with neat rice and vegetables", "a pink ribbon tied in a bow"],
    "ashfall_frontier": ["a bent tin star badge with a dent in it", "an old dusty harmonica", "a cowboy boot with a small snake peeking out"],
    "gaslit_veil": ["a porcelain doll with one eye missing", "a silver pocket watch with both hands at midnight", "a single black leather glove"],
    "gilded_necropolis": ["a gold scarab beetle holding a small sun disc", "a black cat statuette with a gold collar", "a sealed clay jar with a carved lid"],
    "drake_clans": ["a large red dragon scale", "a curved carved war horn with bronze bands", "a cracked open empty dragon egg shell"],
    "hollow_carnival": ["a crumpled striped carnival ticket", "a round red clown nose", "a single red balloon on a string"],
    "neon_verge": ["a glowing cyan computer chip", "a steaming paper cup of noodles with neon stripes", "a pair of mirrored visor sunglasses with pink light"],
    "worldspine": ["a round grey boulder with a tiny carved face, bound with rope", "a huge blunt stone tooth", "a tuft of bright green moss with little root legs"],
    "hellbreak": ["a pair of red dice with skull pips and small flames", "a scorched black vinyl record with a red label", "a broken black demon horn with a glowing stump"],
    "varrow_marches": ["a torn half blue half brown banner on a short pole", "a hard square army biscuit", "a silver riding spur"],
    "forgotten_one": ["a faded photograph frame with blurred grey shapes", "a single striped sock", "a crumpled yellow paper note"],
    "void_war": ["a dented white and gold space helmet", "a scratched steel name tag on a chain", "a black metal cube with thin blue glowing lines"],
    "eternal_light": ["a bright glowing white feather", "a slightly bent golden halo ring", "a small white prayer book with a gold clasp"],
    "reign_of_torment": ["one broken link of a heavy black chain", "a long cold iron nail with a pale blue shine", "a small oval hand mirror with a dark ornate frame"],
    "final_revelation": ["a golden trumpet with a cloth stuffed in the bell", "a large hourglass with the sand standing still", "a round red wax seal with a spiral on parchment"],
}
STYLE = ("painted dark fantasy game item icons, rich warm rim light, soft painterly brushwork, every object clear and centred in its "
         "own cell with plenty of empty space around it, plain flat very dark navy background, no text, no letters, no frames, no lines "
         "between the cells")
NEGATIVE = "text, letters, watermark, borders, grid lines, hands, people"


def sheets():
    ids = list(expeditions.KEEPSAKES)
    return [ids[i:i + SHEET] for i in range(0, len(ids), SHEET)]


def filled(places):
    """The last sheet has fewer places: they fill its other rows again, so its cells stay as big as the others."""
    return [places[i % len(places)] for i in range(SHEET)]


def rows():
    out = []
    for n, places in enumerate(sheets()):
        words = ["top left", "top middle", "top right", "middle left", "centre", "middle right", "bottom left", "bottom middle", "bottom right"]
        things = [t for p in filled(places) for t in LOOKS[p]]
        listing = "; ".join("%s: %s" % (w, t) for w, t in zip(words, things))
        out.append(["keepsakes", "sheet_%d" % n, "Keepsakes " + ", ".join(places), "keepsakes/sheet_%d.jpg" % n, "1024x1024",
                    "nine separate small objects laid out in an even 3 by 3 grid, " + listing + ". " + STYLE, NEGATIVE])
    return out


def write_csv():
    with open(OUT, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["category", "id", "name", "file", "size", "prompt", "negative"])
        w.writerows(rows())
    print("wrote", OUT)


def edge(im, x0, x1, at, reach):
    """The emptiest row near `at` between two columns: where one thing ends and the one below it begins."""
    from PIL import ImageStat
    best, where = None, at
    for y in range(max(0, at - reach), min(im.height - 2, at + reach), 2):
        spread = sum(ImageStat.Stat(im.crop((x0, y, x1, y + 2))).stddev) + abs(y - at) * 0.01
        if best is None or spread < best:
            best, where = spread, y
    return where


def cut(src):
    from PIL import Image
    os.makedirs(os.path.join(ROOT, "art", "keepsakes"), exist_ok=True)
    for n, places in enumerate(sheets()):
        path = os.path.join(src, "keepsakes", "sheet_%d.jpg" % n)
        if not os.path.exists(path):
            continue
        im = Image.open(path).convert("RGB")
        side = im.width // 3
        back = im.getpixel((4, 4))
        for y, p in enumerate(places):
            strip = Image.new("RGB", (CELL * 3, CELL), back)
            for x in range(3):
                x0, x1 = side * x, side * (x + 1)
                top = 0 if y == 0 else edge(im, x0, x1, side * y, side // 5)
                bottom = im.height if y == 2 else edge(im, x0, x1, side * (y + 1), side // 5)
                part = im.crop((x0, top, x1, bottom))
                k = CELL / max(part.size)
                part = part.resize((round(part.width * k), round(part.height * k)), Image.LANCZOS)
                strip.paste(part, (CELL * x + (CELL - part.width) // 2, (CELL - part.height) // 2))
            strip.save(os.path.join(ROOT, "art", "keepsakes", p + ".jpg"), quality=86, optimize=True)
    print("cut %d sheets" % len(sheets()))


def check():
    out = ["no look for the keepsakes of " + p for p in expeditions.KEEPSAKES if len(LOOKS.get(p, [])) != 3]
    return out + ["no picture: art/keepsakes/%s.jpg" % p for p in expeditions.KEEPSAKES
                  if not os.path.exists(os.path.join(ROOT, "art", "keepsakes", p + ".jpg"))]


if __name__ == "__main__":
    if "--check" in sys.argv:
        problems = check()
        print("\n".join(problems) or "keepsake pictures ok")
        sys.exit(1 if problems else 0)
    elif "--cut" in sys.argv:
        cut(sys.argv[sys.argv.index("--cut") + 1])
    else:
        write_csv()
