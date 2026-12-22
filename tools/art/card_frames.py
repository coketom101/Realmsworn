"""Card frames (Thomas, 2026-12-22: "a fresh frame for each region and rarity, so a legendary looks legendary at a
glance"). Every region, set and pack has a frame of its own material and ornament, and every rarity a trim that lies
over it. All of it is made in code by tools/art/frame_forge.py: no pictures go in, no AI art, no cost. Every shape is
our own.

    python tools/art/card_frames.py                    writes assets/card_frames/*.png and frames.json (then godot --import)
    python tools/art/card_frames.py only=frostmere     just these (comma separated)
    python tools/art/card_frames.py --imports          after a new frame's first import: how Godot stores it, then import again
    python tools/art/card_frames.py sheet=<out.png>    also a sheet of the whole frames without cards
    python tools/art/card_frames.py --cuts             writes cuts.json again (which parts of the pictures are not empty)
    python tools/art/card_frames.py --check            exits 1 when a region in use has no frame (needs no numpy)
                                                       (tests/test_card_frames.py)

One picture per frame is an atlas of its left half cut into pieces (CELLS); src/ui/card_frame.gd puts them round a card
of any shape and mirrors them, so one small picture serves hand cards, board tiles, lane cards and the full card view.

A new region or set: write a design (a function returning {rails, motif, corner, mid, body}) and add it to FRAMES.
  rails   bars that run right round: (material, profile, from, to[, size]) with depths from the card's edge, 0..22
  motif   a small ornament repeated every 64 px; drawn with u along the edge (centre 0) and v inwards from the edge
  corner  the corner ornament, x and y inwards from the corner (the bottom one is flipped)
  mid     the ornament halfway along each side, and four times round the ring of spells; u, v like motif
Nothing may reach further out than 20 px, nor further in than CELLS allows (the script says when a piece is cut off).
"""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/card_frames"
W, H = 512, 736          # the card a frame is designed on
MARGIN = 24              # how far a piece may stand out over the card's edge
GUT = 6                  # empty pixels round every piece in the atlas, so small copies do not mix neighbours
T = 22                   # how wide the frame's band is
RING_R = 209             # the outer edge of the ring round a spell's picture
RING_SCALE = 0.75

# piece -> [x0, y0, x1, y1] on the design card (left half). "ring" is measured from the ring's centre.
CELLS = {
    "tl": [-24, -24, 128, 176], "bl": [-24, 560, 128, 760],
    "tm": [128, -24, 256, 60], "bm": [128, 664, 256, 760],
    "ts": [128, -24, 256, 36], "bs": [128, 700, 256, 760],
    "ss": [-24, 176, 40, 304], "sm": [-24, 304, 40, 432],
    "ring": [-232, -232, 0, 232],
}
# where each piece lies in the atlas
SPOTS = {"tl": [6, 6], "bl": [6, 218], "ring": [170, 6], "tm": [170, 366], "bm": [356, 6], "ts": [356, 114], "bs": [356, 186],
         "ss": [356, 258], "sm": [426, 258]}
ATLAS = [496, 456]

# region (as in assets/region_icons/regions.json, lower case) -> frame. The Void War's three factions have their own
# frames (src/ui/frame_accents.gd names them), as do cards of no region and Gilded copies.
REGION_FRAMES = {
    "crimson reach": "crimson_reach", "iron dominion": "iron_dominion", "frostmere": "frostmere", "gearhaven": "gearhaven",
    "cinderholt": "cinderholt", "hollowfen": "hollowfen", "saltspire": "saltspire", "starweald": "starweald",
    "thornwild": "thornwild", "gallowmere": "gallowmere", "veilspire": "veilspire", "cinderforge": "cinderforge",
    "thornhollow": "thornhollow", "varrow marches": "varrow_marches", "mirelight fens": "mirelight_fens",
    "oakhallow": "oakhallow", "greywall": "greywall", "the starfall": "starfall", "the moonward isles": "moonward_isles",
    "hikari academy": "hikari_academy", "the ashfall frontier": "ashfall_frontier", "the gaslit veil": "gaslit_veil",
    "the gilded necropolis": "gilded_necropolis", "the drake clans": "drake_clans", "the hollow carnival": "hollow_carnival",
    "the hellbreak": "hellbreak", "the void war": "void_war", "the forgotten one": "forgotten_one", "neon verge": "neon_verge",
    "the worldspine": "worldspine", "reign of torment": "reign_of_torment",
    "order of the eternal light": "eternal_light", "the final revelation": "final_revelation",
}
ACCENT_FRAMES = {"industrial": "void_covenant", "crystal": "void_ascendant", "organic": "void_brood"}
OTHER_FRAMES = ["wayfarer", "gilded"]
RARITIES = ["common", "rare", "epic", "legendary", "champion"]


def frame_names():
    return sorted(set(REGION_FRAMES.values()) | set(ACCENT_FRAMES.values()) | set(OTHER_FRAMES)) + ["rarity_" + r for r in RARITIES]


def cuts(name):
    """The parts of each piece that hold any picture, as [x, y, width, height] from the piece's corner in the atlas: the
    game draws only these. (Most of a corner or a trim is empty, and see-through pixels cost a phone as much as others.)"""
    from PIL import Image
    alpha = Image.open(OUT / (name + ".png")).getchannel("A").point(lambda a: 255 if a > 3 else 0)
    out = {}
    for piece, (x0, y0, x1, y1) in CELLS.items():
        k = RING_SCALE if piece == "ring" else 1.0
        w, h = int((x1 - x0) * k), int((y1 - y0) * k)
        sx, sy = SPOTS[piece]
        whole = alpha.crop((sx, sy, sx + w, sy + h))
        rows = []
        for y in range(0, h, 8):
            box = whole.crop((0, y, w, min(h, y + 8))).getbbox()
            if box:    # two pixels more on each side, for the smaller copies the graphics chip blends from
                rows.append([max(0, box[0] - 2), y, min(w, box[2] + 2), min(h, y + 8)])
        merged = True
        while merged:    # join neighbours while that adds less than a piece's worth of empty pixels
            merged = False
            for i in range(len(rows) - 1):
                a, b = rows[i], rows[i + 1]
                u = [min(a[0], b[0]), a[1], max(a[2], b[2]), b[3]]
                if _area(u) - _area(a) - _area(b) <= 400:
                    rows[i:i + 2] = [u]
                    merged = True
                    break
        out[piece] = [[a[0], a[1], a[2] - a[0], a[3] - a[1]] for a in rows]
    return out


def _area(r):
    return (r[2] - r[0]) * (r[3] - r[1])


def write_cuts():
    lines = ["%s: %s" % (json.dumps(n), json.dumps(cuts(n), separators=(",", ":"))) for n in frame_names() if (OUT / (n + ".png")).exists()]
    (OUT / "cuts.json").write_text("{\n" + ",\n".join(lines) + "\n}\n")


def check():
    regions = json.loads((ROOT / "assets/region_icons/regions.json").read_text())["regions"]
    problems = ["%s: no frame (add it to REGION_FRAMES and a design)" % n for n in regions if n.lower() not in REGION_FRAMES]
    data = json.loads((OUT / "frames.json").read_text()) if (OUT / "frames.json").exists() else {}
    for name in frame_names():
        imp = OUT / (name + ".png.import")
        if not imp.exists() or "mipmaps/generate=true" not in imp.read_text():
            problems.append("%s: import it, then run --imports" % name)
        if not (OUT / (name + ".png")).exists():
            problems.append("%s: no picture in assets/card_frames" % name)
        if not name.startswith("rarity_") and name not in data.get("frames", {}):
            problems.append("%s: not in frames.json" % name)
    held = json.loads((OUT / "cuts.json").read_text()) if (OUT / "cuts.json").exists() else {}
    if not problems and any(held.get(n) != cuts(n) for n in frame_names()):
        problems.append("cuts.json is out of step with the pictures: run card_frames.py --cuts")
    if data and (data.get("cells") != CELLS or data.get("spots") != SPOTS or data.get("regions") != REGION_FRAMES):
        problems.append("frames.json is out of step with this script: run it again")
    return problems


def set_imports():
    """The pictures ship lossy (2 MB in place of 7) and with small copies (mipmaps) for cards drawn small. Run after
    `godot --import` has written the .import files of new frames, then import once more."""
    changed = 0
    for f in OUT.glob("*.png.import"):
        old = f.read_text()
        new = old.replace("compress/mode=0", "compress/mode=1").replace("compress/lossy_quality=0.7", "compress/lossy_quality=0.9").replace("mipmaps/generate=false", "mipmaps/generate=true")
        if new != old:
            f.write_text(new)
            changed += 1
    return changed


def build(only=None, sheet=None):
    import card_frame_designs as designs
    from PIL import Image
    OUT.mkdir(parents=True, exist_ok=True)
    names = [n for n in frame_names() if not only or n in only]
    bodies, halves = {}, []
    if (OUT / "frames.json").exists():
        bodies = json.loads((OUT / "frames.json").read_text()).get("frames", {})
    import concurrent.futures
    with concurrent.futures.ProcessPoolExecutor() as pool:
        for name, body, notes, half in pool.map(designs.make, names):
            halves.append(half)
            if body:
                bodies[name] = {"body": body}
            print(name, *notes)
    bodies = {n: bodies[n] for n in sorted(bodies) if n in frame_names()}
    data = {"schema_version": 1, "card": [W, H], "band": T, "ring": RING_R, "ring_scale": RING_SCALE, "cells": CELLS,
            "spots": SPOTS, "regions": REGION_FRAMES, "accents": ACCENT_FRAMES, "frames": bodies}
    (OUT / "frames.json").write_text(json.dumps(data, indent=1) + "\n")
    write_cuts()
    if sheet:
        designs.sheet(halves, sheet)


if __name__ == "__main__":
    sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
    args = dict(a.split("=", 1) for a in sys.argv[1:] if "=" in a)
    if "--check" in sys.argv:
        found = check()
        print("\n".join(found) or "every region has its frame")
        sys.exit(1 if found else 0)
    if "--cuts" in sys.argv:
        write_cuts()
        sys.exit(0)
    if "--imports" in sys.argv:
        print(set_imports(), "import settings changed")
        sys.exit(0)
    build(args["only"].split(",") if "only" in args else None, args.get("sheet"))
