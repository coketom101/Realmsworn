#!/usr/bin/env python3
"""Champion spells for the 67 champions that had none (gameplay overhaul, Thomas 2026-12-06: one copy of each
champion on the board, each champion with its own spell tied to its gameplan).

Casting a champion spell calls its champion (Combat._champion_spell: a copy in the deck moves to the top, or one is
shuffled in when there is none in deck, hand or board), so every spell here carries "champion_spell_of".

Writes content/<pack>/cards/champion_spells2.json for each pack and puts two copies of each spell in its champion's
starting deck in place of two copies of a plain filler card, so deck sizes stay the same. Safe to re-run: decks that
already hold their spell are left alone. Re-run after a batch script or an Astralab re-import rewrites a starting deck.

  python tools/champion_spells_batch2.py          write the cards and change the decks
  python tools/champion_spells_batch2.py --check  exit 1 if a champion has no spell or its deck lacks it
"""
import glob
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CONTENT = os.path.join(ROOT, "content")
FRAGMENT = "champion_spells2.json"
COPIES = 2


def counter(name, amount=1):
    return {"op": "add_counter", "counter": name, "amount": amount}


def buff(target, p, h, duration="permanent"):
    return {"op": "buff", "target": target, "power": p, "health": h, "duration": duration}


def kw(target, keyword, duration="permanent"):
    return {"op": "grant_keyword", "target": target, "keyword": keyword, "duration": duration}


def when(cond, effects):
    return {"op": "sequence", "conditions": [cond], "effects": effects}


def cmp(left, op, right):
    return {"type": "compare", "left": left, "op": op, "right": right}


FIRST_LIGHT = cmp({"counter": "cards_played_round"}, "==", 1)
NOT_FIRST_LIGHT = cmp({"counter": "cards_played_round"}, "!=", 1)
NIM_KEYWORDS = ["barrier", "elusive", "overwhelm", "quick_attack", "lifesteal", "tough", "regeneration",
                "spellshield", "fearsome", "challenger"]


def pay(amount):
    """Aldous's Toll: pay from your own Nexus, never below 1, and count it."""
    v = {"min": [amount, {"sub": [{"nexus": "own"}, 1]}]}
    return [counter("toll", v), {"op": "damage", "target": "own_nexus", "amount": v}]


# champion card id -> spell. Ids take the champion's pack prefix. Keep texts plain (tools/card_wording.py rules).
SPELLS = {
    # ---------------------------------------------------------------- base
    "base:kael": dict(id="base:blood_sport", name="Blood Sport", cost=3, speed="fast", targets=["ally_unit", "enemy_unit"],
        text="Grant an ally +2|+1, then it duels an enemy.", motif="blade",
        effects=[buff("chosen", 2, 1), {"op": "duel", "target": "chosen2", "fighter": "chosen"}]),
    "base:ysolde": dict(id="base:rime_vigil", name="Rime Vigil", cost=2, speed="fast", target="enemy_unit",
        text="Frostbite an enemy. Advance your landmarks 1.", motif="snowflake",
        effects=[{"op": "frostbite", "target": "chosen"}, {"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1}]),
    "base:tamsin": dict(id="base:wind_the_mainspring", name="Wind the Mainspring", cost=2, speed="fast", target="any_unit",
        text="Deal 2 to a unit. Create 2 Ticking Shards in hand.", motif="gear",
        effects=[{"op": "damage", "target": "chosen", "amount": 2}, {"op": "create", "card": "base:ticking_shard", "count": 2}]),
    "base:corvin": dict(id="base:ferrymans_toll", name="Ferryman's Toll", cost=3, speed="slow", target="ally_unit",
        text="Kill an ally, then revive your 2 most recently dead allies.", motif="lantern",
        effects=[{"op": "kill", "target": "chosen"}, {"op": "revive", "count": 2}]),
    "base:kaito": dict(id="base:inner_summit", name="Inner Summit", cost=2, speed="burst", target="ally_unit",
        text="Heal an ally 3 and grant it +1|+2. Add 2 Ascension.", motif="sun",
        effects=[{"op": "heal", "target": "chosen", "amount": 3}, buff("chosen", 1, 2), counter("ascension", 2)]),
    "base:varek": dict(id="base:answer_the_challenge", name="Answer the Challenge", cost=3, speed="fast", targets=["ally_unit", "enemy_unit"],
        text="Grant an ally +3|+2 this round and an enemy Vulnerable. Add 2 Pride.", motif="blade",
        effects=[buff("chosen", 3, 2, "round"), kw("chosen2", "vulnerable", "round"), counter("pride", 2)]),
    "base:gorm": dict(id="base:marsh_banquet", name="Marsh Banquet", cost=3, speed="slow",
        text="Summon 2 Morsels. Grant your champions +1|+1.", motif="maw",
        effects=[{"op": "summon", "card": "base:morsel", "count": 2}, buff("ally_champions", 1, 1)]),
    "base:sorvane": dict(id="base:decimate_the_ranks", name="Decimate the Ranks", cost=3, speed="slow", target="ally_unit",
        text="Kill an ally. Summon 3 Legion Soldiers.", motif="banner",
        effects=[{"op": "kill", "target": "chosen"}, {"op": "summon", "card": "base:legion_soldier", "count": 3}]),
    "base:specimen_v": dict(id="base:recycle_the_vats", name="Recycle the Vats", cost=3, speed="slow", target="ally_unit",
        text="Kill an ally, then summon 2 Lab Drones.", motif="helix",
        effects=[{"op": "kill", "target": "chosen"}, {"op": "summon", "card": "base:lab_drone", "count": 2}]),
    "base:grask": dict(id="base:blood_frenzy", name="Blood Frenzy", cost=3, speed="fast",
        text="Deal 1 to all allies, then grant them +1|+1.", motif="claw",
        effects=[{"op": "damage", "target": "all_allies", "amount": 1}, buff("all_allies", 1, 1)]),
    "base:velzhar": dict(id="base:rift_bloom", name="Rift Bloom", cost=4, speed="slow",
        text="Deal 1 to all enemies and Corrupt them. Draw 1.", motif="spiral",
        effects=[{"op": "damage", "target": "all_enemies", "amount": 1}, kw("all_enemies", "corrupted"), {"op": "draw", "amount": 1}]),
    "base:hessa": dict(id="base:white_hot_temper", name="White-Hot Temper", cost=3, speed="slow",
        text="Forge all allies 1. Draw 1.", motif="anvil",
        effects=[{"op": "forge", "target": "all_allies", "amount": 1}, {"op": "draw", "amount": 1}]),
    "base:mirela": dict(id="base:starlit_answer", name="Starlit Answer", cost=3, speed="fast", target="enemy_unit",
        text="Deal 3 to an enemy. Foresee 3.", motif="eye",
        effects=[{"op": "damage", "target": "chosen", "amount": 3}, {"op": "foresee", "amount": 3}]),
    "base:lio": dict(id="base:echoing_word", name="Echoing Word", cost=3, speed="fast", target="enemy_unit",
        text="Deal 2 to an enemy, then 2 to a random enemy. Create a Spark in hand.", motif="spiral",
        effects=[{"op": "damage", "target": "chosen", "amount": 2}, {"op": "damage", "target": "random_enemy", "amount": 2},
                 {"op": "create", "card": "base:spark"}]),
    "base:rhoswen": dict(id="base:hold_the_wall", name="Hold the Wall", cost=4, speed="fast",
        text="Grant your allies +0|+2 and Deathless this round.", motif="banner",
        effects=[buff("all_allies", 0, 2, "round"), kw("all_allies", "deathless", "round")]),
    "base:tova": dict(id="base:form_the_line", name="Form the Line", cost=2, speed="burst", target="ally_unit",
        text="Grant an ally Support and +1|+1. Add 1 Command.", motif="banner",
        effects=[kw("chosen", "support"), buff("chosen", 1, 1), counter("command")]),
    "base:skarn": dict(id="base:scrap_haul", name="Scrap Haul", cost=1, speed="burst",
        text="Discard your 2 cheapest cards. Create 2 Sparks in hand and grant your champions +1|+1.", motif="gear",
        effects=[{"op": "discard", "amount": 2, "pick": "cheapest"}, {"op": "create", "card": "base:spark", "count": 2},
                 buff("ally_champions", 1, 1)]),
    "base:oren": dict(id="base:wear_every_face", name="Wear Every Face", cost=2, speed="burst", target="ally_unit",
        text="Grant an ally +2|+2 this round and Elusive, Overwhelm or Tough. Add 2 masks worn.", motif="horns",
        effects=[buff("chosen", 2, 2, "round"),
                 {"op": "choose_random", "options": [[kw("chosen", "elusive")], [kw("chosen", "overwhelm")], [kw("chosen", "tough")]]},
                 counter("masks_worn", 2)]),
    "base:brisa": dict(id="base:village_shield", name="Village Shield", cost=2, speed="burst", target="ally_unit",
        text="Grant an ally Barrier and +1|+2 this round. Heal your Nexus 2.", motif="lantern",
        effects=[kw("chosen", "barrier", "round"), buff("chosen", 1, 2, "round"), {"op": "heal", "target": "own_nexus", "amount": 2}]),
    "base:idris": dict(id="base:tear_the_binding", name="Tear the Binding", cost=3, speed="slow",
        text="The enemy discards the top 3 cards of their deck. Draw 1.", motif="eye",
        effects=[{"op": "mill", "side": "enemy", "amount": 3}, counter("pages_unwritten", 3), {"op": "draw", "amount": 1}]),
    "base:sefa": dict(id="base:lantern_vigil", name="Lantern Vigil", cost=4, speed="slow",
        text="Revive your 2 most recently dead allies. Add 1 Rekindled.", motif="lantern",
        effects=[{"op": "revive", "count": 2}, counter("rekindled")]),
    "base:hollis": dict(id="base:lay_the_road", name="Lay the Road", cost=2, speed="burst",
        text="Create 2 Waymarker Stones in hand. Advance your landmarks 1.", motif="crown",
        effects=[{"op": "create", "card": "base:waymarker_stone", "count": 2},
                 {"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1}]),
    "base:vesna": dict(id="base:ash_ledger", name="Ash Ledger", cost=3, speed="fast",
        text="Discard your 2 cheapest cards. Deal 2 to all enemies.", motif="flame",
        effects=[{"op": "discard", "amount": 2, "pick": "cheapest"}, {"op": "damage", "target": "all_enemies", "amount": 2}]),
    "base:caius": dict(id="base:prism_volley", name="Prism Volley", cost=2, speed="fast", target="enemy_unit",
        text="Deal 2 to an enemy. Create a Glint Dart in hand.", motif="mirror",
        effects=[{"op": "damage", "target": "chosen", "amount": 2}, {"op": "create", "card": "base:glint_dart"}]),
    "base:tibbet": dict(id="base:burrow_chorus", name="Burrow Chorus", cost=3, speed="slow",
        text="Summon 3 Thistlings. Grant your allies +1|+0 this round.", motif="claw",
        effects=[{"op": "summon", "card": "base:thistling", "count": 3}, counter("thistlings_called", 3),
                 buff("all_allies", 1, 0, "round")]),
    "base:rosalind": dict(id="base:grand_refrain", name="Grand Refrain", cost=2, speed="burst", target="ally_unit",
        text="Grant an ally +2|+2 this round. Rosalind switches stance now and keeps it at the next Round End.", motif="moon",
        effects=[buff("chosen", 2, 2, "round"), counter("key_change"), counter("held"), counter("harmony")]),
    "base:hesper": dict(id="base:gather_the_storm", name="Gather the Storm", cost=2, speed="slow",
        text="Add 3 Charge. Deal 1 to all enemies.", motif="wave",
        effects=[counter("charge", 3), {"op": "damage", "target": "all_enemies", "amount": 1}]),
    "base:garrow": dict(id="base:last_on_the_pass", name="Last on the Pass", cost=2, speed="burst", target="ally_unit",
        text="Grant an ally +2|+2. If it's your only ally, also grant it Barrier and add 1 Vigil.", motif="snowflake",
        effects=[buff("chosen", 2, 2),
                 when(cmp({"count": "allies"}, "==", 1), [kw("chosen", "barrier", "round"), counter("vigil")])]),
    "base:ilse": dict(id="base:larks_call", name="Lark's Call", cost=2, speed="fast", target="ally_unit",
        text="Grant an ally +2|+2 this round. First Light: Grant it +2|+2 for good and draw 1 instead.", motif="sun",
        effects=[when(NOT_FIRST_LIGHT, [buff("chosen", 2, 2, "round")]),
                 when(FIRST_LIGHT, [buff("chosen", 2, 2), {"op": "draw", "amount": 1}])]),
    "base:kettu": dict(id="base:long_thaw", name="Long Thaw", cost=3, speed="slow",
        text="Gain 1 mana gem. Frostbite the strongest enemy. Draw 1.", motif="snowflake",
        effects=[{"op": "gain_gem", "amount": 1}, {"op": "frostbite", "target": "strongest_enemy"}, {"op": "draw", "amount": 1}]),
    "base:aldous": dict(id="base:ferrymans_due", name="Ferryman's Due", cost=2, speed="fast", target="enemy_unit",
        text="Pay 2 from your Nexus. Deal 4 to an enemy.", motif="skull",
        effects=pay(2) + [{"op": "damage", "target": "chosen", "amount": 4}]),
    "base:mordaunt": dict(id="base:shepherds_warning", name="Shepherd's Warning", cost=2, speed="fast", targets=["enemy_unit", "ally_unit"],
        text="Stun an enemy and grant an ally Fearsome. Add 1 Dread.", motif="horns",
        effects=[{"op": "stun", "target": "chosen"}, kw("chosen2", "fearsome"), counter("dread")]),
    "base:corra": dict(id="base:call_in_favours", name="Call in Favours", cost=3, speed="burst",
        text="Draw 2. If you have 6 or more cards in hand, grant your champions +1|+1 and add 1 Hoard.", motif="crown",
        effects=[{"op": "draw", "amount": 2},
                 when(cmp({"count": "hand"}, ">=", 6), [buff("ally_champions", 1, 1), counter("hoard")])]),
    "base:liesl": dict(id="base:unravel_and_reweave", name="Unravel and Reweave", cost=2, speed="slow",
        text="Conjure a spell that costs 3 or less. Create a Loose Thread in hand.", motif="spiral",
        effects=[{"op": "conjure", "card_type": "spell", "max_cost": 3}, {"op": "create", "card": "base:loose_thread"}]),
    "base:maren": dict(id="base:spring_flood", name="Spring Flood", cost=2, speed="burst", target="ally_unit",
        text="Heal an ally 3 and your Nexus 3. Grant the ally +1|+1.", motif="wave",
        effects=[{"op": "heal", "target": "chosen", "amount": 3}, {"op": "heal", "target": "own_nexus", "amount": 3}, buff("chosen", 1, 1)]),
    "base:anselm": dict(id="base:flood_tide", name="Flood Tide", cost=2, speed="burst", target="ally_unit",
        text="Recall an ally. It costs 2 less. Add 1 Return. Draw 1.", motif="wave",
        effects=[{"op": "recall", "target": "chosen"}, {"op": "reduce_cost", "cards": "newest_hand_card", "amount": 2},
                 counter("returns"), {"op": "draw", "amount": 1}]),
    "base:oswin": dict(id="base:bell_under_the_sea", name="Bell Under the Sea", cost=3, speed="slow",
        text="Toss 3, then summon an Abyss Lurker.", motif="wave",
        effects=[{"op": "toss", "amount": 3}, {"op": "summon", "card": "base:abyss_lurker"}]),
    # ---------------------------------------------------------------- Astralab packs (Thomas's own champions)
    "astra_elight:elight_aurelian": dict(id="astra_elight:verdict_of_light", name="Verdict of Light", cost=2, speed="burst", target="ally_unit",
        text="Grant an ally Judgement. Heal your Nexus 2 and draw 1.", motif="sun",
        effects=[kw("chosen", "astra_elight:judgement_keyword"), {"op": "heal", "target": "own_nexus", "amount": 2},
                 {"op": "draw", "amount": 1}]),
    "astra_rev:rev_eternus": dict(id="astra_rev:herald_of_the_end", name="Herald of the End", cost=3, speed="burst",
        text="Awakening 5. Draw 1.", motif="eye",
        effects=[{"op": "reduce_cost", "cards": "hand", "card": "astra_rev:rev_eternus", "deck": True, "amount": 5},
                 {"op": "draw", "amount": 1}]),
    "astra_torment:torment_king": dict(id="astra_torment:sentence_of_thorns", name="Sentence of Thorns", cost=3, speed="fast", target="enemy_unit",
        text="Deal 2 to an enemy and 2 to the enemy Nexus. Your opponent draws 1.", motif="crown",
        effects=[{"op": "damage", "target": "chosen", "amount": 2}, {"op": "damage", "target": "enemy_nexus", "amount": 2},
                 {"op": "draw", "amount": 1, "side": "enemy"}]),
    # ---------------------------------------------------------------- Expansion 1
    "expansion1:wynn": dict(id="expansion1:let_it_ride", name="Let It Ride", cost=1, speed="burst",
        text="Add 3 Fortune. Draw 1.", motif="eye",
        effects=[counter("fortune", 3), {"op": "draw", "amount": 1}]),
    "expansion1:corwen": dict(id="expansion1:two_halves_one_crown", name="Two Halves, One Crown", cost=1, speed="burst", target="ally_unit",
        text="Grant an ally +2|+2 this round. Add 1 Guard and 1 Hunt.", motif="crown",
        effects=[buff("chosen", 2, 2, "round"), counter("guard"), counter("hunt")]),
    "expansion1:orrin": dict(id="expansion1:copy_the_door", name="Copy the Door", cost=2, speed="burst",
        text="Create 2 Wet Inks in hand. Draw 1.", motif="spiral",
        effects=[{"op": "create", "card": "expansion1:wet_ink", "count": 2}, {"op": "draw", "amount": 1}]),
    "expansion1:severine": dict(id="expansion1:read_the_small_print", name="Read the Small Print", cost=2, speed="burst", target="ally_unit",
        text="Grant an ally +2|+2. Create a Settle Accounts in hand.", motif="skull",
        effects=[buff("chosen", 2, 2), {"op": "create", "card": "expansion1:settle_accounts"}]),
    "expansion1:nim": dict(id="expansion1:borrowed_face", name="Borrowed Face", cost=2, speed="burst", target="ally_unit",
        text="Grant an ally +1|+1 and every keyword Nim has learned this adventure.", motif="mirror",
        effects=[buff("chosen", 1, 1)] + [
            when(cmp({"counter": "learned_" + k, "scope": "adventure"}, ">=", 1), [kw("chosen", k)]) for k in NIM_KEYWORDS]),
    "expansion1:sola": dict(id="expansion1:cleft_and_bind", name="Cleft and Bind", cost=2, speed="burst", targets=["ally_unit", "ally_unit"],
        text="Graft an ally into another ally, then grant that one +2|+2.", motif="claw",
        effects=[{"op": "graft", "target": "chosen", "into": "chosen2"}, buff("chosen2", 2, 2)]),
    "expansion1:dagny": dict(id="expansion1:second_charge", name="Second Charge", cost=4, speed="fast",
        text="Summon a Horn-Bearer. Grant your allies +1|+0 this round. Rally.", motif="horns",
        effects=[{"op": "summon", "card": "expansion1:horn_bearer"}, buff("all_allies", 1, 0, "round"), {"op": "rally"}]),
    "expansion1:quenna": dict(id="expansion1:wanted_in_every_port", name="Wanted in Every Port", cost=4, speed="slow",
        text="Mark all enemies (Vulnerable). Deal 1 to them.", motif="eye",
        effects=[kw("all_enemies", "vulnerable"), {"op": "damage", "target": "all_enemies", "amount": 1}]),
    "expansion1:juniper": dict(id="expansion1:pocketful_of_cogs", name="Pocketful of Cogs", cost=1, speed="burst",
        text="Create 2 Spare Cogs in hand.", motif="gear",
        effects=[{"op": "create", "card": "expansion1:spare_cog", "count": 2}]),
    "expansion1:gilda": dict(id="expansion1:final_fitting", name="Final Fitting", cost=3, speed="burst", target="ally_unit",
        text="Outfit an ally with a rare item. Draw 1.", motif="anvil",
        effects=[{"op": "outfit", "target": "chosen", "rarity": "rare"}, {"op": "draw", "amount": 1}]),
    "expansion1:peregrine": dict(id="expansion1:lucky_hem", name="Lucky Hem", cost=2, speed="slow",
        text="Use a Talisman with +1 Luck. Shuffle 2 Talismans into your deck.", motif="moon",
        effects=[{"op": "talisman", "luck": 1}, {"op": "shuffle_into_deck", "card": "expansion1:talisman", "count": 2, "side": "own"}]),
    "expansion1:agathe": dict(id="expansion1:lantern_lure", name="Lantern Lure", cost=4, speed="slow",
        text="Grant the strongest and the weakest enemy followers Fickle. Draw 1.", motif="lantern",
        effects=[kw("strongest_enemy_follower", "fickle"), kw("weakest_enemy_follower", "fickle"), {"op": "draw", "amount": 1}]),
    "expansion1:dorrit": dict(id="expansion1:hall_of_glass", name="Hall of Glass", cost=3, speed="slow",
        text="Your strongest ally casts its Reflection. Deal 2 to each of your Reflections.", motif="mirror",
        effects=[{"op": "reflect", "target": "strongest_ally"}, {"op": "damage", "target": "enemy_reflections", "amount": 2}]),
    "expansion1:wenna": dict(id="expansion1:wake_the_wyrm", name="Wake the Wyrm", cost=2, speed="burst", target="ally_unit",
        text="The Din rises by 5. Grant an ally Hushed and Elusive.", motif="snowflake",
        effects=[{"op": "din", "amount": 5}, kw("chosen", "hushed"), kw("chosen", "elusive")]),
    "expansion1:corisande": dict(id="expansion1:double_bluff", name="Double Bluff", cost=2, speed="burst",
        text="Make a Gambit. If it comes true, draw 1 and grant your allies +1|+1.", motif="eye",
        effects=[{"op": "gambit", "pay": [{"op": "draw", "amount": 1}, buff("all_allies", 1, 1)]}]),
    "expansion1:tessaly": dict(id="expansion1:sailors_hitch", name="Sailor's Hitch", cost=1, speed="burst",
        text="Draw 1. Knot your two cheapest cards in hand.", motif="wave",
        effects=[{"op": "draw", "amount": 1}, {"op": "knot", "pick": "cheapest"}]),
    "expansion1:sabine": dict(id="expansion1:masked_ball", name="Masked Ball", cost=3, speed="slow",
        text="Your strongest ally summons two Masks of itself. Draw 1.", motif="mirror",
        effects=[{"op": "masquerade", "target": "strongest_ally", "count": 2}, {"op": "draw", "amount": 1}]),
    "expansion1:kesh": dict(id="expansion1:drum_circle", name="Drum Circle", cost=2, speed="fast", target="enemy_unit",
        text="Deal 2 to an enemy. Beat: Rally too.", motif="horns",
        effects=[{"op": "damage", "target": "chosen", "amount": 2}, when({"type": "on_beat"}, [{"op": "rally"}])]),
    "expansion1:almer": dict(id="expansion1:turn_the_almanac", name="Turn the Almanac", cost=2, speed="burst",
        text="Turn the Wheel two seasons on. Draw 1.", motif="sun",
        effects=[{"op": "season", "amount": 2}, {"op": "draw", "amount": 1}]),
    "expansion1:tansy": dict(id="expansion1:pick_every_lock", name="Pick Every Lock", cost=2, speed="burst",
        text="Filch 1 from the enemy hand and 1 from the top of their deck.", motif="claw",
        effects=[{"op": "steal_card", "from": "hand", "amount": 1}, {"op": "steal_card", "from": "deck", "amount": 1}]),
    "expansion1:seren": dict(id="expansion1:mirror_lake_form", name="Mirror Lake Form", cost=2, speed="fast",
        text="Volley 3. The blades have +1|+0.", motif="blade",
        effects=[{"op": "volley", "count": 3, "power": 1}]),
    "expansion1:brannoc": dict(id="expansion1:banked_coals", name="Banked Coals", cost=2, speed="burst",
        text="Grant your allies 2 Ember.", motif="flame",
        effects=[{"op": "add_stacks", "target": "all_allies", "keyword": "ember", "amount": 2}]),
    "expansion1:oriel": dict(id="expansion1:turn_of_the_garden", name="Turn of the Garden", cost=2, speed="fast", targets=["ally_unit", "enemy_unit"],
        text="Give an ally 2 Bloom and an enemy 2 Wither.", motif="spiral",
        effects=[{"op": "add_stacks", "target": "chosen", "keyword": "bloom", "amount": 2},
                 {"op": "add_stacks", "target": "chosen2", "keyword": "wither", "amount": 2}]),
    "expansion1:dain": dict(id="expansion1:nine_generations", name="Nine Generations", cost=2, speed="burst", target="ally_unit",
        text="Grant an ally Rivalry and +2|+2.", motif="blade",
        effects=[kw("chosen", "rivalry"), buff("chosen", 2, 2)]),
    "expansion1:vessa": dict(id="expansion1:swarm_season", name="Swarm Season", cost=3, speed="burst",
        text="Grant your allies Brood 2.", motif="helix",
        effects=[{"op": "add_stacks", "target": "all_allies", "keyword": "brood", "amount": 2}]),
    "expansion1:hallam": dict(id="expansion1:muster_the_order", name="Muster the Order", cost=3, speed="slow",
        text="Summon 2 Oathsworn Pages. Grant your allies Oathbound.", motif="banner",
        effects=[{"op": "summon", "card": "base:oathsworn_page", "count": 2}, kw("all_allies", "oathbound")]),
    "expansion1:ebba": dict(id="expansion1:ring_the_market_bell", name="Ring the Market Bell", cost=3, speed="slow",
        text="Recruit 2 units that cost 2 or less.", motif="banner",
        effects=[{"op": "recruit", "count": 2, "max_cost": 2}]),
}

# Older champion spells that were never in their champion's starting deck: they join it the same way.
OLDER = {"base:veyra": "base:rite_of_the_red_vow", "base:orla": "base:tempering_call", "base:nerra": "base:tidecallers_summons"}

# Filler cards to take out first when a spell joins a deck (plain units that only exist to fill decks).
FILLER = ["base:mire_troll", "base:gate_shieldbearer", "base:thorn_duelist", "base:ashen_recruit", "base:ash_guard",
          "base:dusk_skirmisher", "base:lantern_moth", "base:steppe_hound", "base:crimson_acolyte", "base:quarry_brute",
          "base:oathstone_golem", "base:wandering_scribe", "base:cinder_bolt", "base:spark"]

HUES = {"Crimson Reach": 355, "Iron Dominion": 28, "Frostmere": 200, "Gearhaven": 40, "Cinderholt": 15,
        "Hollowfen": 280, "Saltspire": 190, "Starweald": 250, "Thornwild": 110}


def pack_of(cid):
    return cid.split(":")[0]


def pack_dir(pack):
    return os.path.join(CONTENT, "base") if pack == "base" else os.path.join(CONTENT, "packs", pack)


def kind_files(pack, kind):
    d = pack_dir(pack)
    main = os.path.join(d, kind + ".json")
    return ([main] if os.path.exists(main) else []) + sorted(glob.glob(os.path.join(d, kind, "*.json")))


def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(path, doc):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(doc, f, indent=2, ensure_ascii=False)
        f.write("\n")


def champions():
    out = {}
    for pack in ["base"] + sorted(os.path.basename(p) for p in glob.glob(os.path.join(CONTENT, "packs", "*")) if os.path.isdir(p)):
        for path in kind_files(pack, "champions"):
            for ch in load(path).get("champions", []):
                out[ch["card"]] = ch
    return out


def card(champ_card, s, region):
    c = {"id": s["id"], "name": s["name"], "type": "spell", "cost": s["cost"], "speed": s["speed"]}
    if "target" in s:
        c["target"] = s["target"]
    if "targets" in s:
        c["targets"] = s["targets"]
    c["champion_spell_of"] = champ_card
    c["effects"] = s["effects"]
    c["text"] = s["text"]
    c["region"] = region
    c["art"] = {"motif": s["motif"], "hue": HUES.get(region, 300)}
    return c


def protected(ch):
    """Cards the champion's level rewards name (items go on them, or they join the deck): never taken out."""
    out = set()
    for r in ch.get("level_rewards", []):
        rw = r.get("reward", {})
        out.update(rw.get("cards", []))
        out.update(i.get("card", "") for i in rw.get("items", []))
    return out


# Decks where the spell takes the place of named cards (one copy each) instead of the default picks.
SWAP_OUT = {"base:kettu": ["base:frozen_grasp", "base:rimeling"],     # keep its ramp (tests/suites/six_star.gd)
            "base:skarn": ["base:rummage", "base:ash_scrounger"]}    # fewer draws, so Skarn doesn't deck out


def fit_into_deck(deck, spell_id, ch):
    """Two copies of the spell in, two copies out: one copy each from two cards, filler first, then the cards with
    the most copies. Cards the champion's level rewards name and the champion itself stay."""
    cards = deck["cards"]
    if spell_id in cards:
        return False
    keep = protected(ch) | {ch["card"]}
    order = [c for c in SWAP_OUT.get(ch["card"], []) if c in cards]
    order += [c for c in FILLER if c in cards and c not in keep and c not in order]
    order += sorted((c for c in cards if c not in keep and c not in order), key=lambda c: -cards[c])
    need = COPIES
    for min_left in (1, 0):                 # first never empty a card out, then if there is no other way
        for cid in order:
            if need > 0 and cards.get(cid, 0) > min_left:
                cards[cid] -= 1
                need -= 1
                if cards[cid] == 0:
                    del cards[cid]
        while need > 0 and min_left == 0 and any(cards.get(c, 0) > 0 for c in order):
            cid = next(c for c in order if cards.get(c, 0) > 0)
            cards[cid] -= 1
            need -= 1
            if cards[cid] == 0:
                del cards[cid]
    cards[spell_id] = COPIES
    return True


def write():
    champs = champions()
    missing = [c for c in SPELLS if c not in champs]
    if missing:
        sys.exit("unknown champions: %s" % missing)
    by_pack = {}
    for champ_card, s in SPELLS.items():
        by_pack.setdefault(pack_of(champ_card), []).append(card(champ_card, s, champs[champ_card].get("region", "")))
    for pack, cards in by_pack.items():
        os.makedirs(os.path.join(pack_dir(pack), "cards"), exist_ok=True)
        save(os.path.join(pack_dir(pack), "cards", FRAGMENT), {"schema_version": 1, "cards": cards})
    # decks
    want = {champs[c]["starter_deck"]: (s["id"], champs[c]) for c, s in SPELLS.items()}
    want.update({champs[c]["starter_deck"]: (sid, champs[c]) for c, sid in OLDER.items()})
    changed = 0
    for pack in sorted(set(by_pack) | {pack_of(c) for c in OLDER}):
        for path in kind_files(pack, "decks"):
            doc = load(path)
            touched = False
            for d in doc.get("decks", []):
                if d["id"] in want:
                    spell_id, ch = want[d["id"]]
                    if fit_into_deck(d, spell_id, ch):
                        touched = True
                        changed += 1
            if touched:
                save(path, doc)
    print("wrote %d spells in %d packs, changed %d starting decks" % (len(SPELLS), len(by_pack), changed))


def check():
    """Every champion has a champion spell, and its starting deck holds one."""
    champs = champions()
    spells, decks = {}, {}
    for pack in ["base"] + sorted(os.path.basename(p) for p in glob.glob(os.path.join(CONTENT, "packs", "*")) if os.path.isdir(p)):
        for path in kind_files(pack, "cards"):
            for c in load(path).get("cards", []):
                if c.get("champion_spell_of"):
                    spells.setdefault(c["champion_spell_of"], []).append(c["id"])
        for path in kind_files(pack, "decks"):
            for d in load(path).get("decks", []):
                decks[d["id"]] = d.get("cards", {})
    errs = []
    for cid, ch in champs.items():
        mine = spells.get(cid, [])
        if not mine:
            errs.append("%s has no champion spell" % cid)
        elif not any(s in decks.get(ch.get("starter_deck", ""), {}) for s in mine):
            errs.append("%s: starting deck %s holds none of %s" % (cid, ch.get("starter_deck"), mine))
    return errs


if __name__ == "__main__":
    if "--check" in sys.argv:
        e = check()
        print("\n".join(e) or "every champion has a champion spell in its starting deck")
        sys.exit(1 if e else 0)
    write()
