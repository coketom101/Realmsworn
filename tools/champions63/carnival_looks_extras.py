"""Writes the Hollow Carnival's themed art looks (tools/art/themed_looks/carnival.json) and star emblem motifs
(tools/art/themed_star_motifs.json rows) from the picture subjects written with each kit (carnival_*_extras.py).

    python tools/champions63/carnival_looks_extras.py           # write
    python tools/champions63/carnival_looks_extras.py --check   # exit 1 if out of date
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from champions63.bc_carnival import B  # noqa: E402
from champions63.core import relic_entry  # noqa: E402
from champions63 import carnival_set_extras  # noqa: E402

ART = os.path.join(os.path.dirname(HERE), "art")
LOOKS = os.path.join(ART, "themed_looks", "carnival.json")
MOTIFS = os.path.join(ART, "themed_star_motifs.json")
THEME = ("faded travelling carnival horror theme, a 1900s sideshow at night, patched striped tents, many-coloured paper "
         "balloons, gas lamps and sawdust, unsettling and eerie but never gory")
OBJECT_THEME = "faded travelling carnival theme, tarnished brass, striped paper and old painted wood, gas-lamp glow"


def short(cid):
    return cid.split(":", 1)[1]


def build():
    champs = {}
    form_ids = set()
    for ch in B.champions:
        # own_looks: no "ascended form:" lead (it came back as two-panel pictures); each scene is one single scene.
        champs[ch.key] = {"look": ch.look[0] + ", " + ch.look[1].split(",")[0], "own_looks": True,
                          "forms": {short(f): "one single scene: " + B.looks[f] for f in ch.forms}}
        form_ids |= set(ch.forms)
    cards = {short(c["id"]): B.looks[c["id"]] for c in B.cards if c["id"] not in form_ids}
    relics = {short(relic_entry(ch)["id"]): ch.relic_look for ch in B.champions}
    # the set's own relics, adventure powers and subtype items (carnival_set_extras.py); items use the relic look
    set_looks = carnival_set_extras.looks()
    relics.update({k: v for k, v in set_looks.items() if not k.startswith("power_")})
    powers = {k: v for k, v in set_looks.items() if k.startswith("power_")}
    # enemy foe power looks are added by tools/art/foe_power_looks.py: keep them
    if os.path.exists(LOOKS):
        for k, v in json.load(open(LOOKS, encoding="utf-8")).get("powers", {}).items():
            powers.setdefault(k, v)
    return {"region": "The Hollow Carnival", "style": "paint", "theme": THEME, "object_theme": OBJECT_THEME,
            "champions": champs, "cards": cards, "relics": relics, "powers": powers}


def main():
    check = "--check" in sys.argv
    data = build()
    text = json.dumps(data, indent=2, ensure_ascii=False) + "\n"
    motifs = json.load(open(MOTIFS, encoding="utf-8"))
    new_motifs = dict(motifs)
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
