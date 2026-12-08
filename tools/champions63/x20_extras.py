"""Shared helpers for the 20 design-space champions (2026-12-08, thread "Find new champion design space"; Thomas:
"do the mechanics that seem the most fun", every Hearthstone/Yu-Gi-Oh concept and Ruin from the MTG list, each with a
full card set). Broad ideas only, rebuilt under our own names and rules: no card names, text or art from those games.
No hooks: this module only holds helpers the champion modules import."""
from champions63.core import ab, op, cond, NOT, create

X = "expansion1:"


def gs(*e, **k):
    return ab("game_start", *e, **k)


def rs(*e, **k):
    return ab("round_start", *e, **k)


def re_(*e, **k):
    return ab("round_end", *e, **k)


def gem(n=1):
    return op("gain_gem", amount=n)


def one_of(*cards):
    """Create one of these cards at random."""
    return op("choose_random", options=[[create(c)] for c in cards])


def lu(counter, n, into):
    return {"counter": counter, "at_least": n, "into": X + into}


HOLD = cond("holds_regalia")
ENEMY_HOLDS = cond("holds_regalia", side="enemy")
NOBODY_HOLDS = [NOT(HOLD), NOT(ENEMY_HOLDS)]

VEST, WHET, INSIGHT, THRIFT = ("base:item_padded_vest", "base:item_whetstone", "base:item_insight_rune",
                               "base:item_thrift_rune")
VEST_T, WHET_T, INSIGHT_T, THRIFT_T = "Padded Vest (+0|+3)", "Whetstone (+2|+0)", "Insight Rune", "Thrift Rune (cost 1 less)"


def level_items(*pairs):
    """(card key, item) pairs -> the five level-reward rows core.level_rewards reads."""
    names = {VEST: VEST_T, WHET: WHET_T, INSIGHT: INSIGHT_T, THRIFT: THRIFT_T}
    out = []
    for key, name, item in pairs:
        out.append((X + key, item, "Your %ss start with %s" % (name, names[item])))
    return out
