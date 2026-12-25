"""Base game big units: two for each of the 40 base champions, the rest rebuilt as regional archetype engines."""
from big_signature.common import (S, Sig, ab, op, cmp, cond, perm, temp, grant, dmg, heal, drain, draw, summon,
                                  create, count_sub, ctr, has, count, counter, alone, subtype)

B = "base:"


def c(key, champ, text, abilities, **kw):
    return Sig(B + key, (B + "champ_" + champ) if champ else None, text, abilities, **kw)


DESIGNS = [
    # ------------------------------------------------------------------------------------------ Crimson Reach
    # Veyra: allies that survive damage.
    c("crimson_tidecaller", "veyra", "Round Start: Deal 1 to your other allies, then grant them +1|+1.",
      [ab("round_start", [dmg("other_allies", 1), perm("other_allies", 1, 1)])]),
    c("crimson_empress", "veyra", "When summoned: Deal 2 to all allies. When an ally survives damage, grant it +2|+1.",
      [ab(S, [dmg("all_allies", 2)]), ab("ally_survives_damage", [perm("event_unit", 2, 1)])]),
    # Grask: Rage from surviving damage and dying allies.
    c("crimson_sentinel", "grask", "When I survive damage or an ally dies, add 1 Rage and I get +1|+1.",
      [ab("on_survive_damage", [ctr("rage", 1), perm("self", 1, 1)]),
       ab("ally_dies", [ctr("rage", 1), perm("self", 1, 1)])]),
    c("bloodrite_berserker", "grask", "When summoned: Deal 2 to me and add 2 Rage. Your champions get Fury.",
      [ab(S, [dmg("self", 2), ctr("rage", 2), grant("ally_champions", "fury")])], kw=["lifesteal", "fury"]),
    # Aldous: Toll paid from your own Nexus, Gloom.
    c("bloodbound_warlord", "aldous", "When summoned: Pay 3 from your Nexus, add 3 Toll. Grant allies Gloom.",
      [ab(S, [ctr("toll", {"min": [3, {"sub": [{"nexus": "own"}, 1]}]}),
              dmg("own_nexus", {"min": [3, {"sub": [{"nexus": "own"}, 1]}]}),
              grant("all_allies", "gloom")])], kw=["lifesteal", "gloom"]),
    c("sanguine_high_priest", "aldous", "Round Start: Pay 1 from your Nexus, add 1 Toll. Your Gloom allies get +1|+1.",
      [ab("round_start", [ctr("toll", {"min": [1, {"sub": [{"nexus": "own"}, 1]}]}),
                          dmg("own_nexus", {"min": [1, {"sub": [{"nexus": "own"}, 1]}]}),
                          perm("all_allies", 1, 1, with_keyword="gloom")])]),
    # Kael: kills.
    c("champion_of_a_hundred_bouts", "kael", "When an ally kills a unit, it gets +2|+1 and your champions +1|+0.",
      [ab("ally_kills", [perm("event_unit", 2, 1), perm("ally_champions", 1, 0)])]),
    c("arena_behemoth", "kael", "Attack: Your champions get Challenger and +3|+0 this round.",
      [ab("on_attack", [grant("ally_champions", "challenger", "round"), temp("ally_champions", 3, 0)])]),
    # pool: gladiators and bloodsworn
    c("champion_of_the_sands", None, "When an allied Gladiator kills a unit, grant your Gladiators +1|+1.",
      [ab("ally_kills", [perm("all_allies", 1, 1, with_subtype="gladiator")], [{"type": "event_unit_subtype", "subtype": "gladiator"}])]),
    c("hemomancer_exalt", None, "Round End: Deal 1 to your Bloodsworn, then grant them +2|+1.",
      [ab("round_end", [dmg("all_allies", 1, with_subtype="bloodsworn"),
                        perm("all_allies", 2, 1, with_subtype="bloodsworn")])]),

    # ------------------------------------------------------------------------------------------ Saltspire
    # Anselm: Turning Tide recalls, Returns.
    c("tidecaller_matriarch", "anselm", "When summoned: Create 2 Turning Tides. They cost 0.",
      [ab(S, [create(B + "turning_tide", 2, improve_cost=1)])]),
    c("tidewall_leviathan", "anselm", "When you summon another ally, add 1 Return and grant it +2|+2.",
      [ab("ally_summoned", [ctr("returns", 1), perm("event_unit", 2, 2)], [cond("event_is_other")])]),
    # Corra: a full hand, Hoard.
    c("harpoon_whaler", "corra", "Round Start: I get +1|+1 per card in your hand this round. Nexus Strike: Draw 2.",
      [ab("round_start", [temp("self", count("hand"), count("hand"))]), ab("on_nexus_strike", [draw(2)])]),
    c("caravan_master", "corra", "When summoned: Draw 3 and add 1 Hoard. Your units in hand get +1|+1.",
      [ab(S, [draw(3), ctr("hoard", 1), op("buff_hand", cards="hand_units", power=1, health=1)])]),
    # Hesper: Charge.
    c("maelstrom_serpent", "hesper", "Round Start: Add 2 Charge. Round End: Deal 1 to all enemies per 4 Charge.",
      [ab("round_start", [ctr("charge", 2)]),
       ab("round_end", [dmg("all_enemies", {"div": [counter("charge"), 4]})], [has("charge", 4)])]),
    c("archmage_of_the_tower", "hesper", "When you cast a spell, add 1 Charge and deal 1 to the strongest enemy.",
      [ab("spell_cast", [ctr("charge", 1), dmg("strongest_enemy", 1)])], stats=(6, 8)),
    # Nerra: Nexus strikes.
    c("powder_keg_captain", "nerra", "When an ally strikes the enemy Nexus, deal 1 to it and grant that ally +1|+0.",
      [ab("ally_strikes_nexus", [dmg("enemy_nexus", 1), perm("event_unit", 1, 0)])], kw=["impact"]),
    c("broadside_galleon_crew", "nerra", "Attack: Grant your other attackers Elusive and Impact this round.",
      [ab("on_attack", [grant("attacking_allies", "elusive", "round"), grant("attacking_allies", "impact", "round")])],
      kw=["scout"]),
    # Oswin: Toss, Deep.
    c("lord_of_tides", "oswin", "When summoned: Toss 4. Summon an Abyss Lurker per 4 cards Tossed (max 3).",
      [ab(S, [op("toss", amount=4),
              op("repeat", times={"min": [3, {"div": [counter("cards_tossed"), 4]}]},
                 effects=[summon(B + "abyss_lurker")])])], kw=["deep"]),
    # pool: deepkin
    c("trench_behemoth", None, "When summoned: Toss 3. Your Deep allies get +2|+2.",
      [ab(S, [op("toss", amount=3), perm("all_allies", 2, 2, with_keyword="deep")])]),

    # ------------------------------------------------------------------------------------------ Thornwild
    # Brisa: spells on allies, Bond.
    c("shield_maiden_host", "brisa", "When you cast a spell on an ally, grant it +2|+2 and add 1 Bond.",
      [ab("spell_cast", [perm("event_unit", 2, 2), ctr("bond", 1)], [cond("event_unit_is_ally")])]),
    c("bramble_warden", "brisa", "When an ally blocks, grant it Barrier this round and heal your Nexus 2.",
      [ab("ally_blocks", [grant("event_unit", "barrier", "round"), heal("own_nexus", 2)])]),
    # Hollis: landmarks, Cornerstones.
    c("lighthouse_colossus", "hollis", "When summoned: Create 2 Waymarker Stones. Round End: 2 to the enemy Nexus per landmark.",
      [ab(S, [create(B + "waymarker_stone", 2)]),
       ab("round_end", [dmg("enemy_nexus", {"mul": [2, count("landmarks")]})],
          [cmp(count("landmarks"), ">=", 1)])]),
    c("elder_thornroot", "hollis", "When you play a landmark, add 1 Cornerstone and grant all allies +1|+1.",
      [ab("card_played", [ctr("cornerstones", 1), perm("all_allies", 1, 1)],
          [cond("event_card_type", card_type="landmark")])]),
    # Maren: heals, Mended.
    c("plague_doctor_elder", "maren", "When you heal, deal 1 to the strongest enemy. Round End: Heal all allies 2.",
      [ab("you_heal", [dmg("strongest_enemy", 1)]), ab("round_end", [heal("all_allies", 2)])]),
    c("sky_whale", "maren", "Round Start: Heal your Nexus 3 and add 2 Mended.",
      [ab("round_start", [heal("own_nexus", 3), ctr("mended", 2)])]),
    # Oren: masks.
    c("great_bear_of_the_wild", "oren", "Attack: Add 1 Mask worn. Your champions get +2|+2 this round.",
      [ab("on_attack", [ctr("masks_worn", 1), temp("ally_champions", 2, 2)])]),
    c("wildwood_huntmaster", "oren", "When summoned: Deal 3 to the strongest enemy. Grant your champions Impact.",
      [ab(S, [dmg("strongest_enemy", 3), grant("ally_champions", "impact")])], kw=["scout"]),
    # Tibbet: Thistlings.
    c("hermit_druid", "tibbet", "When summoned: Summon 3 Thistlings, add 3 called. Your Thistlings get +1|+1.",
      [ab(S, [summon(B + "thistling", 3), ctr("thistlings_called", 3),
              perm("all_allies", 1, 1, with_subtype="thistling")])]),
    c("war_mammoth_rider", "tibbet", "Attack: Summon a Thistling, add 1 Thistling called. Thistlings get +2|+1 this round.",
      [ab("on_attack", [summon(B + "thistling"), ctr("thistlings_called", 1),
                        temp("all_allies", 2, 1, with_subtype="thistling")])]),

    # ------------------------------------------------------------------------------------------ Hollowfen
    # Corvin: deaths on both sides, Bone Wisps.
    c("grave_tide_reaper", "corvin", "When an enemy dies, summon a Bone Wisp. When an ally dies, I get +1|+1.",
      [ab("enemy_dies", [summon(B + "bone_wisp")]), ab("ally_dies", [perm("self", 1, 1)])]),
    c("mire_lich", "corvin", "When summoned: Revive your 2 most recently dead allies and summon a Bone Wisp.",
      [ab(S, [op("revive", count=2), summon(B + "bone_wisp")])]),
    # Gorm: Morsels.
    c("swamp_hydra", "gorm", "Round Start: Summon 2 Morsels. When I kill a unit, add 1 Morsel eaten.",
      [ab("round_start", [summon(B + "morsel", 2)]), ab("on_kill", [ctr("morsels_eaten", 1)])], kw=["regeneration"]),
    c("bog_troll_elder", "gorm", "Round End: Add 1 Morsel eaten and I get +1|+1 per Morsel you have.",
      [ab("round_end", [ctr("morsels_eaten", count_sub("morsel")),
                        perm("self", count_sub("morsel"), count_sub("morsel"))])], kw=["regeneration"]),
    # Mordaunt: Stun, Fearsome, Dread.
    c("hollow_choir", "mordaunt", "Round Start: Stun the strongest enemy and add 1 Dread. Your allies get Fearsome.",
      [ab("round_start", [op("stun", target="strongest_enemy"), ctr("dread", 1), grant("all_allies", "fearsome", "round")])],
      kw=["elusive", "fearsome"]),
    c("plague_toll_ringer", "mordaunt", "When a Fearsome ally strikes the enemy Nexus, deal 2 to it and add 1 Dread.",
      [ab("ally_strikes_nexus", [dmg("enemy_nexus", 2), ctr("dread", 1)],
          [cond("event_unit_has_keyword", keyword="fearsome")])], kw=["fearsome"]),
    # Rosalind: units played, Harmony.
    c("lantern_revenant", "rosalind", "When you play a unit, add 1 Harmony and grant it +1|+1.",
      [ab("card_played", [ctr("harmony", 1), perm("event_unit", 1, 1)], [cond("event_card_type", card_type="unit")])],
      stats=(6, 6)),
    c("coven_mother", "rosalind", "When you cast a spell, deal 1 to all enemies and add 1 Harmony.",
      [ab("spell_cast", [dmg("all_enemies", 1), ctr("harmony", 1)])], stats=(6, 7)),
    # Vel'Zhar: Corrupted enemies, Corruption.
    c("bogwitch_crone", "velzhar", "When summoned: Corrupt all enemies. A Corrupted enemy dies: Draw 1 (twice a round).",
      [ab(S, [grant("all_enemies", "corrupted")]),
       ab("enemy_dies", [draw(1)], [cond("event_unit_has_keyword", keyword="corrupted")], per_round=2)]),
    c("hag_of_the_drowned_wood", "velzhar", "When summoned: Corrupt the strongest enemy. A Corrupted enemy dies: 2 to their Nexus.",
      [ab(S, [grant("strongest_enemy", "corrupted")]),
       ab("enemy_dies", [dmg("enemy_nexus", 2)],
          [cond("event_unit_has_keyword", keyword="corrupted")])], stats=(5, 6)),

    # ------------------------------------------------------------------------------------------ Frostmere
    # Garrow: alone.
    # (Garrow fights alone: his big units leave the board again on their own.)
    c("glacial_warlord", "garrow", "When summoned: Add 2 Vigil. Grant your champions +2|+2 and Barrier this round.",
      [ab(S, [ctr("vigil", 2), perm("ally_champions", 2, 2), grant("ally_champions", "barrier", "round")])],
      kw=["ephemeral", "overwhelm"]),
    c("tundra_yeti_brute", "garrow", "Last Breath: Add 2 Vigil. Your champions get +3|+3 and deal 2 to all enemies.",
      [ab("on_death", [ctr("vigil", 2), perm("ally_champions", 3, 3), dmg("all_enemies", 2)])],
      kw=["last_breath"]),
    # Old Kettu: mana gems, units costing 6+.
    c("avalanche_giant", "kettu", "When summoned: Gain 1 mana gem. Your costliest unit in hand costs 2 less.",
      [ab(S, [op("gain_gem", amount=1), op("reduce_cost", cards="costliest_hand_unit", amount=2)])], kw=["overwhelm"]),
    c("frost_giant_chieftain", "kettu", "When you play a unit costing 6+, add 1 Quake and Frostbite all enemies.",
      [ab("card_played", [ctr("quakes", 1), op("frostbite", target="all_enemies")],
          [cond("event_card_type", card_type="unit"), cmp({"event_cost": True}, ">=", 6)])]),
    # Rhoswen: blocks and surviving.
    c("icebound_leviathan", "rhoswen", "When an ally blocks, add 1 Block and grant it +1|+2.",
      [ab("ally_blocks", [ctr("blocks", 1), perm("event_unit", 1, 2)])], kw=["tough"]),
    c("rime_saga_singer", "rhoswen", "When summoned: Grant your champions Deathless. Your allies get +0|+3.",
      [ab(S, [grant("ally_champions", "deathless"), perm("all_allies", 0, 3)])]),
    # Ysolde: Frostbite and countdowns.
    c("rimewitch_matron", "ysolde", "Round Start: Advance your landmarks 1. Frostbite the strongest enemy.",
      [ab("round_start", [op("advance_countdown", target="all_ally_landmarks", amount=1),
                          op("frostbite", target="strongest_enemy")])]),
    c("avalanche_caller", "ysolde", "When summoned: Create 2 Frost Obelisks. Countdown ends: 2 to Frostbitten enemies.",
      [ab(S, [create(B + "frost_obelisk", 2)]),
       ab("ally_countdown_completes", [dmg("frostbitten_enemies", 2)])]),
    # pool: frost
    c("hoarfrost_wyrm", None, "When you Frostbite an enemy, deal 1 to the enemy Nexus.",
      [ab("enemy_frostbitten", [dmg("enemy_nexus", 1)])], kw=["elusive"]),

    # ------------------------------------------------------------------------------------------ Gearhaven
    # Idris: the enemy deck.
    c("dirigible_bomber", "idris", "Round Start: The enemy discards their top 2 deck cards. Add 2 Pages unwritten.",
      [ab("round_start", [op("mill", side="enemy", amount=2), ctr("pages_unwritten", 2)])], kw=["elusive"]),
    c("crossroads_oracle", "idris", "When summoned: The enemy discards their top 4 deck cards. Add 4 Pages unwritten.",
      [ab(S, [op("mill", side="enemy", amount=4), ctr("pages_unwritten", 4)])]),
    # Liesl: cards created.
    c("vermin_swarm_engine", "liesl", "When you create a card, I get +1|+1. Round Start: Conjure a unit costing 4 or less.",
      [ab("card_created", [perm("self", 1, 1)]), ab("round_start", [op("conjure", card_type="unit", max_cost=4)])],
      kw=["augment"]),
    c("tinkerers_guildmaster", "liesl", "When summoned: Create 3 Loose Threads. Cards you create cost 1 less.",
      [ab(S, [create(B + "loose_thread", 3)]), ab("card_created", [op("reduce_cost", cards="newest_hand_card", amount=1)])]),
    # Skarn: discards.
    c("steam_titan_prototype", "skarn", "When you discard a card, I get +2|+1 and deal 1 to the enemy Nexus.",
      [ab("card_discarded", [perm("self", 2, 1), dmg("enemy_nexus", 1)])], kw=["overwhelm"]),
    c("piston_breaker", "skarn", "When summoned: Discard 2, then draw 3. Create 2 Sparks.",
      [ab(S, [op("discard", amount=2, pick="cheapest"), draw(3), create(B + "spark", 2)])]),
    # Specimen V: Construct deaths, Assimilated.
    c("clockwork_regulator", "specimen_v", "Round Start: Summon 2 Lab Drones. When an allied Construct dies, add 1 Assimilated.",
      [ab("round_start", [summon(B + "lab_drone", 2)]),
       ab("ally_dies", [ctr("assimilated", 1)], [subtype("construct")])]),
    c("gyro_dreadnought", "specimen_v", "When an allied Construct dies, your champions get +2|+2 and deal 1 to the enemy Nexus.",
      [ab("ally_dies", [perm("ally_champions", 2, 2), dmg("enemy_nexus", 1)], [subtype("construct")])],
      kw=["elusive"]),
    # Tamsin: spells, Ticking Shards.
    c("tesla_colossus", "tamsin", "When you cast a spell, create a Ticking Shard and deal 1 to the enemy Nexus.",
      [ab("spell_cast", [create(B + "ticking_shard"), dmg("enemy_nexus", 1)])], stats=(7, 9)),
    c("arc_furnace_engine", "tamsin", "When summoned: Plant 2 Ticking Shards and advance your landmarks 1.",
      [ab(S, [summon(B + "ticking_shard", 2), op("advance_countdown", target="all_ally_landmarks", amount=1)])]),

    # ------------------------------------------------------------------------------------------ Cinderholt
    # Hessa: Forge.
    c("anvil_of_the_deep", "hessa", "Round Start: Forge your equipped allies 1 and add 1 Forge. When you Forge, I get +1|+1.",
      [ab("round_start", [op("forge", target="all_equipped_allies", amount=1), ctr("forges", 1)]),
       ab("ally_forged", [perm("self", 1, 1)])], kw=["tough"]),
    c("forge_lord", "hessa", "When summoned: Forge your strongest ally 3. Grant your equipped allies Overwhelm.",
      [ab(S, [op("forge", target="strongest_ally", amount=3), grant("all_equipped_allies", "overwhelm")])]),
    # Orla: equipping allies.
    c("forgemaster_titan", "orla", "When summoned: Create 2 Iron Edges. When you equip an ally, it gets +1|+1 and Tough.",
      [ab(S, [create(B + "iron_edge", 2)]), ab("ally_equipped", [perm("event_unit", 1, 1), grant("event_unit", "tough")])]),
    c("forge_titan", "orla", "Round Start: Grant your equipped allies +2|+1. They get Quick Attack this round.",
      [ab("round_start", [perm("all_equipped_allies", 2, 1),
                          grant("all_equipped_allies", "quick_attack", "round")])]),
    # Sefa: revivals.
    c("volcano_heart", "sefa", "Round End: Revive your 2 most recently dead allies and add 1 Rekindled.",
      [ab("round_end", [op("revive", count=2), ctr("rekindled", 1)], [cmp(count("dead_allies"), ">=", 1)])]),
    c("cinder_elemental_storm", "sefa", "Allies you summon get +1|+1. Round Start: Your strongest other ally gets Deathless.",
      [ab("ally_summoned", [perm("event_unit", 1, 1)], [cond("event_is_other")]),
       ab("round_start", [grant("strongest_other_ally", "deathless")])]),
    # Vesna: discards burn.
    c("emberheart_wyrm", "vesna", "When you discard a card, deal 2 to the weakest enemy and 1 to the enemy Nexus.",
      [ab("card_discarded", [dmg("weakest_enemy", 2), dmg("enemy_nexus", 1)])], kw=["overwhelm"]),
    c("ashwing_drake", "vesna", "When summoned: Discard your 2 cheapest cards, then draw 3.",
      [ab(S, [op("discard", amount=2, pick="cheapest"), draw(3)])], kw=["elusive"]),
    # pool: drakes
    c("ember_drake_matriarch", None, "Attack: Deal 1 to all enemies per allied Drake.",
      [ab("on_attack", [dmg("all_enemies", count_sub("drake"))])]),

    # ------------------------------------------------------------------------------------------ Starweald
    # Caius: spell copies, Refractions.
    c("astral_archmage", "caius", "When you cast a spell, create a Glint Dart and add 1 Refraction.",
      [ab("spell_cast", [create(B + "glint_dart"), ctr("refractions", 1)])], stats=(6, 8)),
    c("grand_astrologer", "caius", "When summoned: Add 2 Refractions. Create Fleeting copies of 2 spells you cast, 1 cheaper.",
      [ab(S, [ctr("refractions", 2), op("reprise", count=2, amount=1)])], stats=(6, 7)),
    # Ilse: the first card each round.
    c("starweaver_sentinel", "ilse", "When you play your first card each round, allies get +1|+1 and add 1 Dawn.",
      [ab("card_played", [perm("all_allies", 1, 1), ctr("dawns", 1)],
          [cmp(counter("cards_played_round"), "==", 1)])], kw=["barrier"]),
    c("eclipse_seer", "ilse", "When you play your first card each round, draw 1 and your costliest card costs 2 less.",
      [ab("card_played", [draw(1), op("reduce_cost", cards="costliest_hand_card", amount=2)],
          [cmp(counter("cards_played_round"), "==", 1)])]),
    # Kaito: Ascension.
    c("comet_monk", "kaito", "Strike: Add 1 Ascension and your champions get +1|+1.",
      [ab("on_strike", [ctr("ascension", 1), perm("ally_champions", 1, 1)])], kw=["quick_attack"]),
    c("moonwell_leviathan", "kaito", "Round Start: Add 1 Ascension. Heal your champions 4.",
      [ab("round_start", [ctr("ascension", 1), heal("ally_champions", 4)])], kw=["elusive"]),
    # Lio: spells cast, Sparks.
    c("silverleaf_monk", "lio", "When you cast a spell, I get +1|+1 and your champions get +1|+0.",
      [ab("spell_cast", [perm("self", 1, 1), perm("ally_champions", 1, 0)])], kw=["quick_attack"]),
    c("orbit_wyrm", "lio", "When summoned: Create 3 Sparks. Your spells cost 1 less this round.",
      [ab(S, [create(B + "spark", 3), op("reduce_cost", cards="hand_spells", amount=1)])], kw=["elusive"]),
    # Mirela: Foresee.
    c("nebula_dragon", "mirela", "When summoned and Round Start: Foresee 2. When you Foresee, deal 1 to all enemies.",
      [ab(S, [op("foresee", amount=2)]), ab("round_start", [op("foresee", amount=2)]),
       ab("foreseen", [dmg("all_enemies", 1)])], kw=["elusive"]),
    c("orbit_keeper", "mirela", "When you Foresee, add 1 Foresee and Stun the strongest enemy.",
      [ab("foreseen", [ctr("foresees", 1), op("stun", target="strongest_enemy")])], stats=(7, 8)),
    # pool: celestials
    c("eclipse_guardian", None, "Round Start: Grant your Celestials +1|+1 and SpellShield this round.",
      [ab("round_start", [perm("all_allies", 1, 1, with_subtype="celestial"),
                          grant("all_allies", "spellshield", "round", with_subtype="celestial")])]),

    # ------------------------------------------------------------------------------------------ Iron Dominion
    # Sorvane: Legion Soldiers dying.
    c("siege_mortar_team", "sorvane", "Round Start: Summon 2 Legion Soldiers. An allied Soldier dies: 1 to the enemy Nexus.",
      [ab("round_start", [summon(B + "legion_soldier", 2)]),
       ab("ally_dies", [dmg("enemy_nexus", 1)], [subtype("soldier")])]),
    c("high_tribune", "sorvane", "When summoned: Summon 2 Legion Soldiers. An allied Soldier dies: Champions +1|+1.",
      [ab(S, [summon(B + "legion_soldier", 2)]), ab("ally_dies", [perm("ally_champions", 1, 1)], [subtype("soldier")])]),
    # Tova: Support, Command.
    c("war_council_strategist", "tova", "Support: Grant the supported ally +3|+2 and Overwhelm, add 1 Command.",
      [ab("on_support", [perm("event_unit", 3, 2), grant("event_unit", "overwhelm"), ctr("command", 1)])],
      kw=["support"]),
    c("iron_cavalry_charge", "tova", "Attack: Your other attackers get +2|+1 and Brash this round.",
      [ab("on_attack", [temp("attacking_allies", 2, 1), grant("attacking_allies", "brash", "round")])],
      kw=["overwhelm", "support"]),
    # Varek: Pride from attacks and kills.
    c("iron_lancer_captain", "varek", "Attack: Add 1 Pride. When I kill a unit, add 2 Pride and Rally (once a round).",
      [ab("on_attack", [ctr("pride", 1)]), ab("on_kill", [ctr("pride", 2)]), ab("on_kill", [op("rally")], per_round=1)]),
    c("grey_lancer_veteran", "varek", "When an ally kills a unit, add 1 Pride and your champions get +1|+1.",
      [ab("ally_kills", [ctr("pride", 1), perm("ally_champions", 1, 1)])], kw=["quick_attack", "scout"]),
    # pool: soldiers, knights, constructs
    c("shieldline_commander", None, "When an allied Soldier blocks, grant it +2|+2.",
      [ab("ally_blocks", [perm("event_unit", 2, 2)], [subtype("soldier")])]),
    c("ram_of_the_ninth", None, "Nexus Strike: Your Constructs get +2|+1.",
      [ab("on_nexus_strike", [perm("all_allies", 2, 1, with_subtype="construct")])]),
    c("bulwark_general", None, "When summoned: Grant your Soldiers and Knights Tough.",
      [ab(S, [grant("all_allies", "tough", with_subtype="soldier"), grant("all_allies", "tough", with_subtype="knight")])]),
    c("bombard_crew", None, "Round End: Deal 1 to the enemy Nexus per allied Soldier.",
      [ab("round_end", [dmg("enemy_nexus", count_sub("soldier"))])]),

    # ------------------------------------------------------------------------------------------ regionless pool
    c("silent_assassin_master", None, "When summoned: Kill the weakest enemy if it has 3 or less Power. Blades get Quick Attack.",
      [ab(S, [op("kill", target="weakest_enemy", max_power=3),
              grant("all_allies", "quick_attack", with_subtype="blade")])]),
    c("tournament_grand_champion", None, "Attack: Your Knights get +2|+0 and Challenger this round.",
      [ab("on_attack", [temp("all_allies", 2, 0, with_subtype="knight"),
                        grant("all_allies", "challenger", "round", with_subtype="knight")])]),
    c("gravewarden_giant", None, "When an allied Wraith dies, I get +2|+2.",
      [ab("ally_dies", [perm("self", 2, 2)], [subtype("wraith")])]),
    c("dragon_slayer_veteran", None, "When I kill a unit, your Hunters get +2|+1.",
      [ab("on_kill", [perm("all_allies", 2, 1, with_subtype="hunter")])]),
    c("wyvern_matriarch", None, "When summoned: Grant your Drakes Elusive and +1|+1.",
      [ab(S, [grant("all_allies", "elusive", with_subtype="drake"), perm("all_allies", 1, 1, with_subtype="drake")])]),
    c("highland_warchief", None, "When summoned: Grant your Gladiators and Beasts Overwhelm and +1|+0.",
      [ab(S, [grant("all_allies", "overwhelm", with_subtype="gladiator"), perm("all_allies", 1, 0, with_subtype="gladiator"),
              grant("all_allies", "overwhelm", with_subtype="beast"), perm("all_allies", 1, 0, with_subtype="beast")])]),
    c("siege_ogre", None, "Nexus Strike: Your Giants get +2|+2.",
      [ab("on_nexus_strike", [perm("all_allies", 2, 2, with_subtype="giant")])]),
    c("storm_eagle_lord", None, "When summoned: Your Beasts get Elusive this round and +1|+1.",
      [ab(S, [grant("all_allies", "elusive", "round", with_subtype="beast"), perm("all_allies", 1, 1, with_subtype="beast")])]),
    c("hydra_of_the_mire", None, "When I survive damage, grant your Beasts +1|+1.",
      [ab("on_survive_damage", [perm("all_allies", 1, 1, with_subtype="beast")])], kw=["regeneration"]),
]
