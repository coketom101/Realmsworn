"""The Hollow Carnival (Worlds Beyond set, 2026-12-07): shared batch, keywords, tokens and helpers.

The set is split over three files so no file grows huge: carnival_base_extras.py (this one), carnival_a_extras.py
(Moxie, Corvo, Zell, Otto, Vesper), carnival_b_extras.py (Mirthmaker, Tilda, Barnaby, Calliope, Gutterlamp, general
cards). tools/champions63/bc_carnival.py imports them and exposes the Batch `B` (only that module is discovered).

A faded travelling big top where the acts never stop: 1900s sideshow, many-coloured balloons, unsettling but never gory.
Never: raincoat clowns, single red balloons, sewers or film lookalikes. All names and characters are original.
"""
from champions63.core import (Batch, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,  # noqa: F401
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER, S)

B = Batch("beyond", "carnival")
X = "beyond:"
HC = "The Hollow Carnival"


def lu(counter, n, into):
    return {"counter": counter, "at_least": n, "into": X + into}


def gs(*e, **k):
    return ab("game_start", *e, **k)


def rs(*e, **k):
    return ab("round_start", *e, **k)


def re_(*e, **k):
    return ab("round_end", *e, **k)


def gem(n=1):
    return op("gain_gem", amount=n)


def with_sub(effect, sub):
    e = dict(effect)
    e["with_subtype"] = sub
    return e


def with_kw(effect, k):
    e = dict(effect)
    e["with_keyword"] = k
    return e


def max_p(effect, n):
    e = dict(effect)
    e["max_power"] = n
    return e


def sub_count(sub, where="board"):
    return {"subtype_count": sub, "in": where}


def harmful(kid):
    for k in B.keywords:
        if k["id"] == kid:
            k["harmful"] = True
    return kid


# ---------------------------------------------------------------------------------------------- Balloons (Pop)
BALLOON = X + "balloon"
B.current = None
B.unit("balloon", "Balloon", 1, 1, 1, ["ephemeral"], "When I pop, the card I copy repeats its When summoned effect.", [],
       None, "a single carnival balloon on a frayed string, pale striped paper, drifting in lamplight",
       subtypes=["balloon"], token=True, balloon=True)


def balloon(target=None, n=1):
    """Summon n Balloons; with a target, Balloons that copy each target unit (they replay its When summoned)."""
    e = op("balloon")
    if target:
        e["target"] = target
    if n != 1:
        e["count"] = n
    return e


IS_BALLOON = cond("event_card_subtype", subtype="balloon")
NOT_BALLOON = NOT(IS_BALLOON)
POPS = C("pops")


def pop_all():
    return with_sub(op("kill", target="all_allies"), "balloon")
