"""New star powers for the 18 Astralab champions (tools/star_rewrite.py applies them; read its docstring first).

Thomas's own packs (Reign of Torment, Order of the Eternal Light, The Final Revelation) and their court. Same pattern
as the other batches; the pack mechanics (Torment, Despair, Strings, Spite, Hexes, Execute, Judgement, Anoint, Aegis,
Vow, Radiance, Valor, Awakening, Gestate, Petrify, Doom, Invert, Entropy) are run by the pack's cards and keywords.
These stars change the game only: no .astrapack exports (Thomas, 2026-12-06). tools/balance_astralab.py still writes
the old stars; this script runs after it and puts these back.
"""
from star_rewrite import (A, GS, RS, RE, S, Champ, dmg, heal, drain, buff, temp, kw, tkw, gem, ctr, reset, summon,
                          create, stun, op, C, N, cmp, card_sub, has_kw, is_champ, is_other, not_)

T = "astra_torment:"
E = "astra_elight:"
R = "astra_rev:"
ENEMY_UP = cmp(N("enemies"), ">=", 1)
EC = {"event_cost": True}
HALF = cmp({"mul": [{"nexus": "own"}, 2]}, "<=", {"nexus_max": "own"})
FULL = cmp({"nexus": "own"}, ">=", {"nexus_max": "own"})
LAST_CARD = cmp(N("hand"), "==", 0)
EVEN = cmp({"mod": [{"round": True}, 2]}, "==", 0)
ODD = cmp({"mod": [{"round": True}, 2]}, "==", 1)
ALLY = {"type": "event_unit_is_ally"}


def subs_get(sub, keyword):
    """Your <sub> allies have <keyword>: every one you summon gets it."""
    return A("ally_summoned", kw("event_unit", keyword, with_subtype=sub))


def all_get(keyword):
    return A("ally_summoned", kw("event_unit", keyword))


def champs_get(keyword):
    return A("ally_summoned", kw("event_unit", keyword), cond=is_champ())


def awaken(n):
    """Awakening n: every Eternus in your hand and deck costs n less for good."""
    return op("reduce_cost", card=R + "rev_eternus", cards="hand", deck=True, amount=n)


def plant(n, within=6):
    """Plant n Hexes among the top cards of the opponent's deck."""
    return op("shuffle_into_deck", side="enemy", card=T + "hex", count=n, within=within)


def take(target):
    """Casimir's Strings: take an enemy until Round End; it wears Puppet."""
    return op("steal_unit", target=target, until="round_end", mark=T + "puppet")


def petrify(target):
    return [op("transform", target=target, card=R + "ash_statue"), ctr("petrified", 1)]


def hand(cards, p, h):
    return op("buff_hand", cards=cards, power=p, health=h)


CHAMPIONS = [
    # ================================================================ Reign of Torment
    Champ(T + "champ_torment_king", ("Crown of Thorns", 1, 1, ["lifesteal"]), short="Malachar", sub="tormentor", stars={
        1: S("Cruel Tithe", "Game Start: Count 2 enemy cards played toward my level-up. When your opponent plays a card, grant your strongest ally +1|+0 this round.",
             GS(ctr("enemy_cards_played", 2)), A("enemy_plays", temp("strongest_ally", 1, 0))),
        2: S("Blood Toll", "Game Start: Gain 1 mana gem and create a Blood Toll in hand.",
             GS(gem(), create(T + "torment_toll"))),
        3: S("Cruel Tithe III", "Game Start: Count 3 enemy cards played toward my level-up. When your opponent plays a card, grant your strongest ally +1|+0.",
             GS(ctr("enemy_cards_played", 3)), A("enemy_plays", buff("strongest_ally", 1, 0))),
        4: S("Rack and Ruin", "When your opponent draws a card, deal 1 to their strongest unit.",
             A("enemy_draws", dmg("strongest_enemy", 1), cond=ENEMY_UP)),
        5: S("Court of Chains", "When your opponent draws a card, your Tormentor allies get +1|+0 this round.",
             A("enemy_draws", temp("all_allies", 1, 0, with_subtype="tormentor"))),
        6: S("Reign of Torment", "When your opponent draws, deal 1 to their Nexus. When they play their third card in a round, drain 3 from it.",
             A("enemy_draws", dmg("enemy_nexus", 1)),
             A("enemy_plays", drain("enemy_nexus", 3), cond=cmp(C("enemy_cards_played_round"), "==", 3))),
    }),
    Champ(T + "champ_sorrowyn", ("Mourning Brooch", 1, 1, ["elusive"]), sub="tormentor", stars={
        1: S("Grief", "Game Start: Count 1 toward my level-up. When your opponent discards, grant your strongest ally +1|+0.",
             GS(ctr("enemy_discards", 1)), A("enemy_discards", buff("strongest_ally", 1, 0))),
        2: S("Ashes of Letters", "Game Start: Gain 1 mana gem. When your opponent discards, deal 1 to the enemy Nexus.",
             GS(gem()), A("enemy_discards", dmg("enemy_nexus", 1))),
        3: S("Grief III", "Game Start: Count 2 toward my level-up. When your opponent discards, grant your strongest ally +1|+1.",
             GS(ctr("enemy_discards", 2)), A("enemy_discards", buff("strongest_ally", 1, 1))),
        4: S("Sorrow Spreads", "When you summon a Tormentor ally, your opponent discards a random card.",
             A("ally_summoned", op("discard", side="enemy", amount=1, pick="random"), cond=[card_sub("tormentor"), is_other()])),
        5: S("Heavy Hearts", "When your opponent discards, a random card in their hand costs 1 more.",
             A("enemy_discards", op("tax", cards="random_hand_card", amount=1))),
        6: S("Empty Hands", "Round Start: Your opponent discards a random card. Round End: If their hand is empty, deal 4 to the enemy Nexus.",
             RS(op("discard", side="enemy", amount=1, pick="random")),
             RE(dmg("enemy_nexus", 4), cond=cmp(N("enemy_hand"), "==", 0))),
    }),
    Champ(T + "champ_casimir", ("Gilded Strings", 1, 1, ["quick_attack"]), sub="tormentor", stars={
        1: S("Puppeteer", "Game Start: Count 1 toward my level-up. When you take an enemy unit, grant it +1|+0 this round.",
             GS(ctr("units_borrowed", 1)), A("you_steal", temp("event_unit", 1, 0))),
        2: S("Marionette", "Game Start: Gain 1 mana gem and create a Marionette in hand.",
             GS(gem(), create(T + "marionette"))),
        3: S("Puppeteer III", "Game Start: Count 2 toward my level-up. When you take an enemy unit, grant it +1|+0 and Challenger this round.",
             GS(ctr("units_borrowed", 2)), A("you_steal", temp("event_unit", 1, 0), tkw("event_unit", "challenger"))),
        4: S("Cut the Strings", "When a Puppet dies on your side, deal 2 to the enemy Nexus and grant your champions +1|+0.",
             A("ally_dies", dmg("enemy_nexus", 2), buff("ally_champions", 1, 0), cond=has_kw(T + "puppet"))),
        5: S("Troupe", "When you summon a Tormentor ally, take the weakest enemy follower until Round End.",
             A("ally_summoned", take("weakest_enemy_follower"), cond=[card_sub("tormentor"), ENEMY_UP])),
        6: S("Grand Guignol", "Round Start: Take the weakest enemy follower until Round End. Your Puppets get +2|+0 and Overwhelm this round.",
             RS(take("weakest_enemy_follower"), temp("all_allies", 2, 0, with_keyword=T + "puppet"),
                tkw("all_allies", "overwhelm", with_keyword=T + "puppet"))),
    }),
    Champ(T + "champ_ysgarde", ("Thorned Pauldron", 1, 2, ["regeneration"]), sub="tormentor", stars={
        1: S("Scarred Oath", "Game Start: Count 1 toward my level-up. When your Nexus takes damage, grant your weakest ally +1|+0.",
             GS(ctr("nexus_hits", 1)), A("nexus_damaged", buff("weakest_ally", 1, 0))),
        2: S("Blood Price", "Game Start: Gain 1 mana gem. Your champions have Lifesteal.",
             GS(gem()), champs_get("lifesteal")),
        3: S("Scarred Oath III", "Game Start: Count 2 toward my level-up. When your Nexus takes damage, grant your weakest ally +1|+1.",
             GS(ctr("nexus_hits", 2)), A("nexus_damaged", buff("weakest_ally", 1, 1))),
        4: S("Bloodied Banner", "Round Start: Deal 1 to your Nexus and grant your allies +1|+0 this round.",
             RS(dmg("own_nexus", 1), temp("all_allies", 1, 0))),
        5: S("Spiteful Court", "Your Tormentor allies have Spite.",
             subs_get("tormentor", T + "spite")),
        6: S("Eye for an Eye", "Round End: Deal to the enemy Nexus as much damage as your Nexus took this round.",
             A("nexus_damaged", ctr("hurt_round", {"event_amount": True})),
             RE(dmg("enemy_nexus", C("hurt_round")), reset("hurt_round"))),
    }),
    Champ(T + "champ_grizelda", ("Hag's Charm", 1, 1, ["spellshield"]), sub="witch", stars={
        1: S("Witch's Mark", "Game Start: Count 1 toward my level-up. When a Hex goes off, grant your weakest ally +1|+1.",
             GS(ctr("hexes_burst", 1)), A("hex_bursts", buff("weakest_ally", 1, 1))),
        2: S("Cauldron Seeds", "Game Start: Gain 1 mana gem and plant 2 Hexes in your opponent's deck.",
             GS(gem(), plant(2))),
        3: S("Witch's Mark III", "Game Start: Count 2 toward my level-up. When a Hex goes off, grant your weakest ally +1|+1 and Stun the strongest enemy.",
             GS(ctr("hexes_burst", 2)), A("hex_bursts", buff("weakest_ally", 1, 1), stun("strongest_enemy"))),
        4: S("Curse Spreads", "When a Hex goes off, plant another among the top 6 cards of your opponent's deck.",
             A("hex_bursts", plant(1))),
        5: S("Coven", "When a Hex goes off, grant your Witch allies +1|+1.",
             A("hex_bursts", buff("all_allies", 1, 1, with_subtype="witch"))),
        6: S("Coven's Doom", "When a Hex goes off, deal 2 to all enemies and 1 to the enemy Nexus.",
             A("hex_bursts", dmg("all_enemies", 2), dmg("enemy_nexus", 1))),
    }),
    Champ(T + "champ_brask", ("Headsman's Hood", 1, 1, ["quick_attack"]), sub="tormentor", stars={
        1: S("Headsman's Mark", "Game Start: Count 1 toward my level-up. Round Start: Deal 1 to the weakest enemy.",
             GS(ctr("executions", 1)), RS(dmg("weakest_enemy", 1), cond=ENEMY_UP)),
        2: S("Headsman's Guard", "Game Start: Gain 1 mana gem and summon a Headsman's Guard.",
             GS(gem(), summon(T + "headsmans_guard"))),
        3: S("Headsman's Mark III", "Game Start: Count 1 toward my level-up. Round Start: Deal 1 to the weakest and the strongest enemy.",
             GS(ctr("executions", 1)), RS(dmg("weakest_enemy", 1), dmg("strongest_enemy", 1), cond=ENEMY_UP)),
        4: S("Sharper Axe", "Round End: Execute every enemy with 2 Health or less.",
             RE(op("execute", amount=2))),
        5: S("Gallows Crowd", "When an enemy dies, grant your champions +1|+0.",
             A("enemy_dies", buff("ally_champions", 1, 0))),
        6: S("Chopping Block", "Round End: Execute every enemy with 3 Health or less. Each one deals 1 to the enemy Nexus.",
             RE(op("execute", amount=3, per_kill=[dmg("enemy_nexus", 1)]))),
    }),
    # ================================================================ Order of the Eternal Light
    Champ(E + "champ_elight_aurelian", ("Sunlit Halo", 1, 1, ["lifesteal"]), short="Aurelian", sub="templar", stars={
        1: S("Dawn Vow", "Game Start: Count 2 cards drawn toward my level-up. When an ally with Judgement attacks, heal your Nexus 1.",
             GS(ctr("cards_drawn", 2)), A("ally_attacks", heal("own_nexus", 1), cond=has_kw(E + "judgement_keyword"))),
        2: S("Mark of Judgement", "Game Start: Gain 1 mana gem and create a Mark of Judgement in hand.",
             GS(gem(), create(E + "elight_mark"))),
        3: S("Dawn Vow III", "Game Start: Count 4 cards drawn toward my level-up. When an ally with Judgement attacks, heal your Nexus 2 and grant it +1|+0 this round.",
             GS(ctr("cards_drawn", 4)),
             A("ally_attacks", heal("own_nexus", 2), temp("event_unit", 1, 0), cond=has_kw(E + "judgement_keyword"))),
        4: S("Unbroken Faith", "Judgement strikes twice: when an ally with Judgement attacks, deal 1 more to the enemy Nexus.",
             A("ally_attacks", dmg("enemy_nexus", 1), cond=has_kw(E + "judgement_keyword"))),
        5: S("Choir Ascendant", "Your Templar allies have Judgement.",
             subs_get("templar", E + "judgement_keyword")),
        6: S("Every Blade Judges", "Every ally you summon has Judgement. Round Start: Heal all allies and your Nexus 1.",
             all_get(E + "judgement_keyword"), RS(heal("all_allies", 1), heal("own_nexus", 1))),
    }),
    Champ(E + "champ_celestine", ("Chrism Vial", 1, 1, ["spellshield"]), sub="templar", stars={
        1: S("Holy Oil", "Game Start: Count 2 toward my level-up. Round Start: Grant the costliest unit in your hand +1|+0.",
             GS(ctr("anoints", 2)), RS(hand("costliest_hand_unit", 1, 0))),
        2: S("Oil Flask", "Game Start: Gain 1 mana gem and create a Holy Oil in hand.",
             GS(gem(), create(E + "holy_oil"))),
        3: S("Holy Oil III", "Game Start: Count 3 toward my level-up. Round Start: Grant the costliest unit in your hand +1|+1.",
             GS(ctr("anoints", 3)), RS(hand("costliest_hand_unit", 1, 1))),
        4: S("Blessed Hands", "Every ally you summon Anoints: the costliest unit in your hand gets +1|+1.",
             A("ally_summoned", hand("costliest_hand_unit", 1, 1), ctr("anoints", 1), cond=[is_other(), not_(has_kw(E + "anoint"))])),
        5: S("Sanctuary", "When you summon an ally that costs 5 or more, grant it Barrier.",
             A("ally_summoned", kw("event_unit", "barrier"), cond=cmp(EC, ">=", 5))),
        6: S("Grand Anointing", "When you summon a unit that costs 6 or more, grant it Overwhelm and your other allies +2|+2.",
             A("ally_summoned", kw("event_unit", "overwhelm"), buff("other_allies", 2, 2), cond=cmp(EC, ">=", 6))),
    }),
    Champ(E + "champ_aldwin", ("Aegis Crest", 0, 2, ["tough"]), short="Aldwin", sub="knight", stars={
        1: S("Shieldwall", "Game Start: Count 1 toward my level-up. Round Start: Grant your strongest other ally Barrier.",
             GS(ctr("barriers_broken", 1)), RS(kw("strongest_other_ally", "barrier"))),
        2: S("Knight's Challenge", "Game Start: Gain 1 mana gem. Your champions have Challenger.",
             GS(gem()), champs_get("challenger")),
        3: S("Shieldwall III", "Game Start: Count 2 toward my level-up. Round Start: Grant your strongest other ally Barrier and +1|+0 this round.",
             GS(ctr("barriers_broken", 2)), RS(kw("strongest_other_ally", "barrier"), temp("strongest_other_ally", 1, 0))),
        4: S("Pass the Shield", "When an ally's Barrier breaks, grant your weakest ally Barrier.",
             A("ally_barrier_breaks", kw("weakest_ally", "barrier"))),
        5: S("Order of the Aegis", "Your Knight allies have Aegis.",
             subs_get("knight", E + "aegis")),
        6: S("Wall of Light", "When an ally's Barrier breaks, deal 1 to all enemies and the enemy Nexus.",
             A("ally_barrier_breaks", dmg("all_enemies", 1), dmg("enemy_nexus", 1))),
    }),
    Champ(E + "champ_mirabel", ("Pilgrim's Staff", 1, 1, ["lifesteal"]), short="Mirabel", sub="pilgrim", stars={
        1: S("Empty Satchel", "Game Start: Count 1 toward my level-up. When you play your last card in hand, grant your allies +1|+0 this round.",
             GS(ctr("vows_kept", 1)), A("card_played", temp("all_allies", 1, 0), cond=LAST_CARD)),
        2: S("Swift Pilgrim", "Game Start: Gain 1 mana gem. Your champions have Quick Attack.",
             GS(gem()), champs_get("quick_attack")),
        3: S("Empty Satchel III", "Game Start: Count 2 toward my level-up. When you play your last card in hand, grant your allies +1|+1 this round.",
             GS(ctr("vows_kept", 2)), A("card_played", temp("all_allies", 1, 1), cond=LAST_CARD)),
        4: S("Pilgrim's Path", "Every ally you summon takes the Vow.",
             all_get(E + "vow")),
        5: S("Road Companions", "Your Pilgrim allies have Quick Attack.",
             subs_get("pilgrim", "quick_attack")),
        6: S("Nothing Held Back", "When you play your last card in hand, Rally and grant your allies +1|+0 this round.",
             A("card_played", op("rally"), temp("all_allies", 1, 0), cond=LAST_CARD)),
    }),
    Champ(E + "champ_seraphine", ("Seraph Feather", 1, 1, ["elusive"]), sub="celestial", stars={
        1: S("Morning Light", "Game Start: Store 2 Radiance. Round Start: Heal your Nexus 1.",
             GS(ctr("nexus_overhealed", 2)), RS(heal("own_nexus", 1))),
        2: S("Veil of Grace", "Game Start: Gain 1 mana gem. Your champions have SpellShield.",
             GS(gem()), champs_get("spellshield")),
        3: S("Morning Light III", "Game Start: Store 3 Radiance. Round Start: Heal your Nexus 2.",
             GS(ctr("nexus_overhealed", 3)), RS(heal("own_nexus", 2))),
        4: S("Overflowing Grace", "When you heal your Nexus past full, deal 1 to the enemy Nexus.",
             A("nexus_overheals", dmg("enemy_nexus", 1))),
        5: S("Host of Heaven", "Your Celestial allies have Lifesteal.",
             subs_get("celestial", "lifesteal")),
        6: S("Sunburst", "Round Start: If your Nexus is at full health, grant your allies +1|+1 and deal 2 to all enemies.",
             RS(buff("all_allies", 1, 1), dmg("all_enemies", 2), cond=FULL)),
    }),
    Champ(E + "champ_halvard", ("Battle Standard", 1, 1, ["quick_attack"]), sub="templar", stars={
        1: S("Last Stand", "Game Start: Count 1 toward my level-up. Round Start: If your Nexus is at half health or less, grant your allies +1|+0 this round.",
             GS(ctr("valor", 1)), RS(temp("all_allies", 1, 0), cond=HALF)),
        2: S("Battle Fury", "Game Start: Gain 1 mana gem. Your champions have Fury.",
             GS(gem()), champs_get("fury")),
        3: S("Last Stand III", "Game Start: Count 2 toward my level-up. Round Start: If your Nexus is at half health or less, grant your allies +1|+1 this round.",
             GS(ctr("valor", 2)), RS(temp("all_allies", 1, 1), cond=HALF)),
        4: S("Valiant Charge", "Every ally you summon has Valor.",
             all_get(E + "valor")),
        5: S("Blood of Heroes", "When an ally with Valor attacks, grant it Lifesteal this round.",
             A("ally_attacks", tkw("event_unit", "lifesteal"), cond=has_kw(E + "valor"))),
        6: S("Never Yield", "Round Start: If your Nexus is at half health or less, Rally and heal it 3.",
             RS(op("rally"), heal("own_nexus", 3), cond=HALF)),
    }),
    # ================================================================ The Final Revelation
    Champ(R + "champ_rev_eternus", ("Seal of Ending", 1, 1, ["lifesteal"]), short="Eternus", sub="herald", stars={
        1: S("Revelation Dawns", "Game Start: Awakening 6. Round Start: Awakening 2.",
             GS(awaken(6)), RS(awaken(2))),
        2: S("Ancient Prayer", "Game Start: Gain 1 mana gem and create an Ancient Prayer in hand.",
             GS(gem(), create(R + "rev_prayer"))),
        3: S("Revelation Dawns III", "Game Start: Awakening 12. Round Start: Awakening 4.",
             GS(awaken(12)), RS(awaken(4))),
        4: S("The Faithful Fall", "When an ally dies, Awakening 2.",
             A("ally_dies", awaken(2))),
        5: S("Heralds of the End", "When you summon a Herald ally, Awakening 2.",
             A("ally_summoned", awaken(2), cond=card_sub("herald"))),
        6: S("The Hour Approaches", "Round Start: Awakening equal to the round number.",
             RS(awaken({"round": True}))),
    }),
    Champ(R + "champ_ilyth", ("Void Cradle", 1, 2, ["regeneration"]), sub="voidborn", stars={
        1: S("Quickening", "Game Start: Count 2 toward my level-up. Round Start: Grant the newest card in your hand +1|+1.",
             GS(ctr("gestated", 2)), RS(hand("newest_hand_card", 1, 1))),
        2: S("Star-Seed", "Game Start: Gain 1 mana gem and create a Star-Seed in hand.",
             GS(gem(), create(R + "star_seed"))),
        3: S("Quickening III", "Game Start: Count 4 toward my level-up. Round Start: Grant the newest card in your hand +2|+2.",
             GS(ctr("gestated", 4)), RS(hand("newest_hand_card", 2, 2))),
        4: S("Brood Mother", "When you summon an ally with Gestate, grant the units in your hand +1|+0.",
             A("ally_summoned", hand("hand_units", 1, 0), cond=has_kw(R + "gestate"))),
        5: S("Void Spawn", "When you summon a Voidborn ally, grant it Overwhelm.",
             A("ally_summoned", kw("event_unit", "overwhelm"), cond=card_sub("voidborn"))),
        6: S("Everything Grows", "Round Start: Grant the units in your hand +1|+1. When you summon an ally with 8 or more Power, deal 2 to all enemies.",
             RS(hand("hand_units", 1, 1)),
             A("ally_summoned", dmg("all_enemies", 2), cond=cmp({"stat": "power", "of": "event_unit"}, ">=", 8))),
    }),
    Champ(R + "champ_azrakel", ("Ashen Diadem", 1, 1, ["fearsome"]), sub="herald", stars={
        1: S("Ashen Gaze", "Game Start: Count 1 toward my level-up. Round Start: The weakest enemy follower gets -1|-0.",
             GS(ctr("petrified", 1)), RS(buff("weakest_enemy_follower", -1, 0), cond=ENEMY_UP)),
        2: S("Grave Dust", "Game Start: Gain 1 mana gem. When an enemy dies, heal your Nexus 1.",
             GS(gem()), A("enemy_dies", heal("own_nexus", 1))),
        3: S("Ashen Gaze III", "Game Start: Count 2 toward my level-up. Round Start: The weakest enemy follower gets -1|-1.",
             GS(ctr("petrified", 2)), RS(buff("weakest_enemy_follower", -1, -1), cond=ENEMY_UP)),
        4: S("Gorgon's Court", "When you summon a Herald ally, Petrify the weakest enemy follower.",
             A("ally_summoned", *petrify("weakest_enemy_follower"), cond=[card_sub("herald"), is_other(), ENEMY_UP])),
        5: S("Stone Heralds", "When you summon a Herald ally, grant it Tough.",
             A("ally_summoned", kw("event_unit", "tough"), cond=card_sub("herald"))),
        6: S("Age of Stone", "Round Start: Petrify the strongest enemy follower.",
             RS(*petrify("strongest_enemy_follower"), cond=ENEMY_UP)),
    }),
    Champ(R + "champ_vaeth", ("Sundial Pendant", 0, 2, ["tough"]), sub="herald", stars={
        1: S("Hourglass", "Round Start: On even rounds, grant your strongest ally +1|+1.",
             RS(buff("strongest_ally", 1, 1), cond=EVEN)),
        2: S("Hourwatch", "Game Start: Gain 1 mana gem and summon an Hourwatch Sentinel.",
             GS(gem(), summon(R + "hourwatch_sentinel"))),
        3: S("Hourglass III", "Round Start: Grant your strongest ally +1|+1. On even rounds, grant all your allies +1|+1 instead.",
             RS(buff("strongest_ally", 1, 1), cond=ODD), RS(buff("all_allies", 1, 1), cond=EVEN)),
        4: S("Time Is Short", "Doom ticks every round: Round Start: On odd rounds, your allies with Doom get +1|+0.",
             RS(buff("all_allies", 1, 0, with_keyword=R + "doom"), cond=ODD)),
        5: S("Heralds of Doom", "When you summon a Herald ally, grant it Doom.",
             A("ally_summoned", kw("event_unit", R + "doom"), cond=[card_sub("herald"), not_(has_kw(R + "doom"))])),
        6: S("The End Is Here", "Round Start: Deal damage equal to half the round number to the enemy Nexus.",
             RS(dmg("enemy_nexus", {"div": [{"round": True}, 2]}))),
    }),
    Champ(R + "champ_thessilune", ("Mirror Veil", 1, 1, ["spellshield"]), sub="voidborn", stars={
        1: S("Turn the Sky", "Game Start: Count 1 toward my level-up. When you swap an ally's Power and Health, grant it +1|+1.",
             GS(ctr("inverts", 1)), A("you_invert", buff("event_unit", 1, 1), cond=ALLY)),
        2: S("Sky Turner", "Game Start: Gain 1 mana gem and create a Turn the Sky in hand.",
             GS(gem(), create(R + "turn_the_sky"))),
        3: S("Turn the Sky III", "Game Start: Count 2 toward my level-up. When you swap an ally's Power and Health, grant it +1|+2.",
             GS(ctr("inverts", 2)), A("you_invert", buff("event_unit", 1, 2), cond=ALLY)),
        4: S("Overturned", "When you swap an enemy's Power and Health, Stun it.",
             A("you_invert", stun("event_unit"), cond=not_(ALLY))),
        5: S("Mirror Court", "Your Voidborn allies have Invert.",
             subs_get("voidborn", R + "invert")),
        6: S("World Turned Over", "Round Start: Swap the Power and Health of every enemy and deal 1 to each.",
             RS(op("swap_stats", target="all_enemies"), dmg("all_enemies", 1))),
    }),
    Champ(R + "champ_morvath", ("Still Heart", 1, 2, ["tough"]), sub="voidborn", stars={
        1: S("Stillness", "Game Start: Count 2 toward my level-up. Round Start: Grant your weakest ally Endure.",
             GS(ctr("entropy", 2)), RS(kw("weakest_ally", R + "endure"))),
        2: S("Stillness Warden", "Game Start: Gain 1 mana gem and summon a Stillness Warden.",
             GS(gem(), summon(R + "stillness_warden"))),
        3: S("Stillness III", "Game Start: Count 4 toward my level-up. Round Start: Grant your weakest and your strongest ally Endure.",
             GS(ctr("entropy", 4)), RS(kw("weakest_ally", R + "endure"), kw("strongest_ally", R + "endure"))),
        4: S("Heat Death", "Round End: Every enemy without Endure gets -1|-0 more.",
             RE(buff("all_enemies", -1, 0, without_keyword=R + "endure"))),
        5: S("Void Patience", "Your Voidborn allies have Endure.",
             subs_get("voidborn", R + "endure")),
        6: S("Final Stillness", "Round End: Every enemy without Endure gets -1|-1 again. Deal 1 to the enemy Nexus for each enemy.",
             RE(buff("all_enemies", -1, -1, without_keyword=R + "endure"), dmg("enemy_nexus", N("enemies")))),
    }),
]
