"""Hellbreak (own pack, 2026-12-07): the five demon hunters. Original characters; the villains are in
hellbreak_villains.py and the set's extras (relics, foes, adventure, music, region rows) in hellbreak_set_extras.py.

A modern city split by cracks into the underworld, where hunters take demon jobs for hire. The pack's own card type is
the Hellforged Arm: equipment of the pack subtype "arm" with the keyword Hellforged (when its wielder kills a unit, the
Arm is Forged 1). Arms go on champions or followers; guns ("gun") and Rigs ("rig") are Arms too. The hunters share a
side-wide counter, Flair, that grows with stylish kills, swaps and survived hits.

    Sol Gallagher   Flourish   kills earn new Arms (Conjure an Arm), Flair levels him
    Ambrose Holt    Foretold   Foresee builds the Hour; Severance hits every enemy and the enemy Nexus for the Hour
    Teo Brannick    Hotblood   Hot Swap trades Rigs for free (each swap re-fires its When equipped); execute at Flair
    Bridget Kane    Sharpshot  guns, ranged damage when equipped and at Round Start; a launcher for the big shot
    Rhea Brandt     Homing     throws her Arms (op throw_equipment): damage, Stun and Pinned
"""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, NOT, C, N, at_least, perm, temp, grant, dmg, heal,
                              draw, summon, create, ctr, reset, rally, stun, frost, HAS_ENEMY, OTHER)

B = Batch("hellbreak", "hellbreak")
X = "hellbreak:"
HB = "The Hellbreak"
HUNTER, FIEND, FAMILIAR = ["hunter"], ["fiend"], ["familiar"]
ARM, GUN, RIG = ["arm"], ["arm", "gun"], ["arm", "rig"]
B.pack_subtypes = [
    ("fiend", "Fiend", "Fiends", [HB], "Demons that crawled up through the cracks of the Hellbreak."),
    ("familiar", "Familiar", "Familiars", [HB], "Demons bound to serve a hunter."),
    ("arm", "Hellforged Arm", "Hellforged Arms", [HB], "Weapons tempered in hellfire, found only in the Hellbreak."),
    ("gun", "Gun", "Guns", [HB], "Firearms loaded with infernal rounds."),
    ("rig", "Rig", "Rigs", [HB], "Tool attachments for a robotic arm."),
]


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


def ws(effect, sub):
    e = dict(effect)
    e["with_subtype"] = sub
    return e


def conjure_arm():
    return op("conjure", card_type="equipment", subtype="arm")


def flair(n=1):
    return ctr("flair", n)


FLAIR = C("flair")
IS_ARM = cond("event_card_subtype", subtype="arm")
IS_GUN = cond("event_card_subtype", subtype="gun")
IS_RIG = cond("event_card_subtype", subtype="rig")
IS_FAMILIAR = cond("event_card_subtype", subtype="familiar")
ARMS_CHEAPER = op("reduce_cost", cards="hand_subtype:arm", amount=1)

# ------------------------------------------------------------------------------------------------- pack keywords
HF = B.keyword("hellforged", "Hellforged", "When my wielder kills a unit, Forge me 1.",
               [ab("on_kill", op("forge", target="self", amount=1))],
               glyph="a blade glowing white-hot on an anvil over violet hellfire", look="embers", ai_value=0.6)
FL = B.keyword("flourish", "Flourish", "When I kill a unit, gain 1 Flair.", [ab("on_kill", flair())],
               glyph="a sweeping silver flourish line trailing sparks", look="sparks", ai_value=0.5)
PN = B.keyword("pinned", "Pinned", "Round Start: I take 1 damage and I'm Stunned, then I lose Pinned.",
               [ab("round_start", dmg("self", 1), stun("self"), op("remove_keyword", target="self", keyword=X + "pinned"))],
               glyph="a throwing knife pinning a shadow to the ground", look="chains", harmful=True, ai_value=-1.0)
HM = B.keyword("homing", "Homing", "When I'm thrown, I fly back to my wielder.", None,
               glyph="a curved blade flying in a circle back to an open hand", look="wind", ai_value=0.4)
B.keywords[-1]["return_on_throw"] = True
FT = B.keyword("foretold", "Foretold", "When summoned: Foresee 1.", [ab("on_summon", op("foresee", amount=1))],
               glyph="an open eye inside an hourglass", look="runes", ai_value=0.5)
SS = B.keyword("sharpshot", "Sharpshot", "Round Start: Deal 1 to the weakest enemy.",
               [ab("round_start", dmg("weakest_enemy", 1), cond=HAS_ENEMY)],
               glyph="a rifle scope crosshair over a demon's eye", look="reticle", ai_value=0.8)
HT = B.keyword("hotblood", "Hotblood", "When I survive damage, grant me +1|+0 and gain 1 Flair.",
               [ab("on_survive_damage", perm("self", 1, 0), flair())],
               glyph="a cracked burning heart", look="heat", ai_value=0.6)

# =====================================================================================================================
# 1. Sol Gallagher: Flourish. Kills earn new Hellforged Arms; Flair levels him.
# =====================================================================================================================
ch = B.champion("sol", "Sol Gallagher", "Grinning Hunter", HB, "a fold-out bed above a closed-down diner",
                "Sol takes any demon job that pays and most that don't. He grins through every fight, talks through "
                "most of them, and walks out of each one with something new to swing. Every demon he drops leaves a "
                "weapon behind, and Sol never says no to a new toy.",
                "aggro", ["equipment", "growth"], "beginner", ["equipment", "assault"], "hunter", "blade")
B.form("sol", "Sol Gallagher", 3, 4, 4, [FL],
       "When summoned: Conjure a Hellforged Arm. Level up: You have 3 Flair.",
       [ab("on_summon", conjure_arm())],
       "a lanky grinning young demon hunter with messy dark-brown curls and a cropped olive bomber jacket with orange "
       "lining, a heavy machete on his shoulder and a pump shotgun on his back, winking",
       level_up=lu("flair", 3, "sol_2"))
B.form("sol_2", "Sol, Brimstone Grin", 3, 5, 5, [FL, "quick_attack"],
       "When I kill a unit: Conjure a Hellforged Arm. Round Start: Your Arms in hand cost 1 less. Level up: You have 10 "
       "Flair.",
       [ab("on_kill", conjure_arm()), rs(ARMS_CHEAPER)],
       "the young hunter half-turned demon: molten seams cracking across his skin, curled black-iron ram horns, eyes "
       "like furnace coals, his machete glowing white-hot",
       level_up=lu("flair", 10, "sol_3"))
B.form("sol_3", "Sol, the Hellbloom", 3, 7, 7, [FL, "quick_attack", "overwhelm"],
       "When I kill a unit: Conjure a Hellforged Arm and Rally (once a round). Round Start: Your Arms in hand cost 1 "
       "less.",
       [ab("on_kill", conjure_arm()), ab("on_kill", rally(), per_round=1), rs(ARMS_CHEAPER)],
       "a towering jackal-headed demon of black iron and brass with a furnace in its ribcage, a tattered olive bomber "
       "jacket, a white-hot machete and a glowing shotgun, grinning")
B.equipment("grin_machete", "Grin Machete", 2, 2, 1, [HF, "quick_attack"], "", [], "common",
            "a heavy machete with a chipped edge glowing orange along the cut", subtypes=ARM)
B.equipment("hellmouth_shotgun", "Hellmouth Shotgun", 3, 2, 1, [HF],
            "When equipped: Deal 2 to the strongest enemy.", [ab("on_equip", dmg("strongest_enemy", 2), cond=HAS_ENEMY)],
            "rare", "a pump shotgun with a barrel carved like a snarling demon mouth, violet smoke curling out",
            subtypes=GUN)
B.equipment("chainbreaker_crowbar", "Chainbreaker Crowbar", 1, 1, 1, [HF, "challenger"], "", [], "common",
            "a long iron crowbar wrapped in a broken chain, embers along its hook", subtypes=ARM)
B.unit("back_alley_hunter", "Back-Alley Hunter", 2, 2, 3, [FL],
       "When summoned: If you have an Arm in hand, grant me +1|+1.",
       [ab("on_summon", perm("self", 1, 1), cond=cmp({"subtype_count": "arm", "in": "hand"}, ">=", 1))], "common",
       "a young hunter in a hooded raincoat checking a blade in a neon-lit alley", subtypes=HUNTER)
B.unit("hunter_for_hire", "Hunter for Hire", 3, 3, 4, [FL], "When summoned: Conjure a Hellforged Arm.",
       [ab("on_summon", conjure_arm())], "rare",
       "a hunter leaning on a payphone with a weapon bag at her feet, a job flyer in her hand", subtypes=HUNTER)
B.spell("dazzle_em", "Dazzle 'Em", 2, "fast", "Grant an equipped ally +2|+0 and Quick Attack this round. Gain 1 Flair.",
        [temp("chosen", 2, 0), grant("chosen", "quick_attack", "round"), flair()], "common",
        "a hunter spinning a machete in a shower of sparks before a startled demon", target="ally_equipped_unit")
B.spell("pick_of_the_pile", "Pick of the Pile", 1, "burst", "Conjure a Hellforged Arm.", [conjure_arm()], "common",
        "a heap of glowing demon weapons on a pawnshop counter")
B.equipment("blackfire_axe", "Blackfire Axe", 3, 3, 0, [HF, "overwhelm"], "", [], "rare",
            "a fire axe with a blade of black flame", subtypes=ARM)
B.champion_spell("hell_of_a_show", "Hell of a Show", 3, "slow",
                 "Conjure a Hellforged Arm, then equip your strongest ally with the costliest Arm in your hand for free.",
                 [conjure_arm(), op("equip_from_hand", target="strongest_ally", subtype="arm")],
                 "the grinning hunter catching a glowing weapon tossed from nowhere mid-leap")
# support (8)
B.unit("wisecrack_bouncer", "Wisecrack Bouncer", 2, 3, 3, [FL], "When summoned: Gain 1 Flair.",
       [ab("on_summon", flair())], "common", "a huge bouncer in a tight suit cracking a joke at a club door",
       subtypes=HUNTER, support=True)
B.unit("pawnshop_keeper", "Pawnshop Keeper", 3, 2, 4, [], "When summoned: Conjure a Hellforged Arm.",
       [ab("on_summon", conjure_arm())], "common",
       "an old pawnbroker behind a cage window full of strange glowing weapons", subtypes=HUNTER, support=True)
B.spell("lucky_break", "Lucky Break", 1, "burst", "Grant an equipped ally +1|+1. Gain 1 Flair.",
        [perm("chosen", 1, 1), flair()], "common", "a hunter's dropped blade bouncing straight back into her hand",
        target="ally_equipped_unit", support=True)
B.unit("night_shift_hunter", "Night Shift Hunter", 4, 4, 4, [FL, "quick_attack"], "", [], "common",
       "a tired hunter in a delivery jacket drawing a short sword under a flickering streetlight", subtypes=HUNTER,
       support=True)
B.spell("late_rent", "Late Rent", 2, "fast", "Deal 3 to an enemy. Gain 1 Flair.", [dmg("chosen", 3), flair()], "common",
        "a demon landlord getting a boot through his own front door", target="enemy_unit", support=True)
B.equipment("tyre_iron", "Hellforged Tyre Iron", 1, 1, 0, [HF], "When equipped: Gain 1 Flair.",
            [ab("on_equip", flair())], "common", "a cross-shaped tyre iron glowing faintly at its tips",
            subtypes=ARM, support=True)
B.unit("diner_regular", "Diner Regular", 1, 1, 2, [FL], "", [], "common",
       "a scruffy hunter eating noodles at a diner counter with a bat beside his stool", subtypes=HUNTER, support=True)
B.spell("one_more_round", "One More Round", 4, "slow", "Rally. Grant your equipped allies +1|+1.",
        [rally(), perm("all_equipped_allies", 1, 1)], "rare",
        "three hunters walking back out of a bar into the rain, weapons over their shoulders", support=True)
ch.deck = {X + "sol": 2, X + "hell_of_a_show": 2, X + "grin_machete": 2, X + "chainbreaker_crowbar": 2,
           X + "back_alley_hunter": 2, X + "hunter_for_hire": 2, X + "dazzle_em": 2, X + "night_shift_hunter": 2,
           X + "wisecrack_bouncer": 2, X + "pawnshop_keeper": 2}
ch.reward_cards = [X + "hellmouth_shotgun", X + "blackfire_axe", X + "pick_of_the_pile"]
ch.stars = {
    1: S("Opening Act", "Game Start: Gain 1 Flair. When an ally kills a unit, gain 1 Flair.",
         gs(flair()), ab("ally_kills", flair())),
    2: S("Spare Change", "Game Start: Gain 1 mana gem and create a Pick of the Pile in hand.",
         gs(gem(), create(X + "pick_of_the_pile"))),
    3: S("Showstopper Grin", "Game Start: Gain 2 Flair. When an ally kills a unit, gain 1 Flair and grant it +1|+0.",
         gs(flair(2)), ab("ally_kills", flair(), perm("event_unit", 1, 0))),
    4: S("Never Unarmed", "When you play a unit while you have no Arm in hand, Conjure a Hellforged Arm.",
         ab("ally_summoned", conjure_arm(), cond=cmp({"subtype_count": "arm", "in": "hand"}, "<", 1))),
    5: S("Signature Swing", "When you equip an ally with an Arm, grant it +1|+1.",
         ab("ally_equipped", perm("event_unit", 1, 1), cond=IS_ARM)),
    6: S("Encore Every Night", "When an equipped ally kills a unit, Forge it 1 and grant your other equipped allies "
                               "+1|+0.",
         ab("ally_kills", op("forge", target="event_unit", amount=1), perm("all_equipped_allies", 1, 0),
            cond=cmp({"stat": "equipped", "of": "event_unit"}, ">=", 1))),
}
ch.sig = ("Lopsided Grin", 2, 0, ["fury", "impact"])
ch.relic = ("Lucky Bottle Cap", "When an ally kills a unit, if you have no Arm in hand, Conjure a Hellforged Arm.",
            [ab("ally_kills", conjure_arm(), cond=cmp({"subtype_count": "arm", "in": "hand"}, "<", 1))])
ch.mark3 = ("Mark of the Grin", "He's smiling. That's never good news for the demon.",
            "When an ally with an Arm kills a unit, gain 1 Flair.",
            [ab("ally_kills", flair(), cond=cmp(N("equipped_allies"), ">=", 1))])
ch.mark6 = ("Mark of the Hellbloom", "Every scar is a story he will not shut up about.",
            "When you Conjure an Arm, it costs 1 less.",
            [ab("card_created", op("reduce_cost", cards="newest_hand_card", amount=1), cond=IS_ARM)])
ch.item = dict(slug="dented_lighter", name="Dented Lighter", rarity="rare", slots=["unit"],
               text="Flourish.", look="a battered brass lighter with a grinning demon engraved on it", arch="equipment",
               keywords=[FL])
ch.level_items = [(X + "back_alley_hunter", "base:item_whetstone", "Your Back-Alley Hunters start with Whetstone (+2|+0)"),
                  (X + "pick_of_the_pile", "base:item_insight_rune", "Your Picks of the Pile start with Insight Rune (also draw 1)"),
                  (X + "hunter_for_hire", "base:item_padded_vest", "Your Hunters for Hire start with Padded Vest (+0|+3)"),
                  (X + "dazzle_em", "base:item_thrift_rune", "Your Dazzle 'Ems start with Thrift Rune (cost 1 less)"),
                  (X + "wisecrack_bouncer", "base:item_giants_pulse", "Your Wisecrack Bouncers start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Overdue", "Sol is three months behind on rent, and the only paying job is a nest of demons in {adventure}.",
             "The nest is gone and the rent is paid. The landlord asked Sol never to bring a demon's head into the "
             "diner again."),
            ("Show-Off", "A rival crew is telling the city they're the best hunters in town. Sol heads to {adventure} "
             "to prove them wrong.",
             "They were good. Sol was better, and he made sure the whole street heard about it."),
            ("Hand-Me-Downs", "Every weapon Sol carries came from a demon he beat. Something in {adventure} wants "
             "them all back.",
             "It wanted its weapons back. Sol gave them back, one swing at a time."),
            ("Bloom", "The cracks under the city are glowing, and Sol can feel something burning inside him. It all "
             "leads to {adventure}.",
             "Sol let the fire out for the first time and came back grinning. 'Should've done that years ago.'")]
ch.look = ("a lanky grinning young demon hunter with messy dark-brown curly hair, a cropped olive bomber jacket with "
           "orange lining over a black t-shirt, a heavy machete on his shoulder and a pump shotgun on his back",
           "a rain-slick city street at night, violet hellfire leaking from cracks in the asphalt")
ch.final_look = "a towering jackal-headed demon of black iron and brass with a furnace in its ribcage, grinning"
ch.star_motif = "a grinning mouth over a crossed machete and shotgun"
ch.relic_look = "a bent bottle cap on a leather cord with a tiny glowing demon eye in its centre"
ch.portraits = ("sol_c_modern", "sol_c2_modern", "sol_c3_modern")

# =====================================================================================================================
# 2. Ambrose Holt: Foretold. Foresee fills the Hour; Severance spends it on every enemy and the enemy Nexus.
# =====================================================================================================================
SEV = X + "severance"
HOUR = C("hour")
INK, HOUND, SENT = X + "ink_moth_swarm", X + "chainbound_hound", X + "bell_iron_sentinel"
ch = B.champion("ambrose", "Ambrose Holt", "Hourglass Blade", HB, "a silent penthouse full of stopped clocks",
                "Ambrose never takes a step he hasn't planned three moves ahead. He hunts alone with three bound "
                "familiars and a longsword he has drawn exactly as often as he meant to. When the hour is right, he "
                "ends the fight with a single cut.",
                "control", ["engine", "alt_win"], "expert", ["engine", "removal"], "hunter", "eye")
ch.short = "Ambrose"
B.form("ambrose", "Ambrose Holt", 4, 3, 5, [FT],
       "When you Foresee, gain 1 Hour. Level up: You have 5 Hour.",
       [ab("foreseen", ctr("hour"))],
       "a tall cold young man with a long black ponytail, a charcoal suit and a grey overcoat over his shoulders, a "
       "straight longsword held point-down, under a station clock",
       level_up=lu("hour", 5, "ambrose_2"))
B.form("ambrose_2", "Ambrose, Glass Halo", 4, 5, 6, [FT, "challenger"],
       "Round Start: Foresee 1. If you have 10+ Hour, create a Fleeting Severance. When you Foresee, gain 1 Hour. "
       "Level up: You have 12 Hour.",
       [rs(op("foresee", amount=1)), rs(create(SEV, fleeting=True), cond=cmp(HOUR, ">=", 10)),
        ab("foreseen", ctr("hour"))],
       "the swordsman half-turned demon: skin of cracked grey glass, a halo of sand grains and clock hands, golden "
       "eyes, a crystal longsword",
       level_up=lu("hour", 12, "ambrose_3"))
B.form("ambrose_3", "Ambrose, the Last Hour", 4, 7, 8, [FT, "challenger", "tough"],
       "Round Start: Foresee 2. If you have 8+ Hour, create a Fleeting Severance. When you Foresee, gain 1 Hour.",
       [rs(op("foresee", amount=2)), rs(create(SEV, fleeting=True), cond=cmp(HOUR, ">=", 8)),
        ab("foreseen", ctr("hour"))],
       "a faceless wraith of glass and ash in a long overcoat with an hourglass in its chest, a crystal longsword, a "
       "huge clock at midnight behind it")
B.spell("severance", "Severance", 3, "burst",
        "Deal damage equal to your Hour to every enemy and the enemy Nexus. Your Hour goes back to 0.",
        [dmg("all_enemies", HOUR), dmg("enemy_nexus", HOUR), reset("hour")], None,
        "a single silver line drawn across a whole city skyline, every demon on it falling in two", token=True)
B.unit("ink_moth_swarm", "Ink Moth Swarm", 1, 1, 1, [FT, "elusive"], "", [], "common",
       "a swarm of black moths shedding ink from their wings, swirling into a shape", subtypes=FAMILIAR)
B.unit("chainbound_hound", "Chainbound Hound", 3, 3, 3, [FT, "challenger"], "", [], "common",
       "a lean demon hound bound in silver chains, straining at its leash", subtypes=FAMILIAR)
B.unit("bell_iron_sentinel", "Bell-Iron Sentinel", 5, 3, 7, ["tough"], "Round Start: Gain 1 Hour.",
       [rs(ctr("hour"))], "rare", "a hulking demon of cast iron with a great bronze bell for a chest, tolling",
       subtypes=FAMILIAR)
B.unit("patient_duelist", "Patient Duelist", 2, 2, 3, [FT], "", [], "common",
       "a hunter in a grey coat standing perfectly still in the rain, sword sheathed", subtypes=HUNTER)
B.spell("read_the_clockwork", "Read the Clockwork", 1, "burst", "Foresee 2. Draw 1.",
        [op("foresee", amount=2), draw(1)], "common", "gears and clock hands turning inside a pocket watch, glowing")
B.spell("measured_cut", "Measured Cut", 2, "fast", "Deal 3 to an enemy. Gain 1 Hour.", [dmg("chosen", 3), ctr("hour")],
        "common", "a single precise sword cut leaving a silver line in the air", target="enemy_unit")
B.landmark("stopped_clock", "Stopped Clock", 1, "Round Start: Foresee 1. Gain 1 Hour.", [rs(op("foresee", amount=1), ctr("hour"))], "rare",
           "a station clock frozen at one minute to midnight, glowing faintly")
B.champion_spell("counting_the_seconds", "Counting the Seconds", 2, "slow",
                 "Foresee 2. Gain 2 Hour. Summon an Ink Moth Swarm.",
                 [op("foresee", amount=2), ctr("hour", 2), summon(INK)],
                 "the cold swordsman closing his eyes as a swarm of ink moths gathers around him")
# support (8)
B.unit("grave_moth", "Grave Moth", 2, 2, 2, [FT, "elusive"], "", [], "common",
       "a single huge moth with a skull pattern on its wings", subtypes=FAMILIAR, support=True)
B.unit("leash_hound", "Leash Hound", 2, 3, 2, [FT], "", [], "common",
       "a small chained demon dog with glowing silver eyes", subtypes=FAMILIAR, support=True)
B.spell("plan_ahead", "Plan Ahead", 1, "burst", "Foresee 3. Draw 1. Gain 1 Hour.", [op("foresee", amount=3), draw(1), ctr("hour")], "common",
        "a chessboard with demon pieces, a gloved hand moving one forward", support=True)
B.unit("tolling_warden", "Tolling Warden", 4, 2, 6, ["tough"], "When summoned: Gain 2 Hour.",
       [ab("on_summon", ctr("hour", 2))], "rare", "a bell-headed iron familiar ringing once", subtypes=FAMILIAR,
       support=True)
B.spell("cold_precision", "Cold Precision", 2, "burst", "Stun an enemy. Foresee 1.",
        [stun("chosen"), op("foresee", amount=1)], "common", "a sword tip resting exactly against a demon's throat",
        target="enemy_unit", support=True)
B.unit("clockwork_shade", "Clockwork Shade", 3, 3, 3, [FT], "When summoned: Gain 1 Hour.",
       [ab("on_summon", ctr("hour"))], "common", "a demon of shadow with brass gears turning in its chest",
       subtypes=FAMILIAR, support=True)
B.spell("final_reckoning", "Final Reckoning", 5, "slow", "Deal 2 to all enemies. Gain 2 Hour.",
        [dmg("all_enemies", 2), ctr("hour", 2)], "rare", "a ring of silver cuts hanging in the air around a duelist",
        support=True)
B.unit("silent_second", "Silent Second", 1, 2, 2, [FT], "", [], "common",
       "a quiet young hunter holding a pocket watch open for his master", subtypes=HUNTER, support=True)
ch.deck = {X + "ambrose": 2, X + "counting_the_seconds": 2, X + "ink_moth_swarm": 2, X + "chainbound_hound": 2,
           X + "patient_duelist": 2, X + "read_the_clockwork": 2, X + "measured_cut": 2, X + "bell_iron_sentinel": 2,
           X + "grave_moth": 2, X + "plan_ahead": 2}
ch.reward_cards = [X + "stopped_clock"]
ch.stars = {
    1: S("Cracked Stopwatch", "Game Start: Gain 2 Hour. When you summon a familiar, Foresee 1.",
         gs(ctr("hour", 2)), ab("ally_summoned", op("foresee", amount=1), cond=IS_FAMILIAR)),
    2: S("Planned Route", "Game Start: Gain 1 mana gem and create a Read the Clockwork in hand.",
         gs(gem(), create(X + "read_the_clockwork"))),
    3: S("Every Second Counted", "Game Start: Gain 4 Hour. When you summon a familiar, Foresee 1 and grant it +1|+1.",
         gs(ctr("hour", 4)), ab("ally_summoned", op("foresee", amount=1), perm("event_unit", 1, 1), cond=IS_FAMILIAR)),
    4: S("Two Steps Ahead", "When you Foresee, gain 1 more Hour.", ab("foreseen", ctr("hour"))),
    5: S("Bound Retinue", "Round Start: If you have no familiar, summon a Chainbound Hound.",
         rs(summon(HOUND), cond=cmp({"subtype_count": "familiar"}, "<", 1))),
    6: S("Midnight Strikes", "Round End: If you have 15+ Hour, deal 3 to every enemy and grant your allies +2|+2.",
         re_(dmg("all_enemies", 3), perm("all_allies", 2, 2), cond=cmp(HOUR, ">=", 15))),
}
ch.sig = ("Hourglass Pin", 1, 2, ["challenger", "fated"])
ch.relic = ("Silver Hourglass", "When you Foresee for the first time each round, gain 1 Hour.",
            [ab("foreseen", ctr("hour"), per_round=1)])
ch.mark3 = ("Mark of the Hour", "He counted. He is never wrong.",
            "Round Start: If you have 6+ Hour, Foresee 1.",
            [rs(op("foresee", amount=1), cond=cmp(HOUR, ">=", 6))])
ch.mark6 = ("Mark of the Final Stroke", "One cut. That was always the plan.",
            "When you cast Severance, grant your allies +2|+0 this round.",
            [ab("spell_cast", temp("all_allies", 2, 0), cond=cond("event_card_is", card=SEV))])
ch.item = dict(slug="cracked_monocle", name="Cracked Monocle", rarity="rare", slots=["unit"], text="Foretold.",
               look="a cracked silver monocle on a chain, a tiny clock face in its lens", arch="engine", keywords=[FT])
ch.level_items = [(X + "patient_duelist", "base:item_whetstone", "Your Patient Duelists start with Whetstone (+2|+0)"),
                  (X + "read_the_clockwork", "base:item_thrift_rune", "Your Read the Clockworks start with Thrift Rune (cost 1 less)"),
                  (X + "chainbound_hound", "base:item_padded_vest", "Your Chainbound Hounds start with Padded Vest (+0|+3)"),
                  (X + "measured_cut", "base:item_insight_rune", "Your Measured Cuts start with Insight Rune (also draw 1)"),
                  (X + "bell_iron_sentinel", "base:item_giants_pulse", "Your Bell-Iron Sentinels start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Punctual", "A demon has been breaking into {adventure} at exactly the same minute every night.",
             "Ambrose was waiting one minute early. The demon was not."),
            ("The Familiar", "One of Ambrose's bound familiars has slipped its chain and run to {adventure}.",
             "The hound came back on its own. Ambrose pretends he wasn't worried."),
            ("Rival", "Sol Gallagher took a job in {adventure} that Ambrose had planned for a month.",
             "They finished it together, badly. Ambrose has added Sol to the list of things he plans around."),
            ("Midnight", "Every clock in the city is stopping at midnight. Ambrose follows the silence to {adventure}.",
             "The clocks started again at one minute past. Nobody in the city knows why. Ambrose does.")]
ch.look = ("a tall cold young man with sleek long black hair in a low ponytail, sharp grey eyes, a slim charcoal suit "
           "and a long dark-grey overcoat over his shoulders, a straight double-edged longsword",
           "a rainy train station at night under a great clock, violet hellfire in the cracks of the platform")
ch.final_look = "a faceless wraith of grey glass and ash with an hourglass in its chest and a crystal longsword"
ch.star_motif = "an hourglass crossed by a straight longsword"
ch.relic_look = "a small silver hourglass whose sand flows upward, glowing gold"
ch.portraits = ("amb_c_modern", "amb_c2_modern", "amb_c3_modern")

# =====================================================================================================================
# 3. Teo Brannick: Hotblood. Rigs re-fire when swapped; Flair executes.
# =====================================================================================================================
SWAP = X + "hot_swap"
ch = B.champion("teo", "Teo Brannick", "Rig-Arm Kid", HB, "a borrowed garage under the motorway",
                "Teo lost his right arm to a demon at fourteen and built a better one. Now he bolts a new tool onto it "
                "in the middle of every fight, shouts at everything, and refuses to lose. Something under the metal "
                "has started to burn.",
                "tempo", ["equipment", "removal"], "intermediate", ["equipment", "removal"], "hunter", "gear")
B.form("teo", "Teo Brannick", 3, 3, 4, [HT],
       "When I'm equipped, gain 2 Flair. Level up: You've swapped equipment 2 times.",
       [ab("on_equip", flair(2))],
       "a lean young mechanic with messy black hair and one dark-blue streak, a navy work jacket with reflective "
       "stripes, a sleek silver robotic arm with glowing cyan seams",
       level_up=lu("equip_swaps", 2, "teo_2"))
B.form("teo_2", "Teo, Wraith-Arm", 3, 5, 5, [HT],
       "When I'm equipped, gain 1 Flair. When I attack: Kill each enemy with Health at most your Flair, up to 3. "
       "Level up: You've swapped equipment 5 times.",
       [ab("on_equip", flair()), ab("on_attack", op("execute", amount={"min": [FLAIR, 3]}))],
       "the young mechanic's silver arm cracked open as a living arm of black bone and violet flame bursts out",
       level_up=lu("equip_swaps", 5, "teo_3"))
B.form("teo_3", "Teo, Four-Armed Fury", 3, 7, 7, [HT, "quick_attack"],
       "When I'm equipped, gain 1 Flair and draw 1 (once a round). When I attack: Kill each enemy with Health at most "
       "your Flair.",
       [ab("on_equip", flair()), ab("on_equip", draw(1), per_round=1), ab("on_attack", op("execute", amount=FLAIR))],
       "a four-armed horned demon youth of black bone and violet flame, each hand gripping a different tool-weapon")
B.equipment("hook_rig", "Hook Rig", 1, 1, 1, [HF], "When equipped: Stun the weakest enemy.",
            [ab("on_equip", stun("weakest_enemy"), cond=HAS_ENEMY)], "common",
            "a robotic arm attachment ending in a grappling hook on a steel cable", subtypes=RIG)
B.equipment("spark_rig", "Spark Rig", 2, 2, 0, [HF], "When equipped: Deal 3 to the strongest enemy.",
            [ab("on_equip", dmg("strongest_enemy", 3), cond=HAS_ENEMY)], "common",
            "a robotic arm attachment with twin electrodes crackling with violet sparks", subtypes=RIG)
B.equipment("ward_rig", "Ward Rig", 1, 0, 2, [HF], "When equipped: Grant my wielder Barrier this round.",
            [ab("on_equip", grant("self", "barrier", "round"))], "common",
            "a robotic arm attachment that unfolds into a round blast shield", subtypes=RIG)
B.equipment("piston_rig", "Piston Rig", 3, 3, 1, [HF], "When equipped: Draw 1.", [ab("on_equip", draw(1))], "rare",
            "a heavy robotic arm attachment with a hydraulic piston fist", subtypes=RIG)
B.spell("hot_swap", "Hot Swap", 1, "burst",
        "An equipped ally swaps its Rig for the costliest other Rig in your hand, for free. Gain 1 Flair.",
        [op("equip_from_hand", target="chosen", subtype="rig"), flair()], "common",
        "a robotic arm ejecting one tool attachment and snapping in another in a burst of sparks",
        target="ally_equipped_unit")
B.unit("garage_tinkerer", "Garage Tinkerer", 2, 2, 3, [HT], "When summoned: Create a Hook Rig in hand.",
       [ab("on_summon", create(X + "hook_rig"))], "common",
       "a teenage girl with a soldering iron and a headlamp, wires everywhere", subtypes=HUNTER)
B.unit("scrap_brawler", "Scrap Brawler", 3, 3, 4, [HT], "When I'm equipped: Grant me +1|+1.",
       [ab("on_equip", perm("self", 1, 1))], "common",
       "a young brawler with a scrap-metal gauntlet raising his fists", subtypes=HUNTER)
B.champion_spell("wraith_grip", "Wraith Grip", 2, "fast",
                 "Deal 2 plus your Flair to an enemy. Gain 1 Flair.",
                 [dmg("chosen", {"add": [2, FLAIR]}), flair()],
                 "a huge clawed arm of black bone and violet flame closing around a demon", target="enemy_unit")
# support (8)
B.unit("parts_runner", "Parts Runner", 1, 1, 2, [HT], "When summoned: Draw a Rig.",
       [ab("on_summon", draw(1, subtype="rig"))], "common", "a kid on a bike with a bag of robot parts",
       subtypes=HUNTER, support=True)
B.equipment("drill_rig", "Drill Rig", 2, 2, 1, [HF], "When equipped: Deal 1 to the weakest enemy.",
            [ab("on_equip", dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "common",
            "a robotic arm attachment with a spinning diamond drill bit", subtypes=RIG, support=True)
B.spell("quick_release", "Quick Release", 0, "burst", "Return an ally's equipment to your hand. Gain 1 Flair.",
        [op("unequip", target="chosen", into="hand"), flair()], "common",
        "a robotic arm's tool popping free and spinning through the air", target="ally_equipped_unit", support=True)
B.unit("junkyard_mechanic", "Junkyard Mechanic", 3, 2, 4, [], "When you equip an ally, grant it +1|+0.",
       [ab("ally_equipped", perm("event_unit", 1, 0))], "common",
       "a grizzled mechanic in a junkyard surrounded by robot limbs", subtypes=HUNTER, support=True)
B.equipment("torch_rig", "Torch Rig", 3, 2, 2, [HF], "When equipped: Deal 1 to all enemies.",
            [ab("on_equip", dmg("all_enemies", 1))], "rare",
            "a robotic arm attachment with a roaring blue cutting torch", subtypes=RIG, support=True)
B.unit("hotheaded_rookie", "Hotheaded Rookie", 2, 3, 2, [HT], "", [], "common",
       "a teenage hunter shouting a challenge with his fists up", subtypes=HUNTER, support=True)
B.spell("spare_parts_bin", "Spare Parts Bin", 2, "slow", "Create a Spark Rig and a Ward Rig in hand.",
        [create(X + "spark_rig"), create(X + "ward_rig")], "common",
        "an overflowing bin of robot arm parts in a garage", support=True)
B.unit("rig_crew_boss", "Rig Crew Boss", 5, 5, 5, [HT], "When I'm equipped, draw 1.",
       [ab("on_equip", draw(1))], "rare", "a broad woman with two robotic arms barking orders in a workshop",
       subtypes=HUNTER, support=True)
ch.deck = {X + "teo": 2, X + "wraith_grip": 2, X + "hook_rig": 2, X + "spark_rig": 2, X + "ward_rig": 2,
           X + "hot_swap": 2, X + "garage_tinkerer": 2, X + "scrap_brawler": 2, X + "parts_runner": 2,
           X + "drill_rig": 2}
ch.reward_cards = [X + "piston_rig"]
ch.stars = {
    1: S("Spare Socket", "Game Start: Add 1 swap toward my level-up. When you swap equipment, gain 1 Flair.",
         gs(ctr("equip_swaps")), ab("ally_equipped", flair(), cond=cmp(C("equip_swaps"), ">=", 1))),
    2: S("Toolbox", "Game Start: Gain 1 mana gem and 2 Flair.", gs(gem(), flair(2))),
    3: S("Full Toolbox", "Game Start: Add 2 swaps toward my level-up. When you equip a Rig, gain 1 Flair and grant "
                         "its wielder +1|+0.",
         gs(ctr("equip_swaps", 2)), ab("ally_equipped", flair(), perm("event_unit", 1, 0), cond=IS_RIG)),
    4: S("Rig Rack", "Round Start: Create a Fleeting Hot Swap in hand.", rs(create(SWAP, fleeting=True))),
    5: S("Workshop Hands", "When you equip a Rig, its wielder gains Hotblood.",
         ab("ally_equipped", grant("event_unit", HT), cond=IS_RIG)),
    6: S("Burning Machinery", "When you equip a Rig, its When equipped effect goes off again.",
         gs(op("echo", trigger="on_equip", amount=1))),
}
ch.sig = ("Cyan Seam", 2, 0, ["double_attack"])
ch.relic = ("Grease-Stained Toolbelt", "When you swap equipment, draw 1 (once a round).",
            [ab("ally_equipped", draw(1), cond=cmp(C("equip_swaps"), ">=", 1), per_round=1)])
ch.mark3 = ("Mark of the Rig", "He's never finished building it.",
            "When you equip a Rig, grant its wielder +0|+1.",
            [ab("ally_equipped", perm("event_unit", 0, 1), cond=IS_RIG)])
ch.mark6 = ("Mark of the Four Arms", "Four hands. Four tools. One very angry kid.",
            "When you equip a Rig, deal 1 to the weakest enemy.",
            [ab("ally_equipped", dmg("weakest_enemy", 1), cond=[IS_RIG, HAS_ENEMY])])
ch.item = dict(slug="quick_coupler", name="Quick Coupler", rarity="rare", slots=["unit"], text="Hotblood.",
               look="a chunky steel quick-release coupler glowing cyan at its seams", arch="equipment", keywords=[HT])
ch.level_items = [(X + "garage_tinkerer", "base:item_whetstone", "Your Garage Tinkerers start with Whetstone (+2|+0)"),
                  (X + "hot_swap", "base:item_insight_rune", "Your Hot Swaps start with Insight Rune (also draw 1)"),
                  (X + "scrap_brawler", "base:item_padded_vest", "Your Scrap Brawlers start with Padded Vest (+0|+3)"),
                  (X + "wraith_grip", "base:item_thrift_rune", "Your Wraith Grips start with Thrift Rune (cost 1 less)"),
                  (X + "parts_runner", "base:item_giants_pulse", "Your Parts Runners start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Spare Parts", "Someone stole Teo's best Rigs, and the trail leads straight into {adventure}.",
             "Teo got his Rigs back and a few of the thief's too. Fair's fair."),
            ("Overheat", "Teo's arm keeps overheating whenever demons are near. The hottest place in town is "
             "{adventure}.",
             "The arm runs hot because something inside it is waking up. Teo isn't scared. He says."),
            ("Apprentice", "A kid with a broken robot leg asks Teo to teach him to fight in {adventure}.",
             "The kid has a better leg now and a very loud teacher."),
            ("Four Hands", "The thing in Teo's arm wants out. He takes it to {adventure} where nobody can get hurt.",
             "It came out. It had four arms. It still listens to Teo, mostly.")]
ch.look = ("a lean young mechanic of about nineteen with messy jet-black hair and a single dark-blue streak, a navy "
           "work jacket with reflective stripes, a sleek silver robotic arm with glowing cyan seams",
           "a parking garage under a motorway at night, violet hellfire in the cracks of the concrete")
ch.final_look = "a four-armed horned demon youth of black bone and violet flame gripping four tool-weapons"
ch.star_motif = "a robotic hand gripping a wrench, cyan sparks"
ch.relic_look = "a grease-stained leather toolbelt full of glowing robot parts"
ch.portraits = ("teo_c_modern", "teo_c2_modern", "teo_c3_modern")

# =====================================================================================================================
# 4. Bridget Kane: Sharpshot. Guns change her play; ranged damage when equipped and at Round Start.
# =====================================================================================================================
ch = B.champion("bridget", "Bridget Kane", "Gunsmith", HB, "a rooftop gun shop with no sign",
                "Bridget is human, and she's fine with that. She builds her own guns, loads them with rounds cast in "
                "demon blood, and never needs to get close. Every gun she picks up changes the fight, and she carries "
                "a lot of them.",
                "midrange", ["equipment", "removal"], "intermediate", ["equipment", "removal"], "hunter", "banner")
B.form("bridget", "Bridget Kane", 3, 2, 4, [SS],
       "When you equip a gun, deal 1 to the strongest enemy. Level up: You've equipped 3 guns.",
       [ab("ally_equipped", dmg("strongest_enemy", 1), ctr("guns_equipped"), cond=[IS_GUN])],
       "a tough young woman gunsmith with an auburn ponytail and a side-swept fringe, a cropped brown leather jacket, "
       "an assault rifle in her hands and a rocket launcher on her back",
       level_up=lu("guns_equipped", 3, "bridget_2"))
B.form("bridget_2", "Bridget, Fully Loaded", 3, 4, 5, [SS],
       "When you equip a gun, deal 2 to the strongest enemy. Round Start: Create a Fleeting Twinbore Pistols in hand. "
       "Level up: You've equipped 7 guns.",
       [ab("ally_equipped", dmg("strongest_enemy", 2), ctr("guns_equipped"), cond=[IS_GUN]),
        rs(create(X + "twinbore_pistols", fleeting=True))],
       "the gunsmith loaded with guns strapped all over her, bandoliers of glowing red shells, a pact mark burning on "
       "her neck",
       level_up=lu("guns_equipped", 7, "bridget_3"))
B.form("bridget_3", "Bridget, Hellbound Arsenal", 3, 6, 6, [SS, "tough"],
       "When you equip a gun, deal 2 to the strongest enemy and 1 to all other enemies. Round Start: Create a Fleeting "
       "Twinbore Pistols in hand.",
       [ab("ally_equipped", dmg("strongest_enemy", 2), dmg("all_enemies", 1), ctr("guns_equipped"), cond=[IS_GUN]),
        rs(create(X + "twinbore_pistols", fleeting=True))],
       "the gunsmith in demon-chitin armour with a horned skull helmet, a huge hellfire launcher on her shoulder")
B.equipment("twinbore_pistols", "Twinbore Pistols", 1, 1, 0, [HF, SS], "", [], "common",
            "a pair of heavy black handguns with violet runes along the slides", subtypes=GUN)
B.equipment("rattle_gun", "Rattle Gun", 3, 2, 1, [HF], "When my wielder attacks, deal 1 to 3 random enemies.",
            [ab("on_attack", op("repeat", times=3, effects=[dmg("random_enemy", 1)]), cond=HAS_ENEMY)], "rare",
            "a rattling multi-barrel submachine gun spitting violet tracer rounds", subtypes=GUN)
B.equipment("scattergun", "Scattergun", 2, 2, 0, [HF], "When equipped: Deal 2 to the weakest enemy and 1 to all others.",
            [ab("on_equip", dmg("weakest_enemy", 2), dmg("all_enemies", 1), cond=HAS_ENEMY)], "common",
            "a short pump shotgun blasting a fan of glowing pellets", subtypes=GUN)
B.equipment("grudge_launcher", "Grudge Launcher", 5, 3, 2, [HF],
            "When equipped: Deal 5 to the strongest enemy and 2 to the enemy Nexus.",
            [ab("on_equip", dmg("strongest_enemy", 5), dmg("enemy_nexus", 2))], "epic",
            "a heavy shoulder rocket launcher painted with tally marks, a hellfire rocket loaded", subtypes=GUN)
B.unit("rooftop_spotter", "Rooftop Spotter", 2, 2, 2, [SS], "", [], "common",
       "a young hunter with binoculars lying flat on a rooftop in the rain", subtypes=HUNTER)
B.unit("shell_caster", "Shell Caster", 3, 2, 4, [], "When summoned: Create a Twinbore Pistols in hand.",
       [ab("on_summon", create(X + "twinbore_pistols"))], "common",
       "a gunsmith at a cluttered workbench forging glowing violet metal under a hanging lamp", subtypes=HUNTER)
B.spell("covering_fire", "Covering Fire", 2, "fast", "Deal 1 to all enemies. Grant an ally +0|+2 this round.",
        [dmg("all_enemies", 1), temp("chosen", 0, 2)], "common",
        "a hail of glowing tracer fire raking across a street", target="ally_unit")
B.champion_spell("lock_and_load", "Lock and Load", 3, "slow",
                 "Equip your strongest ally with the costliest gun in your hand for free. Deal 2 to the strongest "
                 "enemy.",
                 [op("equip_from_hand", target="strongest_ally", subtype="gun"), dmg("strongest_enemy", 2)],
                 "the gunsmith slamming a fresh magazine home with a grin")
# support (8)
B.unit("range_officer", "Range Officer", 2, 2, 3, [SS], "", [], "common",
       "a stern woman in ear defenders watching a firing range", subtypes=HUNTER, support=True)
B.equipment("snub_revolver", "Snub Revolver", 1, 1, 1, [HF], "When equipped: Deal 1 to the weakest enemy.",
            [ab("on_equip", dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "common",
            "a short-barrelled revolver with a demon bone grip", subtypes=GUN, support=True)
B.spell("double_tap", "Double Tap", 1, "burst", "Deal 1 to an enemy twice.",
        [dmg("chosen", 1), dmg("chosen", 1)], "common", "two muzzle flashes in the dark, a demon staggering",
        target="enemy_unit", support=True)
B.unit("ammo_runner", "Ammo Runner", 1, 1, 1, [], "When summoned: Draw a gun.",
       [ab("on_summon", draw(1, subtype="gun"))], "common",
       "a kid sprinting across a rooftop with a box of shells", subtypes=HUNTER, support=True)
B.spell("suppressing_fire", "Suppressing Fire", 3, "fast", "Deal 2 to an enemy and Stun it.",
        [dmg("chosen", 2), stun("chosen")], "common", "a gunsmith pinning a demon behind a car with gunfire",
        target="enemy_unit", support=True)
B.unit("veteran_sniper", "Veteran Sniper", 4, 3, 4, [SS], "When summoned: Deal 2 to the strongest enemy.",
       [ab("on_summon", dmg("strongest_enemy", 2), cond=HAS_ENEMY)], "rare",
       "an old sniper in a ghillie hood on a water tower, scope glinting", subtypes=HUNTER, support=True)
B.equipment("sawn_off_special", "Sawn-Off Special", 2, 3, 0, [HF], "", [], "common",
            "a sawn-off double-barrel shotgun with engraved demon skulls", subtypes=GUN, support=True)
B.spell("gun_rack", "Gun Rack", 3, "slow", "Create a Scattergun and a Twinbore Pistols in hand. Draw 1.",
        [create(X + "scattergun"), create(X + "twinbore_pistols"), draw(1)], "rare",
        "a wall rack of glowing hunting guns in a rooftop shop", support=True)
ch.deck = {X + "bridget": 2, X + "lock_and_load": 2, X + "twinbore_pistols": 2, X + "scattergun": 2,
           X + "rattle_gun": 2, X + "rooftop_spotter": 2, X + "shell_caster": 2, X + "covering_fire": 2,
           X + "range_officer": 2, X + "snub_revolver": 2}
ch.reward_cards = [X + "grudge_launcher"]
ch.stars = {
    1: S("Zeroed In", "Game Start: Add 1 gun toward my level-up. When you equip a gun, grant its wielder +1|+0.",
         gs(ctr("guns_equipped")), ab("ally_equipped", perm("event_unit", 1, 0), cond=IS_GUN)),
    2: S("Range Day", "Game Start: Gain 1 mana gem and create a Twinbore Pistols in hand.",
         gs(gem(), create(X + "twinbore_pistols"))),
    3: S("Dialled In", "Game Start: Add 2 guns toward my level-up. Each gun you equip gives its wielder +1|+1 and "
                       "deals 1 to the weakest enemy.",
         gs(ctr("guns_equipped", 2)),
         ab("ally_equipped", perm("event_unit", 1, 1), dmg("weakest_enemy", 1), cond=IS_GUN)),
    4: S("Overwatch", "Your units with a gun have Sharpshot.",
         ab("ally_equipped", grant("event_unit", SS), cond=IS_GUN)),
    5: S("House Rounds", "Round Start: Deal 1 to the weakest enemy for each gun you have equipped, up to 3.",
         rs(op("repeat", times={"min": [N("equipped_allies"), 3]}, effects=[dmg("weakest_enemy", 1)]),
            cond=HAS_ENEMY)),
    6: S("Hellbound Arsenal", "When you equip a gun, create a Fleeting copy of it in hand.",
         ab("ally_equipped", op("copy_to_hand", fleeting=True), cond=IS_GUN)),
}
ch.sig = ("Tally Marks", 2, 1, ["scout", "impact"])
ch.relic = ("Cast-Iron Bullet Mould", "When you equip a gun, deal 1 to the weakest enemy.",
            [ab("ally_equipped", dmg("weakest_enemy", 1), cond=[IS_GUN, HAS_ENEMY])])
ch.mark3 = ("Mark of the Gunsmith", "She makes every round herself.",
            "Round Start: If you have a gun in hand, deal 1 to the strongest enemy.",
            [rs(dmg("strongest_enemy", 1), cond=[cmp({"subtype_count": "gun", "in": "hand"}, ">=", 1), HAS_ENEMY])])
ch.mark6 = ("Mark of the Arsenal", "She ran out of places to holster them.",
            "When you equip a gun, Forge it 1.",
            [ab("ally_equipped", op("forge", target="event_unit", amount=1), cond=IS_GUN)])
ch.item = dict(slug="tracer_round", name="Tracer Round", rarity="rare", slots=["unit"], text="Sharpshot.",
               look="a single glowing red rifle round with a demon rune etched on its casing", arch="removal",
               keywords=[SS])
ch.level_items = [(X + "rooftop_spotter", "base:item_whetstone", "Your Rooftop Spotters start with Whetstone (+2|+0)"),
                  (X + "covering_fire", "base:item_insight_rune", "Your Covering Fires start with Insight Rune (also draw 1)"),
                  (X + "shell_caster", "base:item_padded_vest", "Your Shell Casters start with Padded Vest (+0|+3)"),
                  (X + "lock_and_load", "base:item_thrift_rune", "Your Lock and Loads start with Thrift Rune (cost 1 less)"),
                  (X + "range_officer", "base:item_giants_pulse", "Your Range Officers start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Bad Batch", "Someone is selling fake demon-killing rounds in {adventure}, and hunters are dying.",
             "Bridget found the forger and had a long talk with him about quality control."),
            ("Test Fire", "Bridget's new launcher needs testing on something big. There's something big in "
             "{adventure}.",
             "The launcher works. The something big does not."),
            ("Human", "A demon in {adventure} says no human could ever stand against it.",
             "Bridget stood against it. Then it didn't stand at all."),
            ("Pact", "To save the city, Bridget makes a deal she swore she'd never make, and takes it to {adventure}.",
             "She wore the demon's skull home as a helmet. The deal is still hers to keep.")]
ch.look = ("a tough young woman gunsmith with auburn hair in a short ponytail and a side-swept fringe, a small scar on "
           "her cheek, a cropped brown leather jacket, an assault rifle and a rocket launcher",
           "a rooftop water tower in the rain over a city at night, violet hellfire below")
ch.final_look = "a gunsmith in demon-chitin armour with a horned skull helmet and a huge hellfire launcher"
ch.star_motif = "a rifle crosshair over a horned skull"
ch.relic_look = "a cast-iron casting mould glowing red-hot on a workbench, a small violet charm cooling inside"
ch.portraits = ("bri_c_modern", "bri_c2_modern", "bri_c3_modern")

# =====================================================================================================================
# 5. Rhea Brandt: Homing. Throws her Arms: damage, Stun and Pinned.
# =====================================================================================================================
THROW = lambda **kw: op("throw_equipment", **kw)  # noqa: E731
PIN = grant("event_unit", PN)
ch = B.champion("rhea", "Rhea Brandt", "Storm Thrower", HB, "a rooftop above the docks where the storms come in",
                "Rhea doesn't hold on to her weapons for long. She throws them, they come back, and whatever they hit "
                "stays down. She's fast, she's loud, and she always seems to know where the lightning will land.",
                "tempo", ["equipment", "removal"], "intermediate", ["lockdown", "equipment"], "hunter", "claw")
B.form("rhea", "Rhea Brandt", 3, 3, 3, [],
       "Round Start: Throw my equipment at the strongest enemy. It's Stunned. Level up: You've thrown 3 times.",
       [rs(THROW(then=[stun("event_unit")]), cond=HAS_ENEMY)],
       "a confident tall young woman with a short violet pixie cut, round mirrored sunglasses, a cropped white bomber "
       "jacket, a broad greatsword on her shoulder and throwing knives on her thigh",
       level_up=lu("throws", 3, "rhea_2"))
B.form("rhea_2", "Rhea, Shades Off", 3, 5, 4, ["quick_attack"],
       "Round Start: Throw my equipment at the strongest enemy. It's Stunned and Pinned. Level up: You've thrown 7 "
       "times.",
       [rs(THROW(then=[stun("event_unit"), PIN]), cond=HAS_ENEMY)],
       "the warrior pulling off her sunglasses, eyes blazing white, lightning wrapping her arms and greatsword",
       level_up=lu("throws", 7, "rhea_3"))
B.form("rhea_3", "Rhea, Eye of the Storm", 3, 7, 5, ["quick_attack", "overwhelm"],
       "Round Start: Throw my equipment at every enemy. Each is Stunned and Pinned. My thrown equipment comes back.",
       [rs(THROW(target="all_enemies", keep=True, then=[stun("event_unit"), PIN]), cond=HAS_ENEMY)],
       "a storm demon woman with violet hair crackling, wings of storm cloud, a halo of spinning knives, a greatsword "
       "split with lightning")
B.equipment("stormbrand", "Stormbrand", 3, 3, 1, [HF, HM], "", [], "rare",
            "a broad two-handed straight greatsword with a jagged lightning groove, crackling violet", subtypes=ARM)
B.equipment("thunder_knives", "Thunder Knives", 1, 1, 0, [HF, HM], "", [], "common",
            "a fan of slim throwing knives humming with static", subtypes=ARM)
B.equipment("chain_javelin", "Chain Javelin", 2, 2, 0, [HF], "When equipped: Throw me at the weakest enemy. It's Pinned.",
            [ab("on_equip", THROW(target="weakest_enemy", then=[PIN]), cond=HAS_ENEMY)], "common",
            "a steel javelin on a length of chain, lightning sparking along the links", subtypes=ARM)
B.spell("lightning_toss", "Lightning Toss", 2, "fast",
        "An equipped ally throws its equipment at an enemy. It's Stunned.",
        [THROW(thrower="chosen", target="chosen2", then=[stun("event_unit")])], "common",
        "a greatsword spinning through the rain trailing violet lightning",
        targets=["ally_equipped_unit", "enemy_unit"])
B.unit("storm_runner", "Storm Runner", 2, 2, 2, ["quick_attack"], "When summoned: Create a Thunder Knives in hand.",
       [ab("on_summon", create(X + "thunder_knives"))], "common",
       "a young hunter sprinting along rooftops in a storm, knives in each hand", subtypes=HUNTER)
B.unit("dock_bruiser", "Dock Bruiser", 3, 3, 3, [], "When an ally throws, grant me +1|+1.",
       [ab("ally_throws", perm("self", 1, 1))], "common",
       "a big dock worker with a harpoon and a rain-soaked jacket", subtypes=HUNTER)
B.spell("pin_down", "Pin Down", 1, "burst", "Pin an enemy. Draw 1.", [grant("chosen", PN), draw(1)], "common",
        "a knife thudding into a demon's shadow, freezing it in place", target="enemy_unit")
B.champion_spell("bolt_from_the_blue", "Bolt from the Blue", 3, "fast",
                 "Each of your equipped allies throws its equipment at the strongest enemy. Each hit is Stunned.",
                 [THROW(thrower="all_equipped_allies", then=[stun("event_unit")])],
                 "a storm of thrown blades and lightning raining down on a demon from every rooftop")
# support (8)
B.unit("blade_busker", "Blade Busker", 1, 1, 2, [], "When summoned: Create a Thunder Knives in hand.",
       [ab("on_summon", create(X + "thunder_knives"))], "common",
       "a street performer juggling glowing knives under an umbrella", subtypes=HUNTER, support=True)
B.equipment("harpoon_gun", "Harpoon Gun", 2, 2, 1, [HF, HM], "", [], "common",
            "a heavy harpoon gun with a barbed bolt on a steel cable", subtypes=GUN, support=True)
B.spell("live_wire", "Live Wire", 1, "burst", "Grant an equipped ally +2|+0 this round. Draw 1.",
        [temp("chosen", 2, 0), draw(1)], "common", "violet static crawling up a raised blade",
        target="ally_equipped_unit", support=True)
B.unit("thunderhead_hunter", "Thunderhead Hunter", 4, 4, 4, ["quick_attack"], "When an ally throws, draw 1.",
       [ab("ally_throws", draw(1))], "rare", "a hunter standing in a lightning strike, unharmed and grinning",
       subtypes=HUNTER, support=True)
B.spell("nail_them", "Nail Them", 2, "fast", "Deal 2 to an enemy and Pin it.", [dmg("chosen", 2), grant("chosen", PN)],
        "common", "a spike pinning a demon's coat to a brick wall", target="enemy_unit", support=True)
B.unit("puddle_vaulter", "Puddle Vaulter", 2, 3, 2, ["elusive"], "When I attack: Pin the weakest enemy.",
       [ab("on_attack", grant("weakest_enemy", PN), cond=HAS_ENEMY)], "common",
       "a hunter vaulting between puddles in a downpour, blades flashing", subtypes=HUNTER, support=True)
B.equipment("storm_hook", "Storm Hook", 1, 1, 1, [HF, HM], "", [], "common",
            "a curved hooked knife on a ring, crackling", subtypes=ARM, support=True)
B.spell("skysplitter", "Skysplitter", 4, "slow", "Stun all enemies.", [stun("all_enemies")], "rare",
        "a lightning bolt splitting across every rooftop at once, demons frozen mid-step", support=True)
ch.deck = {X + "rhea": 2, X + "bolt_from_the_blue": 2, X + "stormbrand": 2, X + "thunder_knives": 2,
           X + "chain_javelin": 2, X + "lightning_toss": 2, X + "storm_runner": 2, X + "dock_bruiser": 2,
           X + "blade_busker": 2, X + "live_wire": 2}
ch.reward_cards = [X + "pin_down"]
ch.stars = {
    1: S("Loose Grip", "Game Start: Add 1 throw toward my level-up. When an ally throws, grant it +1|+0.",
         gs(ctr("throws")), ab("ally_throws", perm("event_unit", 1, 0))),
    2: S("Static in the Air", "Game Start: Gain 1 mana gem and create a Chain Javelin in hand.",
         gs(gem(), create(X + "chain_javelin"))),
    3: S("Practised Arm", "Game Start: Add 2 throws toward my level-up. When an ally throws, grant it +1|+1.",
         gs(ctr("throws", 2)), ab("ally_throws", perm("event_unit", 1, 1))),
    4: S("Always Comes Back", "When an ally throws, create a Fleeting Thunder Knives in hand.",
         ab("ally_throws", create(X + "thunder_knives", fleeting=True))),
    5: S("Pinned in the Rain", "When an ally throws, Pin the weakest enemy.",
         ab("ally_throws", grant("weakest_enemy", PN), cond=HAS_ENEMY)),
    6: S("Every Blade Returns", "Round Start: Each of your equipped allies throws its equipment at a random enemy, and "
                             "it comes back.",
         rs(THROW(thrower="all_equipped_allies", target="random_enemy", keep=True), cond=HAS_ENEMY)),
}
ch.sig = ("Mirrored Shades", 1, 1, ["elusive", "quick_attack"])
ch.relic = ("Copper Lightning Rod", "When an ally throws, deal 1 to the weakest enemy and Pin it.",
            [ab("ally_throws", dmg("weakest_enemy", 1), grant("weakest_enemy", PN), cond=HAS_ENEMY)])
ch.mark3 = ("Mark of the Storm", "Duck.",
            "When an ally throws, grant it Quick Attack this round.",
            [ab("ally_throws", grant("event_unit", "quick_attack", "round"))])
ch.mark6 = ("Mark of the Thunderhead", "The storm always lands where she points.",
            "When a Pinned enemy dies, draw 1.",
            [ab("enemy_dies", draw(1), cond=cond("event_unit_has_keyword", keyword=PN))])
ch.item = dict(slug="static_ring", name="Static Ring", rarity="rare", slots=["equipment"], text="Homing.",
               look="a silver ring crackling with violet static", arch="equipment", keywords=[HM])
ch.level_items = [(X + "storm_runner", "base:item_whetstone", "Your Storm Runners start with Whetstone (+2|+0)"),
                  (X + "lightning_toss", "base:item_insight_rune", "Your Lightning Tosses start with Insight Rune (also draw 1)"),
                  (X + "dock_bruiser", "base:item_padded_vest", "Your Dock Bruisers start with Padded Vest (+0|+3)"),
                  (X + "live_wire", "base:item_thrift_rune", "Your Live Wires start with Thrift Rune (cost 1 less)"),
                  (X + "blade_busker", "base:item_giants_pulse", "Your Blade Buskers start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Lost Property", "Rhea threw her greatsword at a demon in {adventure} and, for once, it didn't come back.",
             "It was stuck in a wall. So was the demon."),
            ("Storm Warning", "A storm demon is pulling lightning down on {adventure}, and Rhea takes it personally.",
             "There's only room for one storm in this city. Rhea is still here."),
            ("Bet", "Sol bets Rhea she can't clear {adventure} without picking up a weapon twice.",
             "She threw everything once and caught it all. Sol owes her dinner for a month."),
            ("Shades Off", "Something in {adventure} is strong enough that Rhea takes her sunglasses off.",
             "The lightning came when she looked at it. Rhea put her shades back on and walked home in the rain.")]
ch.look = ("a confident tall young woman warrior with a short violet pixie cut and dark lipstick, round mirrored "
           "sunglasses, a cropped white bomber jacket over a grey crop top, black cargo trousers, a broad two-handed "
           "greatsword and throwing knives",
           "a rooftop over the docks in a thunderstorm, violet lightning and hellfire")
ch.final_look = "a storm demon woman with wings of storm cloud and a halo of spinning knives"
ch.star_motif = "a lightning bolt through a spinning throwing knife"
ch.relic_look = "a short copper lightning rod crackling with violet sparks"
ch.portraits = ("rhe_c_modern", "rhe_c2_modern", "rhe_c3_modern")

# =====================================================================================================================
# General reward cards (reward_pool), two per hunter.
# =====================================================================================================================
B.use("sol")
B.unit("street_slayer", "Street Slayer", 3, 3, 2, [FL, "quick_attack"], "", [], "common",
       "a young hunter vaulting a car roof with a machete raised", subtypes=HUNTER, general=True)
B.equipment("rusted_cleaver", "Rusted Cleaver", 2, 2, 1, [HF], "", [], "common",
            "a rust-flecked butcher's cleaver with a faint orange glow", subtypes=ARM, general=True)
B.use("ambrose")
B.unit("hourglass_moth", "Hourglass Moth", 2, 2, 1, [FT, "elusive"], "", [], "common",
       "a grey moth with an hourglass pattern on its wings", subtypes=FAMILIAR, general=True)
B.spell("second_sight", "Second Sight", 2, "burst", "Foresee 2. Draw 1.", [op("foresee", amount=2), draw(1)], "common",
        "a hunter's grey eyes reflecting a future fight", general=True)
B.use("teo")
B.equipment("socket_wrench_rig", "Socket Wrench Rig", 1, 1, 1, [HF], "When equipped: Gain 1 Flair.",
            [ab("on_equip", flair())], "common", "a heavy socket wrench built into a robot arm's wrist", subtypes=RIG,
            general=True)
B.unit("motorway_scrapper", "Motorway Scrapper", 2, 2, 3, [HT], "", [], "common",
       "a kid with a bandaged face and a crowbar under a motorway bridge", subtypes=HUNTER, general=True)
B.use("bridget")
B.equipment("hunting_rifle", "Hunting Rifle", 2, 1, 1, [HF, SS], "", [], "common",
            "a bolt-action hunting rifle with a long scope and demon-bone stock", subtypes=GUN, general=True)
B.unit("rooftop_gunner", "Rooftop Gunner", 3, 2, 3, [SS], "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "common",
       "a hunter crouched on a rooftop ledge with a rifle in the rain", subtypes=HUNTER, general=True)
B.use("rhea")
B.equipment("bolas_of_static", "Static Bolas", 1, 1, 0, [HF, HM], "", [], "common",
            "a pair of weighted bolas linked by a crackling cord", subtypes=ARM, general=True)
B.spell("throw_and_catch", "Throw and Catch", 2, "fast",
        "An equipped ally throws its equipment at an enemy, and it comes back.",
        [THROW(thrower="chosen", target="chosen2", keep=True)], "common",
        "a knife spinning away and back into a waiting hand", targets=["ally_equipped_unit", "enemy_unit"],
        general=True)
