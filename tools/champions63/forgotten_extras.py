"""Shared helpers for The Forgotten One (own pack `forgotten`, 2026-12-09): a modern-day town the Realms left off every
map, whose people woke with powers shaped by who they already were. Eight original champions; names and looks are
invented (broad traits only, no likenesses). No hooks: the champion modules (forgotten.py, forgotten_home.py) import
these helpers. Keyword ids used by both modules live here as plain strings; forgotten.py defines them."""
from champions63.core import ab, op, cond, cmp, C, N, create, summon, grant, perm, temp, dmg

X = "forgotten:"
FO = "The Forgotten One"


def gs(*e, **k):
    return ab("game_start", *e, **k)


def rs(*e, **k):
    return ab("round_start", *e, **k)


def re_(*e, **k):
    return ab("round_end", *e, **k)


def gem(n=1):
    return op("gain_gem", amount=n)


def lu(counter, n, into):
    return {"counter": counter, "at_least": n, "into": X + into}


VEST, WHET, INSIGHT, THRIFT, PULSE = ("base:item_padded_vest", "base:item_whetstone", "base:item_insight_rune",
                                      "base:item_thrift_rune", "base:item_giants_pulse")
_ITEM_TEXT = {VEST: "Padded Vest (+0|+3)", WHET: "Whetstone (+2|+0)", INSIGHT: "Insight Rune (also draw 1)",
              THRIFT: "Thrift Rune (cost 1 less)", PULSE: "Giant's Pulse (+3|+3 and Regeneration)"}


def level_items(*rows):
    """(card key, plural name, item) rows -> the five level-reward rows core.level_rewards reads."""
    return [(X + key, item, "Your %s start with %s" % (plural, _ITEM_TEXT[item])) for key, plural, item in rows]


def stacks(t, kw, n=1, **kw2):
    return op("add_stacks", target=t, keyword=kw, amount=n, **kw2)


def sub_is(s):
    return cond("event_card_subtype", subtype=s)


def has_sub(s, n=1, where="board"):
    left = {"subtype_count": s}
    if where != "board":
        left["in"] = where
    return cmp(left, ">=", n)


def no_sub(s):
    return cmp({"subtype_count": s}, "<", 1)


HAS_ENEMY = cmp(N("enemies"), ">=", 1)

# ---------------------------------------------------------------- keyword ids (defined in forgotten.py)
DEVOTED, SHY = X + "devoted", X + "shy"
INSIST = X + "insisted"
# Jarek's Rugs (Spots on your own board) and Juleth's Spots (on the enemy's)
UNDERLAY, THICK_PILE, DOORMAT, HEARTH_RUG = X + "underlay", X + "thick_pile", X + "doormat", X + "hearth_rug"
RUGS = [UNDERLAY, THICK_PILE, DOORMAT, HEARTH_RUG]
WET_FLOOR, BLEACH, POLISH, DUST_SHEET, TIDY_AWAY = (X + "wet_floor", X + "bleach", X + "polish", X + "dust_sheet",
                                                    X + "tidy_away")
SPOTS = [WET_FLOOR, BLEACH, POLISH, DUST_SHEET, TIDY_AWAY]
ANTIDOTE = X + "antidote"
LESSON_SUB = "lesson"


def rug_under(target):
    """Lay a random Rug under each target (the Spot springs at once)."""
    return op("choose_random", options=[[op("mark_spot", target=target, keyword=k)] for k in RUGS])


def rug_next(keyword=None):
    """A Rug on your own next empty spot: the next ally you summon steps on it."""
    if keyword:
        return op("mark_spot", side="own", at="next_empty", keyword=keyword)
    return op("choose_random", options=[[op("mark_spot", side="own", at="next_empty", keyword=k)] for k in RUGS])


def spot(keyword, at="next_empty", count=1):
    e = op("mark_spot", side="enemy", at=at, keyword=keyword)
    if count != 1:
        e["count"] = count
    return e


def random_spot(at="next_empty"):
    return op("choose_random", options=[[spot(k, at)] for k in SPOTS])
