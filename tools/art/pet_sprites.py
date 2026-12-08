#!/usr/bin/env python3
"""Painted, animated sprite sheets for the Epic and Legendary pets and for Posy (Thomas, 2026-12-08).

    python tools/art/pet_sprites.py --make pebble,harry,posy --cap 2      # paint sheets (OpenAI, transparent PNG)
    python tools/art/pet_sprites.py --make all --cap 14                   # every pet in SHEETS that has no sheet yet
    python tools/art/pet_sprites.py --cut                                 # generated/ -> art/pets/<id>.webp
    python tools/art/pet_sprites.py --check                               # every Epic/Legendary pet has a sheet

Each picture is one 4 x 2 sheet of the same character in eight poses, in FRAMES order. --cut finds each pose in its
cell, scales the whole sheet by one factor (so the poses keep their sizes against each other), stands every pose on
the same floor line in a CELL x CELL square and writes a 4 x 2 WebP with alpha (art/pets/<id>.webp). The game draws
those frames (src/ui/pet_sprites.gd) and falls back to the code drawings (src/ui/pet_art.gd, pet_maker.gd, and
Posy in src/ui/cheerleader.gd) when a sheet is missing, e.g. on a phone without the art download.

Prompts describe original creatures and an original girl only: no names of games, artists or existing characters.
The ledger is /mnt/project-files/art/openai_run/pets_ledger.jsonl; add the total to /mnt/project-files/art/spend_log.csv.
"""
import argparse
import base64
import concurrent.futures
import io
import json
import os
import sys
import threading
import time
import urllib.error

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate_art as G  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "art", "pets")
GEN = "/mnt/project-files/art/pets/generated"
LEDGER = "/mnt/project-files/art/openai_run/pets_ledger.jsonl"
PETS = os.path.join(ROOT, "assets", "pets", "pets.json")
SIZE = "1536x1024"
COLS, ROWS = 4, 2
CELL = 256           # one frame in the game's sheet (art/pets/<id>.webp is 1024 x 512)
FLOOR = 0.92         # where the feet stand in a frame (share of its height)
FILL = 0.86          # the tallest/widest pose fills this share of a frame
PRICE_OUT = 30.0     # dollars per million image output tokens (openai_batch.py)
PRICE_IN = 5.0
LOCK = threading.Lock()

# The eight poses, left to right, top row then bottom row. The game reads them by these names.
FRAMES = ["idle", "idle_blink", "happy", "happy_jump", "sad", "sleep", "trick", "trick_end"]
POSES = ("Top row, left to right: 1) standing idle, calm and smiling, facing the viewer at a slight three-quarter "
         "angle; 2) the same idle pose with eyes closed in a blink; 3) happy, eyes squeezed shut with joy, a big "
         "smile; 4) happy and jumping up off the ground with delight. Bottom row, left to right: 5) sad, drooping, "
         "teary eyes; 6) asleep, curled up or lying down with eyes closed; 7) doing its own little trick: %s; 8) the "
         "end of that trick, pleased with itself.")
STYLE = ("Hand-painted game sprite sheet in a cute chibi style for a dark fantasy card game: soft painterly shading, "
         "gentle magical rim light in teal and gold as if lit by candles and starlight, rich jewel colours that sit "
         "well on a dark night-blue board, big glossy eyes, a clean readable silhouette with a thin darker outline, "
         "the same character with the same colours, size and proportions in all eight poses. A precise grid of 4 "
         "columns and 2 rows of equal cells on a fully transparent background, one pose per cell, each pose centred "
         "in its cell, standing on the same invisible floor line, never touching or crossing into another cell, no "
         "shadows on the ground, no lines between cells, no text, no numbers, no labels, no watermark, no frame, "
         "no scenery.")

# id -> (what it is, its trick). Colours follow the code drawings so a phone without the sheets sees the same pet.
SHEETS = {
    # ---- Legendary
    "pebble": ("a round little penguin chick with a black back, white belly, orange feet and beak, wearing a "
               "frost-blue knitted scarf", "sliding forward on its belly across ice"),
    "harry": ("a chubby golden hamster with big round puffed-out cream cheeks (smooth fur, no seeds showing), tiny pink paws, pink round ears and a little seed held in its paws",
              "running inside a little wooden hamster wheel"),
    "cinder": ("a small red dragon hatchling with an ember-glowing orange belly, stubby horns and little bat wings",
               "puffing a smoke ring with tiny sparks"),
    "solenne": ("a phoenix chick of orange-red feathers with a golden belly, a flame-like crest and tail, and a thin "
                "golden halo", "bursting into a ring of harmless golden flame"),
    "lunara": ("a silver-white fox kit with a big fluffy tail, pale blue-lilac fur shading and a small golden crescent "
               "moon mark on its brow", "twirling with sparkling moonlight motes around it"),
    "aurum": ("a golden lion cub with a fluffy amber mane and a tiny golden crown", "a big proud yawn that looks like a roar"),
    "pearl": ("a baby blue whale calf with a pale belly, little flippers and a white bow, floating in the air",
              "blowing a spout of bubbles"),
    "eon": ("a small deep-blue star whale whose skin is full of tiny golden stars, floating in the air",
            "swimming in a loop trailing stardust"),
    "sylvan": ("an ancient little turtle with a mossy green shell that carries a tiny forest of sprouts and pink "
               "flowers, and bushy white eyebrows", "shaking its shell so leaves and petals fly up"),
    "zephyr": ("a small feathered sky serpent, teal with a pale belly, white feathered wings and a feather crest",
               "spinning in a spiral of wind"),
    "nyx": ("a kitten made of the night sky: near-black fur full of small stars, violet inner ears and glowing pink eyes",
            "spinning so a ring of glowing runes appears"),
    "glimmer": ("a white unicorn foal with a lilac mane and tail and a faceted crystal horn", "a sparkle burst from its horn"),
    # ---- Epic
    "clank": ("a clockwork puppy of polished brass with visible gears, rivets and a wind-up key on its back",
              "puffing steam as its key spins"),
    "wisp": ("a little five-pointed star sprite with a friendly face, pale gold, glowing softly, floating in a ring "
             "of light motes", "twirling in a loop of light"),
    "comet": ("a kitten with the night sky in its fur: deep blue with small golden stars and spots", "a sparkle twirl"),
    "rime": ("a fluffy pale blue-white frost wolf pup with a white knitted scarf", "howling a puff of snowflakes"),
    "thistle": ("a brown fawn with cream spots, small antlers with green leaves and little flowers",
                "shaking leaves from its antlers"),
    "gloam": ("a dark purple shadow cat with glowing violet eyes and whiskers", "spinning into a curl of shadow smoke"),
    "coral": ("a pink seahorse with a peach belly and a little bow, floating", "blowing a string of bubbles"),
    "tinker": ("a brass beetle with teal glowing details and little goggles", "a crackle of tiny blue sparks"),
    "blossom": ("a pink flower fairy creature with petal wings and flowers on its head", "scattering hearts and petals"),
    "nova": ("a griffin chick with a golden eagle head and lion-cub body, cream belly", "spinning with flapping wings"),
    "lantern": ("a friendly pale blue ghost with a wavy bottom carrying a little glowing paper lantern",
                "floating up and down with the lantern glowing brighter"),
    "kindle": ("a red fire salamander with orange spots and a flickering flame tail", "breathing a little flame"),
    "tempest": ("a slate-grey storm lamb with fluffy cloud-like wool and small yellow lightning sparks",
                "crackling with a tiny lightning bolt"),
    "toadstool": ("a small round mushroom golem with a red-and-cream spotted mushroom cap, freckles and a sprout",
                  "digging and popping up a tiny mushroom"),
    "quartz": ("a small turtle whose shell is made of purple crystals", "making its crystals sparkle"),
    "dapper": ("a green gentleman toad in a black top hat and a golden monocle", "tipping its top hat and hopping"),
    "seraph": ("a white bunny with a golden halo and tiny feathered angel wings", "floating gently upward"),
    "gizmo": ("a small round floating brass robot with one big red camera eye and little antennae",
              "zapping a spark between its antennae"),
    "mistral": ("a mint-green wind sprite with a wispy swirling tail, floating", "spinning in a little whirlwind"),
    "ruby": ("a red gem lizard with pink belly and red crystals along its back and a gem on its forehead",
             "making its crystals glint"),
    # ---- Posy, Girlfriend mode's cheerleader (Thomas: an anime-style girl with silver hair)
    "posy": ("an original cheerful anime-style girl in chibi proportions who cheers for a fantasy hero, long "
             "flowing silver hair in two high pigtails tied with a glowing pink heart charm, bright violet eyes, a "
             "fully covering fantasy cheer outfit: a deep midnight-blue and plum long-sleeved tunic with gold "
             "embroidered trim and a small star crest, a knee-length layered skirt in plum and rose, dark leggings, "
             "short laced leather boots with gold buckles, a short star-dusted cape, holding two pom-poms made of "
             "glowing pink and gold magical light that leave little sparkles, friendly, sweet and wholesome",
             "a cheer jump with both glowing pom-poms raised high and little magic hearts around her"),
}
SPECIAL = {"posy"}   # not a pet: Girlfriend mode's cheerleader


def tiers():
    with open(PETS, encoding="utf-8") as f:
        return {p["kind"]: p["tier"] for p in json.load(f)["pets"]}


def prompt(sid):
    what, trick = SHEETS[sid]
    return "Subject: %s. %s %s" % (what, POSES % trick, STYLE)


def read_ledger():
    if not os.path.exists(LEDGER):
        return []
    with open(LEDGER, encoding="utf-8") as f:
        return [json.loads(line) for line in f if line.strip()]


def cost_of(usage):
    return (usage.get("output_tokens", 0) * PRICE_OUT + usage.get("input_tokens", 0) * PRICE_IN) / 1e6


def paint(sid, quality, key):
    body = {"model": G.OPENAI_MODEL, "prompt": prompt(sid), "size": SIZE, "quality": quality, "n": 1,
            "background": "transparent", "output_format": "png"}
    delay = 8.0
    for attempt in range(6):
        try:
            raw = G.call(G.OPENAI_BASE, "/images/generations", body, timeout=300, headers={"Authorization": "Bearer " + key})
            ans = json.loads(raw)
            data = ans.get("data") or []
            if not data or not data[0].get("b64_json"):
                raise RuntimeError("the API answered without a picture")
            return base64.b64decode(data[0]["b64_json"]), ans.get("usage", {})
        except urllib.error.HTTPError as e:
            if e.code in (429, 500, 502, 503) and attempt < 5:
                time.sleep(delay)
                delay *= 2
                continue
            raise RuntimeError("HTTP %d: %s" % (e.code, G._error_text(e)[1]))
    raise RuntimeError("gave up")


def make(ids, quality, cap, jobs, redo=False):
    key = os.environ.get("OPENAI_API_KEY") or os.environ.get("OPENAI_API_Key") or ""
    if not key:
        sys.exit("no OPENAI_API_KEY")
    os.makedirs(GEN, exist_ok=True)
    os.makedirs(os.path.dirname(LEDGER), exist_ok=True)
    done = {r["id"] for r in read_ledger()}
    todo = [i for i in ids if redo or (i not in done and not os.path.exists(os.path.join(GEN, i + ".png")))]
    spent = [sum(r["cost"] for r in read_ledger())]
    per = 0.30 if quality == "high" else 0.12

    def run(sid):
        with LOCK:
            if spent[0] + per > cap:
                print("skip %s: cap %.2f reached (%.2f spent)" % (sid, cap, spent[0]))
                return
            spent[0] += per
        png, usage = paint(sid, quality, key)
        c = cost_of(usage)
        with LOCK:
            spent[0] += c - per
            with open(os.path.join(GEN, sid + ".png"), "wb") as f:
                f.write(png)
            with open(LEDGER, "a", encoding="utf-8") as f:
                f.write(json.dumps({"id": sid, "cost": round(c, 4), "usage": usage, "quality": quality,
                                    "at": time.strftime("%Y-%m-%d %H:%M:%S")}) + "\n")
            print("%s  $%.3f  (total $%.2f)" % (sid, c, spent[0]))

    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        for fut in [pool.submit(run, s) for s in todo]:
            try:
                fut.result()
            except Exception as e:  # noqa: BLE001
                print("FAILED:", e)
    print("ledger total $%.2f" % sum(r["cost"] for r in read_ledger()))


# ---------- cutting a sheet into the game's frames ----------
def _clear_background(img):
    """A picture without real transparency: make the flat colour around the edges transparent (flood from the
    corners), so a sheet still works if the API ignored the transparent background."""
    from PIL import Image, ImageDraw
    a = img.getchannel("A")
    if a.getextrema()[0] < 16:
        return img
    rgb = img.convert("RGB")
    mask = Image.new("L", img.size, 0)
    work = rgb.copy()
    marker = (1, 254, 3)
    for c in [(0, 0), (img.width - 1, 0), (0, img.height - 1), (img.width - 1, img.height - 1)]:
        ImageDraw.floodfill(work, c, marker, thresh=40)
    px = work.load()
    mp = mask.load()
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y] != marker:
                mp[x, y] = 255
    out = img.copy()
    out.putalpha(mask)
    return out


def _labels(mask):
    """Connected parts of a small 0/1 mask (list of rows): a label grid and each label's pixel count and
    centre."""
    h, w = len(mask), len(mask[0])
    lab = [[0] * w for _ in range(h)]
    parts = {}
    n = 0
    for y in range(h):
        for x in range(w):
            if not mask[y][x] or lab[y][x]:
                continue
            n += 1
            lab[y][x] = n
            todo = [(x, y)]
            cnt, sx, sy = 0, 0, 0
            while todo:
                px, py = todo.pop()
                cnt += 1
                sx += px
                sy += py
                for qx, qy in ((px + 1, py), (px - 1, py), (px, py + 1), (px, py - 1)):
                    if 0 <= qx < w and 0 <= qy < h and mask[qy][qx] and not lab[qy][qx]:
                        lab[qy][qx] = n
                        todo.append((qx, qy))
            parts[n] = (cnt, sx / cnt, sy / cnt)
    return lab, parts


def _boxes(img, step=4):
    """Each pose's picture and box. A part of the picture belongs to the cell that holds its centre, so a tail,
    a cape or a sparkle that strays over a cell line still goes with its own pose and never shows in the next."""
    from PIL import Image, ImageFilter
    w, h = img.width // COLS, img.height // ROWS
    small = img.getchannel("A").resize((img.width // step, img.height // step), Image.BOX)
    sw, sh = small.size
    data = small.tobytes()
    mask = [[1 if data[y * sw + x] > 12 else 0 for x in range(sw)] for y in range(sh)]
    lab, parts = _labels(mask)
    owner = {}
    for n, (cnt, cx, cy) in parts.items():
        if cnt < 2:
            continue
        col = min(COLS - 1, int(cx * step // w))
        row = min(ROWS - 1, int(cy * step // h))
        owner[n] = row * COLS + col
    out = []
    for i in range(COLS * ROWS):
        keep = Image.new("L", (sw, sh), 0)
        kp = keep.load()
        for y in range(sh):
            for x in range(sw):
                if owner.get(lab[y][x]) == i:
                    kp[x, y] = 255
        keep = keep.filter(ImageFilter.MaxFilter(3)).resize(img.size, Image.NEAREST)
        alpha = Image.composite(img.getchannel("A"), Image.new("L", img.size, 0), keep)
        piece = img.copy()
        piece.putalpha(alpha)
        box = alpha.point(lambda v: 255 if v > 24 else 0).getbbox()
        out.append((piece, box))
    return out


def cut(sid, src=None):
    from PIL import Image
    src = src or os.path.join(GEN, sid + ".png")
    img = Image.open(src).convert("RGBA")
    img = _clear_background(img)
    cells = _boxes(img)
    biggest = 1
    for _cell, box in cells:
        if box:
            biggest = max(biggest, box[2] - box[0], box[3] - box[1])
    scale = CELL * FILL / biggest
    sheet = Image.new("RGBA", (CELL * COLS, CELL * ROWS), (0, 0, 0, 0))
    for i, (cell, box) in enumerate(cells):
        if not box:
            continue
        part = cell.crop(box)
        part = part.resize((max(1, round(part.width * scale)), max(1, round(part.height * scale))), Image.LANCZOS)
        x = (i % COLS) * CELL + (CELL - part.width) // 2
        y = (i // COLS) * CELL + round(CELL * FLOOR) - part.height
        y = max((i // COLS) * CELL, y)
        sheet.alpha_composite(part, (x, y))
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, sid + ".webp")
    sheet.save(path, "WEBP", quality=86, method=5)
    return path


def check():
    probs = []
    t = tiers()
    for kind, tier in t.items():
        if tier in ("epic", "legendary") and kind not in SHEETS:
            probs.append("%s (%s) has no sheet prompt" % (kind, tier))
    for sid in SHEETS:
        if sid not in t and sid not in SPECIAL:
            probs.append("%s is not a pet" % sid)
        if not os.path.exists(os.path.join(OUT, sid + ".webp")):
            probs.append("%s has no painted sheet in art/pets" % sid)
    for f in os.listdir(OUT) if os.path.isdir(OUT) else []:
        if f.endswith(".webp") and f[:-5] not in SHEETS:
            probs.append("stray sheet art/pets/%s" % f)
    return probs


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--make", default="", help="comma list of ids, or all")
    ap.add_argument("--quality", default="high", choices=["low", "medium", "high"])
    ap.add_argument("--cap", type=float, default=0.0, help="stop before the ledger total passes this many dollars")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--redo", action="store_true")
    ap.add_argument("--cut", nargs="?", const="all", default=None, help="cut generated sheets (comma list or all)")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--prompt", default="", help="print one sheet's prompt")
    a = ap.parse_args(argv)
    if a.prompt:
        print(prompt(a.prompt))
    if a.make:
        ids = list(SHEETS) if a.make == "all" else a.make.split(",")
        make(ids, a.quality, a.cap, a.jobs, a.redo)
    if a.cut is not None:
        ids = list(SHEETS) if a.cut == "all" else a.cut.split(",")
        for sid in ids:
            if os.path.exists(os.path.join(GEN, sid + ".png")):
                print("cut", cut(sid))
    if a.check:
        probs = check()
        print("\n".join(probs) if probs else "pet sheets OK")
        return 1 if probs else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
