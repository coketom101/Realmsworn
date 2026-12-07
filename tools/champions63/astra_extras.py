"""Shared helpers for the 12 new Astralab champions (tools/champions63/astra_torment.py, astra_elight.py, astra_rev.py)
and the writer of their themed art looks.

Thomas's three Astralab packs keep the look of their repainted pictures (tools/art/themed_looks/astra_*.json: the pack's
theme words in the game's painted style), so the new champions get their prompts through themed looks files of their
own, tools/art/themed_looks/astra_<pack>_new63.json, which this script writes from the champion blocks. THEMED wins over
the plain looks tools/art/make_art_list.py takes from champions63 (_new63), so nothing else changes.

    python tools/champions63/astra_extras.py        # rewrite the three themed looks files (run_chain does not need it)
    python tools/champions63/astra_extras.py --check
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))

from champions63.core import ab, op, cmp, C  # noqa: E402


def lu(pack, counter, n, into):
    return {"counter": counter, "at_least": n, "into": pack + into}


def gs(*e, **k):
    return ab("game_start", *e, **k)


def rs(*e, **k):
    return ab("round_start", *e, **k)


def re_(*e, **k):
    return ab("round_end", *e, **k)


def gem(n=1):
    return op("gain_gem", amount=n)


def kill(t, **kw):
    return op("kill", target=t, **kw)


def with_kw(effect, k):
    e = dict(effect)
    e["with_keyword"] = k
    return e


def with_sub(effect, sub):
    e = dict(effect)
    e["with_subtype"] = sub
    return e


def has_kw(k):
    return {"type": "event_unit_has_keyword", "keyword": k}


def sub_is(s):
    return {"type": "event_card_subtype", "subtype": s}


def harmful(batch):
    """Marks the keyword just added as harmful (Cleanse removes it, share_keywords never spreads it)."""
    batch.keywords[-1]["harmful"] = True


def boost_deck(batch, ch, p=1, h=1, champion=False):
    """Sim tuning (2026-12-07, champion_matchups vs the 40 base champions): raises the Power and Health of every
    follower unit of this batch in the champion's starting deck (and its first form with champion=True). Only ever
    raises: weak new champions are lifted toward the middle of the roster, never pulled down."""
    ids = set(ch.deck) - {ch.forms[0]}
    if champion:
        ids.add(ch.forms[0])
    for c in batch.cards:
        if c["id"] in ids and c.get("type") == "unit":
            c["power"] += p
            c["health"] += h


STORY_KEYS = ("prefix", "region", "style", "theme", "object_theme")
THEMES = {
    "astra_torment": "astra_torment.json",
    "astra_elight": "astra_elight.json",
    "astra_rev": "astra_rev.json",
}


def themed_looks():
    """{file name: themed looks dict} for the new champions of each Astralab pack."""
    import champions63
    out = {}
    for b in champions63.batches():
        if not b.pack.startswith("astra_"):
            continue
        with open(os.path.join(ROOT, "tools", "art", "themed_looks", THEMES[b.pack]), encoding="utf-8") as f:
            base = json.load(f)
        prefix = b.pack + ":"
        d = {"_about": "The four new %s champions (tools/champions63/%s.py, written by astra_extras.py): the pack's own "
                       "theme words, so they match its repainted pictures." % (base["region"], b.tag)}
        for k in STORY_KEYS:
            if k in base:
                d[k] = base[k]
        d["champions"], d["cards"], d["relics"] = {}, {}, {}
        forms = set()
        for ch in b.champions:
            fl = {}
            for n, fid in enumerate(ch.forms):
                scene = b.looks[fid]
                fl[fid.split(":", 1)[1]] = scene
                forms.add(fid)
            d["champions"][ch.key] = {"look": ch.look[0], "forms": fl, "own_looks": True}
            from champions63 import relic_id
            d["relics"][relic_id(ch).split(":", 1)[1]] = ch.relic_look
        for cid, look in b.looks.items():
            if cid not in forms:
                d["cards"][cid.split(":", 1)[1]] = look
        out["%s_new63.json" % b.pack] = d
    return out


def main():
    check = "--check" in sys.argv
    bad = 0
    for name, d in themed_looks().items():
        path = os.path.join(ROOT, "tools", "art", "themed_looks", name)
        text = json.dumps(d, indent=1, ensure_ascii=False) + "\n"
        old = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
        if old != text:
            bad += 1
            if not check:
                with open(path, "w", encoding="utf-8") as f:
                    f.write(text)
    print("%d themed looks files %s" % (bad, "out of date" if check else "written"))
    if check and bad:
        sys.exit(1)


if __name__ == "__main__":
    main()
