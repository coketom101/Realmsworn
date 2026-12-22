"""Shared helpers for the ten champions of the eight small lands (2026-12-22; Thomas: "make it 10 and fit it in regions
that dont have many champions"). Gallowmere, Veilspire, Cinderforge, Thornhollow, Varrow Marches, Mirelight Fens,
Oakhallow and Greywall had one champion each. Rules: src/engine/small_lands.gd (tests/suites/small_lands_engine.gd).
No hooks: this module only holds helpers the champion modules import."""
from champions63.core import (Batch, S, ab, op, when, cond, NOT, cmp, C, N, perm, temp, grant, dmg, heal, draw, summon, create,
                              ctr, rally, stun, frost, at_least)
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT


def big(batch, *args, **k):
    """The champion's own big unit (cost 6-8): one copy in its deck, never counted as a support card."""
    return batch.unit(*args, support=True, own_big_unit=True, **k)


def innate(key, name, champion, text, *abilities):
    return {"id": X + "power_" + key, "name": name, "rarity": "rare", "kind": "level_power", "champion": X + "champ_" + champion,
            "text": text, "abilities": list(abilities)}


def on_forms(batch, *keys, **fields):
    """Card fields for champion forms (Batch.form takes none)."""
    for c in batch.cards:
        if c["id"] in [X + k for k in keys]:
            c.update(fields)
