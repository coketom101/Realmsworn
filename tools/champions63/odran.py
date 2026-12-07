"""Odran Rimeborn, the Spirit-Walker (Frostmere, Expansion 1; Thomas 2026-12-07: a spirit-stance champion of our own).

Every round Odran Calls a Spirit: you pick 1 of 3 free Spirit Calls (Boar, Wolf, Elk, Owl). He takes that Spirit and
drops the one he had (his last form keeps them all). Each Call adds 1 Bond to its Spirit; a Call with 3 Bond
Unleashes that Spirit's beast (once each). Engine: conjure `tokens: true` (a subtype's tokens may be offered) and
remove_keyword with_keyword / without_keyword filters (tests/suites/odran_spirits.gd).
Every piece of the kit lives in this block (see core.py)."""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, perm, temp, grant, dmg, draw, summon,
                              create, ctr)

B = Batch("expansion1", "odran")
B.pack_subtypes = [("spirit_call", "Spirit Call", "Spirit Calls", ["Frostmere"],
                    "The four animal spirits a spirit-walker can call: Boar, Wolf, Elk and Owl.")]
X = "expansion1:"
FM = "Frostmere"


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


SPIRITS = ["boar", "wolf", "elk", "owl"]
CALL_SUB = "spirit_call"
# Conjure from the four Spirit Calls (tokens of the subtype spirit_call).
CALL = op("conjure", subtype=CALL_SUB, tokens=True)
IS_CALL = cond("event_card_subtype", subtype=CALL_SUB)

# ------------------------------------------------------------------------------------------- keywords
SW = B.keyword("spirit_walker", "Spirit-Walker",
               "I take the Spirit you Call, one at a time. Each Call adds 1 Bond to its Spirit, and a Call with 3 "
               "Bond Unleashes that Spirit's beast (once each).",
               glyph="a hooded figure with four animal shadows around him: boar, wolf, elk and owl", look="runes",
               ai_value=0.6)
BOAR = B.keyword("boar_spirit", "Boar Spirit", "When I attack: I get +2|+0 and Overwhelm this round.",
                 [ab("on_attack", temp("self", 2, 0), grant("self", "overwhelm", duration="round"))],
                 glyph="the head of a tusked boar made of pale blue spirit light", look="embers", ai_value=1.0)
WOLF = B.keyword("wolf_spirit", "Wolf Spirit", "When I attack: Attacking allies get +1|+0 this round.",
                 [ab("on_attack", temp("attacking_allies", 1, 0))],
                 glyph="a howling wolf head made of pale blue spirit light", look="runes", ai_value=1.0)
ELK = B.keyword("elk_spirit", "Elk Spirit", "Round Start: I get Barrier.",
                [ab("round_start", grant("self", "barrier", duration="round"))],
                glyph="the antlered head of an elk made of pale blue spirit light", look="frost", ai_value=1.0)
OWL = B.keyword("owl_spirit", "Owl Spirit", "Round End: Foresee 1.",
                [ab("round_end", op("foresee", amount=1))],
                glyph="the face of a snowy owl with wide eyes made of pale blue spirit light", look="runes",
                ai_value=0.6)
SPIRIT_KW = {"boar": BOAR, "wolf": WOLF, "elk": ELK, "owl": OWL}

# What each Call gives Odran (and, with the 5-star, every ally): stats and a keyword. Owl also draws and Stuns.
CALL_BUFF = {"boar": (2, 0, "overwhelm"), "wolf": (1, 1, "quick_attack"), "elk": (0, 2, "regeneration"),
             "owl": (0, 1, None)}
WILD_KEYWORDS = ["overwhelm", "regeneration", "quick_attack", "tough", "challenger", "lifesteal"]


def random_keyword(target):
    return op("choose_random", options=[[grant(target, k)] for k in WILD_KEYWORDS])


def bond(s):
    return C("odran_bond_" + s)


def call_effects(s):
    """A Spirit Call: Odran drops his other Spirits (not in his last form), takes this one and its buff; Bond, the
    first time this Spirit is taken (a step toward the level-up), and the beast at 3 Bond."""
    final_off = NOT(cond("champion_on_board", card=X + "odran_3"))
    out = []
    for other in SPIRITS:
        if other != s:
            out.append(when(op("remove_keyword", target="all_allies", keyword=SPIRIT_KW[other], with_keyword=SW),
                            final_off))
    out.append(grant("all_allies", SPIRIT_KW[s], with_keyword=SW))
    p, h, k = CALL_BUFF[s]
    out.append(perm("all_allies", p, h, with_keyword=SW))
    if k:
        out.append(grant("all_allies", k, with_keyword=SW))
    if s == "owl":
        out += [draw(1), op("stun", target="strongest_enemy")]
    out.append(ctr("odran_bond_" + s))
    first = cmp(C("odran_taken_" + s), "==", 0)
    out += [when(ctr("odran_kinship"), first), when(ctr("odran_taken_" + s), first)]
    ready = [cmp(bond(s), ">=", 3), cmp(C("odran_unleashed_" + s), "==", 0)]
    out += [when(summon(X + BEAST[s]), *ready), when(ctr("odran_unleashed"), *ready),
            when(ctr("odran_unleashed_" + s), *ready)]
    return out


BEAST = {"boar": "old_tusk", "wolf": "greyfang", "elk": "whitehorn", "owl": "hushwing"}


def all_bond(n=1):
    return [ctr("odran_bond_" + s, n) for s in SPIRITS]


# =====================================================================================================================
# Odran Rimeborn, the Spirit-Walker (Frostmere): Spirit Calls, Bond, Unleashed spirit beasts.
# =====================================================================================================================
ch = B.champion("odran", "Odran Rimeborn", "Spirit-Walker", FM, "the Pelt Lodge of Hrafnvik",
                "Odran left his village as a boy and came back a man who talks to animals that are not there. The "
                "spirits of the frozen north ride inside him, one at a time, and he has stopped asking which of them "
                "is really in charge.",
                "midrange", ["growth", "engine"], "intermediate", ["empower", "assault"], "rimeborn", "claw")
B.form("odran", "Odran Rimeborn", 3, 3, 4, [SW],
       "When summoned: Call a Spirit. Round Start: Call a Spirit. Level up: Take 3 different Spirits.",
       [ab("on_summon", CALL), rs(CALL)],
       "a wild bearded hermit in layered furs and bone charms, faint animal spirits of light swirling around him",
       level_up=lu("odran_kinship", 3, "odran_2"))
B.form("odran_2", "Odran, Spirit-Walker", 3, 4, 5, [SW],
       "When summoned: Call a Spirit. Round Start: Call a Spirit. When you Call a Spirit: I get a random keyword. "
       "Level up: Unleash a Spirit.",
       [ab("on_summon", CALL), rs(CALL), ab("spell_cast", random_keyword("self"), cond=IS_CALL)],
       "the hermit mid-leap, a ghostly boar, wolf, elk and owl bursting out of his furs",
       level_up=lu("odran_unleashed", 1, "odran_3"))
B.form("odran_3", "Odran, Host of Four Spirits", 3, 6, 7, [SW, "tough"],
       "When summoned: Call a Spirit. Round Start: Call a Spirit. I keep every Spirit I take. When you Call a "
       "Spirit: Deal 1 to all enemies and grant me +1|+1.",
       [ab("on_summon", CALL), rs(CALL),
        ab("spell_cast", dmg("all_enemies", 1), perm("self", 1, 1), cond=IS_CALL)],
       "the hermit grown huge, wearing a spirit boar, wolf, elk and owl like a living cloak of blue light")

# the four Spirit Calls (created by Call a Spirit, never in decks)
CALL_TEXT = {
    "boar": ("Call of the Boar", "Odran takes the Boar Spirit and gets +2|+0 and Overwhelm.",
             "a charging boar of blue spirit light bursting out of a snowstorm"),
    "wolf": ("Call of the Wolf", "Odran takes the Wolf Spirit and gets +1|+1 and Quick Attack.",
             "a spirit wolf of blue light howling on a frozen ridge under the moon"),
    "elk": ("Call of the Elk", "Odran takes the Elk Spirit and gets +0|+2 and Regeneration.",
            "a great spirit elk of blue light standing in a quiet pine forest"),
    "owl": ("Call of the Owl", "Odran takes the Owl Spirit and gets +0|+1. Draw 1. Stun the strongest enemy.",
            "a snowy spirit owl of blue light swooping with its talons out"),
}
for s in SPIRITS:
    name, text, look = CALL_TEXT[s]
    B.spell("call_" + s, name, 0, "burst", text, call_effects(s), "common", look, kw=["fleeting"], token=True,
            subtypes=[CALL_SUB])

# the four spirit beasts (Unleashed at 3 Bond)
B.unit("old_tusk", "Old Tusk", 5, 6, 4, [BOAR, "overwhelm"], "", [], "epic",
       "an enormous old boar spirit of blue light with broken tusks and frost on its back", token=True,
       subtypes=["beast"])
B.unit("greyfang", "Greyfang", 4, 4, 3, [WOLF, "quick_attack"], "", [], "epic",
       "a huge grey spirit wolf with glowing blue eyes leading a pack through a blizzard", token=True,
       subtypes=["beast"])
B.unit("whitehorn", "Whitehorn", 5, 3, 7, [ELK, "tough", "regeneration"], "", [], "epic",
       "a white spirit elk with antlers like a frozen tree, standing over a sleeping village", token=True,
       subtypes=["beast"])
B.unit("hushwing", "Hushwing", 3, 2, 3, [OWL, "elusive"], "When summoned: Stun the strongest enemy.",
       [ab("on_summon", op("stun", target="strongest_enemy"))], "epic",
       "a silent snowy spirit owl gliding over a frozen lake at night", token=True, subtypes=["beast"])

# own cards
B.unit("pelt_trader", "Pelt Trader", 2, 2, 2, [], "When summoned: Call a Spirit.", [ab("on_summon", CALL)], "common",
       "a fur trader with a sled full of pelts and bone charms")
B.unit("totem_carver", "Totem Carver", 3, 2, 4, [], "When you Call a Spirit: Grant me +1|+1.",
       [ab("spell_cast", perm("self", 1, 1), cond=IS_CALL)], "common",
       "an old woman carving animal faces into a tall pine totem")
B.spell("spirit_echo", "Spirit Echo", 1, "burst", "Every Spirit gains 1 Bond. Draw 1.", all_bond() + [draw(1)],
        "common", "four faint animal shapes echoing in the breath of a hunter on a cold morning")
B.spell("tusk_charge", "Tusk Charge", 2, "fast", "Grant an ally the Boar Spirit and +2|+1.",
        [grant("chosen", BOAR), perm("chosen", 2, 1)], "common",
        "a warrior charging through snow with the ghost of a boar around him", target="ally_unit")
B.spell("elk_ward", "Elk Ward", 2, "burst", "Grant an ally the Elk Spirit and Barrier.",
        [grant("chosen", ELK), grant("chosen", "barrier", duration="round")], "common",
        "the glowing antlers of a spirit elk closing around a wounded hunter", target="ally_unit")
B.unit("grey_runner", "Grey Runner", 2, 3, 2, [WOLF], "", [], "common",
       "a lean grey wolf running beside a hunter's sled", subtypes=["beast"])
B.unit("snowy_owl", "Snowy Owl", 3, 2, 3, [OWL, "elusive"], "", [], "rare",
       "a snowy owl perched on a frozen antler, watching", subtypes=["beast"])
B.spell("moot_of_spirits", "Moot of Spirits", 6, "slow", "Call a Spirit 3 times.", [CALL, CALL, CALL], "epic",
        "a ring of standing stones where boar, wolf, elk and owl spirits gather under the aurora")
B.unit("ancestor_elk", "Ancestor Elk", 6, 5, 7, [ELK, "tough"], "When summoned: Every Spirit gains 1 Bond.",
       [ab("on_summon", all_bond())], "epic",
       "an ancient elk with moss and icicles hanging from its huge antlers", subtypes=["beast"])
B.champion_spell("spirit_drum", "Spirit Drum", 2, "burst", "Call a Spirit. Grant an ally a random keyword.",
                 [CALL, random_keyword("chosen")],
                 "a hide drum painted with four animals, beaten by a hermit in the snow", target="ally_unit")

# support cards (8)
B.unit("drum_keeper", "Drum Keeper", 2, 1, 3, [], "When you Call a Spirit: Grant a random ally +1|+1.",
       [ab("spell_cast", perm("random_ally", 1, 1), cond=IS_CALL)], "common",
       "a young drummer keeping the beat for a spirit dance", support=True)
B.spell("snow_feast", "Snow Feast", 1, "burst", "Grant an ally +1|+2. Every Spirit gains 1 Bond.",
        [perm("chosen", 1, 2)] + all_bond(), "common", "hunters sharing roasted meat around a fire in the snow",
        target="ally_unit", support=True)
B.unit("rime_hunter", "Rime Hunter", 3, 3, 2, [WOLF, "quick_attack"], "", [], "common",
       "a hunter in white furs running with two wolves", support=True)
B.unit("tusked_sow", "Tusked Sow", 4, 4, 4, [BOAR], "When summoned: Call a Spirit.", [ab("on_summon", CALL)], "rare",
       "a huge shaggy boar sow with frost on her bristles", support=True, subtypes=["beast"])
B.spell("owl_feather", "Owl Feather", 2, "burst", "Grant an ally the Owl Spirit. Draw 1.",
        [grant("chosen", OWL), draw(1)], "common", "a single white owl feather glowing in a hunter's hand",
        target="ally_unit", support=True)
B.landmark("spirit_lodge", "Spirit Lodge", 4, "Round Start: Call a Spirit.", [rs(CALL)], "rare",
           "a smoky hide lodge hung with animal skulls and bone charms", support=True)
B.spell("howl_of_the_pack", "Howl of the Pack", 4, "slow", "Grant all allies the Wolf Spirit and +1|+1.",
        [grant("all_allies", WOLF), perm("all_allies", 1, 1)], "epic", "a whole war band howling with spirit wolves at their side",
        support=True)
B.unit("elk_calf", "Elk Calf", 2, 1, 3, [ELK], "", [], "common", "a young elk calf with fuzzy antlers in the snow",
       support=True, subtypes=["beast"])

ch.deck = {X + "odran": 2, X + "spirit_drum": 2, X + "pelt_trader": 2, X + "totem_carver": 2, X + "spirit_echo": 2,
           X + "tusk_charge": 2, X + "elk_ward": 2, X + "grey_runner": 2, X + "drum_keeper": 2, X + "snow_feast": 2}
ch.reward_cards = [X + "snowy_owl", X + "moot_of_spirits", X + "ancestor_elk"]


def pack_of_spirits():
    """5-star: each Call's buff again on Odran, and on every other ally Everywhere (hand, deck, later summons)."""
    out = []
    for s in SPIRITS:
        p, h, k = CALL_BUFF[s]
        eff = [perm("all_allies", p, h, with_keyword=SW),
               perm("all_allies", p, h, without_keyword=SW, everywhere=True)]
        if k:
            eff.append(grant("all_allies", k, without_keyword=SW, everywhere=True))
        out.append(ab("spell_cast", *eff, cond=cond("event_card_is", card=X + "call_" + s)))
    return out


ch.stars = {
    1: S("Hermit's Pelt", "Game Start: Add 1 Spirit toward my level-up. Create a Spirit Drum in hand.",
         gs(ctr("odran_kinship", 1), create(X + "spirit_drum"))),
    2: S("Furs and Fire", "Game Start: Gain 1 mana gem and create an Elk Ward in hand.",
         gs(gem(), create(X + "elk_ward"))),
    3: S("Old Friends", "Game Start: Add 2 Spirits toward my level-up. Create 2 Spirit Drums in hand.",
         gs(ctr("odran_kinship", 2), create(X + "spirit_drum", 2))),
    4: S("The Spirits Come First", "Round Start: If Odran isn't on the board, Call a Spirit.",
         rs(CALL, cond=NOT(cond("any", conditions=[cond("champion_on_board", card=X + f)
                                                  for f in ("odran", "odran_2", "odran_3")])))),
    5: S("Pack of Spirits", "When you Call a Spirit: Odran gets its buff again, and all other allies get it too, "
         "Everywhere (stats and keyword).", *pack_of_spirits()),
    6: S("Four Winds", "Round Start: Odran takes every Spirit this round.",
         rs(*[grant("all_allies", SPIRIT_KW[s], duration="round", with_keyword=SW) for s in SPIRITS])),
}
ch.sig = ("Pelt of Four Spirits", 1, 2, ["regeneration"])
ch.sig_text = "+1|+2 and Regeneration. When you Call a Spirit: I get +1|+0."
ch.sig_abilities = [ab("spell_cast", perm("self", 1, 0), cond=IS_CALL)]
ch.relic = ("Spirit-Bone Rattle", "Game Start: Every Spirit gains 1 Bond. Create a Call of the Owl in hand.",
            [gs(all_bond(), create(X + "call_owl"))])
ch.mark3 = ("Mark of the Spirit-Walker", "The spirits choose him, and he chooses them back.",
            "When you Call a Spirit: Grant your champions +1|+0.",
            [ab("spell_cast", perm("ally_champions", 1, 0), cond=IS_CALL)])
ch.mark6 = ("Mark of the Unleashed", "When a spirit walks free, the whole north hears it.",
            "Round End: If you have Unleashed a Spirit, grant your champions +1|+1.",
            [re_(perm("ally_champions", 1, 1), cond=cmp(C("odran_unleashed"), ">=", 1))])
ch.item = dict(slug="bone_charm", name="Bone Charm", rarity="rare", slots=["unit"],
               text="When summoned: Call a Spirit.", look="a string of carved bone animal charms: boar, wolf, elk, owl",
               arch="engine", abilities=[ab("on_summon", CALL)])
ch.level_items = [(X + "pelt_trader", "base:item_padded_vest", "Your Pelt Traders start with Padded Vest (+0|+3)"),
                  (X + "spirit_echo", "base:item_insight_rune", "Your Spirit Echoes start with Insight Rune"),
                  (X + "totem_carver", "base:item_whetstone", "Your Totem Carvers start with Whetstone (+2|+0)"),
                  (X + "tusk_charge", "base:item_thrift_rune", "Your Tusk Charges start with Thrift Rune (cost 1 less)"),
                  (X + "grey_runner", "base:item_whetstone", "Your Grey Runners start with Whetstone (+2|+0)")]
ch.story = [("The Silent Boar", "The boar spirit has stopped answering Odran's drum somewhere in {adventure}.",
             "Odran found it caught in an old iron trap. He broke the trap and the boar has not stopped talking since."),
            ("The Wolf Moot", "The wolves of the north are gathering in {adventure}, and nobody knows why.",
             "They were waiting for Odran. They wanted someone to howl with."),
            ("The Elk's Grave", "Hunters in {adventure} have dug up the bones of the first elk.",
             "Odran asked them to put the bones back. The elk asked more firmly, and they did."),
            ("Four Winds", "All four spirits want to go to {adventure} at once, and Odran has only one body.",
             "He let them all in. It was crowded, but they won.")]
ch.look = ("a wild bearded hermit in layered furs and bone charms, faint boar, wolf, elk and owl spirits of pale blue "
           "light swirling around him",
           "a snowy pine forest under a green aurora with a smoky hide lodge")
ch.final_look = "the hermit grown huge, wearing a spirit boar, wolf, elk and owl like a living cloak of blue light"
ch.star_motif = "four animal heads (boar, wolf, elk, owl) in a ring around a drum"
ch.relic_look = "a bone rattle carved with a boar, a wolf, an elk and an owl, tied with blue thread"

# general reward cards (any champion)
B.spell("spirit_bead", "Spirit Bead", 1, "burst", "Grant an ally the Elk Spirit and +0|+1.",
        [grant("chosen", ELK), perm("chosen", 0, 1)], "common", "a blue glass bead with an elk inside it",
        target="ally_unit", general=True)
B.unit("wild_totem", "Wild Totem", 3, 3, 3, [], "When summoned: Grant your strongest other ally the Boar Spirit.",
       [ab("on_summon", grant("strongest_other_ally", BOAR))], "rare",
       "a carved totem pole topped with a snarling boar head", general=True)
