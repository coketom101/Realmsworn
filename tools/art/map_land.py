#!/usr/bin/env python3
"""The living adventure map's pictures, made out of the region paintings the game already has (no new art is bought).

For every region with four paintings (art/regions/<slug>_<1-4>.jpg) this writes
  art/map_land/<slug>_far.webp     the land on the horizon: the paintings' skies and far land joined side by side
  art/map_land/<slug>_ground.webp  the ground: a seamless tile grown from the paintings' foregrounds
  art/map_land/<slug>_things.webp  towers, ruins, trees, stones, banners cut out of the paintings, on one sheet
and assets/map_land/map_land.json (where each thing sits on its sheet, and the region's colours). What is cut out is
listed in tools/art/map_land_cuts.py. The game side is src/ui/map_land.gd.

  python tools/art/map_land.py --sam <dir> [only=slug,slug] [parts=far,ground,things]
  python tools/art/map_land.py --check

Needs numpy, scipy, Pillow, opencv-python-headless and onnxruntime, and for the cutting the two files of Segment
Anything (Meta, Apache 2.0) that the rembg project publishes, in the folder --sam names:
  https://github.com/danielgatis/rembg/releases/download/v0.0.0/sam_vit_b_01ec64.encoder.onnx (and .decoder.onnx)
Paintings are read from --src (the full-size originals, by default) and else from art/regions.
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from map_land_cuts import CUTS  # noqa: E402

ORIGINALS = Path("/mnt/project-files/art/generated/regions")
OUT = ROOT / "art" / "map_land"
TABLE = ROOT / "assets" / "map_land" / "map_land.json"
FAR_ORDER = [1, 2, 4, 3]          # setting out, the bridge, the shining heights, the enemy's fortress
FAR_HEIGHT = 0.56                 # how much of a painting is sky and far land
FAR_SIZE = (900, 330)             # one painting's share of the strip, before they overlap
FAR_OVERLAP = 230
GROUND = 512
# How tall a thing of each kind is on its sheet (about 1.4 times what the map shows it at).
HEIGHT = {"fort": 330, "gate": 210, "home": 180, "ruin": 190, "tree": 180, "stone": 105, "lamp": 150, "banner": 170,
          "shrine": 150, "fly": 80, "giant": 170}
SHEET_WIDTH = 1024
# slug -> the paintings its ground is grown from (default: 1, 2 and 3; left out are those with trees or posts in front)
GROUND_FROM = {"worldspine": [1, 3], "moonward_isles": [1, 3], "drake_clans": [1, 3], "neon_verge": [1, 2]}


def painting(slug, n, src):
    from PIL import Image
    p = Path(src) / f"{slug}_{n}.jpg"
    if not p.exists():
        p = ROOT / "art" / "regions" / f"{slug}_{n}.jpg"
    im = Image.open(p).convert("RGB")
    return im if im.size == (1536, 1024) else im.resize((1536, 1024), Image.LANCZOS)


# ---------- things ----------
class Cutter:
    def __init__(self, folder, cache):
        import onnxruntime as ort
        self.ort, self.folder, self.cache = ort, Path(folder), Path(cache)
        self.enc = self.dec = None
        self.options = ort.SessionOptions()
        self.options.intra_op_num_threads = 4

    def embed(self, slug, n, im):
        import cv2
        import numpy as np
        kept = self.cache / f"{slug}_{n}.npy"
        if kept.exists():
            return np.load(kept)
        if self.enc is None:
            self.enc = self.ort.InferenceSession(str(self.folder / "sam_vit_b_01ec64.encoder.onnx"), self.options)
        a = np.array(im)
        a = cv2.resize(a, (1024, a.shape[0] * 1024 // a.shape[1]), interpolation=cv2.INTER_AREA).astype(np.float32)
        out = self.enc.run(None, {self.enc.get_inputs()[0].name: a})[0]
        self.cache.mkdir(parents=True, exist_ok=True)
        np.save(kept, out)
        return out

    def mask(self, slug, n, im, box, pos=(), neg=()):
        import numpy as np
        if self.dec is None:
            self.dec = self.ort.InferenceSession(str(self.folder / "sam_vit_b_01ec64.decoder.onnx"), self.options)
        w, h = im.size
        k = 1024 / w
        points = [box[:2], box[2:], *pos, *neg]
        at = np.array([[(x * w / 10 * k, y * h / 10 * k) for x, y in points]], np.float32)
        what = np.array([[2, 3] + [1] * len(pos) + [0] * len(neg)], np.float32)
        m, score = self.dec.run(None, {
            "image_embeddings": self.embed(slug, n, im), "point_coords": at, "point_labels": what,
            "mask_input": np.zeros((1, 1, 256, 256), np.float32), "has_mask_input": np.zeros(1, np.float32),
            "orig_im_size": np.array([h, w], np.float32)})[:2]
        return m[0][int(np.argmax(score[0])) if m.shape[1] > 1 else 0]


def cut(cutter, slug, n, im, box, pos=(), neg=(), foot=0.10, keep=1):
    """One thing as RGBA: soft edges in its own colours (no rim of sky), its foot thinning out into the ground."""
    import cv2
    import numpy as np
    m = cv2.GaussianBlur(cutter.mask(slug, n, im, box, pos, neg), (0, 0), 1.0)
    a = 1 / (1 + np.exp(-np.clip(m, -20, 20) * 1.2))
    count, parts, stats, _ = cv2.connectedComponentsWithStats((a > 0.5).astype(np.uint8))
    if count > 1:
        big = sorted(range(1, count), key=lambda i: -stats[i, 4])[:keep]
        a = a * cv2.dilate(np.isin(parts, big).astype(np.uint8), np.ones((5, 5), np.uint8))
    ys, xs = np.where(a > 0.1)
    h, w = a.shape
    x0, x1, y0, y1 = max(xs.min() - 3, 0), min(xs.max() + 4, w), max(ys.min() - 3, 0), min(ys.max() + 4, h)
    a = a[y0:y1, x0:x1]
    rgb = np.array(im)[y0:y1, x0:x1]
    inner = cv2.erode((a > 0.85).astype(np.uint8), np.ones((3, 3), np.uint8)).astype(np.float32)
    near = cv2.GaussianBlur(inner, (0, 0), 2.5)[..., None]
    fill = cv2.GaussianBlur(rgb.astype(np.float32) * inner[..., None], (0, 0), 2.5) / np.maximum(near, 1e-3)
    t = (1 - inner[..., None]) * (near > 0.02)
    rgb = (rgb * (1 - t) + fill * t).clip(0, 255).astype(np.uint8)
    a = np.clip((a - 0.25) / 0.6, 0, 1)
    down = np.arange(a.shape[0])[:, None] / a.shape[0]
    rough = np.random.RandomState(3).rand(1, max(4, a.shape[1] // 14)).astype(np.float32)
    rough = cv2.resize(rough, (a.shape[1], 1), interpolation=cv2.INTER_CUBIC)
    if foot > 0:
        a = a * np.clip((1 - down + (rough - 0.5) * foot * 0.8) / foot, 0, 1) ** 0.8
    # a thing the painting's edge cut off thins out there instead of ending in a straight line
    across = np.arange(a.shape[1])[None, :]
    if x0 <= 3:
        a = a * np.clip(across / 26.0, 0, 1)
    if x1 >= w - 3:
        a = a * np.clip((a.shape[1] - 1 - across) / 26.0, 0, 1)
    return np.dstack([rgb, (a * 255).astype(np.uint8)])


def things(slug, paintings, cutter):
    """The sheet of a region's things and [{"k": kind, "r": [x, y, w, h], "l": lights}]."""
    from PIL import Image
    pieces = []
    for i, (kind, n, box, *more) in enumerate(CUTS[slug]):
        im = Image.fromarray(cut(cutter, slug, n, paintings[n], box, **(more[0] if more else {})))
        tall = min(1.0, HEIGHT[kind] / im.height, HEIGHT[kind] * 1.7 / im.width)
        if tall < 1.0:
            im = im.resize((max(1, round(im.width * tall)), max(1, round(im.height * tall))), Image.LANCZOS)
        pieces.append((i, kind, sunk(im) if kind not in ("fly", "giant") else im))
    placed, x, y, row = {}, 0, 0, 0
    for i, kind, im in sorted(pieces, key=lambda p: -p[2].height):
        if x + im.width > SHEET_WIDTH:
            x, y, row = 0, y + row + 2, 0
        placed[i] = (x, y)
        x += im.width + 2
        row = max(row, im.height)
    sheet = Image.new("RGBA", (SHEET_WIDTH, y + row), (0, 0, 0, 0))
    out = []
    for i, kind, im in pieces:
        sheet.paste(im, placed[i])
        out.append({"k": kind, "r": [*placed[i], im.width, im.height]})
        shining = lights(im)
        if shining and kind not in ("fly", "giant"):
            out[-1]["l"] = shining
    return sheet, out


def sunk(im):
    """Its foot fades out over the last few rows, so on the map it stands in the ground and not on a hard cut."""
    import numpy as np
    from PIL import Image
    a = np.array(im).astype(np.float32)
    rows = max(3, round(im.height * 0.07))
    a[-rows:, :, 3] *= np.linspace(1.0, 0.0, rows)[:, None] ** 0.8
    return Image.fromarray(a.astype(np.uint8))


def lights(im):
    """The lit windows, lamps and fires of a thing: up to three [x, y, radius, colour], on the thing itself."""
    import cv2
    import numpy as np
    a = np.array(im).astype(np.float32)
    top, low = a[..., :3].max(2), a[..., :3].min(2)
    lit = ((top > 175) & (top - low > 70) & (a[..., 3] > 200)).astype(np.uint8)
    lit = cv2.dilate(lit, np.ones((5, 5), np.uint8))
    count, parts, stats, middle = cv2.connectedComponentsWithStats(lit)
    found = []
    for i in sorted(range(1, count), key=lambda i: -stats[i, 4])[:3]:
        if stats[i, 4] < 40:
            break
        c = a[..., :3][(parts == i) & (top > 150)].mean(0)
        c = c * 255 / max(1.0, c.max())
        found.append([int(middle[i][0]), int(middle[i][1]), int(min(46, 9 + stats[i, 4] ** 0.5)), hexa(c)])
    return found


# ---------- the far land ----------
def far(slug, paintings):
    """The strip and its colours: {"sky": top, "mist": along its foot}."""
    import numpy as np
    from PIL import Image
    w, h = FAR_SIZE
    step = w - FAR_OVERLAP
    total = np.zeros((h, step * 3 + w, 3), np.float32)
    weight = np.zeros((1, step * 3 + w, 1), np.float32)
    ease = np.linspace(0, 1, FAR_OVERLAP, dtype=np.float32)
    ease = ease * ease * (3 - 2 * ease)
    for i, n in enumerate(FAR_ORDER):
        im = paintings[n]
        part = np.array(im.crop((0, 0, im.width, int(im.height * FAR_HEIGHT))).resize((w, h), Image.LANCZOS), np.float32)
        share = np.ones(w, np.float32)
        if i > 0:
            share[:FAR_OVERLAP] = ease
        if i < 3:
            share[-FAR_OVERLAP:] = np.minimum(share[-FAR_OVERLAP:], ease[::-1])
        share = share[None, :, None]
        total[:, i * step:i * step + w] += part * share
        weight[:, i * step:i * step + w] += share
    strip = total / weight
    return Image.fromarray(strip.clip(0, 255).astype(np.uint8)), {
        "sky": hexa(strip[: h // 8].mean((0, 1))), "mist": hexa(strip[int(h * 0.8):].mean((0, 1)))}


def hexa(c):
    return "#%02x%02x%02x" % tuple(int(max(0, min(255, v))) for v in c)


# ---------- the ground ----------
def ground(slug, paintings):
    """A seamless tile grown out of patches of the foregrounds (image quilting: every new patch is the one that fits its
    neighbours best, joined along the least visible seam), with the paintings' light and shade evened out first."""
    import cv2
    import numpy as np
    rng = np.random.RandomState(sum(map(ord, slug)))
    sources = []
    for n in GROUND_FROM.get(slug, [1, 2, 3]):
        im = np.array(paintings[n])[760:1016].astype(np.float32)
        im = cv2.resize(im, None, fx=0.7, fy=0.7, interpolation=cv2.INTER_AREA)
        sources.append(im)
    level = np.mean([s.mean((0, 1)) for s in sources], axis=0)
    for i, s in enumerate(sources):
        wide = cv2.GaussianBlur(s, (0, 0), 26)
        even = s - wide + level
        spread = even.std() + 1e-3
        sources[i] = ((even - level) * min(1.0, 22.0 / spread) + level).clip(4, 250)
    block, lap = 104, 40      # GROUND is a whole number of steps, so the last row and column meet the first
    step = block - lap
    cells = GROUND // step
    tile = np.zeros((GROUND, GROUND, 3), np.float32)
    done = np.zeros((GROUND, GROUND), bool)
    used = []
    for r in range(cells):
        for c in range(cells):
            ys = np.arange(r * step, r * step + block) % GROUND
            xs = np.arange(c * step, c * step + block) % GROUND
            at = np.ix_(ys, xs)
            old, known = tile[at], done[at]
            tried = []
            for _ in range(500 if known.any() else 1):
                k = rng.randint(len(sources))
                s = sources[k]
                y, x = rng.randint(s.shape[0] - block + 1), rng.randint(s.shape[1] - block + 1)
                again = sum(u[0] == k and abs(u[1] - y) < 40 and abs(u[2] - x) < 56 for u in used)
                new = s[y:y + block, x:x + block]
                miss = ((new - old) ** 2).sum(2)
                # a patch with something on it may fit a little worse than a bare one, and the same stone twice shows
                cost = float((miss * known).sum() / max(1, known.sum())) ** 0.5 - 0.55 * min(26.0, float(new.std((0, 1)).mean())) + 7.0 * again
                tried.append((cost, k, y, x, new, miss))
            best = min(tried, key=lambda t: t[0])
            used.append(best[1:4])
            take = seam(best[5], known, lap)
            take = cv2.GaussianBlur(take.astype(np.float32), (0, 0), 1.6)
            take = np.where(known, take, 1.0)[..., None]
            tile[at] = old * (1 - take) + best[4] * take
            done[at] = True
    return tile.clip(0, 255).astype(np.uint8), hexa(tile.mean((0, 1)))


def seam(err, known, lap):
    """Which pixels of a block come from the new patch: cut along the cheapest path in each overlapping side."""
    import numpy as np
    n = err.shape[0]
    take = np.ones((n, n), bool)
    for side in range(4):
        e, k, t = np.rot90(err, side), np.rot90(known, side), np.rot90(take, side).copy()
        if k[n // 2, :lap // 2].all():      # this side lies on finished ground
            cost = e[:, :lap].copy()
            for y in range(1, n):
                up = cost[y - 1]
                cost[y] += np.minimum(up, np.minimum(np.r_[np.inf, up[:-1]], np.r_[up[1:], np.inf]))
            x = int(np.argmin(cost[-1]))
            for y in range(n - 1, -1, -1):
                t[y, :x] = False
                if y > 0:
                    lo = max(0, x - 1)
                    x = lo + int(np.argmin(cost[y - 1, lo:x + 2]))
            take = np.rot90(t, -side)
    return take


# ---------- the lot ----------
def build(args):
    from PIL import Image
    given = dict(a.split("=", 1) for a in args if "=" in a and not a.startswith("--"))
    after = lambda flag, default: args[args.index(flag) + 1] if flag in args else default
    parts = given.get("parts", "far,ground,things").split(",")
    slugs = given["only"].split(",") if "only" in given else sorted(CUTS)
    src = after("--src", ORIGINALS)
    cutter = Cutter(after("--sam", "/tmp/sam"), after("--cache", "/tmp/cut/emb")) if "things" in parts else None
    OUT.mkdir(parents=True, exist_ok=True)
    TABLE.parent.mkdir(parents=True, exist_ok=True)
    for slug in slugs:
        paintings = {n: painting(slug, n, src) for n in range(1, 5)}
        row = {}
        if "far" in parts:
            strip, colours = far(slug, paintings)
            strip.save(OUT / f"{slug}_far.webp", quality=80, method=6)
            row.update(colours)
        if "ground" in parts:
            tile, colour = ground(slug, paintings)
            Image.fromarray(tile).save(OUT / f"{slug}_ground.webp", quality=72, method=6)
            row["ground"] = colour
        if "things" in parts:
            sheet, places = things(slug, paintings, cutter)
            sheet.save(OUT / f"{slug}_things.webp", quality=84, alpha_quality=90, method=6)
            row["things"] = places
        table = json.loads(TABLE.read_text()) if TABLE.exists() else {}
        table[slug] = {**table.get(slug, {}), **row}
        text = ",\n".join('"%s": %s' % (k, json.dumps(table[k], sort_keys=True)) for k in sorted(table))
        TABLE.write_text("{\n" + text + "\n}\n")
        print(slug, {p: round((OUT / f"{slug}_{p}.webp").stat().st_size / 1024) for p in parts}, "kB", flush=True)


def check():
    """What is wrong with the pictures and the table, as a list of lines."""
    from PIL import Image
    wrong = []
    table = json.loads(TABLE.read_text())
    painted = {p.stem[:-2] for p in (ROOT / "art" / "regions").glob("*_1.jpg")}
    for slug in sorted(painted | set(CUTS) | set(table)):
        if slug not in table or slug not in CUTS:
            wrong.append(f"{slug}: no row in map_land_cuts.py or map_land.json (add its cuts and run the tool)")
            continue
        row = table[slug]
        kinds = [t["k"] for t in row.get("things", [])]
        if kinds != [c[0] for c in CUTS[slug]]:
            wrong.append(f"{slug}: the sheet is not made from the cuts any more (run the tool)")
        if kinds.count("fort") != 1:
            wrong.append(f"{slug}: needs exactly one fort")
        if not {"home", "ruin", "stone", "shrine"} & set(kinds):
            wrong.append(f"{slug}: nothing to put beside its road")
        for part in ("far", "ground", "things"):
            p = OUT / f"{slug}_{part}.webp"
            if not p.exists():
                wrong.append(f"{slug}: {p.name} is missing")
                continue
            w, h = Image.open(p).size
            if part == "ground" and (w, h) != (GROUND, GROUND):
                wrong.append(f"{p.name}: is {w}x{h}")
            if part == "things":
                for t in row.get("things", []):
                    x, y, tw, th = t["r"]
                    if x + tw > w or y + th > h:
                        wrong.append(f"{p.name}: a {t['k']} lies outside the sheet")
        for c in ("sky", "mist", "ground"):
            if not str(row.get(c, "")).startswith("#"):
                wrong.append(f"{slug}: no {c} colour")
    return wrong


if __name__ == "__main__":
    if "--check" in sys.argv:
        problems = check()
        print("\n".join(problems) or "map land: all regions are there")
        sys.exit(1 if problems else 0)
    build(sys.argv[1:])
