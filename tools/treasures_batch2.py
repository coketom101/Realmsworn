"""Treasures batch 2 (2026-12-07, Thomas: treasures collected like relics, more of them, in region/set and playstyle
categories, one carried per adventure, levels to 10).

Writes 140 new treasure cards (legendary `loot: true` cards that a boss offers after its fight and that live in the
profile's Treasure Vault for good):
  - 4 more for each of the 9 base regions (the 18 batch 1 treasures make 6 each), content/base/cards/treasures_batch2.json
  - 8 regionless ones, one per playstyle, in the same base file
  - 6 for each of the 10 Worlds Beyond sets, content/packs/beyond/cards/treasures_batch2.json
  - 6 for each of the 3 Astralab packs, content/packs/astra_*/cards/treasures_batch2.json
  - 6 for each of the own packs that came later (2026-12-10): The Hellbreak, The Forgotten One, The Void War,
    content/packs/<pack>/cards/treasures_batch2.json
and tags every treasure (old and new) with a `treasure_style` (TreasureLevels.STYLES: aggro, swarm, giants, spells,
control, defence, gear, schemes), which ties it to the champions' synergy buckets.

Picture subjects go to tools/art/themed_looks/treasures_<group>.json (make_art_list.py builds the prompts).
All designs are original. Change them here and re-run: the script rewrites its own files and edits boss_loot.json
in place by id (only the treasure_style field).

    python tools/treasures_batch2.py           # write
    python tools/treasures_batch2.py --check   # exit 1 if the files are not what the script writes
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import everywhere_pass  # noqa: E402  (Everywhere buffs stay converted: tools/everywhere_pass.py)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STYLES = ["aggro", "swarm", "giants", "spells", "control", "defence", "gear", "schemes"]

# ---------- effect helpers ----------

def dmg(t, a):
    return {"op": "damage", "target": t, "amount": a}

def heal(t, a):
    return {"op": "heal", "target": t, "amount": a}

def drain(t, a):
    return {"op": "drain", "target": t, "amount": a}

def buff(t, p, h, dur="permanent"):
    return {"op": "buff", "target": t, "power": p, "health": h, "duration": dur}

def kw(t, k, dur="permanent", **extra):
    e = {"op": "grant_keyword", "target": t, "keyword": k, "duration": dur}
    e.update(extra)
    return e

def draw(n):
    return {"op": "draw", "amount": n}

def summon(card, n=1):
    e = {"op": "summon", "card": card}
    if n != 1:
        e["count"] = n
    return e

def stacks(t, k, n):
    return {"op": "add_stacks", "target": t, "keyword": k, "amount": n}

def op(name, **params):
    e = {"op": name}
    e.update(params)
    return e

def A(trigger, *effects, conditions=None, per_round=None):
    a = {"trigger": trigger, "effects": list(effects)}
    if conditions:
        a["conditions"] = conditions
    if per_round:
        a["restriction"] = {"per_round": per_round}
    return a

# ---------- card makers ----------
# Every maker takes (slug, name, ...) and ends with style, motif, look (the picture subject).

def unit(slug, name, cost, p, h, keywords, abilities, text, style, motif, look, subtypes):
    return {"slug": slug, "name": name, "type": "unit", "cost": cost, "power": p, "health": h, "keywords": keywords,
            "abilities": abilities, "text": text, "style": style, "motif": motif, "look": look, "subtypes": subtypes}

def spell(slug, name, cost, speed, effects, text, style, motif, look, target=None):
    c = {"slug": slug, "name": name, "type": "spell", "cost": cost, "speed": speed, "effects": effects, "text": text,
         "style": style, "motif": motif, "look": look}
    if target:
        c["target"] = target
    return c

def gear(slug, name, cost, p, h, keywords, abilities, text, style, motif, look, subtypes=None):
    c = {"slug": slug, "name": name, "type": "equipment", "cost": cost, "power": p, "health": h, "keywords": keywords,
         "abilities": abilities, "text": text, "style": style, "motif": motif, "look": look}
    if subtypes:
        c["subtypes"] = subtypes      # Hellbreak Arms
    return c

def landmark(slug, name, cost, abilities, text, style, motif, look, countdown=None):
    c = {"slug": slug, "name": name, "type": "landmark", "cost": cost, "abilities": abilities, "text": text,
         "style": style, "motif": motif, "look": look}
    if countdown:
        c["countdown"] = countdown
    return c

# ---------- the 18 batch 1 treasures: their playstyles ----------
OLD_STYLES = {
    "base:loot_heartsblood_chalice": "gear", "base:loot_sanguine_reaver": "aggro",
    "base:loot_iron_crown_banner": "swarm", "base:loot_warlords_decree": "aggro",
    "base:loot_hoarfrost_tyrant": "control", "base:loot_still_sea_shard": "spells",
    "base:loot_perpetual_engine": "spells", "base:loot_colossus_core": "gear",
    "base:loot_ashborn_phoenix": "aggro", "base:loot_great_forge_heart": "gear",
    "base:loot_drowned_lantern": "schemes", "base:loot_marsh_sovereign": "control",
    "base:loot_leviathan_tooth": "gear", "base:loot_stormcallers_conch": "spells",
    "base:loot_last_star_chart": "spells", "base:loot_orrery_guardian": "spells",
    "base:loot_heartwood_seed": "giants", "base:loot_ancient_briarlord": "swarm",
}

# ---------- designs ----------
# (pack, region or None, hue, [cards])
GROUPS = []

GROUPS.append(("base", "Crimson Reach", 355, [
    unit("crimson_matron", "The Crimson Matron", 5, 4, 6, ["lifesteal"],
         [A("round_end", heal("all_allies", 2), heal("own_nexus", 2))],
         "Round End: Heal your allies 2 and your Nexus 2.", "defence", "claw",
         "a regal blood-priestess in flowing crimson robes and a thorned silver crown, raising a chalice that pours red light over kneeling warriors in a gothic arena chapel",
         ["bloodsworn"]),
    landmark("pact_of_the_red_moon", "Pact of the Red Moon", 3,
             [A("ally_dies", buff("strongest_ally", 2, 1), dmg("enemy_nexus", 1))],
             "When an ally dies, grant your strongest ally +2|+1 and deal 1 to the enemy Nexus.", "schemes", "moon",
             "wide environment painting of a blood-red full moon over a ruined arena altar carved with a pact sigil, candles and scattered red petals"),
    spell("blood_arena_gates", "Gates of the Blood Arena", 6, "slow",
          [summon("base:brute", 2), buff("all_allies", 1, 0, "round")],
          "Summon 2 Quarry Brutes. Grant your allies +1|+0 this round.", "swarm", "banner",
          "huge iron arena gates grinding open in a red-lit colosseum, hulking pit fighters charging out through sand and torchlight"),
    unit("unbroken_champion", "The Unbroken Champion", 7, 8, 7, ["overwhelm", "lifesteal"],
         [A("on_survive_damage", buff("self", 2, 0))],
         "When I survive damage, grant me +2|+0.", "giants", "crown",
         "a colossal scarred gladiator champion in battered crimson plate and a laurel crown, gripping a chained axe before a roaring arena crowd",
         ["gladiator"]),
]))

GROUPS.append(("base", "Iron Dominion", 30, [
    landmark("shieldwall_standard", "The Shieldwall Standard", 3,
             [A("round_start", kw("all_allies", "tough", "round"), buff("all_allies", 0, 1))],
             "Round Start: Grant your allies Tough this round and +0|+1.", "defence", "banner",
             "a battered iron standard planted in mud behind an unbroken wall of locked tower shields, rain and smoke, disciplined soldiers"),
    gear("marshals_blade", "The Marshal's Blade", 3, 3, 1, ["quick_attack"],
         [A("on_equip", op("rally"))],
         "When equipped: Rally.", "gear", "blade",
         "fantasy item study of an ornate black steel longsword with a gold crown pommel and a red war ribbon, resting on a map table in a war tent"),
    spell("edict_of_iron", "Edict of Iron", 6, "slow",
          [op("stun", target="all_enemies"), draw(1)],
          "Stun all enemies. Draw 1.", "control", "crown",
          "an iron-bound imperial scroll unrolling in a throne hall, its wax seal blazing with gold light as heralds kneel"),
    unit("iron_colossus", "The Iron Colossus", 8, 8, 9, ["tough", "overwhelm"],
         [A("on_summon", buff("other_allies", 2, 2))],
         "When summoned: Grant my other allies +2|+2.", "giants", "anvil",
         "a towering iron war golem bearing an iron crown crest, smoke pouring from its vents, legions marching at its feet",
         ["construct"]),
]))

GROUPS.append(("base", "Frostmere", 200, [
    landmark("heart_of_the_glacier", "Heart of the Glacier", 4,
             [A("on_play", op("frostbite", target="strongest_enemy")), A("on_countdown", summon("base:frost_colossus"))],
             "When played: Frostbite the strongest enemy. Countdown 3: Summon a Rimebound Colossus.", "giants", "snowflake",
             "a gigantic blue heart of ice pulsing inside a glacier cave, the outline of a sleeping frost giant frozen in the walls", countdown=3),
    gear("rime_bulwark", "The Rime Bulwark", 2, 0, 4, ["tough"],
         [A("on_block", op("frostbite", target="event_unit"))],
         "When the wearer blocks, Frostbite the attacker.", "defence", "snowflake",
         "fantasy item study of a massive round shield of blue glacier ice rimmed in silver, frost mist curling off it, on dark stone"),
    unit("avalanche_rider", "The Avalanche Rider", 4, 5, 3, ["quick_attack", "overwhelm"],
         [A("on_attack", op("frostbite", target="strongest_enemy"))],
         "When I attack: Frostbite the strongest enemy.", "aggro", "horns",
         "a fur-clad rimeborn warrior riding a giant white elk down a mountainside, an avalanche of snow thundering behind",
         ["rimeborn"]),
    spell("winters_long_night", "Winter's Long Night", 4, "slow",
          [op("kill", target="frostbitten_enemies"), draw(1)],
          "Kill each Frostbitten enemy. Draw 1.", "schemes", "moon",
          "a frozen battlefield under an endless polar night, pale aurora overhead, ice-locked warriors shattering into snow"),
]))

GROUPS.append(("base", "Gearhaven", 45, [
    unit("brass_titan", "The Brass Titan", 7, 7, 8, ["tough"],
         [A("on_summon", op("reduce_cost", cards="hand_units", amount=1))],
         "When summoned: Reduce the cost of the units in your hand by 1.", "giants", "gear",
         "a towering brass clockwork titan with glowing furnace eyes striding through a smoky industrial city, inventors cheering below",
         ["construct"]),
    landmark("drone_foundry", "The Drone Foundry", 4,
             [A("round_start", summon("base:lab_drone"))],
             "Round Start: Summon a Lab Drone.", "swarm", "gear",
             "wide environment painting of a bustling brass foundry assembly line, little clockwork drones rolling off a conveyor in sparks and steam"),
    landmark("arc_spire", "The Arc Spire", 3,
             [A("round_end", dmg("strongest_enemy", 3))],
             "Round End: Deal 3 to the strongest enemy.", "control", "spiral",
             "a tall copper lightning spire crackling with blue arcs atop a city rooftop, a bolt striking down into the street below"),
    gear("aegis_frame", "The Aegis Frame", 3, 1, 4, ["tough", "spellshield"],
         [A("on_equip", heal("all_allies", 3))],
         "When equipped: Heal all allies 3.", "defence", "gear",
         "fantasy item study of a brass exoskeleton harness with a glowing blue shield emitter and gauges, on an inventor's workbench"),
]))

GROUPS.append(("base", "Cinderholt", 18, [
    landmark("kindled_grimoire", "The Kindled Grimoire", 3,
             [A("spell_cast", dmg("random_enemy", 2))],
             "When you cast a spell, deal 2 to a random enemy.", "spells", "flame",
             "an ancient spellbook on a basalt lectern, its pages burning without being consumed, sparks spiralling into a volcanic hall"),
    spell("ember_muster", "The Ember Muster", 4, "slow",
          [summon("base:legion_soldier", 3), stacks("all_allies", "ember", 1)],
          "Summon 3 Legion Soldiers. Give your allies Ember 1.", "swarm", "flame",
          "a column of soot-blackened soldiers marching out of a volcano fortress gate, each carrying a burning torch, lava rivers below"),
    landmark("ashen_effigy", "The Ashen Effigy", 2,
             [A("ally_dies", dmg("random_enemy", 2))],
             "When an ally dies, deal 2 to a random enemy.", "schemes", "skull",
             "a tall effigy of woven black iron and ash smouldering on a volcanic ridge, embers rising from its hollow chest"),
    unit("magma_colossus", "The Magma Colossus", 8, 9, 8, ["overwhelm", "impact"],
         [A("on_summon", dmg("all_enemies", 2))],
         "When summoned: Deal 2 to all enemies.", "giants", "flame",
         "a colossal giant of cracked black rock with molten lava veins rising out of a volcano crater, spraying fire",
         ["elemental", "giant"]),
]))

GROUPS.append(("base", "Hollowfen", 120, [
    unit("wisp_mother", "The Wisp Mother", 4, 3, 4, [],
         [A("round_start", summon("base:wisp")), A("on_death", summon("base:wisp", 2))],
         "Round Start: Summon a Wisp. When I die: Summon 2 Wisps.", "swarm", "lantern",
         "a ghostly swamp witch in tattered green veils cradling a lantern, dozens of glowing wisps drifting around her over black water",
         ["wraith", "witch"]),
    landmark("bog_witch_cauldron", "The Bog Witch's Cauldron", 3,
             [A("round_end", heal("own_nexus", 3), buff("weakest_ally", 0, 2))],
             "Round End: Heal your Nexus 3 and grant your weakest ally +0|+2.", "defence", "skull",
             "a huge iron cauldron bubbling with glowing green brew in a misty swamp hut, herbs and bones hanging from the rafters"),
    spell("hex_of_the_fen", "Hex of the Fen", 2, "burst",
          [stacks("chosen", "wither", 3), draw(1)],
          "Give an enemy Wither 3. Draw 1.", "spells", "eye",
          "a swirling green hex sigil burning in the air over a dark marsh, withered reeds and a glaring witch's eye in the mist",
          target="enemy_unit"),
    unit("grave_rider", "The Grave Rider", 4, 5, 2, ["fearsome"],
         [A("on_attack", drain("enemy_nexus", 2))],
         "When I attack: Drain 2 from the enemy Nexus.", "aggro", "skull",
         "a spectral headless knight on a skeletal horse galloping across a fog-bound bog, green ghost fire trailing",
         ["wraith"]),
]))

GROUPS.append(("base", "Saltspire", 190, [
    unit("dread_corsair", "The Dread Corsair", 3, 4, 2, ["elusive", "quick_attack"],
         [A("on_nexus_strike", buff("self", 2, 1))],
         "When I strike the enemy Nexus, grant me +2|+1.", "aggro", "blade",
         "a grinning pirate captain in a tattered sea-green coat leaping from the rigging with two cutlasses, storm waves behind",
         ["pirate"]),
    spell("maelstrom_chart", "The Maelstrom Chart", 4, "fast",
          [op("recall", target="strongest_enemy"), draw(1)],
          "Recall the strongest enemy. Draw 1.", "control", "wave",
          "an old sea chart unrolled on a captain's desk, a painted whirlpool on it spinning into a real maelstrom of water"),
    landmark("smugglers_cove", "Smuggler's Cove", 3,
             [A("round_start", kw("weakest_ally", "elusive", "round"), buff("weakest_ally", 1, 1))],
             "Round Start: Grant your weakest ally Elusive this round and +1|+1.", "schemes", "lantern",
             "a hidden sea cave lit by lanterns, rowboats loaded with crates slipping through mist past a sleeping navy ship"),
    spell("crew_of_the_abyss", "Crew of the Abyss", 5, "slow",
          [summon("base:abyss_lurker", 2)],
          "Summon 2 Abyss Lurkers.", "swarm", "wave",
          "barnacled deep-sea sailors with glowing eyes climbing up a ship's hull out of the black ocean at night"),
]))

GROUPS.append(("base", "Starweald", 260, [
    spell("veil_of_stars", "The Veil of Stars", 3, "burst",
          [kw("chosen", "barrier", "round"), heal("own_nexus", 3)],
          "Give an ally Barrier this round. Heal your Nexus 3.", "defence", "sun",
          "a shimmering curtain of starlight wrapping a kneeling monk on a moonlit temple terrace, constellations glowing in the veil",
          target="ally_unit"),
    spell("comet_fall", "Comet Fall", 5, "slow",
          [dmg("strongest_enemy", 5), op("foresee", amount=2)],
          "Deal 5 to the strongest enemy. Foresee 2.", "control", "sun",
          "a blazing violet comet streaking down from a starry sky onto a mountain temple valley, the night lit bright"),
    unit("celestial_colossus", "The Celestial Colossus", 8, 8, 8, ["spellshield", "overwhelm"],
         [A("on_summon", draw(2))],
         "When summoned: Draw 2.", "giants", "spiral",
         "a giant made of night sky and constellations, its body filled with stars, stepping down from the heavens onto a mountain peak",
         ["celestial", "giant"]),
    unit("starlit_duelist", "The Starlit Duelist", 3, 3, 3, ["challenger", "quick_attack"],
         [A("on_attack", buff("self", 2, 0, "round"))],
         "When I attack: Grant me +2|+0 this round.", "aggro", "blade",
         "a graceful monk duelist in violet robes with a staff of starlight, mid-spin on a temple bridge under a galaxy sky",
         ["monk"]),
]))

GROUPS.append(("base", "Thornwild", 95, [
    gear("thornhide_mantle", "The Thornhide Mantle", 3, 1, 4, ["regeneration"],
         [A("on_equip", stacks("self", "thorns", 3))],
         "When equipped: Give the wearer Thorns 3.", "defence", "horns",
         "fantasy item study of a cloak of living bark and long thorns with green leaves sprouting from it, draped over a mossy stump"),
    unit("alpha_of_the_wild", "The Alpha of the Wild", 4, 5, 4, ["overwhelm"],
         [A("on_attack", buff("attacking_allies", 1, 1, "round"))],
         "When I attack: Grant your attacking allies +1|+1 this round.", "aggro", "claw",
         "a huge grey dire wolf alpha howling on a mossy boulder in an ancient forest, its pack rushing past in the green gloom",
         ["beast"]),
    landmark("grove_of_returning", "The Grove of Returning", 2,
             [A("on_countdown", summon("base:thistling", 3), buff("all_allies", 1, 1))],
             "Countdown 3: Summon 3 Thistlings and grant your allies +1|+1.", "schemes", "spiral",
             "a sunlit forest glade ringed by standing stones overgrown with flowers, tiny seed-sprites sprouting from the grass", countdown=3),
    spell("strangling_vines", "Strangling Vines", 3, "fast",
          [op("stun", target="strongest_enemy"), kw("strongest_enemy", "vulnerable")],
          "Stun the strongest enemy and give it Vulnerable.", "control", "spiral",
          "thick thorned vines bursting out of the forest floor and wrapping a struggling armoured warrior, leaves swirling"),
]))

GROUPS.append(("base", None, 50, [
    gear("crown_of_conquest", "The Crown of Conquest", 4, 3, 2, ["overwhelm", "quick_attack"],
         [A("on_nexus_strike", buff("all_allies", 1, 0))],
         "When the wearer strikes the enemy Nexus, grant your allies +1|+0.", "aggro", "crown",
         "fantasy item study of a heavy golden war crown set with blood-red gems and blade-like spikes, on a velvet cushion"),
    spell("horn_of_the_muster", "The Horn of the Muster", 3, "burst",
          [summon("base:legion_soldier", 3)],
          "Summon 3 Legion Soldiers.", "swarm", "banner",
          "fantasy item study of a great curved war horn banded in gold, sounding a golden shockwave across a dark battlefield"),
    landmark("titans_cradle", "The Titan's Cradle", 3,
             [A("round_start", op("reduce_cost", cards="hand_units", amount=1))],
             "Round Start: Reduce the cost of the units in your hand by 1.", "giants", "anvil",
             "an enormous stone cradle carved with ancient runes on a mountaintop, golden light rising from it as if something huge slept there"),
    spell("endless_codex", "The Endless Codex", 2, "burst",
          [draw(2), op("gain_spell_mana", amount=2)],
          "Draw 2. Gain 2 spell mana.", "spells", "eye",
          "fantasy item study of a floating golden spellbook whose pages never end, a ribbon of glowing runes spilling out of it"),
    spell("void_mirror", "The Void Mirror", 5, "slow",
          [op("obliterate", target="strongest_enemy")],
          "Obliterate the strongest enemy.", "control", "mirror",
          "fantasy item study of a tall black mirror in a gold frame whose glass is a swirling void, pulling a shadowy figure inside"),
    landmark("aegis_of_ages", "The Aegis of Ages", 4,
             [A("round_start", kw("all_allies", "barrier", "round"))],
             "Round Start: Grant your allies Barrier this round.", "defence", "sun",
             "a vast ancient golden shield standing upright in ruined temple halls, a dome of radiant light spreading from it"),
    gear("worldforge_hammer", "The Worldforge Hammer", 3, 3, 3, [],
         [A("on_equip", op("forge", target="self", amount=2))],
         "When equipped: Forge the wearer 2.", "gear", "anvil",
         "fantasy item study of a giant smith's hammer with a head of glowing star-metal, sparks bursting from an anvil beneath it"),
    landmark("hourglass_of_ends", "The Hourglass of Ends", 3,
             [A("on_countdown", draw(3), op("refill_mana", amount=3))],
             "Countdown 3: Draw 3 and refill 3 mana.", "schemes", "spiral",
             "fantasy item study of a towering golden hourglass filled with falling stars instead of sand, on a dark altar", countdown=3),
]))

# ---------- Worlds Beyond ----------
GROUPS.append(("beyond", "The Starfall", 170, [
    landmark("mothership_bay", "The Mothership Bay", 4,
             [A("round_start", summon("beyond:drift_probe"))],
             "Round Start: Summon a Drift Probe.", "swarm", "eye",
             "the open hangar bay of a crashed alien mothership glowing teal, small probes launching out of it into the night"),
    spell("abductor_beam", "The Abductor Beam", 4, "fast",
          [op("recall", target="strongest_enemy"), op("stun", target="weakest_enemy")],
          "Recall the strongest enemy and Stun the weakest enemy.", "control", "eye",
          "a column of eerie teal light from a hovering alien craft lifting a startled armoured warrior off the ground"),
    unit("void_leviathan", "The Void Leviathan", 8, 8, 9, ["fearsome", "overwhelm"],
         [A("on_summon", op("stun", target="all_enemies", max_power=3))],
         "When summoned: Stun each enemy with 3 Power or less.", "giants", "maw",
         "a colossal bioluminescent space leviathan rising out of starship wreckage, tendrils glowing teal against a violet sky",
         ["alien"]),
    spell("star_core_shard", "The Star Core Shard", 3, "burst",
          [op("gain_spell_mana", amount=3), draw(1)],
          "Gain 3 spell mana. Draw 1.", "spells", "helix",
          "a jagged crystal shard of a starship reactor core humming with teal energy, floating above wreckage"),
    gear("xenoblade", "The Xenoblade", 3, 4, 1, ["quick_attack"],
         [A("on_attack", dmg("strongest_enemy", 2))],
         "When the wearer attacks, deal 2 to the strongest enemy.", "aggro", "blade",
         "an organic alien blade grown from teal chitin and glowing veins, resting on a crashed hull panel"),
    gear("hive_carapace", "The Hive Carapace", 2, 0, 5, ["tough", "regeneration"],
         [A("on_equip", heal("own_nexus", 3))],
         "When equipped: Heal your Nexus 3.", "defence", "helix",
         "a living alien shell armour of layered teal plates, pulsing softly, on a dark alien altar"),
]))

GROUPS.append(("beyond", "The Moonward Isles", 330, [
    gear("moonlit_katana", "The Moonlit Katana", 3, 3, 1, ["quick_attack", "challenger"],
         [A("on_kill", buff("self", 1, 1))],
         "When the wearer kills a unit, grant it +1|+1.", "aggro", "moon",
         "a katana with a pale moonlight blade resting on a lacquered stand in a quiet shrine, cherry petals drifting"),
    spell("lantern_festival", "The Lantern Festival", 4, "slow",
          [summon("beyond:foxfire_trickster", 2)],
          "Summon 2 Foxfire Tricksters.", "swarm", "lantern",
          "a night festival of floating paper lanterns over a moonlit harbour, mischievous fox spirits dancing among them"),
    landmark("shrine_of_still_water", "The Shrine of Still Water", 3,
             [A("round_start", kw("strongest_ally", "barrier", "round"), heal("own_nexus", 2))],
             "Round Start: Grant your strongest ally Barrier this round. Heal your Nexus 2.", "defence", "wave",
             "a small island shrine on a mirror-still lake under the full moon, a torii gate reflected perfectly in the water"),
    spell("ink_of_the_moon", "Ink of the Moon", 1, "burst",
          [draw(1), op("reduce_cost", cards="hand_spells", amount=1)],
          "Draw 1. Reduce the cost of the spells in your hand by 1.", "spells", "moon",
          "a calligraphy brush painting a glowing crescent moon in silver ink that lifts off the paper"),
    unit("shadow_of_the_isles", "The Shadow of the Isles", 3, 3, 2, ["elusive"],
         [A("on_summon", op("stun", target="strongest_enemy"))],
         "When summoned: Stun the strongest enemy.", "control", "blade",
         "a masked shinobi crouched on a pagoda roof against the moon, a chain blade unfurling from her hand",
         ["samurai"]),
    landmark("mist_veil_gate", "The Mist Veil Gate", 2,
             [A("round_start", kw("all_allies", "elusive", "round", max_power=3))],
             "Round Start: Grant your allies with 3 Power or less Elusive this round.", "schemes", "spiral",
             "a weathered red torii gate half lost in thick moonlit mist on a pine-covered island, figures fading into the fog"),
]))

GROUPS.append(("beyond", "Hikari Academy", 210, [
    landmark("student_council_seal", "The Student Council Seal", 3,
             [A("spell_cast", buff("strongest_ally", 1, 1))],
             "When you cast a spell, grant your strongest ally +1|+1.", "spells", "sun",
             "a large golden academy crest glowing on the wall of a student council room, papers floating in a magic breeze"),
    spell("club_recruitment_day", "Club Recruitment Day", 4, "slow",
          [summon("beyond:club_mechanic"), summon("beyond:corridor_prefect"), draw(1)],
          "Summon a Club Mechanic and a Corridor Prefect. Draw 1.", "swarm", "banner",
          "a lively academy courtyard full of club stalls and banners, students in navy and gold uniforms waving flyers"),
    gear("mecha_core_frame", "The Mecha Core Frame", 4, 4, 4, ["overwhelm"],
         [A("on_equip", kw("self", "barrier"))],
         "When equipped: Grant the wearer Barrier.", "gear", "gear",
         "a sleek white and gold mecha suit frame on a hangar gantry under the academy, its core glowing blue"),
    unit("festival_ace", "The Festival Ace", 2, 3, 2, ["scout"],
         [A("on_attack", buff("self", 1, 0))],
         "When I attack: Grant me +1|+0.", "aggro", "sun",
         "a confident young athlete in a gold sports uniform sprinting past cheering crowds at a school festival",
         ["student"]),
    spell("detention_slip", "The Detention Slip", 2, "fast",
          [op("stun", target="chosen"), draw(1)],
          "Stun an enemy. Draw 1.", "control", "eye",
          "a glowing pink detention slip stamped with the academy seal slapped onto a startled rival student's desk",
          target="enemy_unit"),
    spell("infirmary_pass", "The Infirmary Pass", 2, "burst",
          [heal("chosen", 4), buff("chosen", 0, 3)],
          "Heal an ally 4 and grant it +0|+3.", "defence", "sun",
          "a bright academy infirmary with a kind school nurse casting a soft golden healing light over a student on a bed",
          target="ally_unit"),
]))

GROUPS.append(("beyond", "The Ashfall Frontier", 35, [
    gear("golden_revolver", "The Golden Revolver", 2, 2, 0, ["quick_attack"],
         [A("on_attack", dmg("weakest_enemy", 2))],
         "When the wearer attacks, deal 2 to the weakest enemy.", "aggro", "blade",
         "an engraved gold and brass six-shooter on a worn saloon table, ash drifting through a shaft of light"),
    spell("posse_bugle", "The Posse Bugle", 3, "burst",
          [summon("beyond:posse_deputy", 3)],
          "Summon 3 Posse Deputies.", "swarm", "banner",
          "a dented brass bugle sounding on a dusty main street, deputies on horseback galloping in under a grey ash sky"),
    spell("dead_or_alive", "Dead or Alive", 4, "fast",
          [op("kill", target="chosen", max_power=4), draw(1)],
          "Kill an enemy with 4 Power or less. Draw 1.", "control", "skull",
          "a weathered wanted poster nailed to a post with a bullet hole through it, a lone gunslinger silhouetted in the ash",
          target="enemy_unit"),
    unit("iron_horse", "The Iron Horse", 7, 7, 7, ["overwhelm", "impact"],
         [A("on_summon", op("buff_hand", cards="hand_units", power=2, health=2))],
         "When summoned: Grant the units in your hand +2|+2.", "giants", "gear",
         "a massive black steam locomotive with a brass cowcatcher bursting out of a volcanic ash storm, sparks flying",
         ["construct"]),
    landmark("gunsmiths_bench", "The Gunsmith's Bench", 2,
             [A("ally_equipped", buff("event_unit", 2, 1))],
             "When you equip an ally, grant it +2|+1.", "gear", "anvil",
             "a cluttered frontier gunsmith's workbench with brass tools, revolvers and gleaming bullets under an oil lamp"),
    landmark("dynamite_cache", "The Dynamite Cache", 1,
             [A("on_countdown", dmg("all_enemies", 3), dmg("enemy_nexus", 2))],
             "Countdown 2: Deal 3 to all enemies and 2 to the enemy Nexus.", "schemes", "flame",
             "an old wooden mining crate stamped with a red flame sign in an abandoned mine shaft, a trail of bright sparks racing across the dusty floor", countdown=2),
]))

GROUPS.append(("beyond", "The Gaslit Veil", 140, [
    landmark("seance_table", "The Seance Table", 3,
             [A("ally_dies", draw(1), per_round=1)],
             "When an ally dies, draw 1. Once each round.", "schemes", "eye",
             "a round seance table in a candlelit Victorian parlour, a crystal ball glowing green and ghostly hands rising from it"),
    spell("silver_bullets", "Silver Bullets", 3, "fast",
          [dmg("chosen", 3), op("silence", target="chosen")],
          "Deal 3 to an enemy and Silence it.", "control", "moon",
          "a box of engraved silver bullets glowing in gaslight beside a revolver on a monster hunter's desk",
          target="enemy_unit"),
    unit("night_hunter", "The Night Hunter", 4, 4, 3, ["fearsome", "quick_attack"],
         [A("on_kill", buff("self", 2, 2))],
         "When I kill a unit, grant me +2|+2.", "aggro", "claw",
         "a grim monster hunter in a long coat and wide hat with a silver crossbow on a foggy cobblestone street at night",
         ["hunter"]),
    landmark("hound_kennels", "The Hound Kennels", 3,
             [A("round_start", summon("beyond:fog_hound"))],
             "Round Start: Summon a Fogbound Hound.", "swarm", "claw",
             "iron kennels behind a decaying manor at night, glowing green eyes of hounds peering through the fog"),
    spell("holy_water_vial", "The Holy Water Vial", 2, "burst",
          [kw("chosen", "spellshield"), heal("chosen", 3)],
          "Grant an ally SpellShield and heal it 3.", "defence", "lantern",
          "a small crystal vial of glowing holy water on a chain, warding off dark smoke in a gothic chapel",
          target="ally_unit"),
    gear("cursed_heirloom_blade", "The Cursed Heirloom Blade", 3, 3, 2, ["lifesteal"],
         [A("on_equip", drain("strongest_enemy", 2))],
         "When equipped: Drain 2 from the strongest enemy.", "gear", "blade",
         "an ornate Victorian rapier with a cracked green gem in the hilt, wisps of ghostly smoke curling around its blade"),
]))

GROUPS.append(("beyond", "The Gilded Necropolis", 48, [
    landmark("sarcophagus_of_kings", "The Sarcophagus of Kings", 4,
             [A("on_countdown", op("revive", count=3))],
             "Countdown 4: Revive your 3 most recently dead allies.", "schemes", "crown",
             "a vast golden sarcophagus in a lapis-blue tomb chamber, its lid sliding open with golden light pouring out", countdown=4),
    unit("colossus_of_the_dunes", "The Colossus of the Dunes", 8, 8, 8, ["tough", "deathless"],
         [A("on_summon", summon("beyond:scarab_herder", 2))],
         "When summoned: Summon 2 Scarab Herders.", "giants", "sun",
         "a gigantic sandstone guardian statue with a jackal head rising from desert dunes, gold inlay glowing at sunset",
         ["sentinel"]),
    spell("sun_kings_curse", "The Sun King's Curse", 5, "slow",
          [stacks("all_enemies", "wither", 2), draw(1)],
          "Give all enemies Wither 2. Draw 1.", "control", "sun",
          "a golden sun disc cracked by black lines hovering over a tomb, a curse of dark sand pouring onto fallen raiders"),
    spell("book_of_the_sands", "The Book of the Sands", 2, "burst",
          [op("foresee", amount=3), op("gain_spell_mana", amount=2)],
          "Foresee 3. Gain 2 spell mana.", "spells", "eye",
          "an ancient papyrus scroll book bound in gold and lapis, its glyphs rising off the page as glowing sand"),
    gear("golden_death_mask", "The Golden Death Mask", 3, 1, 4, ["deathless"],
         [A("on_equip", heal("own_nexus", 4))],
         "When equipped: Heal your Nexus 4.", "defence", "crown",
         "a gleaming golden funeral mask with lapis stripes and glowing eyes resting on a stone pedestal in a tomb"),
    unit("jackal_warden", "The Jackal Warden", 3, 4, 3, ["challenger"],
         [A("on_summon", kw("other_allies", "quick_attack", "round"))],
         "When summoned: Grant my other allies Quick Attack this round.", "aggro", "claw",
         "a wrapped tomb guardian with a gilded jackal helm and a curved bronze blade, leaping down temple steps",
         ["mummy"]),
]))

GROUPS.append(("beyond", "The Drake Clans", 15, [
    gear("skyfire_lance", "The Skyfire Lance", 3, 3, 2, ["overwhelm"],
         [A("on_attack", dmg("enemy_nexus", 2))],
         "When the wearer attacks, deal 2 to the enemy Nexus.", "aggro", "flame",
         "a long dragon-rider lance with a burning crystal tip and red clan pennants, resting against a volcanic rock"),
    unit("elder_flame_wyrm", "The Elder Flame Wyrm", 8, 8, 8, ["overwhelm", "fury"],
         [A("on_attack", dmg("strongest_enemy", 3))],
         "When I attack: Deal 3 to the strongest enemy.", "giants", "flame",
         "an ancient red and gold dragon breathing a torrent of fire over a mountain clan hold, riders scattering below",
         ["drake"]),
    landmark("dragon_nest", "The Dragon Nest", 3,
             [A("round_start", summon("beyond:ember_whelp"))],
             "Round Start: Summon an Ember Whelp.", "swarm", "flame",
             "a nest of glowing dragon eggs in a volcanic crater, tiny whelps hatching in sparks and smoke"),
    landmark("clan_forge_anvil", "The Clan Forge Anvil", 3,
             [A("ally_equipped", op("forge", target="event_unit", amount=1))],
             "When you equip an ally, Forge it 1.", "gear", "anvil",
             "a great black anvil carved with dragon scales in a mountain forge, a smith hammering glowing drakescale"),
    gear("matriarchs_scale_mail", "The Matriarch's Scale Mail", 3, 1, 5, ["tough"],
         [A("on_equip", heal("all_allies", 2))],
         "When equipped: Heal all allies 2.", "defence", "horns",
         "a suit of armour made of huge overlapping red dragon scales on a stand in a clan hall, firelight on gold trim"),
    spell("drake_breath_volley", "Drake Breath Volley", 4, "fast",
          [dmg("all_enemies", 2), dmg("strongest_enemy", 2)],
          "Deal 2 to all enemies and 2 more to the strongest enemy.", "control", "flame",
          "a flight of dragon riders sweeping low over a battlefield, a wall of fire raining down from their drakes"),
]))

GROUPS.append(("beyond", "The Hollow Carnival", 300, [
    spell("windup_parade", "The Wind-up Parade", 3, "burst",
          [summon("beyond:windup_toy", 3)],
          "Summon 3 Wind-up Toys.", "swarm", "gear",
          "a parade of creepy wind-up tin toys marching out of a striped carnival tent at night, keys turning in their backs"),
    landmark("house_of_mirrors", "The House of Mirrors", 3,
             [A("round_end", op("create_copy", target="strongest_ally"))],
             "Round End: Create a copy of your strongest ally in hand.", "schemes", "mirror",
             "a carnival hall of warped mirrors lit by flickering bulbs, endless reflections of a grinning figure"),
    spell("ringmasters_whip", "The Ringmaster's Whip", 2, "fast",
          [op("stun", target="chosen"), dmg("chosen", 2)],
          "Stun an enemy and deal 2 to it.", "control", "spiral",
          "a ringmaster's red leather whip cracking in a spotlight in an empty big top ring, sawdust flying",
          target="enemy_unit"),
    unit("human_cannonball", "The Human Cannonball", 3, 4, 2, ["quick_attack"],
         [A("on_summon", dmg("enemy_nexus", 2))],
         "When summoned: Deal 2 to the enemy Nexus.", "aggro", "flame",
         "a daredevil performer in a striped suit and goggles blasting out of a giant brass circus cannon in a burst of smoke",
         ["performer"]),
    spell("fortune_tellers_deck", "The Fortune Teller's Deck", 1, "burst",
          [draw(2), op("reduce_cost", cards="random_hand_card", amount=2)],
          "Draw 2. Reduce the cost of a random card in your hand by 2.", "spells", "eye",
          "a fortune teller's tarot deck fanned out on a velvet table beside a glowing crystal ball in a carnival booth"),
    unit("big_top_strongman", "The Big Top Strongman", 6, 6, 7, ["tough"],
         [A("on_summon", buff("other_allies", 1, 1), kw("other_allies", "tough"))],
         "When summoned: Grant my other allies +1|+1 and Tough.", "giants", "horns",
         "a towering moustached circus strongman lifting a huge iron barbell under a faded striped tent, crowd in shadow",
         ["performer"]),
]))

GROUPS.append(("beyond", "Neon Verge", 285, [
    spell("black_ice_virus", "Black Ice Virus", 2, "fast",
          [op("silence", target="chosen"), op("stun", target="chosen")],
          "Silence an enemy and Stun it.", "control", "eye",
          "a glowing magenta computer virus of jagged black ice spreading over a holographic screen in a rainy alley",
          target="enemy_unit"),
    spell("vending_army", "The Vending Army", 3, "burst",
          [summon("beyond:vending_bot", 3)],
          "Summon 3 Vending Bots.", "swarm", "gear",
          "a row of hacked neon vending machine robots marching down a rain-slick megacity street"),
    gear("chrome_arm", "The Chrome Arm", 3, 3, 3, ["quick_attack"],
         [A("on_equip", draw(1))],
         "When equipped: Draw 1.", "gear", "gear",
         "a gleaming chrome cybernetic arm with glowing circuit lines on a surgeon's table under neon light"),
    spell("zero_day_exploit", "The Zero-Day Exploit", 3, "burst",
          [op("refill_mana", amount=2), draw(1)],
          "Refill 2 mana. Draw 1.", "spells", "helix",
          "a hacker's glowing cyberdeck with streams of magenta code bursting out of the screen in a dark room"),
    unit("chrome_ronin", "The Chrome Ronin", 3, 4, 3, ["quick_attack", "elusive"],
         [A("on_kill", op("refill_mana", amount=1))],
         "When I kill a unit, refill 1 mana.", "aggro", "blade",
         "a cyborg swordsman with a glowing monoblade standing in neon rain on a rooftop, coat whipping in the wind",
         ["cyborg"]),
    landmark("firewall_node", "The Firewall Node", 3,
             [A("round_start", kw("all_allies", "spellshield", "round"))],
             "Round Start: Grant your allies SpellShield this round.", "defence", "helix",
             "a humming server tower wrapped in a glowing hexagon shield of light in a megacity data centre"),
]))

GROUPS.append(("beyond", "The Worldspine", 100, [
    landmark("sleeping_titan", "The Sleeping Titan", 4,
             [A("on_countdown", summon("beyond:stone_colossus"), buff("summoned", 3, 3))],
             "Countdown 3: Summon a Stone Colossus and grant it +3|+3.", "giants", "horns",
             "a mountain range that is the back of a sleeping stone titan, one great eye opening in the cliff face at dawn", countdown=3),
    spell("rockslide", "The Rockslide", 3, "burst",
          [summon("beyond:stone_shard", 3), buff("all_allies", 1, 1)],
          "Summon 3 Stone Shards and grant your allies +1|+1.", "swarm", "horns",
          "a rockslide tumbling down a titan's mossy shoulder, the boulders waking into small stone creatures"),
    gear("mountain_heart", "The Mountain Heart", 3, 1, 6, ["tough", "regeneration"],
         [A("on_equip", heal("own_nexus", 2))],
         "When equipped: Heal your Nexus 2.", "defence", "anvil",
         "a glowing green gemstone heart wrapped in carved stone and moss, beating slowly on a cliffside shrine"),
    unit("storm_eagle_rider", "The Storm Eagle Rider", 3, 4, 2, ["elusive"],
         [A("on_attack", dmg("all_enemies", 1))],
         "When I attack: Deal 1 to all enemies.", "aggro", "sun",
         "a hill-folk warrior riding a giant storm eagle through lightning above colossal stone faces in the clouds",
         ["titan"]),
    spell("avalanche_of_stone", "The Avalanche of Stone", 6, "slow",
          [dmg("all_enemies", 4)],
          "Deal 4 to all enemies.", "control", "horns",
          "a titan's fist smashing down on a mountain pass, a wave of stone and dust crashing over an army"),
    landmark("runestone_of_ancients", "The Runestone of the Ancients", 2,
             [A("spell_cast", op("foresee", amount=1), buff("weakest_ally", 1, 1))],
             "When you cast a spell, Foresee 1 and grant your weakest ally +1|+1.", "spells", "spiral",
             "a tall standing runestone carved with glowing bronze runes on a windswept titan's ridge, storm clouds swirling"),
]))

# ---------- Astralab ----------
GROUPS.append(("astra_torment", "Reign of Torment", 280, [
    landmark("iron_maiden", "The Iron Maiden", 4,
             [A("round_start", dmg("all_enemies", 1))],
             "Round Start: Deal 1 to all enemies.", "control", "skull",
             "a spiked black iron torture cabinet in a violet-lit dungeon court, chains hanging, eerie purple glow"),
    spell("altar_of_sacrifice", "The Altar of Sacrifice", 2, "burst",
          [op("kill", target="chosen"), draw(2), op("refill_mana", amount=2)],
          "Kill an ally. Draw 2 and refill 2 mana.", "schemes", "skull",
          "a black stone altar under violet torchlight with a curved ritual dagger and red candles in a tyrant's chapel",
          target="ally_unit"),
    landmark("plague_cart", "The Plague Cart", 3,
             [A("round_start", summon("astra_torment:plague_rat", 2))],
             "Round Start: Summon 2 Plague Rats.", "swarm", "maw",
             "a rotting wooden cart overflowing with glowing-eyed rats rolling through a dark violet-lit city gate"),
    gear("flaying_whip", "The Flaying Whip", 2, 3, 0, ["fearsome"],
         [A("on_attack", buff("self", 2, 0, "round"))],
         "When the wearer attacks, grant it +2|+0 this round.", "aggro", "claw",
         "a barbed black leather whip coiled on a velvet cushion, violet sparks running along its hooks"),
    unit("throne_colossus", "The Throne Colossus", 8, 8, 9, ["fearsome", "overwhelm"],
         [A("on_summon", op("kill", target="weakest_enemy"), buff("self", 2, 2))],
         "When summoned: Kill the weakest enemy and grant me +2|+2.", "giants", "crown",
         "a gigantic armoured tyrant made of black iron and violet fire rising from a throne of chains, crushing banners underfoot",
         ["tormentor"]),
    gear("chains_of_dominion", "The Chains of Dominion", 3, 2, 3, ["challenger"],
         [A("on_equip", op("stun", target="strongest_enemy"))],
         "When equipped: Stun the strongest enemy.", "gear", "crown",
         "heavy black iron chains with violet glowing runes on each link, coiled around a throne's armrest"),
]))

GROUPS.append(("astra_elight", "Order of the Eternal Light", 50, [
    landmark("sun_cathedral_bell", "The Sun Cathedral Bell", 4,
             [A("round_start", buff("all_allies", 0, 2))],
             "Round Start: Grant your allies +0|+2.", "defence", "sun",
             "a giant golden bell ringing in a white marble cathedral tower, rings of radiant light spreading over the city"),
    gear("blade_of_dawn", "The Blade of Dawn", 4, 4, 4, ["lifesteal", "challenger"],
         [A("on_equip", heal("all_allies", 3))],
         "When equipped: Heal all allies 3.", "gear", "blade",
         "a radiant holy longsword of white gold set in a marble altar, sunbeams streaming through stained glass onto it"),
    spell("crusade_banner", "The Crusade Banner", 5, "slow",
          [summon("astra_elight:roadside_guard", 2), buff("all_allies", 1, 1, "round")],
          "Summon 2 Roadside Guards. Grant your allies +1|+1 this round.", "swarm", "banner",
          "a white and gold crusade banner raised over a marching column of templars on a sunlit road"),
    spell("hymnal_of_light", "The Hymnal of Light", 2, "burst",
          [draw(2), heal("own_nexus", 2)],
          "Draw 2. Heal your Nexus 2.", "spells", "sun",
          "an open golden hymnal glowing on a cathedral lectern, notes of light rising from its pages"),
    unit("radiant_colossus", "The Radiant Colossus", 8, 8, 8, ["lifesteal", "overwhelm"],
         [A("on_summon", heal("own_nexus", 5))],
         "When summoned: Heal your Nexus 5.", "giants", "sun",
         "a gigantic winged knight of white marble and gold, radiating sunlight, stepping over a cathedral wall",
         ["templar"]),
    spell("templar_charge", "The Templar Charge", 3, "fast",
          [buff("all_allies", 2, 0, "round"), kw("all_allies", "quick_attack", "round")],
          "Grant your allies +2|+0 and Quick Attack this round.", "aggro", "banner",
          "a line of shining templar knights on white horses charging down a hill in a blaze of golden light"),
]))

GROUPS.append(("astra_rev", "The Final Revelation", 310, [
    spell("prophecy_of_stars", "The Prophecy of Stars", 3, "burst",
          [op("gain_spell_mana", amount=2), op("reduce_cost", cards="hand_spells", amount=1)],
          "Gain 2 spell mana. Reduce the cost of the spells in your hand by 1.", "spells", "eye",
          "a scroll of prophecy unfurling across a swirling magenta galaxy, golden constellations forming words"),
    unit("last_herald", "The Last Herald", 9, 9, 9, ["overwhelm", "spellshield"],
         [A("on_summon", op("obliterate", target="weakest_enemy"))],
         "When summoned: Obliterate the weakest enemy.", "giants", "spiral",
         "a colossal cosmic herald with a gold halo and a trumpet of starlight, galaxies swirling behind its wings",
         ["herald"]),
    spell("collapsing_star", "The Collapsing Star", 6, "slow",
          [dmg("all_enemies", 3), op("obliterate", target="all_enemies", max_power=2)],
          "Deal 3 to all enemies, then Obliterate each enemy with 2 Power or less.", "control", "spiral",
          "a dying star collapsing into a violet black hole, pulling planets and light into its swirling heart"),
    landmark("star_seed_nursery", "The Star Seed Nursery", 3,
             [A("round_start", summon("astra_rev:void_mote"))],
             "Round Start: Summon a Void Mote.", "swarm", "helix",
             "a cosmic nursery of glowing star seeds floating in a magenta nebula, tiny void creatures hatching"),
    landmark("doomsday_clock", "The Doomsday Clock", 2,
             [A("on_countdown", dmg("all_enemies", 6), dmg("enemy_nexus", 6))],
             "Countdown 5: Deal 6 to all enemies and 6 to the enemy Nexus.", "schemes", "spiral",
             "a giant golden clock of the end of days floating in space, its hands made of comets, cracks of light in its face", countdown=5),
    spell("event_horizon_ward", "The Event Horizon Ward", 3, "burst",
          [kw("chosen", "barrier", "round"), kw("chosen", "spellshield", "round"), draw(1)],
          "Give an ally Barrier and SpellShield this round. Draw 1.", "defence", "eye",
          "a shimmering ring of bent starlight around a kneeling pilgrim, a black hole glowing behind like a halo",
          target="ally_unit"),
]))

# ---------- the three newest packs (2026-12-10, Thomas: every region and set keeps its own treasures) ----------
# The Hellbreak, The Forgotten One and The Void War came after batch 2; six each, each its own playstyle.

GROUPS.append(("hellbreak", "The Hellbreak", 285, [
    gear("hellforged_greatsword", "The Hellforged Greatsword", 3, 3, 2, ["hellbreak:hellforged", "overwhelm"],
         [A("on_kill", op("forge", target="self", amount=1), draw(1))],
         "When the wearer kills a unit, Forge it 1 and draw 1.", "gear", "blade",
         "a huge two-handed demon-hunter greatsword of black steel with violet hellfire running along cracks in the blade",
         subtypes=["arm"]),
    unit("midnight_executioner", "The Midnight Executioner", 4, 5, 3, ["quick_attack", "hellbreak:hotblood"],
         [A("on_attack", dmg("weakest_enemy", 2))],
         "When I attack: Deal 2 to the weakest enemy.", "aggro", "blade",
         "a lean demon hunter in a long rain-soaked coat leaping off a neon rooftop, twin blades trailing violet fire",
         ["hunter"]),
    spell("wild_hunt_horn", "The Wild Hunt Horn", 3, "burst",
          [summon("hellbreak:hunting_stag", 3)],
          "Summon 3 Hunting Stags.", "swarm", "horns",
          "three spectral stags with burning antlers charging down a rain-slick city street at night, a horn blast of violet smoke"),
    spell("brimstone_verdict", "The Brimstone Verdict", 3, "fast",
          [dmg("chosen", 3), kw("chosen", "hellbreak:pinned")],
          "Deal 3 to an enemy and give it Pinned.", "control", "flame",
          "a glowing brimstone spike nailing a shadowy demon to a cracked city street, sparks and violet fire bursting around it",
          target="enemy_unit"),
    unit("abyssal_behemoth", "The Abyssal Behemoth", 8, 9, 9, ["overwhelm", "fearsome"],
         [A("on_summon", dmg("all_enemies", 2))],
         "When summoned: Deal 2 to all enemies.", "giants", "horns",
         "a colossal horned demon climbing out of a burning crack in a city intersection, towering over the streetlights",
         ["fiend"]),
    landmark("crossroads_contract", "The Crossroads Contract", 3,
             [A("ally_dies", summon("hellbreak:velvet_moth"), draw(1), per_round=2)],
             "When an ally dies, summon a Velvet Moth and draw 1. Twice a round.", "schemes", "eye",
             "a glowing contract scroll signed in violet fire floating over a lonely crossroads under a flickering streetlight"),
]))

GROUPS.append(("forgotten", "The Forgotten One", 35, [
    landmark("lamplit_porch", "The Lamplit Porch", 3,
             [A("round_start", kw("weakest_ally", "barrier", "round"), heal("own_nexus", 2))],
             "Round Start: Give your weakest ally Barrier this round. Heal your Nexus 2.", "defence", "lantern",
             "a cosy front porch with a glowing brass lamp and a rocking chair in the drizzle, warm light spilling onto the steps"),
    spell("garden_shed_workshop", "The Garden Shed Workshop", 3, "burst",
          [summon("forgotten:windup_bot"), summon("forgotten:bottle_rocket"), summon("forgotten:cardboard_tank")],
          "Summon a Wind-up Bot, a Bottle Rocket and a Cardboard Tank.", "swarm", "gear",
          "a cluttered garden shed workbench at night, little home-made gizmos and a cardboard tank whirring to life in lamplight"),
    spell("midnight_chemistry_set", "The Midnight Chemistry Set", 2, "burst",
          [op("foresee", amount=2), draw(1), op("gain_spell_mana", amount=2)],
          "Foresee 2. Draw 1. Gain 2 spell mana.", "spells", "helix",
          "a kitchen-table chemistry set with bubbling glass flasks glowing gold and blue, steam curling under a reading lamp"),
    unit("junkyard_colossus", "The Junkyard Colossus", 7, 8, 8, ["overwhelm", "tough"],
         [A("round_start", buff("self", 2, 2))],
         "Round Start: I get +2|+2.", "giants", "gear",
         "a towering robot built from old washing machines, bicycles and garden tools, glowing eyes in a rainy scrapyard",
         ["gizmo"]),
    spell("long_rainy_night", "The Long Rainy Night", 3, "slow",
          [op("frostbite", target="all_enemies"), draw(1)],
          "Frostbite all enemies. Draw 1.", "control", "moon",
          "heavy cold rain falling over a sleeping little town at night, every streetlamp haloed in mist, puddles turning to ice"),
    landmark("unmapped_lane", "The Unmapped Lane", 3,
             [A("round_end", kw("weakest_ally", "elusive"), buff("weakest_ally", 1, 1))],
             "Round End: Grant your weakest ally Elusive and +1|+1.", "schemes", "spiral",
             "a narrow cobbled lane between old houses that fades into mist, a paper map in the gutter with the street missing from it"),
]))

GROUPS.append(("voidwar", "The Void War", 265, [
    unit("dropship_vanguard", "The Dropship Vanguard", 3, 4, 3, ["quick_attack"],
         [A("on_summon", stacks("self", "voidwar:heat", 2))],
         "When summoned: I get Heat 2.", "aggro", "flame",
         "a powered-armour soldier dropping from an open dropship hatch with a glowing red-hot rifle, battle flashes below",
         ["covenant"]),
    spell("hive_bloom", "The Hive Bloom", 3, "burst",
          [summon("voidwar:volatile_husk", 3)],
          "Summon 3 Volatile Husks.", "swarm", "spiral",
          "a pulsing alien hive pod bursting open on a dark battlefield, glowing husk creatures spilling out under a violet nebula"),
    spell("prism_of_ascension", "The Prism of Ascension", 2, "burst",
          [draw(2), op("reduce_cost", cards="hand_spells", amount=1)],
          "Draw 2. Reduce the cost of the spells in your hand by 1.", "spells", "eye",
          "a floating crystal prism splitting starlight into a fan of glowing alien glyphs above an ancient crystal altar"),
    unit("dreadnought_titan", "The Dreadnought Titan", 8, 9, 10, ["overwhelm", "tough"],
         [A("on_attack", dmg("all_enemies", 2))],
         "When I attack: Deal 2 to all enemies.", "giants", "gear",
         "a gigantic walking war machine of riveted iron and smoking cannons striding through a burning space-port",
         ["covenant"]),
    gear("crystal_aegis", "The Crystal Aegis", 3, 1, 4, [],
         [A("on_equip", stacks("self", "voidwar:ward", 3))],
         "When equipped: Give the wearer Ward 3.", "defence", "eye",
         "a radiant shield of faceted alien crystal floating in a ring of light, soft violet glow on its edges"),
    spell("singularity_lance", "The Singularity Lance", 4, "fast",
          [dmg("chosen", 5), op("stun", target="strongest_enemy")],
          "Deal 5 to an enemy. Stun the strongest enemy.", "control", "eye",
          "a beam of black light with a glowing violet rim punching through a warship's hull, debris spiralling into it",
          target="enemy_unit"),
]))

LOOK_GROUP = {"base": ("treasures_base", "base:", "legendary treasure, blazing golden glow", "paint"),
              "astra_torment": ("treasures_astra_torment", "astra_torment:", None, None),
              "astra_elight": ("treasures_astra_elight", "astra_elight:", None, None),
              "astra_rev": ("treasures_astra_rev", "astra_rev:", None, None)}
# Worlds Beyond looks keep each set's own theme and style (anime for Hikari Academy).
SET_LOOK_FILES = {"The Starfall": "starfall", "The Moonward Isles": "moonward", "Hikari Academy": "hikari",
                  "The Ashfall Frontier": "ashfall", "The Gaslit Veil": "gaslit", "The Gilded Necropolis": "necropolis",
                  "The Drake Clans": "drakes", "The Hollow Carnival": "carnival", "Neon Verge": "neon", "The Worldspine": "spine"}
ASTRA_LOOK_FILES = {"astra_torment": "astra_torment", "astra_elight": "astra_elight", "astra_rev": "astra_rev",
                    # own packs: the look file has the pack's name
                    "hellbreak": "hellbreak", "forgotten": "forgotten", "voidwar": "voidwar"}

OUT = {"base": "content/base/cards/treasures_batch2.json",
       "beyond": "content/packs/beyond/cards/treasures_batch2.json",
       "astra_torment": "content/packs/astra_torment/cards/treasures_batch2.json",
       "astra_elight": "content/packs/astra_elight/cards/treasures_batch2.json",
       "astra_rev": "content/packs/astra_rev/cards/treasures_batch2.json",
       "hellbreak": "content/packs/hellbreak/cards/treasures_batch2.json",
       "forgotten": "content/packs/forgotten/cards/treasures_batch2.json",
       "voidwar": "content/packs/voidwar/cards/treasures_batch2.json"}
OLD_FILE = "content/base/cards/boss_loot.json"
LOOKS_DIR = "tools/art/themed_looks"

# ---------- build ----------

def _card(pack, region, hue, d):
    c = {"id": "%s:loot_%s" % (pack, d["slug"]), "name": d["name"], "type": d["type"], "cost": d["cost"]}
    if d["type"] in ("unit", "equipment"):
        c["power"] = d["power"]
        c["health"] = d["health"]
        c["keywords"] = d["keywords"]
    if d["type"] == "spell":
        c["speed"] = d["speed"]
        c["effects"] = d["effects"]
        if d.get("target"):
            c["target"] = d["target"]
    else:
        c["abilities"] = d["abilities"]
    if d.get("countdown"):
        c["countdown"] = d["countdown"]
    c["text"] = d["text"]
    c["rarity"] = "legendary"
    if region:
        c["region"] = region
    c["loot"] = True
    c["treasure_style"] = d["style"]
    c["art"] = {"motif": d["motif"], "hue": hue}
    if d["type"] == "unit" or d.get("subtypes"):
        c["subtypes"] = d["subtypes"]
    return c


def build():
    files = {k: [] for k in OUT}
    looks = {}     # look file name -> (prefix, region, theme, style, object_theme, {short id: subject})
    for pack, region, hue, cards in GROUPS:
        for d in cards:
            files[pack].append(everywhere_pass.convert(_card(pack, region, hue, d), "cards"))
            if pack == "base":
                name = "treasures_base"
                src = None
            elif pack == "beyond":
                name = "treasures_" + SET_LOOK_FILES[region]
                src = SET_LOOK_FILES[region]
            else:
                name = "treasures_" + ASTRA_LOOK_FILES[pack]
                src = ASTRA_LOOK_FILES[pack]
            if name not in looks:
                if src is None:
                    head = {"region": "Treasures", "prefix": "base:", "style": "paint",
                            "theme": "legendary treasure, blazing golden glow", "object_theme": ""}
                else:
                    with open(os.path.join(ROOT, LOOKS_DIR, src + ".json"), encoding="utf-8") as f:
                        s = json.load(f)
                    head = {"region": s["region"], "prefix": pack + ":", "style": s.get("style", "paint"),
                            "theme": s.get("theme", "") + ", legendary treasure glow", "object_theme": s.get("object_theme", "")}
                looks[name] = dict(head, champions={}, cards={})
            looks[name]["cards"]["loot_" + d["slug"]] = d["look"]
    return files, looks


def _dump(obj):
    return json.dumps(obj, indent=1, ensure_ascii=False) + "\n"


def _cards_text(cards):
    # One card per line keeps diffs readable.
    lines = ",\n  ".join(json.dumps(c, ensure_ascii=False) for c in cards)
    return '{\n "schema_version": 1,\n "cards": [\n  ' + lines + "\n ]\n}\n"


def _motifs():
    # The Godot pack loader refuses a card whose art motif is not in Vocab.ART_MOTIFS (validate_content does not check).
    import re
    with open(os.path.join(ROOT, "src/content/vocabulary.gd"), encoding="utf-8") as f:
        m = re.search(r"const ART_MOTIFS = \[(.*?)\]", f.read())
    return set(re.findall(r'"([a-z_]+)"', m.group(1))) if m else set()


def check_designs(files):
    problems = []
    motifs = _motifs()
    seen = set()
    names = set()
    per_region = {}
    for pack, cards in files.items():
        for c in cards:
            if c["id"] in seen:
                problems.append("duplicate id " + c["id"])
            seen.add(c["id"])
            if c["name"] in names:
                problems.append("duplicate name " + c["name"])
            names.add(c["name"])
            if len(c["text"]) > 120:
                problems.append("%s text is %d characters" % (c["id"], len(c["text"])))
            if motifs and c["art"]["motif"] not in motifs:
                problems.append("%s unknown art motif %s" % (c["id"], c["art"]["motif"]))
            if c["treasure_style"] not in STYLES:
                problems.append("%s unknown style" % c["id"])
            per_region.setdefault(c.get("region", ""), []).append(c["treasure_style"])
    with open(os.path.join(ROOT, OLD_FILE), encoding="utf-8") as f:
        for c in json.load(f)["cards"]:
            if c["id"] in OLD_STYLES:
                per_region.setdefault("old:" + c.get("region", ""), []).append(OLD_STYLES[c["id"]])
    for region, styles in list(per_region.items()):
        if region.startswith("old:"):
            continue
        all_styles = styles + per_region.get("old:" + region, [])
        if region and len(set(all_styles)) < len(all_styles) - 1:
            problems.append("%s repeats playstyles: %s" % (region, all_styles))
    for region, styles in per_region.items():
        if region.startswith("old:"):
            continue
        base_regions = [g[1] for g in GROUPS if g[0] == "base" and g[1]]
        want = 8 if region == "" else 4 if region in base_regions else 6
        if len(styles) != want:
            problems.append("%s has %d treasures, wants %d" % (region or "regionless", len(styles), want))
        if len(set(styles)) != len(styles):
            problems.append("%s repeats a playstyle: %s" % (region or "regionless", styles))
    return problems


def tag_old(text):
    d = json.loads(text)
    for c in d["cards"]:
        if c["id"] in OLD_STYLES:
            c["treasure_style"] = OLD_STYLES[c["id"]]
    return d


def main():
    check = "--check" in sys.argv
    files, looks = build()
    problems = check_designs(files)
    if problems:
        print("\n".join(problems))
        sys.exit(1)
    want = {}
    for pack, path in OUT.items():
        want[path] = _cards_text(files[pack])
    for name, d in looks.items():
        want[os.path.join(LOOKS_DIR, name + ".json")] = _dump(d)
    with open(os.path.join(ROOT, OLD_FILE), encoding="utf-8") as f:
        old_text = f.read()
    old = tag_old(old_text)
    old_now = json.loads(old_text)
    drift = []
    for path, text in want.items():
        full = os.path.join(ROOT, path)
        have = open(full, encoding="utf-8").read() if os.path.exists(full) else None
        if have != text:
            drift.append(path)
            if not check:
                with open(full, "w", encoding="utf-8") as f:
                    f.write(text)
    if old != old_now:
        drift.append(OLD_FILE)
        if not check:
            with open(os.path.join(ROOT, OLD_FILE), "w", encoding="utf-8") as f:
                f.write(json.dumps(old, indent=2, ensure_ascii=False) + "\n")
    total = sum(len(v) for v in files.values())
    if check:
        if drift:
            print("treasures_batch2 out of date: " + ", ".join(drift))
            sys.exit(1)
        print("treasures_batch2: %d treasures up to date" % total)
    else:
        print("treasures_batch2: %d new treasures, %d files written" % (total, len(drift)))


if __name__ == "__main__":
    main()
