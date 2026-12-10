"""Shared helpers for The Void War (own pack `voidwar`, 2026-12-10, Thomas): fifteen original six-star sci-fi champions
in one region, split into three factions that are subtypes of every card they own:

    covenant   The Iron Covenant      human powered-armour army: Ostrag, Lyss, Draxon, Kaela, Orion
    ascendant  The Astral Ascendancy  ancient crystalline aliens: Aethurion, Vael'Kor, Seralyth, Mal'Zareth, Chron'Vel
    brood      The Abyssal Brood      evolving alien organisms: Vorath, Xyra, Gorvax, Nethryx, Sythrix

The faction subtype also picks the card border (src/ui/frame_accents.gd). No hooks: the batch modules
(voidwar_covenant.py, voidwar_ascendancy.py, voidwar_brood.py) import these helpers; voidwar_set_extras.py holds the
region's rows for the shared tools. Everything is original: no franchise characters, emblems, names or looks.
"""
from champions63.core import Batch, ab, op, cond, cmp, C, N

X = "voidwar:"
VW = "The Void War"
PACK = "voidwar"

COVENANT, ASCENDANT, BROOD = "covenant", "ascendant", "brood"


class VBatch(Batch):
    """A Batch whose every card (units, spells, landmarks, equipment, forms) carries its champion's faction subtype."""

    def _add(self, c, rarity, look, subtypes=None, support=False, token=False, collectible=True, general=False):
        ch = self.current
        if ch is not None and ch.subtype:
            subs = list(subtypes or c.get("subtypes", []))
            if ch.subtype not in subs:
                subs.insert(0, ch.subtype)
            subtypes = subs
        return Batch._add(self, c, rarity, look, subtypes, support, token, collectible, general)


PACK_SUBTYPES = [
    (COVENANT, "Iron Covenant", "Iron Covenant", [VW], "The human war-machine of the Void War: powered armour, "
                                                       "industrial weapons and soldiers who never stop."),
    (ASCENDANT, "Ascendant", "Ascendants", [VW], "The Astral Ascendancy: an ancient alien people of crystal, "
                                                 "light and mind."),
    (BROOD, "Brood", "Brood", [VW], "The Abyssal Brood: living swarms that change shape to win."),
    ("automaton", "Automaton", "Automatons", [VW], "Draxon's drones and the war machines they build."),
    ("hologram", "Hologram", "Holograms", [VW], "Light-made decoys that fight like the real thing."),
    ("rift", "Rift", "Rifts", [VW], "Torn doorways between two places at once."),
    ("prism", "Prism", "Prisms", [VW], "Floating crystals that split and bend light."),
    ("husk", "Husk", "Husks", [VW], "Shed armour plates that come alive and burst."),
    ("thrall", "Neural Thrall", "Neural Thralls", [VW], "Minds the Brood took and gave a new shape."),
    ("formation", "Formation", "Formations", [VW], "The patterns Aethurion's six blades fly in."),
]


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


def no_sub(s, where="board"):
    left = {"subtype_count": s}
    if where != "board":
        left["in"] = where
    return cmp(left, "<", 1)


def my_stacks(kw):
    return {"stacks": kw}


def stacks_at_least(kw, n):
    return cmp({"stacks": kw}, ">=", n)


def spell_type():
    return cond("event_card_type", card_type="spell")


def unit_type():
    return cond("event_card_type", card_type="unit")


HAS_ENEMY = cmp(N("enemies"), ">=", 1)
HAS_FOLLOWER = cmp(N("enemies"), ">=", 1)

# ---------------------------------------------------------------- keyword ids (defined in the batch modules)
HEAT, LOCKED, LINKED, MOMENTUM, WEIGHTED = X + "heat", X + "locked_on", X + "linked", X + "airspeed", X + "weighted"
SUNBLADE, RIFTSTEP, REFRACT, WARD, RECORDED = (X + "sunblade", X + "riftstep", X + "refract", X + "ward",
                                               X + "recorded")
GORGE, SPORES, CARAPACE, ASSIMILATED, REACTIVE = (X + "gorge", X + "spores", X + "carapace", X + "assimilated",
                                                  X + "reactive")

RIFTS = {"subtype_count": "rift", "in": "landmarks"}
PRISMS = {"subtype_count": "prism", "in": "landmarks"}
