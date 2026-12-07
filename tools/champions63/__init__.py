"""The 63 new champions (2026-12-07). See core.py for the layout.

Batch modules are found by themselves: every tools/champions63/*.py that defines a module-level Batch `B` (not core,
build, extras), in name order. A thread that adds champions only ADDS its own module file; every shared tool reads
the champions through the functions below, so no table needs a new row.
"""
import glob
import importlib
import os

HERE = os.path.dirname(os.path.abspath(__file__))
NOT_BATCHES = {"__init__", "core", "build"}


def batch_modules():
    out = []
    for path in sorted(glob.glob(os.path.join(HERE, "*.py"))):
        name = os.path.splitext(os.path.basename(path))[0]
        if name in NOT_BATCHES or name.endswith("_extras"):
            continue
        out.append(name)
    return out


def batches():
    out = []
    for m in batch_modules():
        mod = importlib.import_module("champions63." + m)
        if hasattr(mod, "B"):
            out.append(mod.B)
    tags = [b.tag for b in out]
    assert len(tags) == len(set(tags)), "two batch modules share a tag: %s" % tags
    return out


def champions():
    out = []
    for b in batches():
        out += b.champions
    ids = [c.cid for c in out]
    assert len(ids) == len(set(ids)), "a champion is in two batch modules"
    return out


def by_pack():
    """{pack: [Champion]}"""
    out = {}
    for c in champions():
        out.setdefault(c.pack, []).append(c)
    return out


# ---------------------------------------------------------------- adapters for the shared tools
def synergy_rows():
    return {c.cid: list(c.synergies) for c in champions()}


def subtype_rows():
    return {c.cid: [c.subtype] for c in champions() if c.subtype}


def stories():
    """{champion id: [(leg, intro, outro)] x 4} (journey_stories_packs takes full ids as keys)."""
    out = {}
    for c in champions():
        assert len(c.story) == 4, c.cid + " needs 4 Journey legs"
        out[c.cid] = list(c.story)
    return out


def items():
    """{pack: [item dict]} for tools/items_batch2 (champion-tied items)."""
    out = {}
    for c in champions():
        if not c.item:
            continue
        out.setdefault(c.pack, []).append(dict(c.item) | {"champion_id": c.cid})
    for m in extras_modules():   # a set's subtype items (no champion), e.g. drakes_extras.SET_ITEMS
        for d in (m.SET_ITEMS() if hasattr(m, "SET_ITEMS") else []):
            out.setdefault(getattr(m, "PACK", "beyond"), []).append(dict(d))
    return out


def relic_id(c):
    from champions63.core import relic_entry
    return relic_entry(c)["id"]


def star_motifs():
    return {c.cid: c.star_motif for c in champions() if c.star_motif}


def keyword_glyphs():
    out = {}
    for b in batches():
        out.update(b.glyphs)
    return out


def card_looks():
    out = {}
    for b in batches():
        out.update(b.looks)
    return out


def set_rows(field):
    """Rows a new Worlds Beyond set adds to a shared tool (region music, region pictures, foes, pack adventures,
    lore), from every tools/champions63/*_set_extras.py that defines a list named `field` (e.g. carnival_set_extras)."""
    out = []
    for path in sorted(glob.glob(os.path.join(HERE, "*_set_extras.py"))):
        name = os.path.splitext(os.path.basename(path))[0]
        out += list(getattr(importlib.import_module("champions63." + name), field, []))
    return out


def pack_subtypes():
    """{pack: [(id, name, plural, regions, text)]}: new pack subtypes a batch declares (Batch attribute pack_subtypes)."""
    out = {}
    for b in batches():
        for row in getattr(b, "pack_subtypes", []):
            out.setdefault(b.pack, []).append(tuple(row))
    return out


# ---------------------------------------------------------------- set extras (whole new Worlds Beyond sets)
def extras_modules():
    """Every tools/champions63/*_extras.py, in name order (a new set's relics, powers, foes, adventure, art, music)."""
    out = []
    for path in sorted(glob.glob(os.path.join(HERE, "*_extras.py"))):
        name = os.path.splitext(os.path.basename(path))[0]
        out.append(importlib.import_module("champions63." + name))
    return out


def run_extras(hook, *args):
    """Lets each extras module add its rows to a shared tool: calls <module>.<hook>(*args) where it exists.
    Hooks: relics(SETS), powers(tool module), subtype_items(out), foe_groups(GROUPS),
    pack_adventure(BOSS_POWERS, ADVENTURES, power), region_art(REGIONS, STYLE), region_music(TRACKS)."""
    for m in extras_modules():
        fn = getattr(m, hook, None)
        if fn is not None:
            fn(*args)
