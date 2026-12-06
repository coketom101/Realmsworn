"""Champion support cards for the 60 Worlds Beyond champions (gameplay overhaul Phase 2): four new cards each, built
on that champion's own pack keyword, subtype and tokens (Signal, Abduct, Mutagen, Iai, Blossom, Venom, Foxfire...).
Original designs.

    python tools/support_cards_beyond.py     writes content/packs/beyond/cards/support_overhaul1.json

Each card prints "support_of": <champion id> (AdventureRun._pool: only that champion's runs) and its set as "region".
Picture subjects go to the set's tools/art/themed_looks/<set>.json (low quality art). The JSON is the source of
truth after tuning.
"""
import glob
import json
import os
import sys

from overhaul_cards import (Batch, CONTENT, ab, cmp, cond, create, dmg, draw, grant, heal, op, perm, stacks, summon,
                            temp, when, wording_problems)

B = Batch("beyond", "support_overhaul1", general=False)
OTHER = cond("event_is_other")
REGIONS = {}
for f in glob.glob(os.path.join(CONTENT, "packs", "beyond", "**", "*.json"), recursive=True):
    for ch in json.load(open(f, encoding="utf-8")).get("champions", []):
        REGIONS[ch["id"]] = ch.get("region")
MOTIF = {"The Starfall": "eye", "The Moonward Isles": "moon", "Hikari Academy": "spiral",
         "The Ashfall Frontier": "sun", "The Gaslit Veil": "lantern", "The Gilded Necropolis": "sun"}
TONIC = op("choose_random", options=[[create("beyond:%s_tonic" % t)] for t in ("bitter", "sweet", "fizzy", "smoky")])
ENEMY = cmp({"count": "enemies"}, ">=", 1)


def ctr(name, n=1):
    return op("add_counter", counter=name, amount=n)


def champ(key):
    cid = "beyond:champ_" + key
    B.at(REGIONS[cid], support_of=cid, motif=MOTIF[REGIONS[cid]])


def crush(t="strongest_enemy"):
    return [perm(t, -1, 0), ctr("crushed"),
            op("sequence", conditions=[cmp({"stat": "power", "of": t}, "<=", 0)], effects=[op("kill", target=t)])]


def kw(k):
    return "beyond:" + k


# ================================================================================================ The Starfall
champ("ixa")
B.unit("beacon_tech", "Beacon Tech", 2, 2, 3, [],
       "When summoned: Advance your landmarks 1.",
       [ab("on_summon", [op("advance_countdown", target="all_ally_landmarks", amount=1)])], "common", ["drone"],
       "a small alien technician in a silver suit tuning a glowing antenna beacon in a crater")
B.spell("sky_relay", "Sky Relay", 1, "burst", "Advance your landmarks 1. Draw 1.",
        [op("advance_countdown", target="all_ally_landmarks", amount=1), draw(1)], "common",
        "a beam of green light shooting from a crystal tower up to a waiting starship")
B.unit("spire_warden", "Spire Warden", 4, 4, 5, [],
       "When an allied countdown ends, grant your allies +1|+1.",
       [ab("ally_countdown_completes", [perm("all_allies", 1, 1)])], "rare", ["drone"],
       "a tall drone sentinel standing guard beside a humming signal spire")
B.spell("open_frequency", "Open Frequency", 3, "slow", "Create a Signal Spire in hand. Advance your landmarks 2.",
        [create("beyond:signal_spire"), op("advance_countdown", target="all_ally_landmarks", amount=2)], "rare",
        "an array of alien dishes turning to the sky as rings of light pulse outward")

champ("quorra")
B.unit("tractor_drone", "Tractor Drone", 3, 2, 3, [kw("abduct")], "", [], "common", ["drone"],
       "a disc-shaped drone lifting a startled warrior into the air in a cone of pale light")
B.unit("specimen_keeper", "Specimen Keeper", 2, 2, 3, [],
       "When you capture a unit, grant me +1|+1 and draw 1.",
       [ab("you_capture", [perm("self", 1, 1)]), ab("you_capture", [draw(1)], per_round=1)], "rare", ["alien"],
       "a grey alien archivist tending rows of glowing specimen jars")
B.spell("beam_them_up", "Beam Them Up", 3, "slow", "Capture the strongest enemy follower.",
        [op("capture", target="strongest_enemy_follower")], "rare",
        "a mothership's beam pulling a huge armoured beast off the ground into the clouds")
B.spell("cold_examination", "Cold Examination", 2, "fast", "Give an enemy -2|-0 this round. Draw 1.",
        [temp("chosen", -2, 0), draw(1)], "common",
        "an alien scanner beam passing over a frozen warrior in a lab", target="enemy_unit")

champ("nnel")
B.unit("splice_larva", "Splice Larva", 1, 2, 1, [kw("mutagen")], "", [], "common", ["alien"],
       "a glowing alien larva splitting its shell as new limbs sprout")
B.spell("forced_mutation", "Forced Mutation", 2, "fast", "Grant an ally +2|+2 and a random keyword.",
        [perm("chosen", 2, 2), op("choose_random", options=[[grant("chosen", k)] for k in
                                                            ("tough", "quick_attack", "overwhelm", "lifesteal",
                                                             "regeneration", "spellshield")])], "common",
        "a needle of green light injecting an alien soldier who grows plates of armour", target="ally_unit")
B.unit("gene_shaper", "Gene Shaper", 3, 3, 4, [],
       "Round Start: Grant your weakest ally +1|+1 and a random keyword.",
       [ab("round_start", [perm("weakest_ally", 1, 1), op("choose_random", options=[[grant("weakest_ally", k)] for k in
                                                                                 ("tough", "quick_attack", "overwhelm",
                                                                                  "lifesteal", "regeneration")])])],
       "rare", ["alien"], "a many-armed alien scientist shaping a creature of living clay in a glowing vat")
B.unit("apex_brood", "Apex Brood", 5, 5, 5, [kw("mutagen"), "overwhelm"],
       "When summoned: Grant your other allies +1|+1.",
       [ab("on_summon", [perm("other_allies", 1, 1)])], "rare", ["alien"],
       "a huge armoured alien queen rising from a pool of green ooze")

champ("seskra")
B.unit("spore_drifter", "Spore Drifter", 2, 2, 2, [],
       "When summoned: Infest the strongest enemy.",
       [ab("on_summon", [grant("strongest_enemy", kw("infest"))], [ENEMY])], "common", ["alien"],
       "a floating alien pod puffing clouds of glowing spores")
B.spell("hatching_season", "Spore Season", 3, "slow", "Infest all enemies.",
        [grant("all_enemies", kw("infest"))], "rare",
        "glowing egg sacs cracking open across a battlefield under an alien moon")
B.unit("skitter_matron", "Skitter Matron", 3, 3, 4, [],
       "When an infested enemy dies, summon a Skitterling.",
       [ab("enemy_dies", [summon("beyond:skitterling")], [cond("event_unit_has_keyword", keyword=kw("infest"))])],
       "rare", ["alien"], "a broad alien mother insect guarding a nest of skittering young")
B.spell("spore_burst", "Spore Burst", 2, "fast", "Deal 2 to an enemy and Infest it.",
        [dmg("chosen", 2), grant("chosen", kw("infest"))], "common",
        "a pod bursting in a cloud of glowing spores over a warrior", target="enemy_unit")

champ("velorrun")
B.unit("gravity_well", "Gravity Well Drone", 3, 2, 4, [],
       "When summoned: Crush the strongest enemy.",
       [ab("on_summon", crush(), [ENEMY])], "common", ["drone"],
       "a black drone sphere bending the light around it, pulling stones into orbit")
B.spell("tidal_pull", "Tidal Pull", 2, "fast", "Give an enemy -2|-0 for good. Draw 1.",
        [perm("chosen", -2, 0), draw(1)], "common",
        "a warrior bowed down to the ground under a crushing purple gravity field", target="enemy_unit")
B.unit("orbit_keeper", "Orbit Keeper", 4, 4, 5, [],
       "Round End: Crush the strongest enemy.",
       [ab("round_end", crush(), [ENEMY])], "rare", ["alien"],
       "a tall alien astronomer with rocks orbiting its raised hands")
B.spell("collapse", "Collapse", 4, "slow", "Give all enemies -1|-0 for good. Crush the strongest enemy.",
        [perm("all_enemies", -1, 0)] + crush(), "rare",
        "a black star collapsing in on itself and dragging a battlefield inward")

champ("oxx")
B.unit("star_grazer", "Star Grazer", 2, 2, 4, [],
       "Round End: If you have unspent mana, grant me +1|+1.",
       [ab("round_end", [perm("self", 1, 1)], [cmp({"count": "mana"}, ">=", 1)])], "common", ["alien"],
       "a gentle huge-mouthed alien grazing on drifting starlight")
B.spell("fasting_rite", "Fasting Rite", 1, "burst", "Grant an ally +2|+2. Refill 1 mana.",
        [perm("chosen", 2, 2), op("refill_mana", amount=1)], "common",
        "an alien beast curled asleep inside a glowing ring of runes", target="ally_unit")
B.unit("void_gorger", "Void Gorger", 6, 6, 7, ["overwhelm"],
       "When summoned: Grant your other allies +1|+1.",
       [ab("on_summon", [perm("other_allies", 1, 1)])], "rare", ["alien"],
       "a colossal alien maw swallowing a falling comet")
B.spell("feast_on_stars", "Feast on Stars", 3, "slow", "Grant your allies +1|+2.",
        [perm("all_allies", 1, 2)], "rare",
        "a pack of alien beasts drinking light from a shower of falling stars")

champ("kessa")
B.unit("vat_attendant", "Vat Attendant", 2, 2, 3, [],
       "When summoned: Create a copy of your weakest other ally in hand.",
       [ab("on_summon", [op("create_copy", target="weakest_other_ally")], [cmp({"count": "allies"}, ">=", 2)])], "common", ["alien"],
       "an alien in a lab coat lifting a dripping clone out of a glass vat")
B.spell("mirror_serum", "Mirror Serum", 2, "fast", "Create a copy of an ally in hand. Draw 1.",
        [op("create_copy", target="chosen"), draw(1)], "rare",
        "a vial of silver liquid splitting a soldier into two shining twins", target="ally_unit")
B.unit("stable_clone", "Stable Clone", 3, 4, 3, [],
       "When an Ephemeral ally dies, grant me +1|+1.",
       [ab("ally_dies", [perm("self", 1, 1)], [cond("event_unit_has_keyword", keyword="ephemeral")])], "common",
       ["alien"], "a clone soldier whose body flickers between solid and glass")
B.unit("hundred_hands", "Vat Matron", 5, 4, 6, [],
       "When you play another follower, summon an Ephemeral copy of it.",
       [ab("card_played", [op("summon_copy", ephemeral=True), ctr("clones")],
           [cond("event_card_type", card_type="unit"), cond("not", condition=cond("event_card_is_champion"))])],
       "rare", ["alien"],
        "a long row of identical alien soldiers stepping out of glowing vats")

champ("ulshen")
B.unit("field_xenologist", "Field Xenologist", 3, 2, 4, [kw("study")], "", [], "common", ["alien"],
       "a grey alien scholar sketching a frightened knight in a glowing notebook")
B.spell("dissect_tactics", "Dissect Tactics", 2, "burst", "Create a copy of the strongest enemy in hand. It costs 1 less.",
        [op("create_copy", target="strongest_enemy"), op("reduce_cost", cards="newest_hand_card", amount=1)], "rare",
        "a holographic diagram of an enemy warrior spinning over an alien table")
B.unit("archive_curator", "Archive Curator", 4, 3, 5, [],
       "Round Start: The costliest card in your hand costs 1 less.",
       [ab("round_start", [op("reduce_cost", cards="costliest_hand_card", amount=1)])], "rare", ["alien"],
       "an alien librarian among shelves of glowing captured memories")
B.spell("probe_mind", "Probe Mind", 1, "burst", "Steal 2 random cards from the enemy deck.",
        [op("steal_card", **{"from": "deck", "amount": 2})], "common",
        "a thin beam of light reaching from an alien's eye into a sleeping soldier's mind")

champ("vrell")
B.unit("needle_drone", "Needle Drone", 1, 2, 1, [kw("hive"), "quick_attack"], "", [], "common", ["drone"],
       "a small insect drone with needle legs darting through the air")
B.unit("plated_drone", "Plated Drone", 3, 2, 5, [kw("hive"), "tough"],
       "When summoned: Grant your Drones +0|+1.",
       [ab("on_summon", [perm("all_allies", 0, 1, with_subtype="drone")])], "common", ["drone"],
       "a heavy beetle drone covered in overlapping armour plates")
B.spell("hive_call", "Hive Call", 2, "fast", "Grant your Drones +1|+1. Draw 1.",
        [perm("all_allies", 1, 1, with_subtype="drone"), draw(1)], "common",
        "a swarm of insect drones answering a pulsing purple signal")
B.unit("brood_overseer", "Brood Overseer", 4, 4, 4, [kw("hive")],
       "When an allied Drone dies, grant your allies +1|+0.",
       [ab("ally_dies", [perm("all_allies", 1, 0)], [cond("event_card_subtype", subtype="drone")])], "rare", ["drone"],
       "a towering insect drone queen directing her swarm from a hive spire")

champ("aunee")
B.unit("dawn_acolyte", "Dawn Acolyte", 2, 2, 3, [],
       "When summoned: Grant your strongest ally +2|+0.",
       [ab("on_summon", [perm("strongest_ally", 2, 0)])], "common", ["alien"],
       "a glowing alien acolyte lifting a sphere of light over her head")
B.spell("starlit_ascent", "Starlit Ascent", 3, "fast", "Grant an ally +3|+2 and Elusive.",
        [perm("chosen", 3, 2), grant("chosen", "elusive")], "rare",
        "a warrior rising into the sky wrapped in starlight", target="ally_unit")
B.unit("radiant_choir", "Radiant Choir", 4, 3, 5, [],
       "Round Start: Grant your strongest ally +1|+1.",
       [ab("round_start", [perm("strongest_ally", 1, 1)])], "rare", ["alien"],
       "a choir of luminous alien singers floating in a ring of light")
B.spell("lift_the_worthy", "Lift the Worthy", 1, "burst", "Grant an ally +2|+0. Draw 1.",
        [perm("chosen", 2, 0), draw(1)], "common",
        "a hand of light lifting a small warrior up toward the stars", target="ally_unit")

# ================================================================================================ The Moonward Isles
champ("hayato")
B.unit("rain_sentry", "Rain Sentry", 2, 2, 3, [kw("iai")], "", [], "common", ["samurai"],
       "a young samurai in a straw hat waiting with his hand on his sword in the rain")
B.spell("still_blade", "Still Blade", 1, "burst", "Grant an ally Iai and +0|+2 this round.",
        [grant("chosen", kw("iai"), "round"), temp("chosen", 0, 2)], "common",
        "a sheathed katana glistening with raindrops", target="ally_unit")
B.unit("dojo_elder", "Dojo Elder", 4, 3, 6, [kw("iai")],
       "When an ally blocks, grant it +1|+1.",
       [ab("ally_blocks", [perm("event_unit", 1, 1)])], "rare", ["samurai"],
       "an old swordmaster kneeling calmly in a rain-soaked dojo courtyard")
B.spell("rain_of_steel", "Rain of Steel", 3, "fast", "Grant your allies +1|+1 and Iai this round.",
        [perm("all_allies", 1, 1), grant("all_allies", kw("iai"), "round")], "rare",
        "a line of samurai drawing their blades as one through falling rain")

champ("chiyo")
B.unit("sakura_dancer", "Sakura Dancer", 2, 2, 2, [kw("blossom")],
       "When summoned: Summon a Petal Spirit.",
       [ab("on_summon", [summon("beyond:petal_spirit")])], "common", ["yokai"],
       "a dancer in a pink kimono spinning in a storm of cherry petals")
B.spell("spring_gust", "Spring Gust", 2, "fast", "Summon 2 Petal Spirits.",
        [summon("beyond:petal_spirit", 2)], "common",
        "a gust of wind carrying glowing cherry petals that take the shape of little spirits")
B.unit("garden_spirit", "Garden Spirit", 3, 3, 4, [kw("blossom")],
       "When an ally dies, deal 1 to the enemy Nexus.",
       [ab("ally_dies", [dmg("enemy_nexus", 1)])], "rare", ["yokai"],
       "a gentle tree spirit with branches full of cherry blossom")
B.spell("hanami_night", "Hanami Night", 3, "slow", "Grant your allies Blossom and +1|+1.",
        [grant("all_allies", kw("blossom")), perm("all_allies", 1, 1)], "rare",
        "lanterns glowing under cherry trees in full bloom at night")

champ("kuroha")
B.unit("roof_runner", "Roof Runner", 2, 3, 2, [kw("ambush"), "elusive"], "", [], "common", ["samurai"],
       "a masked shinobi leaping across moonlit temple rooftops")
B.unit("smoke_adept", "Smoke Adept", 3, 4, 3, [kw("ambush"), "lurk"],
       "When summoned: Grant me Elusive this round.",
       [ab("on_summon", [grant("self", "elusive", "round")])], "common", ["samurai"],
       "a shinobi vanishing into a puff of grey smoke")
B.spell("hidden_blades", "Hidden Blades", 2, "fast", "Deal 3 to an enemy.",
        [dmg("chosen", 3)], "common",
        "a spray of throwing stars glinting in the dark", target="enemy_unit")
B.unit("night_master", "Night Master", 5, 6, 4, [kw("ambush"), "elusive"],
       "When I strike the enemy Nexus, draw 1.",
       [ab("on_nexus_strike", [draw(1)], per_round=1)], "rare", ["samurai"],
       "a shinobi master crouched on a temple roof under a full moon")

champ("tomoe")
B.unit("crane_student", "Crane Student", 2, 3, 2, [kw("duel")], "", [], "common", ["samurai"],
       "a young swordswoman in white robes in a crane-like stance")
B.spell("formal_challenge", "Formal Challenge", 1, "fast", "Your strongest ally duels an enemy.",
        [op("duel", target="chosen")], "common",
        "a white glove thrown on a wooden dojo floor", target="enemy_unit")
B.unit("duel_master", "Duel Master", 4, 4, 5, [kw("duel")],
       "When an ally wins a duel, draw 1.",
       [ab("ally_wins_duel", [draw(1)], per_round=1)], "rare", ["samurai"],
       "an elegant swordsmistress sheathing her blade after a duel")
B.spell("crane_wing_guard", "Crane-Wing Guard", 1, "burst", "Grant an ally +1|+3 this round.",
        [temp("chosen", 1, 3)], "common",
        "a samurai raising her sleeve like a crane's wing to turn a blow", target="ally_unit")

champ("sumi")
B.unit("ink_wisp", "Ink Wisp", 1, 1, 2, [kw("inked")], "", [], "common", ["yokai"],
       "a little spirit made of swirling black ink")
B.spell("quick_sketch", "Quick Sketch", 1, "burst", "Summon an Ink Sketch. Draw 1.",
        [summon("beyond:ink_sketch"), draw(1)], "common",
        "a brush painting a small ink creature that steps off the paper")
B.unit("scroll_master", "Scroll Master", 4, 3, 5, [kw("inked")],
       "When you cast a spell, grant your Inked allies +0|+1.",
       [ab("spell_cast", [perm("all_allies", 0, 1, with_keyword=kw("inked"))])], "rare", ["yokai"],
       "an old painter unrolling a scroll from which ink animals leap")
B.spell("ink_flood_scroll", "Spilled Inkstone", 3, "slow", "Summon 3 Ink Sketches.",
        [summon("beyond:ink_sketch", 3)], "rare",
        "an inkstone tipping over as a wave of ink creatures pours out")

champ("daigo")
B.unit("drum_student", "Drum Student", 2, 2, 3, [kw("drumbeat")],
       "When summoned: Beat 1 on your allies.",
       [ab("on_summon", [stacks("all_allies", kw("drumbeat"), 1)])], "common", ["samurai"],
       "a young drummer pounding a taiko drum at a festival")
B.spell("thunder_roll", "Thunder Roll", 1, "fast", "Beat 2 on an ally.",
        [stacks("chosen", kw("drumbeat"), 2), temp("chosen", 1, 1)], "common",
        "lightning striking a great taiko drum", target="ally_unit")
B.unit("oni_taiko", "Oni Taiko Master", 5, 5, 5, [kw("drumbeat")],
       "Round Start: Beat 1 on your allies.",
       [ab("round_start", [stacks("all_allies", kw("drumbeat"), 1)])], "rare", ["samurai"],
       "a huge horned drummer beating a thunder drum on a mountain")
B.spell("war_rhythm", "Taiko Rhythm", 3, "slow", "Beat 2 on your allies.",
        [stacks("all_allies", kw("drumbeat"), 2)], "rare",
        "a line of samurai marching to the beat of war drums")

champ("hisoka")
B.unit("wind_kite", "Wind Kite", 2, 2, 2, [kw("gust"), "elusive"], "", [], "common", ["yokai"],
       "a living paper kite yokai riding a strong wind")
B.spell("whirlwind", "Whirlwind", 3, "fast", "Return the weakest enemy to hand. Draw 1.",
        [op("recall", target="weakest_enemy"), draw(1)], "common",
        "a spinning whirlwind lifting a warrior off the ground")
B.unit("storm_monk", "Storm Monk", 4, 3, 5, ["elusive"],
       "When summoned: Grant your other allies Elusive this round.",
       [ab("on_summon", [grant("other_allies", "elusive", "round")])], "rare", ["yokai"],
       "a monk floating cross-legged in the eye of a storm")
B.spell("tailwind", "Tailwind", 1, "burst", "Grant an ally +2|+0 and Elusive this round.",
        [temp("chosen", 2, 0), grant("chosen", "elusive", "round")], "common",
        "a warrior leaping forward carried by a gust of wind and leaves", target="ally_unit")

champ("tsubaki")
B.unit("fox_lantern", "Fox Lantern", 2, 2, 3, [],
       "When summoned: Light 2 Foxfire on the strongest enemy.",
       [ab("on_summon", [stacks("strongest_enemy", kw("foxfire"), 2), ctr("foxfire_lit", 2)], [ENEMY])], "common",
       ["yokai"], "a little fox spirit carrying a paper lantern with a blue flame")
B.spell("wisp_trail", "Wisp Trail", 2, "fast", "Light 2 Foxfire on an enemy. Draw 1.",
        [stacks("chosen", kw("foxfire"), 2), ctr("foxfire_lit", 2), draw(1)], "common",
        "a trail of floating blue wisps winding through a dark forest", target="enemy_unit")
B.unit("nine_tail_elder", "Nine-Tail Elder", 5, 4, 6, ["elusive"],
       "Round Start: Light 1 Foxfire on all enemies.",
       [ab("round_start", [stacks("all_enemies", kw("foxfire"), 1), ctr("foxfire_lit")], [ENEMY])], "rare",
       ["yokai"], "an ancient white fox with nine glowing tails")
B.spell("lantern_festival", "Lantern Festival", 3, "slow", "Light 2 Foxfire on all enemies.",
        [stacks("all_enemies", kw("foxfire"), 2), ctr("foxfire_lit", 2)], "rare",
        "hundreds of blue fox lanterns floating over a night festival")

champ("hanae")
B.unit("tea_attendant", "Tea Attendant", 1, 1, 3, [kw("serenity")],
       "When summoned: Grant your weakest ally +0|+2.",
       [ab("on_summon", [perm("weakest_ally", 0, 2)])], "common", ["samurai"],
       "a quiet tea server kneeling in a tea house")
B.spell("quiet_moment", "Quiet Moment", 2, "burst", "Heal your allies 2 and grant them +0|+1.",
        [heal("all_allies", 2), perm("all_allies", 0, 1)], "common",
        "a cup of green tea steaming in a peaceful garden")
B.unit("garden_guardian", "Garden Guardian", 4, 3, 6, [kw("serenity")],
       "Round End: If you didn't attack this round, grant your allies +1|+0.",
       [ab("round_end", [perm("all_allies", 1, 0)], [cond("not", condition=cond("counter_at_least", counter="attacks_round", value=1))])], "rare",
       ["samurai"], "a samurai guarding a tranquil stone garden")
B.spell("still_pond", "Still Pond", 3, "slow", "Grant your allies Serenity and +1|+1.",
        [grant("all_allies", kw("serenity")), perm("all_allies", 1, 1)], "rare",
        "a perfectly still pond reflecting a full moon")

champ("kenzo")
B.unit("bonsai_keeper", "Bonsai Keeper", 2, 2, 3, [kw("prune")], "", [], "common", ["samurai"],
       "an old gardener trimming a tiny bonsai tree")
B.spell("careful_trim", "Careful Trim", 1, "burst", "Deal 1 to an ally, then grant it +2|+3.",
        [dmg("chosen", 1), perm("chosen", 2, 3)], "common",
        "garden shears snipping a twig from a glowing bonsai", target="ally_unit")
B.unit("grove_elder", "Grove Elder", 4, 3, 6, [kw("prune")],
       "Round Start: Prune your weakest ally.",
       [ab("round_start", [dmg("weakest_ally", 1), perm("weakest_ally", 1, 2)])], "rare", ["samurai"],
       "a venerable gardener among ancient pines")
B.spell("spring_growth", "Spring Growth", 3, "slow", "Deal 1 to your allies, then grant them +1|+2.",
        [dmg("all_allies", 1), perm("all_allies", 1, 2)], "rare",
        "new green shoots bursting from old pine branches in spring")

# ================================================================================================ Hikari Academy
champ("hoshi")
B.unit("library_aide", "Library Aide", 2, 2, 3, [kw("seal")], "", [], "common", ["student"],
       "a student librarian holding a glowing sealed book")
B.spell("binding_charm", "Binding Charm", 2, "fast", "Stun an enemy. Draw 1.",
        [op("stun", target="chosen"), draw(1)], "common",
        "a paper charm slapped on a monster, glowing with sealing script", target="enemy_unit")
B.unit("seal_prefect", "Seal Prefect", 4, 4, 4, [kw("seal"), "challenger"],
       "When I kill a unit, grant me +1|+1.",
       [ab("on_kill", [perm("self", 1, 1)])], "rare", ["student"],
       "a stern prefect with glowing sealing circles around her wrists")
B.spell("open_the_archive", "Open the Archive", 2, "slow", "Create a copy of the strongest enemy in hand.",
        [op("create_copy", target="strongest_enemy")], "rare",
        "a huge book opening as captured creatures glow inside its pages")

champ("haru")
B.unit("new_friend", "New Friend", 1, 1, 2, [kw("bonded")], "", [], "common", ["student"],
       "a shy student waving hello in a school hallway")
B.unit("club_captain", "Club Captain", 3, 3, 3, [kw("bonded")],
       "When summoned: Grant your other allies +1|+0.",
       [ab("on_summon", [perm("other_allies", 1, 0)])], "common", ["student"],
       "a cheerful club captain rallying her friends after school")
B.spell("pinky_promise", "Pinky Promise", 1, "burst", "Grant an ally +1|+1 and your champions +1|+1.",
        [perm("chosen", 1, 1), perm("ally_champions", 1, 1)], "common",
        "two students linking little fingers under a cherry tree", target="ally_unit")
B.spell("festival_together", "School Festival", 4, "slow", "Grant your allies +2|+2.",
        [perm("all_allies", 2, 2)], "rare",
        "students celebrating together at a school festival with lanterns")

champ("kaiden")
B.unit("signal_cadet", "Signal Cadet", 2, 2, 2, [kw("kindle")],
       "When summoned: Grant your champions +1|+1.",
       [ab("on_summon", [perm("ally_champions", 1, 1)])], "common", ["student"],
       "a student cadet holding up a glowing signal light")
B.spell("flare_of_dawn", "Flare of Dawn", 2, "fast", "Deal 2 to an enemy. Grant your champions +1|+0.",
        [dmg("chosen", 2), perm("ally_champions", 1, 0)], "common",
        "a beam of morning light shooting from a student's hand", target="enemy_unit")
B.unit("guardian_mech", "Guardian Mech", 5, 5, 6, ["tough"],
       "When an ally dies, grant me +1|+0.",
       [ab("ally_dies", [perm("self", 1, 0)])], "rare", ["mecha"],
       "a tall white guardian robot standing over a school rooftop")
B.spell("henshin", "Transformation Spark", 3, "fast", "Grant an ally +4|+4 this round.",
        [temp("chosen", 4, 4)], "rare",
        "a student glowing with light as armour forms around him", target="ally_unit")

champ("koharu")
B.unit("baton_runner", "Baton Runner", 1, 2, 1, [kw("momentum")], "", [], "common", ["student"],
       "a sprinter passing a baton in a school relay race")
B.spell("warm_up_lap", "Warm-Up Lap", 0, "burst", "Grant an ally +1|+0 this round. Draw 1.",
        [temp("chosen", 1, 0), draw(1)], "common",
        "students jogging around a school track at sunrise", target="ally_unit")
B.unit("star_striker", "Star Striker", 3, 3, 3, [kw("momentum")],
       "When summoned: Grant your other allies +1|+0 this round.",
       [ab("on_summon", [temp("other_allies", 1, 0)])], "rare", ["student"],
       "a football striker kicking a ball that blazes like a comet")
B.spell("final_sprint", "Final Sprint", 3, "fast", "Grant your allies +1|+1 for each other card you played this round, up to 2.",
        [perm("all_allies", {"min": [2, {"counter": "cards_played_round"}]},
              {"min": [2, {"counter": "cards_played_round"}]})], "rare",
        "a runner breaking the finish line tape in a burst of light")

champ("takumi")
B.equipment("cadet_practice_frame", "Cadet Frame", 2, 2, 2, [kw("pilot")], "", [], "common",
            "a light training mecha arm on a hangar rack")
B.unit("deck_mechanic", "Deck Mechanic", 2, 2, 3, [],
       "When summoned: Create a Training Frame in hand.",
       [ab("on_summon", [create("beyond:training_frame")])], "common", ["mecha"],
       "a mechanic student wiping oil off her face in a mecha hangar")
B.unit("hangar_chief", "Hangar Chief", 4, 3, 5, [],
       "When you equip an ally, grant it +1|+1.",
       [ab("ally_equipped", [perm("event_unit", 1, 1)])], "rare", ["mecha"],
       "a hangar chief with a wrench directing huge robot suits")
B.equipment("overdrive_core", "Overdrive Core", 4, 3, 3, [kw("pilot"), "overwhelm"], "", [], "rare",
            "a glowing reactor core fitted into a mecha chest")

champ("tokiko")
B.unit("loop_student", "Loop Student", 2, 3, 2, [kw("rewind")], "", [], "common", ["student"],
       "a student surrounded by ghostly clock hands")
B.spell("second_chance", "Second Chance", 2, "burst", "Grant an ally Rewind and +1|+1.",
        [grant("chosen", kw("rewind")), perm("chosen", 1, 1)], "common",
        "a pocket watch spinning backwards in a student's palm", target="ally_unit")
B.unit("tower_timekeeper", "Tower Timekeeper", 4, 3, 5, [kw("rewind")],
       "When an ally dies, grant your strongest ally +1|+0.",
       [ab("ally_dies", [perm("strongest_ally", 1, 0)])], "rare", ["student"],
       "a student atop a clock tower holding back the great clock hands")
B.spell("groundhog_day", "Same Day Again", 2, "slow", "Grant your allies Rewind.",
        [grant("all_allies", kw("rewind"))], "rare",
        "the same school morning repeating in overlapping ghostly images")

champ("ayame")
B.unit("hall_patrol", "Hall Patrol", 2, 2, 3, [],
       "When summoned: Give the weakest enemy Detention.",
       [ab("on_summon", [grant("weakest_enemy", kw("detention")), ctr("detentions")], [ENEMY])], "common",
       ["student"], "a strict student with an armband patrolling the hallway")
B.spell("after_school", "After School", 2, "fast", "Give an enemy Detention. Draw 1.",
        [grant("chosen", kw("detention")), ctr("detentions"), draw(1)], "common",
        "an empty classroom at sunset with one chair turned to the wall", target="enemy_unit")
B.unit("discipline_chair", "Discipline Chair", 4, 4, 5, [],
       "Round Start: Give the strongest enemy Detention.",
       [ab("round_start", [grant("strongest_enemy", kw("detention")), ctr("detentions")], [ENEMY])], "rare",
       ["student"], "the head of the discipline committee with folded arms")
B.spell("school_rules", "School Rules", 3, "slow", "Give all enemies Detention.",
        [grant("all_enemies", kw("detention")), ctr("detentions", 2)], "rare",
        "a long scroll of school rules unrolling over a stunned crowd")

champ("kyo")
B.unit("spoon_twister", "Spoon Twister", 1, 1, 2, [kw("psi")], "", [], "common", ["student"],
       "a student bending a spoon with a glowing finger")
B.spell("mind_push", "Mind Push", 1, "burst", "Give an enemy -3|-0 this round.",
        [temp("chosen", -3, 0)], "common",
        "a student pushing back a monster with a wave of psychic force", target="enemy_unit")
B.unit("psychic_senior", "Psychic Senior", 4, 3, 5, [kw("psi")],
       "Round Start: Give the strongest enemy -2|-0 this round.",
       [ab("round_start", [temp("strongest_enemy", -2, 0)], [ENEMY])], "rare", ["student"],
       "a senior student floating desks around her with her mind")
B.spell("mass_suggestion", "Mass Suggestion", 3, "fast", "Give all enemies -2|-0 this round. Draw 1.",
        [temp("all_enemies", -2, 0), draw(1)], "rare",
        "a whole crowd of monsters dazed by a pulse of purple psychic light")

champ("reiko")
B.unit("council_clerk", "Council Clerk", 1, 1, 2, [kw("council")], "", [], "common", ["student"],
       "a student council clerk carrying stacks of paperwork")
B.unit("council_whip", "Council Whip", 3, 3, 3, [kw("council")],
       "When summoned: Grant your other Council allies +1|+1.",
       [ab("on_summon", [perm("other_allies", 1, 1, with_keyword=kw("council"))])], "common", ["student"],
       "a sharp student council member slamming a gavel")
B.spell("council_motion", "Council Motion", 2, "fast", "Grant your allies +1|+1. Draw 1 if you have 3+ allies.",
        [perm("all_allies", 1, 1), when(draw(1), cmp({"count": "allies"}, ">=", 3))], "rare",
        "student council members raising their hands for a vote")
B.unit("council_president", "Council Chair", 5, 4, 6, [kw("council")],
       "Round Start: Grant your Council allies +1|+0.",
       [ab("round_start", [perm("all_allies", 1, 0, with_keyword=kw("council"))])], "rare", ["student"],
       "a commanding student council president standing before a tall window")

champ("rin")
B.unit("pawn_runner", "Pawn Runner", 1, 2, 1, [kw("promote")], "", [], "common", ["student"],
       "a student dressed as a shogi pawn racing across a game board")
B.spell("knights_jump", "Bishop's Path", 2, "fast", "Grant an ally Elusive and Promote this round.",
        [grant("chosen", "elusive", "round"), grant("chosen", kw("promote"))], "common",
        "a glowing shogi piece leaping diagonally across a board", target="ally_unit")
B.unit("silver_lancer", "Silver Lancer", 3, 3, 3, [kw("promote"), "elusive"], "", [], "rare", ["student"],
       "a student shogi club ace holding a silver piece")
B.spell("checkmate_line", "Endgame Push", 3, "slow", "Grant your allies Promote and +1|+0.",
        [grant("all_allies", kw("promote")), perm("all_allies", 1, 0)], "rare",
        "a shogi board where every piece glows and moves forward")

# ================================================================================================ The Ashfall Frontier
champ("ezra")
B.unit("night_deputy", "Night Deputy", 3, 2, 4, [kw("lockup")], "", [], "common", ["lawman"],
       "a deputy with a lantern and a ring of keys on a dusty street")
B.spell("posse_call", "Posse Call", 2, "fast", "Grant your Lawmen +1|+1. Draw 1.",
        [perm("all_allies", 1, 1, with_subtype="lawman"), draw(1)], "common",
        "a sheriff ringing a bell as riders gather outside the jailhouse")
B.unit("hanging_judge", "Circuit Judge", 4, 4, 5, [],
       "When you capture a unit, grant your allies +1|+0.",
       [ab("you_capture", [perm("all_allies", 1, 0)])], "rare", ["lawman"],
       "a stern frontier judge with a gavel in a wooden courthouse")
B.spell("lock_them_up", "Lock Them Up", 3, "slow", "Capture an enemy follower.",
        [op("capture", target="strongest_enemy_follower")], "rare",
        "an iron jail door slamming shut on an outlaw")

champ("grady")
B.unit("fuse_runner", "Fuse Runner", 2, 3, 2, [],
       "When summoned: Create a Light the Fuse in hand.",
       [ab("on_summon", [create("beyond:light_the_fuse")])], "common", ["outlaw"],
       "an outlaw running with a lit stick of dynamite")
B.spell("short_fuse", "Short Fuse", 1, "burst", "Grant an ally Fuse 1 and +2|+0.",
        [stacks("chosen", kw("fuse"), 1), perm("chosen", 2, 0)], "common",
        "a short sizzling fuse burning toward a powder keg", target="ally_unit")
B.unit("blast_foreman", "Blast Foreman", 4, 4, 4, [],
       "When an ally dies, deal 1 to all enemies.",
       [ab("ally_dies", [dmg("all_enemies", 1)])], "rare", ["outlaw"],
       "a mining foreman with a detonator plunger in a canyon")
B.spell("powder_keg", "Powder Keg", 3, "fast", "Deal 2 to all enemies.",
        [dmg("all_enemies", 2)], "rare",
        "a powder keg exploding in a canyon in a ball of fire")

champ("jed")
B.unit("gold_panner", "Gold Panner", 1, 1, 3, [kw("prospect")], "", [], "common", ["outlaw"],
       "an old prospector panning for gold in a river")
B.spell("strike_it_rich", "Strike It Rich", 1, "burst", "Create 2 Gold Nuggets in hand.",
        [create("beyond:gold_nugget", 2)], "common",
        "a pickaxe breaking open a wall of glittering gold")
B.unit("boomtown_boss", "Boomtown Boss", 5, 5, 6, [kw("prospect")],
       "When summoned: Refill 2 mana.",
       [ab("on_summon", [op("refill_mana", amount=2)])], "rare", ["outlaw"],
       "a wealthy mine owner in a fine coat counting gold")
B.spell("claim_jump", "Claim Jump", 3, "slow", "Gain 1 mana gem. Draw 1.",
        [op("gain_gem", amount=1), draw(1)], "rare",
        "a wooden claim stake hammered into rich ground")

champ("mae")
B.unit("tin_can_shot", "Tin-Can Shooter", 1, 2, 1, [kw("quickdraw")], "", [], "common", ["outlaw"],
       "a young gunslinger shooting tin cans off a fence")
B.spell("fan_six", "Six Shots", 3, "fast", "Deal 1 to a random enemy six times.",
        [op("repeat", times=6, effects=[dmg("random_enemy", 1)])], "rare",
        "a revolver firing six flashes of light in a blur")
B.unit("duelist_mae", "Noon Duelist", 4, 4, 4, [kw("quickdraw"), "quick_attack"],
       "When summoned: Deal 2 to the strongest enemy.",
       [ab("on_summon", [dmg("strongest_enemy", 2)], [ENEMY])], "rare", ["outlaw"],
       "a gunslinger in a long coat at high noon, hand over her holster")
B.spell("warning_shot", "Warning Shot", 1, "burst", "Deal 1 to an enemy. Draw 1.",
        [dmg("chosen", 1), draw(1)], "common",
        "a bullet kicking up dust at a bandit's feet", target="enemy_unit")

champ("wren")
B.unit("wild_foal", "Wild Foal", 1, 2, 1, [kw("stampede")], "", [], "common", ["beast"],
       "a wild young horse galloping across the plains")
B.unit("herd_bull", "Herd Bull", 4, 5, 4, [kw("stampede"), "overwhelm"], "", [], "common", ["beast"],
       "a huge longhorn bull charging through dust")
B.spell("round_up", "Round Up", 2, "fast", "Grant your Beasts +1|+1. Draw 1.",
        [perm("all_allies", 1, 1, with_subtype="beast"), draw(1)], "common",
        "a cowgirl swinging a lasso over a running herd")
B.unit("trail_drover", "Trail Drover", 3, 3, 4, [],
       "When I attack: Grant attacking allies +1|+1 this round.",
       [ab("on_attack", [temp("attacking_allies", 1, 1)])], "rare", ["outlaw"],
       "a drover on horseback leading cattle through a dusty canyon")

champ("odessa")
B.unit("pit_viper", "Pit Viper", 1, 2, 1, [],
       "When summoned: Give the strongest enemy 1 Venom.",
       [ab("on_summon", [stacks("strongest_enemy", kw("venom"), 1), ctr("envenomed")], [ENEMY])], "common",
       ["beast"], "a coiled rattlesnake rattling its tail on a sunbaked rock")
B.spell("bad_medicine", "Bad Medicine", 2, "fast", "Give an enemy 2 Venom. Draw 1.",
        [stacks("chosen", kw("venom"), 2), ctr("envenomed", 2), draw(1)], "common",
        "a green bottle of venom with a snake on the label", target="enemy_unit")
B.unit("viper_queen", "Viper Queen", 4, 3, 5, [],
       "Round Start: Give all enemies 1 Venom.",
       [ab("round_start", [stacks("all_enemies", kw("venom"), 1), ctr("envenomed")], [ENEMY])], "rare",
       ["beast"], "a huge cobra coiled around a cattle skull in the desert")
B.spell("snake_pit_spell", "Nest of Rattlers", 3, "slow", "Give all enemies 2 Venom.",
        [stacks("all_enemies", kw("venom"), 2), ctr("envenomed", 2)], "rare",
        "a pit full of rattlesnakes in an abandoned mine")

champ("hosea")
B.unit("track_layer", "Track Layer", 2, 2, 3, [kw("rails")], "", [], "common", ["outlaw"],
       "a railroad worker hammering a spike in the desert")
B.spell("full_steam", "Full Steam", 1, "burst", "Your costliest card in hand costs 2 less. Draw 1.",
        [op("reduce_cost", cards="costliest_hand_card", amount=2), draw(1)], "common",
        "a steam locomotive bursting through a cloud of smoke")
B.unit("freight_hauler", "Freight Hauler", 6, 6, 7, ["tough"],
       "When summoned: Draw 1.",
       [ab("on_summon", [draw(1)])], "rare", ["outlaw"],
       "a giant armoured freight train engine")
B.spell("railhead", "Railhead", 3, "slow", "Your units in hand cost 1 less. Draw 2.",
        [op("reduce_cost", cards="hand_units", amount=1), draw(2)], "rare",
        "a new railway station in a boomtown with a train pulling in")

champ("silas")
B.unit("gun_hand", "Hired Gun", 2, 2, 3, [],
       "When summoned: Load 2 on me.",
       [ab("on_summon", [stacks("self", kw("rounds"), 2)])], "common", ["outlaw"],
       "a hired gunman loading bullets into a revolver")
B.spell("reload_fast", "Speed Loader", 1, "burst", "Load 3 on an ally.",
        [stacks("chosen", kw("rounds"), 3)], "common",
        "bullets sliding into a revolver cylinder", target="ally_unit")
B.unit("gatling_crew", "Gatling Crew", 5, 4, 5, [],
       "Round Start: Load 2 on your allies.",
       [ab("round_start", [stacks("all_allies", kw("rounds"), 2)])], "rare", ["outlaw"],
       "a crew manning a crank gun on a wagon")
B.spell("ammo_crate", "Ammo Crate", 2, "slow", "Load 2 on your allies.",
        [stacks("all_allies", kw("rounds"), 2)], "rare",
        "an open crate full of brass bullets")

champ("ada")
B.unit("poster_boy", "Poster Boy", 1, 2, 1, [],
       "When summoned: Post a Bounty on the strongest enemy.",
       [ab("on_summon", [grant("strongest_enemy", kw("bounty"))], [ENEMY])], "common", ["lawman"],
       "a boy nailing a wanted poster to a post")
B.spell("dead_or_alive_2", "Wanted Notice", 2, "fast", "Post a Bounty on an enemy and give it Vulnerable. Draw 1.",
        [grant("chosen", kw("bounty")), grant("chosen", "vulnerable"), draw(1)], "common",
        "a wanted poster with a big reward fluttering in the wind", target="enemy_unit")
B.unit("tracker_hound", "Bounty Tracker", 3, 4, 3, ["challenger"],
       "When a Bounty enemy dies, grant me +2|+2.",
       [ab("enemy_dies", [perm("self", 2, 2)], [cond("event_unit_has_keyword", keyword=kw("bounty"))])], "rare",
       ["lawman"], "a grim tracker with a hound reading tracks in the dust")
B.spell("collect_reward", "Payday", 3, "slow", "Deal 3 to an enemy and post a Bounty on it. Draw 1.",
        [dmg("chosen", 3), grant("chosen", kw("bounty")), draw(1)], "rare",
        "a pile of gold coins on a sheriff's desk", target="enemy_unit",
        target_subtype=None)

champ("hettie")
B.unit("tonic_taster", "Tonic Taster", 1, 1, 2, [],
       "When summoned: Brew.",
       [ab("on_summon", [TONIC])], "common", ["outlaw"],
       "a cheerful taster sipping a fizzing potion")
B.spell("double_dose", "Double Dose", 2, "burst", "Brew twice.",
        [TONIC, TONIC], "common", "two potion bottles clinking together")
B.unit("tonic_peddler", "Tonic Peddler", 3, 3, 4, [],
       "When you cast a spell, grant me +1|+0.",
       [ab("spell_cast", [perm("self", 1, 0)])], "rare", ["outlaw"],
       "a travelling peddler with a cart full of colourful bottles")
B.spell("miracle_brew", "House Special", 3, "slow", "Brew 3 times.",
        [TONIC, TONIC, TONIC], "rare", "a big copper still bubbling with glowing potions")

# ================================================================================================ The Gaslit Veil
champ("linnet")
B.unit("doll_maker", "Doll Maker", 2, 2, 3, [kw("gift")], "", [], "common", ["phantom"],
       "an old woman sewing a porcelain doll by candlelight")
B.spell("unwanted_gift", "Unwanted Gift", 2, "fast", "Summon a Cursed Doll on the enemy's side. Draw 1.",
        [summon("beyond:cursed_doll", side="enemy"), draw(1)], "common",
        "a ribboned gift box with a doll peeking out")
B.unit("puppeteer", "Puppeteer", 4, 3, 5, [kw("gift")],
       "Round Start: Summon a Cursed Doll on the enemy's side.",
       [ab("round_start", [summon("beyond:cursed_doll", side="enemy")])], "rare", ["phantom"],
       "a pale puppeteer pulling strings attached to porcelain dolls")
B.spell("doll_parade", "Doll Parade", 4, "slow", "Summon 2 Cursed Dolls on the enemy's side.",
        [summon("beyond:cursed_doll", 2, side="enemy")], "rare",
        "a row of porcelain dolls marching down a dark hallway")

champ("thale")
B.unit("street_informant", "Street Informant", 1, 2, 1, [kw("clue")], "", [], "common", ["hunter"],
       "an urchin whispering a secret in a foggy alley")
B.spell("deduction", "Deduction", 1, "burst", "Draw 1. Gain a Clue.",
        [draw(1), ctr("clues")], "common",
        "a magnifying glass over muddy footprints")
B.unit("inspector", "Inspector", 4, 4, 4, [kw("clue"), "challenger"],
       "When I kill a unit, draw 1.",
       [ab("on_kill", [draw(1)], per_round=1)], "rare", ["hunter"],
       "a police inspector in a bowler hat under a gaslamp")
B.spell("case_closed", "Case Closed", 3, "fast", "Deal 4 to an enemy. Gain a Clue.",
        [dmg("chosen", 4), ctr("clues")], "rare",
        "a detective pointing to the culprit in a candlelit drawing room", target="enemy_unit")

champ("edmund")
B.unit("black_moor_hound", "Black Moor Hound", 2, 2, 3, [kw("feral")], "", [], "common", ["beast"],
       "a lean black hound on a foggy moor")
B.spell("moonrise", "Moonrise", 2, "fast", "Deal 1 to an ally, then grant it +3|+2.",
        [dmg("chosen", 1), perm("chosen", 3, 2)], "common",
        "a full moon rising over a misty forest", target="ally_unit")
B.unit("alpha_wolf", "Grey Alpha", 4, 4, 5, [kw("feral")],
       "When summoned: Grant your Beasts Feral.",
       [ab("on_summon", [grant("all_allies", kw("feral"), with_subtype="beast")])], "rare", ["beast"],
       "a great grey wolf howling on a moonlit rock")
B.spell("wild_hunt", "Wild Hunt", 3, "slow", "Grant your allies Feral and +1|+0.",
        [grant("all_allies", kw("feral")), perm("all_allies", 1, 0)], "rare",
        "a pack of wolves running through a moonlit forest")

champ("aisling")
B.unit("weeping_wisp", "Weeping Wisp", 1, 1, 1, [kw("wail")],
       "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", [dmg("weakest_enemy", 1)], [ENEMY])], "common", ["phantom"],
       "a small pale ghost weeping silver tears")
B.spell("mournful_song", "Mournful Song", 2, "fast", "Deal 1 to all enemies. Draw 1.",
        [dmg("all_enemies", 1), draw(1)], "common",
        "a ghostly woman singing a sad song in a misty graveyard")
B.unit("banshee_queen", "Banshee Queen", 5, 4, 5, [kw("wail")],
       "When an ally dies, deal 1 to the enemy Nexus.",
       [ab("ally_dies", [dmg("enemy_nexus", 1)])], "rare", ["phantom"],
       "a tall spectral queen with flowing white hair screaming")
B.spell("lament", "Lament", 3, "slow", "Grant your allies Wail. Draw 1.",
        [grant("all_allies", kw("wail")), draw(1)], "rare",
        "a funeral procession of ghosts carrying candles")

champ("lucan")
B.unit("chapel_acolyte", "Chapel Acolyte", 2, 2, 3, [kw("sanctify")], "", [], "common", ["hunter"],
       "an acolyte holding a holy candle in a dark chapel")
B.spell("blessed_water", "Blessed Water", 1, "burst", "Silence an enemy. Heal your Nexus 2.",
        [op("silence", target="chosen"), heal("own_nexus", 2)], "common",
        "a vial of glowing holy water", target="enemy_unit")
B.unit("relic_hunter", "Relic Hunter", 4, 4, 4, [kw("sanctify")],
       "When summoned: Heal your allies 2.",
       [ab("on_summon", [heal("all_allies", 2)])], "rare", ["hunter"],
       "a monster hunter with a silver crossbow and holy relics")
B.spell("consecrate", "Consecrate", 3, "slow", "Silence the strongest and the weakest enemy. Heal your Nexus 3.",
        [op("silence", target="strongest_enemy"), op("silence", target="weakest_enemy"), heal("own_nexus", 3)], "rare",
        "a circle of holy light spreading over a chapel floor")

champ("nell")
B.unit("crow_scout", "Crow Scout", 1, 1, 2, [kw("carrion"), "elusive"], "", [], "common", ["beast"],
       "a black crow perched on a gravestone")
B.spell("murder_of_crows", "Crow Cloud", 2, "fast", "Deal 1 to a random enemy three times.",
        [dmg("random_enemy", 1), dmg("random_enemy", 1), dmg("random_enemy", 1)], "common",
        "a cloud of black crows swooping down")
B.unit("raven_elder", "Raven Elder", 4, 3, 5, [kw("carrion"), "elusive"],
       "When an enemy dies, grant your other Carrion allies +1|+0.",
       [ab("enemy_dies", [perm("other_allies", 1, 0, with_keyword=kw("carrion"))])], "rare", ["beast"],
       "an ancient raven with glowing eyes in a ruined belfry")
B.spell("pick_clean", "Pick Clean", 3, "slow", "Deal 3 to an enemy. Grant your Carrion allies +1|+1.",
        [dmg("chosen", 3), perm("all_allies", 1, 1, with_keyword=kw("carrion"))], "rare",
        "crows circling over an old battlefield at dusk", target="enemy_unit")

champ("grimwald")
B.unit("gargoyle_pup", "Gargoyle Pup", 2, 1, 4, [kw("vigil")], "", [], "common", ["sentinel"],
       "a small stone gargoyle crouched on a ledge")
B.spell("stone_skin", "Stone Skin", 1, "burst", "Grant an ally +0|+3 and Tough this round.",
        [temp("chosen", 0, 3), grant("chosen", "tough", "round")], "common",
        "a warrior's arm turning to grey stone", target="ally_unit")
B.unit("cathedral_warden", "Belfry Warden", 4, 3, 6, [kw("vigil"), "tough"],
       "When an ally blocks, grant it +1|+1.",
       [ab("ally_blocks", [perm("event_unit", 1, 1)])], "rare", ["sentinel"],
       "a huge winged stone guardian on a cathedral roof")
B.spell("night_watch", "Stone Watch", 3, "slow", "Grant your allies Vigil and +0|+2.",
        [grant("all_allies", kw("vigil")), perm("all_allies", 0, 2)], "rare",
        "a row of gargoyles waking at midnight on a cathedral")

champ("morwen")
B.unit("blood_page", "Velvet Page", 2, 2, 3, [kw("embrace")], "", [], "common", ["phantom"],
       "a pale page in a velvet coat bowing in a candlelit hall")
B.spell("midnight_kiss", "Midnight Kiss", 2, "fast", "Deal 3 to an enemy and heal your Nexus 2.",
        [dmg("chosen", 3), heal("own_nexus", 2)], "common",
        "a vampire lady leaning close under a full moon", target="enemy_unit")
B.unit("thrall_master", "Thrall Master", 4, 4, 4, [kw("embrace"), "lifesteal"],
       "When an ally dies, grant me +1|+1.",
       [ab("ally_dies", [perm("self", 1, 1)])], "rare", ["phantom"],
       "a gaunt nobleman in a dark ballroom surrounded by pale servants")
B.spell("eternal_night", "Endless Night", 4, "slow", "Grant your allies Lifesteal and +1|+1.",
        [grant("all_allies", "lifesteal"), perm("all_allies", 1, 1)], "rare",
        "a castle under a red moon in a starless sky")

champ("ottilie")
B.unit("spirit_medium", "Spirit Medium", 2, 2, 3, [],
       "When summoned: Hold a Seance.",
       [ab("on_summon", [op("revive", count=1, ephemeral=True, keep=True), ctr("ghosts")],
           [cmp({"count": "dead_allies"}, ">=", 1)])], "common", ["phantom"],
       "a medium with a crystal ball and floating candles")
B.spell("ouija", "Talking Board", 1, "burst", "Hold a Seance.",
        [op("revive", count=1, ephemeral=True, keep=True), ctr("ghosts")], "common",
        "a planchette moving by itself over a spirit board")
B.unit("ghost_butler", "Ghost Butler", 3, 3, 4, [],
       "When an Ephemeral ally dies, draw 1.",
       [ab("ally_dies", [draw(1)], [cond("event_unit_has_keyword", keyword="ephemeral")], per_round=1)], "rare",
       ["phantom"], "a translucent butler holding a silver tray")
B.spell("full_seance", "Circle of Candles", 4, "slow", "Hold 2 Seances.",
        [op("revive", count=2, ephemeral=True, keep=True), ctr("ghosts", 2)], "rare",
        "a ring of candles around a table as ghosts rise from the floor")

champ("pike")
B.unit("bone_collector", "Bone Collector", 2, 2, 3, [kw("salvage")],
       "When an ally dies, grant me +1|+0.",
       [ab("ally_dies", [perm("self", 1, 0)])], "common", ["construct"],
       "a hunched lab assistant carrying a sack of spare parts")
B.spell("galvanize", "Galvanize", 3, "fast", "Grant an ally +2|+2. Create a Patchwork Horror in hand.",
        [perm("chosen", 2, 2), create("beyond:patchwork_horror")], "rare",
        "lightning striking a lab table with a twitching creature", target="ally_unit")
B.unit("stitched_brute", "Stitched Brute", 4, 5, 5, ["tough"],
       "Last Breath: Create a Patchwork Horror in hand.",
       [ab("on_death", [create("beyond:patchwork_horror")])], "rare", ["construct"],
       "a huge stitched creature lumbering through a laboratory")
B.spell("night_harvest", "Night Harvest", 3, "slow", "Create a Patchwork Horror in hand. Draw 1.",
        [create("beyond:patchwork_horror"), draw(1)], "common",
        "two grave robbers with shovels and a lantern in a foggy cemetery")

# ================================================================================================ The Gilded Necropolis
champ("mereku")
B.unit("canopic_jar_bearer", "Canopic Bearer", 2, 2, 3, [kw("canopic")], "", [], "common", ["mummy"],
       "a priest carrying a carved canopic jar in a torchlit tomb")
B.spell("open_jar", "Unseal the Jar", 1, "burst", "Create a Canopic Jar in hand. Draw 1.",
        [create("beyond:canopic_jar"), draw(1)], "common",
        "a jackal-headed jar lid lifting as golden light spills out")
B.unit("high_embalmer", "High Embalmer", 4, 3, 5, [kw("canopic")],
       "When an ally dies, grant your strongest ally +1|+1.",
       [ab("ally_dies", [perm("strongest_ally", 1, 1)])], "rare", ["mummy"],
       "a high priest in a gold mask over an embalming table")
B.spell("jars_of_kings", "Jars of Kings", 2, "slow", "Create 2 Canopic Jars in hand. Draw 1.",
        [create("beyond:canopic_jar", 2), draw(1)], "rare", "a row of golden canopic jars in a royal tomb")

champ("ashenti")
B.unit("dune_wraith", "Dune Wraith", 2, 3, 2, [kw("shroud"), "elusive"], "", [], "common", ["mummy"],
       "a ghostly wrapped figure rising from a sand dune")
B.spell("sand_veil", "Sand Veil", 1, "burst", "Give an enemy -2|-0 this round. Grant an ally Elusive this round.",
        [temp("strongest_enemy", -2, 0), grant("chosen", "elusive", "round")], "common",
        "a veil of golden sand hiding a figure", target="ally_unit")
B.unit("storm_priestess", "Storm Priestess", 4, 4, 4, [kw("shroud")],
       "When summoned: Grant your other allies Elusive this round.",
       [ab("on_summon", [grant("other_allies", "elusive", "round")])], "rare", ["mummy"],
       "a priestess raising a sandstorm with her staff")
B.spell("blinding_storm", "Blinding Storm", 2, "fast", "Give all enemies -2|-0 this round.",
        [temp("all_enemies", -2, 0)], "rare", "a huge wall of sand sweeping over a desert army")

champ("nebkhet")
B.unit("stone_mason", "Stone Mason", 2, 2, 4, [kw("monument")], "", [], "common", ["sentinel"],
       "a stonemason carving hieroglyphs on a pillar")
B.spell("raise_pillar", "Raise a Pillar", 2, "fast", "Grant an ally +1|+3.",
        [perm("chosen", 1, 3)], "common",
        "a stone pillar rising from the sand with golden glyphs", target="ally_unit")
B.unit("sphinx_guard", "Sphinx Guardian", 5, 4, 7, [kw("monument"), "tough"], "", [], "rare", ["sentinel"],
       "a huge stone sphinx guarding a temple gate")
B.spell("great_works", "Great Works", 3, "slow", "Grant your allies +0|+2. Grant your strongest ally +2|+0.",
        [perm("all_allies", 0, 2), perm("strongest_ally", 2, 0)], "rare",
        "workers raising a giant obelisk with ropes at sunset")

champ("saphiri")
B.unit("sun_novice", "Sun Novice", 1, 1, 3, [kw("solar")], "", [], "common", ["acolyte"],
       "a young sun priestess holding a golden disc")
B.spell("ray_of_ra", "Noon Ray", 2, "fast", "Deal 3 to an enemy.",
        [dmg("chosen", 3)], "common", "a ray of blazing sunlight striking down from the sky", target="enemy_unit")
B.unit("golden_disc_bearer", "Golden Disc Bearer", 4, 3, 5, [kw("solar")],
       "When you cast a spell, deal 1 to the enemy Nexus.",
       [ab("spell_cast", [dmg("enemy_nexus", 1)])], "rare", ["acolyte"],
       "a priest carrying a huge golden sun disc")
B.spell("sunrise_hymn", "Sunrise Hymn", 2, "burst", "Gain 2 spell mana. Draw 1.",
        [op("gain_spell_mana", amount=2), draw(1)], "rare", "a choir of priests singing at sunrise on temple steps")

champ("hekau")
B.unit("riddle_student", "Riddle Student", 2, 2, 3, [kw("riddle")], "", [], "common", ["sentinel"],
       "a young scribe puzzling over a stone tablet")
B.spell("ancient_answer", "Ancient Answer", 1, "burst", "Foresee 2. Draw 1.",
        [op("foresee", amount=2), draw(1)], "common", "a glowing hieroglyph answer carved in stone")
B.unit("oracle_sphinx", "Oracle Sphinx", 4, 3, 6, [kw("riddle")],
       "When you Foresee, grant me +1|+1.",
       [ab("foreseen", [perm("self", 1, 1)])], "rare", ["sentinel"],
       "a sphinx with glowing eyes reading the future")
B.spell("wrong_answer", "Wrong Answer", 3, "fast", "Stun an enemy. Foresee 2. Draw 1.",
        [op("stun", target="chosen"), op("foresee", amount=2), draw(1)], "rare",
        "a traveller frozen in stone before a sphinx", target="enemy_unit")

champ("ourin")
B.unit("hourglass_watcher", "Hour Watcher", 2, 2, 3, [kw("sandglass")],
       "When summoned: Grant me 1 Sandglass.",
       [ab("on_summon", [stacks("self", kw("sandglass"), 1)])], "common", ["mummy"],
       "a mummy priest watching a giant hourglass")
B.spell("turn_hourglass", "Spill the Sands", 1, "burst", "Grant an ally 2 Sandglass and +1|+1.",
        [stacks("chosen", kw("sandglass"), 2), perm("chosen", 1, 1)], "common",
        "golden sand pouring through a tall hourglass", target="ally_unit")
B.unit("night_rower", "Night Rower", 4, 4, 5, [kw("sandglass")],
       "Round Start: Grant your allies 1 Sandglass.",
       [ab("round_start", [stacks("all_allies", kw("sandglass"), 1)])], "rare", ["mummy"],
       "a mummy rowing a golden barge across a river of stars")
B.spell("final_hour", "Final Hour", 3, "slow", "Grant your allies 2 Sandglass.",
        [stacks("all_allies", kw("sandglass"), 2)], "rare",
        "the last grain of sand falling in a giant hourglass")

champ("abaket")
B.unit("tomb_kitten", "Tomb Kitten", 1, 2, 1, [kw("pounce")], "", [], "common", ["beast"],
       "a small sand-coloured kitten in a tomb doorway")
B.spell("cats_grace", "Cat's Grace", 1, "burst", "Grant an ally +2|+1 and Quick Attack this round.",
        [temp("chosen", 2, 1), grant("chosen", "quick_attack", "round")], "common",
        "a cat leaping gracefully across a temple roof", target="ally_unit")
B.unit("lioness_guard", "Lioness Guard", 4, 4, 4, [kw("pounce")],
       "When I attack: Grant your other attacking allies +1|+0 this round.",
       [ab("on_attack", [temp("attacking_allies", 1, 0)])], "rare", ["beast"],
       "a great golden lioness wearing a jewelled collar")
B.spell("night_prowl", "Night Prowl", 3, "slow", "Grant your Beasts Pounce and +1|+1.",
        [grant("all_allies", kw("pounce"), with_subtype="beast"), perm("all_allies", 1, 1, with_subtype="beast")],
        "rare", "cats prowling through moonlit temple ruins")

champ("teremun")
B.unit("tax_scribe", "Tax Scribe", 2, 2, 3, [kw("tithe")],
       "When summoned: Tithe.",
       [ab("on_summon", [op("tax", cards="random_hand_card", amount=1), ctr("tithed")])], "common", ["mummy"],
       "a scribe with a reed pen tallying taxes on papyrus")
B.spell("royal_tax", "Royal Tax", 2, "fast", "Tithe twice. Draw 1.",
        [op("tax", cards="random_hand_card", amount=1), op("tax", cards="random_hand_card", amount=1),
         ctr("tithed", 2), draw(1)], "common",
        "a royal decree sealed with a golden scarab")
B.unit("granary_keeper", "Granary Keeper", 4, 4, 5, [kw("tithe")],
       "Round Start: Tithe.",
       [ab("round_start", [op("tax", cards="random_hand_card", amount=1), ctr("tithed")])], "rare", ["mummy"],
       "a stern official guarding a granary full of grain sacks")
B.spell("empty_treasury", "Empty Coffers", 4, "slow", "Shatter 1 enemy mana gem. Draw 1.",
        [op("shatter_gem", amount=1), draw(1)], "rare",
        "an empty treasury chest in a dusty tomb")

champ("nefrekka")
B.unit("shabti_guard", "Shabti Guard", 2, 2, 3, ["deathless"], "", [], "common", ["mummy"],
       "a small clay servant figure come to life")
B.spell("wrap_in_linen", "Wrap in Linen", 2, "burst", "Embalm an ally and grant it +1|+1.",
        [grant("chosen", "deathless"), perm("chosen", 1, 1)], "common",
        "linen wrappings glowing with golden hieroglyphs", target="ally_unit")
B.unit("royal_guard_mummy", "Royal Mummy Guard", 4, 4, 4, ["deathless"],
       "When an ally refuses death, grant it +2|+2.",
       [ab("ally_refuses_death", [perm("event_unit", 2, 2)])], "rare", ["mummy"],
       "a tall mummy guard with a golden spear in a royal tomb")
B.spell("eternal_rest", "Rite of Return", 4, "slow", "Embalm your allies.",
        [grant("all_allies", "deathless")], "rare", "a priestess blessing sarcophagi in a torchlit tomb")

champ("takharu")
B.unit("dung_roller", "Scarab Roller", 2, 2, 3, [],
       "When summoned: Summon a Sacred Scarab.",
       [ab("on_summon", [summon("beyond:sacred_scarab")])], "common", ["vermin"],
       "a large beetle rolling a golden ball across the sand")
B.spell("swarm_rises", "Swarm Rises", 3, "fast", "Summon 2 Sacred Scarabs.",
        [summon("beyond:sacred_scarab", 2)], "common", "glowing scarabs crawling out of the sand at dawn")
B.unit("beetle_queen", "Beetle Queen", 4, 3, 5, [],
       "When an allied Vermin dies, grant your allies +1|+0.",
       [ab("ally_dies", [perm("all_allies", 1, 0)], [cond("event_card_subtype", subtype="vermin")])], "rare",
       ["vermin"], "a giant golden scarab queen in a temple chamber")
B.spell("golden_shell", "Golden Shells", 3, "slow", "Grant your Vermin +2|+2.",
        [perm("all_allies", 2, 2, with_subtype="vermin")], "rare", "scarabs with shells turning to pure gold")


if __name__ == "__main__":
    missing = sorted({c["support_of"] for c in B.cards} - set(REGIONS))
    assert not missing, missing
    per = {}
    for c in B.cards:
        per[c["support_of"]] = per.get(c["support_of"], 0) + 1
    short = [k for k in REGIONS if per.get(k, 0) != 4]
    assert not short, short
    print(B.write())
    B.report()
