#!/usr/bin/env python3
"""The painted pieces of forged relics (src/progression/relic_forge.gd): a relic a player designs is drawn from the
vessel its first part names (a horn, a lantern, a crown ...), a chain wreath for its binding and a gem for each rune.

    python tools/art/forge_art.py --make all --cap 1.6      # paint what is missing (OpenAI, transparent PNG)
    python tools/art/forge_art.py --cut                     # cut and shrink into assets/forge/*.webp
    python tools/art/forge_art.py --check                   # every part has its picture (tests)

Vessels are painted one a picture with an empty round socket; gems, chains and boss materials come on sheets. The
sockets are measured by hand in SOCKETS (centre x, y and radius, as shares of the cut picture) and copied into
assets/forge/pieces.json, which the game reads. Full-size pictures stay in /mnt/project-files/art/forge/generated.
"""
import argparse
import concurrent.futures
import json
import os
import sys
import threading
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pet_sprites as P  # noqa: E402  (its cost_of and labelling helpers)
import generate_art as G  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GEN = "/mnt/project-files/art/forge/generated"
LEDGER = "/mnt/project-files/art/openai_run/forge_ledger.jsonl"
OUT = os.path.join(ROOT, "assets", "forge")
VESSEL_PX, CHAIN_PX, GEM_PX, MATERIAL_PX = 384, 384, 176, 128
LOCK = threading.Lock()

STYLE = ("Dark fantasy game item art, richly painted, aged gold and dark metal, crisp silhouette, soft rim light, "
         "fully transparent background, no text, no letters, no people, no hands, no shadow on the ground.")
SOCKET = ("Seen straight from the front, filling the picture. In its very middle sits one large, perfectly round, "
          "EMPTY gem socket: a dark recess with a plain gold rim, about a quarter of the picture wide, with nothing in it.")

VESSELS = {
    "horn": "a curved battle war horn of dark ivory with gold bands, its broad middle facing the viewer",
    "standard": "a small war banner of torn crimson cloth on a gold crossbar with a spear tip",
    "hourglass": "an ornate hourglass of dark bronze and glass with glowing sand",
    "lantern": "an old iron night lantern with a ring handle and smoked glass panes",
    "tome": "a closed heavy spellbook with a dark blue leather cover, metal corners and a clasp",
    "urn": "a cracked black funeral urn with two handles and gold repairs",
    "trophy": "a horned beast skull trophy mounted on a dark wooden shield plaque, the socket set in its forehead",
    "shield": "a battered round tower shield of dark steel with gold rivets",
    "armlet": "a wide scarred bronze arm guard with leather straps",
    "dagger": "a broad ceremonial dagger, point down, with a large round guard where blade and hilt meet",
    "crown": "a tall jagged royal crown of dark gold with a wide front plate",
    "chalice": "a heavy silver goblet with thorn-like ornaments and a wide bowl",
    "key": "a large ornate gate key standing upright, its bow a wide round plate",
    "gauntlet": "an armoured steel gauntlet closed into a fist, seen from the back of the hand, which carries the socket",
}
GEMS = [
    ("might", "a red gem with a clenched armoured fist glowing inside"),
    ("legion", "an orange gem with three small crossed spears glowing inside"),
    ("flame", "a fiery orange gem with a flame inside"),
    ("storm", "a violet gem with a branching lightning bolt inside"),
    ("siege", "a dark steel-grey gem with a cracked tower inside"),
    ("mending", "a soft green gem with a glowing heart inside"),
    ("guard", "a golden gem with a small glowing shield inside"),
    ("frost", "an ice-blue gem with a snowflake inside"),
    ("insight", "a deep blue gem with an open eye inside"),
    ("brood", "a pale teal gem with a small ghostly wisp inside"),
    ("spark", "a bright cyan gem with a four-pointed star inside"),
    ("haste", "a silver gem with a small feathered wing inside"),
    ("wither", "a sickly purple-green gem with a wilted flower inside"),
    ("return", "a black gem with a glowing white spiral inside"),
    ("crownsworn", "a royal magenta gem with a small golden crown inside"),
    ("", "a plain clear crystal"),
]
CHAINS = [
    ("blood", "a ring of thorny dark red vines with drops of blood"),
    ("patient", "a ring of old mossy tree roots"),
    ("swift", "a ring of white and silver feathers"),
    ("lone", "a ring of a single thin black iron chain with one broken link"),
    ("crowd", "a ring of many braided coloured ribbons and small bells"),
    ("first", "a ring of glowing white rune stones, one brighter than the rest"),
    ("token", "a ring of crossed sword blades pointing outward"),
    ("champion", "a ring of golden laurel leaves"),
    ("plain", "a ring of plain brown knotted rope"),
]
MATERIALS = [
    ("cinder", "a lump of black coal split open with molten orange fire inside"),
    ("rime", "a jagged shard of pale blue ice glass"),
    ("iron", "a heavy dark ingot of riveted iron with a blue sheen"),
    ("shade", "a small spool of ghostly pale green silk thread"),
    ("star", "a chunk of silver star metal sparkling with violet light"),
    ("amber", "a drop of golden amber with a green leaf caught inside"),
    ("crown", "a broken piece of a golden crown with one red jewel"),
    ("", "a small leather pouch"),
]
SHEETS = {
    "gems": (4, 4, GEMS, "1024x1024", "Each is a round polished cabochon gem of the same size seen straight from the front, glowing softly from within."),
    "chains": (3, 3, CHAINS, "1024x1024", "Each is a flat wreath: a perfectly round, thin ring seen straight from the front with a large completely EMPTY transparent middle, all of the same size."),
    "materials": (4, 2, MATERIALS, "1536x1024", "Each is one small object seen straight from the front, all of about the same size."),
}
# Where each vessel's empty socket is: centre x, y and radius as shares of the picture's side.
SOCKETS = {
    "horn": (0.500, 0.555, 0.113), "standard": (0.508, 0.480, 0.125), "hourglass": (0.504, 0.477, 0.090),
    "lantern": (0.508, 0.594, 0.117), "tome": (0.504, 0.477, 0.168), "urn": (0.504, 0.473, 0.129),
    "trophy": (0.500, 0.336, 0.094), "shield": (0.504, 0.480, 0.172), "armlet": (0.500, 0.469, 0.148),
    "dagger": (0.500, 0.414, 0.074), "crown": (0.500, 0.594, 0.129), "chalice": (0.500, 0.242, 0.121),
    "key": (0.500, 0.242, 0.105), "gauntlet": (0.516, 0.477, 0.121),
}


def prompt(sid):
    if sid in VESSELS:
        return "Subject: %s. %s %s" % (VESSELS[sid], SOCKET, STYLE)
    cols, rows, items, _size, shape = SHEETS[sid]
    cells = "; ".join("row %d, column %d: %s" % (i // cols + 1, i % cols + 1, it[1]) for i, it in enumerate(items))
    return ("A sprite sheet of %d separate game items in a strict grid of %d columns and %d rows of equal cells, one item "
            "centred in each cell with wide empty space around it, nothing crossing a cell line, no grid lines. %s %s. %s"
            % (cols * rows, cols, rows, shape, cells, STYLE))


def make(ids, quality, cap, jobs, redo):
    key = os.environ.get("OPENAI_API_KEY") or os.environ.get("OPENAI_API_Key") or ""
    if not key:
        sys.exit("no OPENAI_API_KEY")
    os.makedirs(GEN, exist_ok=True)
    P.prompt = prompt
    spent = [sum(r["cost"] for r in ledger())]

    def run(sid):
        with LOCK:
            if spent[0] + 0.10 > cap:
                print("skip %s: the cap is reached" % sid)
                return
            spent[0] += 0.10
        png, usage = P.paint(sid, quality, key)
        cost = P.cost_of(usage)
        with LOCK:
            spent[0] += cost - 0.10
            with open(os.path.join(GEN, sid + ".png"), "wb") as f:
                f.write(png)
            with open(LEDGER, "a", encoding="utf-8") as f:
                f.write(json.dumps({"id": sid, "cost": round(cost, 4), "usage": usage, "quality": quality,
                                    "at": time.strftime("%Y-%m-%d %H:%M:%S")}) + "\n")
            print("%s  $%.3f  (total $%.2f)" % (sid, cost, spent[0]))

    for size in ("1024x1024", "1536x1024"):   # one size at a time: pet_sprites keeps it in a module variable
        P.SIZE = size
        todo = [i for i in ids if (SHEETS[i][3] if i in SHEETS else "1024x1024") == size
                and (redo or not os.path.exists(os.path.join(GEN, i + ".png")))]
        with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
            for fut in [pool.submit(run, s) for s in todo]:
                try:
                    fut.result()
                except Exception as e:  # noqa: BLE001
                    print("FAILED:", e)


def ledger():
    if not os.path.exists(LEDGER):
        return []
    with open(LEDGER, encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def pieces():
    """File name (without .webp) -> size in pixels of every piece the game needs."""
    out = {"vessel_" + v: VESSEL_PX for v in VESSELS}
    for sheet, start, px in (("gems", "gem_", GEM_PX), ("chains", "chain_", CHAIN_PX), ("materials", "mat_", MATERIAL_PX)):
        out.update({start + i[0]: px for i in SHEETS[sheet][2] if i[0]})
    return out


def _square(img, px, fill):
    """The picture's painted part, centred in a clear square of px pixels that it fills to the given share."""
    from PIL import Image
    part = img.crop(img.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox())
    scale = px * fill / max(part.size)
    part = part.resize((max(1, round(part.width * scale)), max(1, round(part.height * scale))), Image.LANCZOS)
    out = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    out.alpha_composite(part, ((px - part.width) // 2, (px - part.height) // 2))
    return out


def cut():
    from PIL import Image
    os.makedirs(OUT, exist_ok=True)

    def save(img, name):
        img.save(os.path.join(OUT, name + ".webp"), "WEBP", quality=88, method=6)

    for v in VESSELS:   # not trimmed, so the measured sockets stay true
        save(Image.open(os.path.join(GEN, v + ".png")).convert("RGBA").resize((VESSEL_PX, VESSEL_PX), Image.LANCZOS), "vessel_" + v)
    for sheet, start, px, fill in (("gems", "gem_", GEM_PX, 1.0), ("chains", "chain_", CHAIN_PX, 0.98), ("materials", "mat_", MATERIAL_PX, 0.94)):
        P.COLS, P.ROWS = SHEETS[sheet][0], SHEETS[sheet][1]
        cells = P._boxes(Image.open(os.path.join(GEN, sheet + ".png")).convert("RGBA"))
        for item, (cell, _box) in zip(SHEETS[sheet][2], cells):
            if item[0]:
                save(_square(cell, px, fill), start + item[0])
    with open(os.path.join(OUT, "pieces.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"_about": "Written by tools/art/forge_art.py --cut: where each vessel's gem socket is (x, y, radius).",
                   "sockets": {k: list(v) for k, v in sorted(SOCKETS.items())}}, f, indent=1)
        f.write("\n")


def check():
    probs = ["no picture assets/forge/%s.webp" % n for n in pieces() if not os.path.exists(os.path.join(OUT, n + ".webp"))]
    probs += ["%s has no measured socket" % v for v in VESSELS if v not in SOCKETS]
    with open(os.path.join(OUT, "pieces.json"), encoding="utf-8") as f:
        if json.load(f)["sockets"] != {k: list(v) for k, v in SOCKETS.items()}:
            probs.append("assets/forge/pieces.json is not what --cut writes")
    return probs + ["stray picture assets/forge/" + f for f in os.listdir(OUT) if f.endswith(".webp") and f[:-5] not in pieces()]


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--make", default="", help="comma list of vessels and sheets, or all")
    ap.add_argument("--cap", type=float, default=1.6)
    ap.add_argument("--quality", default="medium")
    ap.add_argument("--jobs", type=int, default=5)
    ap.add_argument("--redo", action="store_true")
    ap.add_argument("--cut", action="store_true")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    if a.make:
        make(list(VESSELS) + list(SHEETS) if a.make == "all" else a.make.split(","), a.quality, a.cap, a.jobs, a.redo)
    if a.cut:
        cut()
    if a.check:
        found = check()
        print("\n".join(found) or "forge art: every piece is there")
        sys.exit(1 if found else 0)
