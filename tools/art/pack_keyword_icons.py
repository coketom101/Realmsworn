"""Keyword icons for the bundled content packs (Worlds Beyond, the three Astralab packs), in the same style as the base
set (tools/art/keyword_icons.py STYLE). One original symbol per keyword, none shared with another keyword.
Thomas (2026-12-06) asked whether any keywords were missing icons: 87 pack keywords were.

  python tools/art/pack_keyword_icons.py /tmp/pack_icons.csv
  python tools/art/openai_batch.py --csv /tmp/pack_icons.csv --out <full-size folder> --quality low --cap 3
  python tools/art/shrink_art.py <full-size folder> --only keywords      (128 px PNGs in art/keywords)

Files: art/keywords/<pack>--<id>.png (ArtFolder.keyword_icon("<pack>:<id>")). tests/test_keyword_icons.py checks that
every keyword of base and the bundled packs has a GLYPHS/PACK_GLYPHS entry and an icon file, and that no two share one.
"""
import csv
import glob
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import keyword_icons as K  # noqa: E402

ROOT = K.ROOT

# full keyword id -> the symbol (our own designs)
PACK_GLYPHS = {
    # Eternal Light
    "astra_elight:judgement_keyword": "a balance scale with a downward-pointing sword as its beam",
    "astra_elight:blessed_keyword": "two open palms with a small glowing drop above them",
    "astra_elight:conviction_keyword": "a clenched gauntlet holding a flame upright",
    "astra_elight:anoint": "an oil flask tipping a single golden drop onto a crown",
    "astra_elight:aegis": "a round shield with radiant spikes bursting from its rim",
    "astra_elight:vow": "a raised right hand with a ribbon tied around the wrist",
    "astra_elight:radiance": "a sun disc with long straight rays and a hollow centre",
    "astra_elight:valor": "a winged helmet",
    # Final Revelation
    "astra_rev:rev_awakening": "an eye opening with rays above the lid",
    "astra_rev:rev_meditation": "a seated figure in a lotus pose under a small circle",
    "astra_rev:rev_devotion": "a kneeling figure holding a lantern up",
    "astra_rev:rev_sacrifice": "a dagger laid across an altar stone",
    "astra_rev:rev_preservation": "a sealed jar with a leaf inside",
    "astra_rev:gestate": "a cocoon hanging from a twig",
    "astra_rev:petrify": "a stone hand cracked down the middle",
    "astra_rev:doom": "a tolling bell with a crack",
    "astra_rev:upturned": "a royal crown flipped upside down with its points facing downward and a small curved flip arrow",
    "astra_rev:invert": "two curved arrows chasing each other in a circle, one up one down",
    "astra_rev:endure": "a mountain peak standing in wind lines",
    # Reign of Torment
    "astra_torment:torment_keyword": "a barbed whip coiled in a circle",
    "astra_torment:despair": "a weeping mask with a single tear",
    "astra_torment:puppet": "a small wooden puppet hanging limp",
    "astra_torment:strings": "a hand with strings hanging from each finger",
    "astra_torment:spite": "a snake biting back over its own shoulder",
    "astra_torment:hexcraft": "a hexagon sigil with a small eye in the middle",
    "astra_torment:execute": "an executioner's axe over a block",
    # Worlds Beyond
    "beyond:abduct": "a beam of light lifting a small figure upward from below a disc",
    "beyond:mutagen": "a vial with a twisted double helix inside",
    "beyond:iai": "a katana half drawn from its sheath with a flash line",
    "beyond:blossom": "a single falling cherry petal",
    "beyond:ambush": "a dagger hidden behind a bush leaf",
    "beyond:seal": "a paper talisman stamped with a round seal",
    "beyond:bonded": "two linked rings",
    "beyond:momentum": "a metronome with its arm swinging",
    "beyond:pilot": "a robot helmet with a visor slit",
    "beyond:rewind": "a clock face with an arrow turning backwards",
    "beyond:detention": "a school bell with a small lock hanging from it",
    "beyond:psi": "a head silhouette with ripples coming from the forehead",
    "beyond:council": "three seats in a half circle",
    "beyond:lockup": "a jail cell door with bars",
    "beyond:fuse": "a round bomb with a lit fuse",
    "beyond:prospect": "a pickaxe over a gold nugget",
    "beyond:quickdraw": "a revolver leaving a holster with a speed line",
    "beyond:stampede": "a bull's head lowered with dust clouds behind",
    "beyond:venom": "a snake fang dripping green",
    "beyond:rails": "a railway track running to a vanishing point",
    "beyond:cursed": "a stitched rag doll with button eyes",
    "beyond:gift": "a wrapped gift box with a ribbon and a dark wisp leaking out",
    "beyond:clue": "a magnifying glass over a footprint",
    "beyond:feral": "three claw slashes",
    "beyond:wail": "a screaming ghost face with an open mouth",
    "beyond:sanctify": "a holy water flask with a cross of light above it",
    "beyond:carrion": "a crow perched on a bone",
    "beyond:vigil": "a lantern held on a pole in the dark",
    "beyond:canopic": "a canopic jar with an animal-head lid",
    "beyond:shroud": "a burial cloth draped over a shape",
    "beyond:monument": "an obelisk",
    "beyond:solar": "a sun disc held between two curved horns",
    "beyond:riddle": "a sphinx head in profile",
    "beyond:sandglass": "an hourglass with sand running",
    "beyond:pounce": "a cat's paw with claws out mid-leap",
    "beyond:infest": "a beetle burrowing into a leaf",
    "beyond:duel": "two rapiers crossed point to point",
    "beyond:promote": "a chevron rank badge with a star",
    "beyond:rounds": "three bullets standing in a row",
    "beyond:bounty": "a wanted poster nailed up with a coin",
    "beyond:embrace": "two bony arms wrapping around a figure",
    "beyond:study": "an alien eye examining a small figure under a lens",
    "beyond:hive": "a honeycomb cell cluster",
    "beyond:ascended": "a figure rising into a ring of stars",
    "beyond:inked": "a brush dripping ink onto a scroll",
    "beyond:drumbeat": "a taiko drum with two sticks",
    "beyond:gust": "a swirl of wind blowing leaves",
    "beyond:foxfire": "a fox tail made of blue flame",
    "beyond:serenity": "a still pond with a single ripple and a stone",
    "beyond:prune": "a pair of garden shears cutting a twig",
    "beyond:signal": "a radio dish sending three waves to a star",
    "beyond:kindle": "a match head bursting into flame",
    "beyond:brew": "a bubbling round potion flask",
    "beyond:seance": "a candle in front of a crystal ball",
    "beyond:salvage": "a wrench crossed with a bone",
    "beyond:tithe": "a coin dropping into an offering bowl",
    "beyond:embalm": "a mummy-wrapped hand",
    "beyond:rebirth": "a scarab beetle carrying a sun disc",
    "beyond:crush": "a fist pressing down on a cracked stone",
    "beyond:hunger": "an open mouth with fangs over an empty bowl",
    "beyond:clone": "two identical silhouettes, the second dotted",
}

# The 63 new champions (2026-12-07): their keyword symbols live with each kit in tools/champions63/.
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import champions63  # noqa: E402

PACK_GLYPHS.update(champions63.keyword_glyphs())
# Second-wave Worlds Beyond sets keep their keyword symbols with the rest of each set (tools/worlds2/).
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from worlds2 import build as _worlds2  # noqa: E402
PACK_GLYPHS.update(_worlds2.glyphs())


def pack_keywords():
    """Every keyword of the bundled packs: [(full id, name, pack)] in file order."""
    out = []
    for f in sorted(glob.glob(os.path.join(ROOT, "content", "packs", "*", "keywords.json")) +
                    glob.glob(os.path.join(ROOT, "content", "packs", "*", "keywords", "*.json"))):
        pack = os.path.relpath(f, os.path.join(ROOT, "content", "packs")).split(os.sep)[0]
        for k in json.load(open(f, encoding="utf-8")).get("keywords", []):
            out.append((k["id"], k.get("name", k["id"]), pack))
    return out


def rows():
    out = []
    for kid, name, pack in pack_keywords():
        glyph = PACK_GLYPHS.get(kid)
        if not glyph:
            continue
        out.append({"category": "keywords", "what": "keyword icon", "id": kid, "name": name,
                    "file": "keywords/%s.png" % kid.replace(":", "--"), "size": "1024x1024", "shown_as": "keyword icon (20-32 px)",
                    "prompt": "%s: %s" % (K.STYLE, glyph), "negative": K.NEGATIVE, "pack": pack})
    return out


if __name__ == "__main__":
    path = sys.argv[1] if len(sys.argv) > 1 else "pack_keyword_icons.csv"
    r = rows()
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(r[0].keys()))
        w.writeheader()
        w.writerows(r)
    print("%d icons -> %s" % (len(r), path))
