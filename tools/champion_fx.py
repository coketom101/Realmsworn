"""Every champion's own buff effect (Thomas, 2026-12-22: "buffs ... will need overhaul, unique ones for each champion").

python tools/champion_fx.py            writes assets/champion_fx.json
python tools/champion_fx.py --check    fails when the file is out of date (tests/test_champion_fx.py)

A champion's buffs show the champion's own painted emblem (assets/vfx/elements/lvl_<card>.webp) over the unit that
gets them. This file says how: its motion (src/ui/champion_mark.gd MOTIONS), its colour (read off the painting), the
aura behind it, the pieces that fly and how many. No two champions share motion, aura and pieces, and champions of one
region move differently from each other as long as there are motions left. A new champion needs its emblem
(tools/art/vfx_art.py) and a re-run of this script.
"""
import colorsys
import glob
import hashlib
import json
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "champion_fx.json")
ELEMENTS = os.path.join(ROOT, "assets", "vfx", "elements")

# How the emblem gives its strength. The first ones listed for a playstyle suit it best.
MOTIONS = ["stamp", "rise", "orbit", "wings", "rain", "brand", "pulse", "shards", "sweep", "bloom", "comet", "crown"]
SUITS = {
    "aggro": ["stamp", "comet", "sweep", "brand", "shards", "pulse"],
    "midrange": ["stamp", "crown", "rise", "wings", "brand", "pulse"],
    "control": ["brand", "orbit", "pulse", "crown", "rain", "shards"],
    "combo": ["orbit", "shards", "comet", "pulse", "bloom", "rain"],
    "tempo": ["sweep", "comet", "wings", "orbit", "stamp", "shards"],
    "ramp": ["bloom", "rise", "crown", "rain", "wings", "orbit"],
}
AURAS = ["buff_rise_sheet", "aura_rising", "kw_runes", "reveal_halo", "kw_light_motes", "portal_ring", "light_pillar",
         "holy_nova", "snow_swirl", "kw_smoke_ring", "arcane_starburst", "kw_arcs", "sig_petals", "kw_shield_glow",
         "sig_ribbons", "heal_bloom"]
BITS = ["spark", "soft", "shard", "kw_sparkles", "kw_feathers", "kw_leaves", "streak_v", "smoke"]


def _hash(*parts):
    return int(hashlib.md5("|".join(map(str, parts)).encode()).hexdigest()[:8], 16)


def champions():
    """{first form's card id: champion entry} for every champion that ships."""
    out = {}
    files = sorted(glob.glob(os.path.join(ROOT, "content", "**", "champions*.json"), recursive=True)
                   + glob.glob(os.path.join(ROOT, "content", "**", "champions", "*.json"), recursive=True))
    for path in files:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        for c in data.get("champions", []) if isinstance(data, dict) else []:
            if c.get("card"):
                out[c["card"]] = c
    return out


def colour(path):
    """The emblem's own colour: the average of its lit, coloured pixels, brought up to full light."""
    im = Image.open(path).convert("RGB").resize((48, 48), Image.BILINEAR)
    r = g = b = w = 0.0
    raw = im.tobytes()
    for i in range(0, len(raw), 3):
        p = (raw[i], raw[i + 1], raw[i + 2])
        hi, lo = max(p), min(p)
        k = (hi - lo) / 255.0 * (hi / 255.0)
        r, g, b, w = r + p[0] * k, g + p[1] * k, b + p[2] * k, w + k
    if w <= 0:
        return [1.0, 0.85, 0.45]
    h, s, v = colorsys.rgb_to_hsv(r / w / 255.0, g / w / 255.0, b / w / 255.0)
    return [round(x, 2) for x in colorsys.hsv_to_rgb(h, min(1.0, s), 1.0)]


def build():
    out, used, by_region = {}, set(), {}
    for card in sorted(champions_cache()):
        art = os.path.join(ELEMENTS, "lvl_%s.webp" % card.replace(":", "--"))
        if not os.path.exists(art):
            continue
        c = champions_cache()[card]
        first = SUITS.get(c.get("playstyle", ""), MOTIONS)
        # the motions that suit it, then the others, each group in an order of its own
        order = sorted(first, key=lambda m: _hash(card, m)) + sorted([m for m in MOTIONS if m not in first], key=lambda m: _hash(card, m))
        seen = by_region.setdefault(c.get("region", ""), {})
        motion = min(order, key=lambda m: (seen.get(m, 0), order.index(m)))
        seen[motion] = seen.get(motion, 0) + 1
        n = _hash(card, "look")
        for k in range(len(AURAS) * len(BITS)):
            aura, bit = AURAS[(n + k) % len(AURAS)], BITS[(n // 97 + k // len(AURAS)) % len(BITS)]
            if (motion, aura, bit) not in used:
                break
        used.add((motion, aura, bit))
        out[card] = {"motion": motion, "col": colour(art), "aura": aura, "bit": bit, "n": 3 + n % 4, "dir": 1 if n % 2 else -1}
    return out


_cache = {}


def champions_cache():
    if not _cache:
        _cache.update(champions())
    return _cache


def text():
    rows = ["  %s: %s" % (json.dumps(k), json.dumps(v)) for k, v in build().items()]
    return "{\n" + ",\n".join(rows) + "\n}\n"


def main():
    new = text()
    if "--check" in sys.argv:
        old = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if json.loads(old or "{}") != json.loads(new):
            print("assets/champion_fx.json is out of date: run python tools/champion_fx.py")
            return 1
        print("champion effects up to date")
        return 0
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(new)
    print("%d champions" % len(json.loads(new)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
