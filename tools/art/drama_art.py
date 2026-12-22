#!/usr/bin/env python3
"""Paintings with real transparency for the battle drama effects (src/ui/drama, 2026-12-22): the marks a fight leaves
on the table (board_scars.gd) and the treasure chest you crack open (reward_chest.gd).

    python tools/art/drama_art.py --make scar_crater,chest_closed --cap 1.0   # paint (OpenAI, transparent PNG)
    python tools/art/drama_art.py --shrink                                    # originals -> assets/vfx/drama/<id>.webp
    python tools/art/drama_art.py --check                                     # every picture is there (tests)

Originals and the ledger stay in /mnt/project-files/art (never in git). After --shrink run
`godot --headless --path . --import`; the .import files are written lossy here.
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import pet_sprites as P  # noqa: E402  (the same call, ledger and clean-up)
from vfx_art import IMPORT_TEXT  # noqa: E402

GEN = "/mnt/project-files/art/drama/generated"
LEDGER = "/mnt/project-files/art/openai_run/drama_ledger.jsonl"
OUT = os.path.join(ROOT, "assets", "vfx", "drama")

STYLE = ("Hand-painted dark fantasy game art, rich painterly brushwork, fully transparent background, a single object "
         "centred with empty margin on every side, no text, no letters, no frame, no people, no creatures.")
MARK = ("A battle damage decal for the dark slate surface of a game table, seen from straight above, irregular torn "
        "outline that thins out to nothing at the edges, no square or round border: ")
CHEST = ("An ornate heavy treasure chest of near-black wood with thick worn gold bands, corner pieces and a round gold "
         "lock with a blue gem, seen from the front and slightly above, warm rim light, ")

PICTURES = {
    "scar_crater": MARK + "a deep blow has punched a jagged black crater into it, long sharp black cracks branch out in every direction, broken slate plates tilt up around the hole with pale chipped edges, a little grey rubble.",
    "scar_crack": MARK + "a slab of it is split by a few very long jagged black cracks that fork and thin out, pale chipped edges along them, small loose stone chips.",
    "scar_burn": MARK + "a charred black scorch mark, soot rays blasted outwards, blistered crust in the middle with thin glowing orange embers in its cracks, grey ash dust.",
    "scar_frost": MARK + "a frozen patch, sharp pale blue ice crystals and frost feathers growing outwards over the stone, a cracked sheet of clear ice in the middle.",
    "scar_acid": MARK + "a pool of toxic green acid that has eaten pits into the stone, glossy bubbles, dripping runs, dark corroded rim.",
    "scar_shadow": MARK + "a stain of living shadow, inky black and deep violet tendrils creeping outwards, a faint purple glow in the middle.",
    "scar_bolt": MARK + "a lightning strike burn, thin branching fern-shaped burn lines scorched black with a faint electric blue glow inside them, a small molten spot in the middle.",
    "scar_light": MARK + "a sun-bleached starburst seared into the stone, long thin pale gold rays, glassy melted gold in the middle, fine cracks.",
    "chest_closed": CHEST + "closed, thin lines of golden light leaking out under the lid.",
    "chest_open": CHEST + "wide open with its lid thrown back, heaped with gold coins and a few gems, bright golden light pouring up out of it.",
}
WIDTH = {"scar": 384, "chest": 640}


def shrink(ids):
    from PIL import Image
    os.makedirs(OUT, exist_ok=True)
    for pid in ids:
        src = os.path.join(GEN, pid + ".png")
        if not os.path.exists(src):
            continue
        img = P._clear_background(Image.open(src).convert("RGBA"))
        box = img.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
        side = max(box[2] - box[0], box[3] - box[1])
        cx, cy = (box[0] + box[2]) // 2, (box[1] + box[3]) // 2
        if pid.startswith("chest"):
            cy = box[3] - side // 2      # both chests stand on the same line
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(img, (side // 2 - cx, side // 2 - cy))
        w = WIDTH[pid.split("_")[0]]
        sq = sq.resize((w, w), Image.LANCZOS)
        out = os.path.join(OUT, pid + ".webp")
        sq.save(out, "WEBP", quality=84, method=6)
        if not os.path.exists(out + ".import"):
            with open(out + ".import", "w", encoding="utf-8") as f:
                f.write(IMPORT_TEXT)
        print("%s %d KB" % (pid, os.path.getsize(out) // 1024))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--make", default="", help="ids (comma separated), or all")
    ap.add_argument("--cap", type=float, default=0.0, help="stop before the ledger total passes this many dollars")
    ap.add_argument("--quality", default="medium", choices=["low", "medium", "high"])
    ap.add_argument("--redo", action="store_true")
    ap.add_argument("--shrink", action="store_true")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    if a.make:
        P.GEN, P.LEDGER, P.SIZE = GEN, LEDGER, "1024x1024"
        P.prompt = lambda pid: PICTURES[pid] + " " + STYLE
        P.make(list(PICTURES) if a.make == "all" else a.make.split(","), a.quality, a.cap, 5, a.redo)
    if a.shrink:
        shrink(PICTURES)
    if a.check:
        missing = [p for p in PICTURES if not os.path.exists(os.path.join(OUT, p + ".webp"))]
        if missing:
            sys.exit("no picture for: " + ", ".join(missing))
        print("ok: %d pictures" % len(PICTURES))


if __name__ == "__main__":
    main()
