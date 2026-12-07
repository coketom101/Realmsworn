"""Writes the Hellbreak pack's themed art looks (tools/art/themed_looks/hellbreak.json) and star emblem motifs
(tools/art/themed_star_motifs.json rows) from the picture subjects written with each kit (hellbreak*.py) and the
pack's own relics/powers/items (hellbreak_set_extras.py). Style: modern-day anime (Thomas picked "Look C", 2026-12-07).

    python tools/champions63/hellbreak_looks_extras.py           # write
    python tools/champions63/hellbreak_looks_extras.py --check   # exit 1 if out of date
"""
import importlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import champions63  # noqa: E402
from champions63.core import relic_entry  # noqa: E402

ART = os.path.join(os.path.dirname(HERE), "art")
LOOKS = os.path.join(ART, "themed_looks", "hellbreak.json")
MOTIFS = os.path.join(ART, "themed_star_motifs.json")
THEME = ("modern-day city at night, rain on asphalt, neon signs and streetlights, violet hellfire leaking from cracks "
         "in the street, demon-hunter urban action theme")
CARD_THEME = ("one main subject, uncluttered background, modern-day city at night, rain and neon, "
              "the scene's own colours and lighting, a hint of hellfire")
OBJECT_THEME = "modern-day demon-hunter gear, gunmetal, scratched steel and old brass, violet hellfire glow, rain drops"


def short(cid):
    return cid.split(":", 1)[1]


def batches():
    return [b for b in champions63.batches() if b.pack == "hellbreak"]


def set_looks():
    try:
        mod = importlib.import_module("champions63.hellbreak_set_extras")
    except ImportError:
        return {}
    return mod.looks()


def build():
    champs, cards, relics = {}, {}, {}
    for B in batches():
        form_ids = set()
        for ch in B.champions:
            champs[ch.key] = {"look": ch.look[0] + ", " + ch.look[1].split(",")[0], "own_looks": True,
                              "forms": {short(f): "one single scene: " + B.looks[f] for f in ch.forms}}
            form_ids |= set(ch.forms)
            if ch.relic_look:
                relics[short(relic_entry(ch)["id"])] = ch.relic_look
        cards.update({short(c["id"]): B.looks[c["id"]] for c in B.cards if c["id"] not in form_ids})
    extra = set_looks()
    relics.update({k: v for k, v in extra.items() if not k.startswith(("power_", "item_"))})
    powers = {k: v for k, v in extra.items() if k.startswith("power_")}
    # enemy foe power looks are added by tools/art/foe_power_looks.py: keep them
    if os.path.exists(LOOKS):
        for k, v in json.load(open(LOOKS, encoding="utf-8")).get("powers", {}).items():
            powers.setdefault(k, v)
    # Card pictures (2026-12-07 redo): a lighter theme with varied lighting, and the Arms drawn as the weapon alone.
    # Firearms drawn alone are refused by the image filter ("illicit"), so those four show a hunter holding them.
    held = {"grudge_launcher", "harpoon_gun", "hellmouth_shotgun", "rattle_gun"}
    arms = sorted(short(c["id"]) for B in batches() for c in B.cards
                  if "arm" in c.get("subtypes", []) and short(c["id"]) not in held)
    return {"region": "The Hellbreak", "prefix": "hellbreak:", "style": "anime", "theme": THEME, "card_theme": CARD_THEME,
            "object_cards": arms, "object_theme": OBJECT_THEME, "champions": champs, "cards": cards, "relics": relics,
            "powers": powers}


def main():
    check = "--check" in sys.argv
    text = json.dumps(build(), indent=2, ensure_ascii=False) + "\n"
    motifs = json.load(open(MOTIFS, encoding="utf-8"))
    new_motifs = dict(motifs)
    for B in batches():
        for ch in B.champions:
            new_motifs[ch.key] = ch.star_motif
    bad = []
    old = open(LOOKS, encoding="utf-8").read() if os.path.exists(LOOKS) else None
    if old != text:
        bad.append(LOOKS)
        if not check:
            open(LOOKS, "w", encoding="utf-8").write(text)
    if new_motifs != motifs:
        bad.append(MOTIFS)
        if not check:
            open(MOTIFS, "w", encoding="utf-8").write(json.dumps(new_motifs, indent=1, ensure_ascii=False) + "\n")
    if check and bad:
        print("out of date: " + ", ".join(bad))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
