"""Writes Hinako Sorano's picture subjects into the Hikari Academy themed looks (tools/art/themed_looks/hikari.json)
and her star emblem motif (tools/art/themed_star_motifs.json), from her kit block (hinako.py). Rows of the other
Hikari champions are kept as they are.

    python tools/champions63/hinako_looks_extras.py           # write
    python tools/champions63/hinako_looks_extras.py --check   # exit 1 if out of date
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from champions63.hinako import B  # noqa: E402
from champions63.core import relic_entry  # noqa: E402

ART = os.path.join(os.path.dirname(HERE), "art")
LOOKS = os.path.join(ART, "themed_looks", "hikari.json")
MOTIFS = os.path.join(ART, "themed_star_motifs.json")
# Her hair never turns gold, spiky or silver: it loosens, floats and becomes rose/teal/indigo light.
NOT_LIKE = "an original character, her hair never gold, never spiky, never silver"


def short(cid):
    return cid.split(":", 1)[1]


def build(data):
    data = json.loads(json.dumps(data))
    for ch in B.champions:
        data["champions"][ch.key] = {"look": ch.look[0] + ", framed from the waist up",
                                     "own_looks": True,
                                     "forms": {short(f): B.looks[f] + ", " + NOT_LIKE for f in ch.forms}}
        data["relics"][short(relic_entry(ch)["id"])] = ch.relic_look
    forms = {f for ch in B.champions for f in ch.forms}
    for c in B.cards:
        if c["id"] not in forms:
            data["cards"][short(c["id"])] = B.looks[c["id"]]
    return data


def main():
    check = "--check" in sys.argv
    old = json.load(open(LOOKS, encoding="utf-8"))
    text = json.dumps(build(old), indent=1, ensure_ascii=False) + "\n"
    motifs = json.load(open(MOTIFS, encoding="utf-8"))
    new_motifs = dict(motifs)
    for ch in B.champions:
        new_motifs[ch.key] = ch.star_motif
    bad = []
    if open(LOOKS, encoding="utf-8").read() != text:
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
