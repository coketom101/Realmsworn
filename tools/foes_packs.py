#!/usr/bin/env python3
"""Foes for every bundled pack (Thomas, 2026-12-06: "i want new content to be added to all packs"; the Astralab
packs are fully in scope).

Base foes come from tools/foes_batch1.py. This script adds themed foes to the other bundled packs:
  Worlds Beyond   6 sets x 5 foes (three encounters, two elites), decks from each set's own cards
  Expansion 1     6 themes x 2 foes (one encounter, one elite), decks from the theme champions' cards
  Astralab x3     4 foes each (two encounters, two elites), decks from the pack's own cards
Each foe has its own power (weight 0, never offered to players) and a "style" line shown on the map.

Writes, per pack: content/packs/<pack>/foes/foes_pack1.json and content/packs/<pack>/powers/foe_powers1.json.
Pack foes join every adventure's roll while their pack is on (an off pack's rolled foe falls back to the stop's own
enemy, Foes.playable). Decks are held at or under card_curve.ENEMY_DECK_MAX like the base foes.

Tune here and re-run: python tools/foes_packs.py
Then: python tools/card_wording.py --check, python tools/validate_content.py, tools/foe_sim.gd (only=<pack>:).
Studio Champions is a pack the studio walkthrough exports (not bundled), so it gets no foes here.
"""
import json
import os
import random
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import card_curve as cc  # noqa: E402

DECK_SIZE = 24
DECK_LIMIT = cc.ENEMY_DECK_MAX - 0.005
TIERS = {"I": [1, 4], "II": [3, 7], "III": [6, 13], "eII": [2, 7], "eIII": [6, 13]}
STOPS = {"I": ["encounter"], "II": ["encounter"], "III": ["encounter"], "eII": ["elite"], "eIII": ["elite"]}
MAX_COST = {"I": 4, "II": 6, "III": 8, "eII": 6, "eIII": 8}
TOP_END = {"I": 0, "II": 4, "III": 6, "eII": 5, "eIII": 7}


# ---------- effect helpers ----------
def rs(*effects, **kw):
    return dict(trigger="round_start", effects=list(effects), **kw)


def re_(*effects, **kw):
    return dict(trigger="round_end", effects=list(effects), **kw)


def on(trigger, *effects, **kw):
    return dict(trigger=trigger, effects=list(effects), **kw)


def summon(card, count=1):
    e = {"op": "summon", "card": card}
    if count != 1:
        e["count"] = count
    return e


def buff(target, p, h, duration="permanent"):
    return {"op": "buff", "target": target, "power": p, "health": h, "duration": duration}


def kw(target, keyword, duration="permanent"):
    return {"op": "grant_keyword", "target": target, "keyword": keyword, "duration": duration}


def stacks(target, keyword, n=1):
    return {"op": "add_stacks", "target": target, "keyword": keyword, "amount": n}


def dmg(target, amount):
    return {"op": "damage", "target": target, "amount": amount}


def heal(target, amount):
    return {"op": "heal", "target": target, "amount": amount}


ONCE_A_ROUND = {"per_round": 1}

# ---------- groups ----------
# Each group: pack, how its cards are found (champion region or champion names), the base archetype it plays like
# (src/adventure/foes.gd ARCHETYPES), its style line, AI personality, spells in 24 cards, and its foes:
# (tier, power key, foe name, foe description, power name, rarity, power text, abilities).
GROUPS = [
    # ----- Worlds Beyond -----
    {"pack": "beyond", "region": "The Moonward Isles", "archetype": "legion", "personality": "midrange", "spells": 6,
     "style": "Moonward Isles: duellists, drums and foxfire that burns your units each round",
     "foes": [
         ("I", "lantern_foxes", "Lantern Foxes", "Fox lights bob along the shrine path, and something follows them.",
          "Fox Lanterns", "common", "Round Start: Light 1 Foxfire on the strongest enemy.",
          [rs(stacks("strongest_enemy", "beyond:foxfire"))]),
         ("II", "rain_dojo", "Rain Dojo", "Students who train in the downpour and never flinch.",
          "Drums in the Rain", "rare", "Round Start: Beat 1 on every ally.",
          [rs(stacks("all_allies", "beyond:drumbeat"))]),
         ("III", "petal_court", "Thousand Petal Court", "The court dances, and every petal is a blade.",
          "Falling Petals", "epic", "Round Start: Summon two Petal Spirits.",
          [rs(summon("beyond:petal_spirit", 2))]),
         ("eII", "still_rain_kensei", "Kensei of the Still Rain", "Elite. A swordmaster who waits for you to move first.",
          "Still Rain", "rare", "When you summon an ally, grant it Iai.",
          [on("ally_summoned", kw("event_unit", "beyond:iai"))]),
         ("eIII", "nine_tailed_matriarch", "Nine-Tailed Matriarch", "Elite. Her foxfire never quite goes out.",
          "Ninefold Flame", "epic", "Round Start: Light 1 Foxfire on every enemy.",
          [rs(stacks("all_enemies", "beyond:foxfire"))]),
     ]},
    {"pack": "beyond", "region": "The Starfall", "archetype": "horde", "personality": "aggressive", "spells": 6,
     "style": "Starfall: drones, spores and strange growths from beyond the sky",
     "foes": [
         ("I", "drone_scouts", "Drone Scouts", "A buzzing picket line that tests your defences.",
          "Drone Bay", "common", "Round Start: Summon a Spine Drone.",
          [rs(summon("beyond:spine_drone"))]),
         ("II", "spore_gardeners", "Spore Gardeners", "They plant something in everything they touch.",
          "Spore Rain", "rare", "Round Start: Infest a random enemy.",
          [rs(kw("random_enemy", "beyond:infest"))]),
         ("III", "hive_swell", "The Hive Swell", "The hive grows a new limb every time you look.",
          "Hive Swell", "epic", "Round Start: Summon a Spine Drone and grant all allies +1|+0.",
          [rs(summon("beyond:spine_drone"), buff("all_allies", 1, 0))]),
         ("eII", "spore_matron", "Spore Matron", "Elite. Every death feeds her brood.",
          "Brood Bloom", "rare", "When an ally dies, Infest the strongest enemy.",
          [on("ally_dies", kw("strongest_enemy", "beyond:infest"))]),
         ("eIII", "grey_archivists", "The Grey Archivists", "Elite. They study you, and you grow weaker for it.",
          "Gravity Well", "epic", "Round Start: The strongest enemy gets -1|-0 for good.",
          [rs(buff("strongest_enemy", -1, 0))]),
     ]},
    {"pack": "beyond", "region": "Hikari Academy", "archetype": "arcane", "personality": "midrange", "spells": 7,
     "style": "Hikari Academy: club rivals with psychic tricks, mecha frames and detention",
     "foes": [
         ("I", "track_club", "Track Club", "Fast, loud and very sure of themselves.",
          "Starting Gun", "common", "When an ally attacks, grant it +1|+0 this round.",
          [on("ally_attacks", buff("event_unit", 1, 0, "round"))]),
         ("II", "student_council", "Student Council", "The council votes, and the vote is always to win.",
          "Council Motion", "rare", "Round Start: Grant all allies +0|+1.",
          [rs(buff("all_allies", 0, 1))]),
         ("III", "mecha_club", "Mecha Club", "Their frames are home-made and very, very loud.",
          "Overdrive", "epic", "Round Start: Grant your strongest ally +2|+2.",
          [rs(buff("strongest_ally", 2, 2))]),
         ("eII", "psychic_club", "Psychic Club", "Elite. They know where you will strike before you do.",
          "Mind Press", "rare", "Round Start: The strongest enemy gets -2|-0 this round.",
          [rs(buff("strongest_enemy", -2, 0, "round"))]),
         ("eIII", "disciplinary_committee", "Disciplinary Committee", "Elite. Someone always ends up in detention.",
          "Detention Slip", "epic", "Round Start: Give a random enemy Detention.",
          [rs(kw("random_enemy", "beyond:detention"))]),
     ]},
    {"pack": "beyond", "region": "The Ashfall Frontier", "archetype": "raiders", "personality": "aggressive", "spells": 6,
     "style": "Ashfall Frontier: outlaws with bounties, loaded rounds and snake venom",
     "foes": [
         ("I", "dust_riders", "Dust Riders", "A cloud on the horizon, then hooves.",
          "Stampede", "common", "When an ally attacks, grant it +1|+0 this round.",
          [on("ally_attacks", buff("event_unit", 1, 0, "round"))]),
         ("II", "bounty_posse", "Bounty Posse", "They have your picture, and they want the reward.",
          "Wanted Poster", "rare", "Round Start: Post a Bounty on the strongest enemy.",
          [rs(kw("strongest_enemy", "beyond:bounty"))]),
         ("III", "rail_barons", "Rail Barons", "Every gun on the train is loaded.",
          "Loaded Chambers", "epic", "Round Start: Load 1 Round on every ally.",
          [rs(stacks("all_allies", "beyond:rounds"))]),
         ("eII", "snake_oil_doctor", "Snake-Oil Doctor", "Elite. His tonic cures nothing, and his snakes bite.",
          "Snake Bite", "rare", "Round Start: Put 1 Venom on the strongest enemy.",
          [rs(stacks("strongest_enemy", "beyond:venom"))]),
         ("eIII", "hanging_judge", "The Hanging Judge", "Elite. Court is in session, and the verdict is in.",
          "Quick Verdict", "epic", "Round Start: Deal 2 to the weakest enemy.",
          [rs(dmg("weakest_enemy", 2))]),
     ]},
    {"pack": "beyond", "region": "The Gaslit Veil", "archetype": "grave", "personality": "control", "spells": 6,
     "style": "Gaslit Veil: crows, wailing spirits and night hunters in the fog",
     "foes": [
         ("I", "graveyard_crows", "Graveyard Crows", "They wait on the headstones for whatever falls.",
          "Murder of Crows", "common", "When an enemy dies, grant your strongest ally +1|+0.",
          [on("enemy_dies", buff("strongest_ally", 1, 0))]),
         ("II", "fog_stalkers", "Fog Stalkers", "Shapes in the gaslight that grow bolder as you weaken.",
          "Feral Fog", "rare", "When you summon an ally, grant it Feral.",
          [on("ally_summoned", kw("event_unit", "beyond:feral"))]),
         ("III", "wailing_gallery", "Wailing Gallery", "The portraits scream when anything dies.",
          "Portrait Screams", "epic", "When you summon an ally, grant it Wail.",
          [on("ally_summoned", kw("event_unit", "beyond:wail"))]),
         ("eII", "crimson_countess", "Crimson Countess", "Elite. She drinks to your health, and takes it.",
          "Bloodied Toast", "rare", "Round Start: Drain 1 from the enemy Nexus and grant your strongest ally Lifesteal.",
          [rs({"op": "drain", "target": "enemy_nexus", "amount": 1}, kw("strongest_ally", "lifesteal"))]),
         ("eIII", "night_vigil", "The Night Vigil", "Elite. They have kept watch for a hundred years.",
          "Endless Vigil", "epic", "When you summon an ally, grant it Vigil and +0|+1.",
          [on("ally_summoned", kw("event_unit", "beyond:vigil"), buff("event_unit", 0, 1))]),
     ]},
    {"pack": "beyond", "region": "The Gilded Necropolis", "archetype": "bastion", "personality": "defensive", "spells": 6,
     "style": "Gilded Necropolis: tomb guards that refuse to die, scarabs and the burning sun",
     "foes": [
         ("I", "scarab_swarm", "Scarab Swarm", "The sand moves, and it has legs.",
          "Scarab Tide", "common", "Round Start: Summon a Sacred Scarab.",
          [rs(summon("beyond:sacred_scarab"))]),
         ("II", "tomb_masons", "Tomb Masons", "They raise a monument for every fallen guard.",
          "Raised Monument", "rare", "Round Start: Grant your weakest ally +1|+1.",
          [rs(buff("weakest_ally", 1, 1))]),
         ("III", "sun_priests", "Sun Priests", "Their hymn makes the noon sun burn hotter.",
          "Noon Hymn", "epic", "Round Start: Gain 1 spell mana. When you cast a spell, grant all allies +1|+0 this round.",
          [rs({"op": "gain_spell_mana", "amount": 1}),
           on("spell_cast", buff("all_allies", 1, 0, "round"))]),
         ("eII", "undying_pharaoh", "The Undying Pharaoh", "Elite. His guards rise as often as they fall.",
          "Embalmed Guard", "rare", "When you summon an ally, grant it Deathless.",
          [on("ally_summoned", kw("event_unit", "deathless"))]),
         # A tax every Round Start stalled fights (15 rounds at level 1): once a round, on a death.
         ("eIII", "tomb_tax_collector", "Tax Collector of the Dead", "Elite. Even the dead pay their dues.",
          "Tomb Tithe", "epic", "When an ally dies, a random card in the enemy's hand costs 1 more.",
          [on("ally_dies", {"op": "tax", "cards": "hand", "amount": 1}, restriction=ONCE_A_ROUND)]),
     ]},
    # ----- Expansion 1 -----
    {"pack": "expansion1", "champions": ["Agathe Gloamwick", "Dorrit Glasswright", "Sabine Underveil", "Tansy Gallowglass", "Seren Vael"],
     "archetype": "hex", "personality": "control", "spells": 7, "key": "gloamglass",
     "style": "Gloamglass Tricksters: masks, mirrors and turncoats that weaken your best unit",
     "foes": [
         ("II", "gloamglass_tricksters", "Gloamglass Tricksters", "Nothing in their camp is what it looks like.",
          "Glass Smile", "rare", "Round Start: The strongest enemy gets -1|-0 this round.",
          [rs(buff("strongest_enemy", -1, 0, "round"))]),
         ("eIII", "mirror_masquerade", "Mirror Masquerade", "Elite. Every guest wears your face.",
          "Mirrored Masks", "epic", "When you summon an ally, grant it SpellShield.",
          [on("ally_summoned", kw("event_unit", "spellshield"))]),
     ]},
    {"pack": "expansion1", "champions": ["Dagny Hornblow", "Kesh Thrumhollow", "Wynn Ashgrave", "Corwen and Ilka", "Wenna Hushfoot"],
     "archetype": "legion", "personality": "aggressive", "spells": 5, "key": "hornblow",
     "style": "Hornblow Warband: horns, drums and twin wardens that attack together",
     "foes": [
         ("I", "hornblow_warband", "Hornblow Warband", "You hear the horns long before you see them.",
          "War Horns", "common", "Round Start: Grant all allies +1|+0 this round.",
          [rs(buff("all_allies", 1, 0, "round"))]),
         ("eII", "twin_wardens", "Twin Wardens", "Elite. Two shields, one wall.",
          "Warden's Oath", "rare", "Round Start: Grant your strongest ally Tough and +0|+2.",
          [rs(kw("strongest_ally", "tough"), buff("strongest_ally", 0, 2))]),
     ]},
    {"pack": "expansion1", "champions": ["Quenna Halloway", "Corisande Pike", "Peregrine Thimble", "Tessaly Hitch"],
     "archetype": "arcane", "personality": "combo", "spells": 8, "key": "halloway",
     "style": "Halloway Gamblers: lucky charms, knotted spells and loaded dice",
     "foes": [
         ("II", "halloway_gamblers", "Halloway Gamblers", "The house always wins, and they are the house.",
          "House Edge", "rare", "Round End: Draw 1.",
          [re_({"op": "draw", "amount": 1})]),
         ("eII", "loaded_dice", "Loaded Dice", "Elite. Every roll lands on your units.",
          "Loaded Dice", "rare", "Round Start: Deal 1 to two random enemies.",
          [rs(dmg("random_enemy", 1), dmg("random_enemy", 1))]),
     ]},
    {"pack": "expansion1", "champions": ["Juniper Quickwick", "Gilda Rivetbright", "Orrin Sevenfold"],
     "archetype": "forge", "personality": "midrange", "spells": 5, "key": "rivetbright",
     "style": "Rivetbright Guild: outfitted crews and marked targets",
     "foes": [
         ("III", "rivetbright_guild", "Rivetbright Guild", "Their crews are kitted out before the fight starts.",
          "Guild Kit", "epic", "Round Start: Grant your strongest ally +1|+1 and Tough.",
          [rs(buff("strongest_ally", 1, 1), kw("strongest_ally", "tough"))]),
         ("eIII", "seven_marks", "The Seven Marks", "Elite. They mark a target, then they hit it.",
          "Marked Target", "epic", "Round Start: Deal 1 to the strongest enemy and the enemy Nexus.",
          [rs(dmg("strongest_enemy", 1), dmg("enemy_nexus", 1))]),
     ]},
    {"pack": "expansion1", "champions": ["Severine Marrow", "Nim", "Sola Brindlethorn", "Almer Turnwheel", "Brannoc Emberjaw", "Oriel Mossveil"],
     "archetype": "wild", "personality": "midrange", "spells": 5, "key": "marrow_bloom",
     "style": "Marrow Bloom: grafted growths that get bigger every season",
     "foes": [
         ("I", "marrow_bloom", "Marrow Bloom", "Things grow strangely where they walk.",
          "Grafted Growth", "common", "Round End: Grant your weakest ally +1|+1.",
          [re_(buff("weakest_ally", 1, 1))]),
         ("eIII", "turning_wheel", "The Turning Wheel", "Elite. Every season makes their grove stronger.",
          "Turn of the Wheel", "epic", "Round Start: Grant all allies +0|+1 and your strongest ally +1|+0.",
          [rs(buff("all_allies", 0, 1), buff("strongest_ally", 1, 0))]),
     ]},
    {"pack": "expansion1", "champions": ["Vessa Hivecroft", "Hallam Oakes", "Ebba Stonemarch", "Dain Corrowmark"],
     "archetype": "horde", "personality": "aggressive", "spells": 5, "key": "marchland",
     "style": "Marchland Hosts: hive-folk and stone villages that turn out everyone",
     "foes": [
         ("III", "marchland_host", "Marchland Host", "Every village on the march sends its people.",
          "Muster the Village", "epic", "Round Start: Summon two Broodlings.",
          [rs(summon("base:broodling", 2))]),
         ("eII", "hive_keeper", "Hive Keeper", "Elite. Each fallen worker stings on the way out.",
          "Dying Sting", "rare", "When an ally dies, deal 1 to the enemy Nexus.",
          [on("ally_dies", dmg("enemy_nexus", 1))]),
     ]},
    # ----- Astralab packs -----
    {"pack": "astra_elight", "region": "Order of the Eternal Light", "archetype": "bastion", "personality": "defensive",
     "spells": 6, "key": "elight",
     "style": "Order of the Eternal Light: blessed knights with Barrier, healing and conviction",
     "foes": [
         ("I", "novice_choir", "Novice Choir", "Their hymn mends cuts as fast as you make them.",
          "Choir of Mending", "common", "Round Start: Heal your Nexus 1 and grant your weakest ally +0|+2.",
          [rs(heal("own_nexus", 1), buff("weakest_ally", 0, 2))]),
         ("II", "templar_vanguard", "Templar Vanguard", "They grow surer with every swing.",
          "Conviction", "rare", "When you summon an ally, grant it Conviction.",
          [on("ally_summoned", kw("event_unit", "astra_elight:conviction_keyword"))]),
         ("eII", "aegis_paladin", "Aegis Paladin", "Elite. The light wraps her best knight first.",
          "Aegis of Dawn", "rare", "Round Start: Grant your strongest ally Barrier.",
          [rs(kw("strongest_ally", "barrier", "round"))]),
         ("eIII", "radiant_tribunal", "The Radiant Tribunal", "Elite. The court of light has judged you.",
          "Radiant Verdict", "epic", "When you summon an ally, grant it Valor. Round Start: Heal your Nexus 2.",
          [on("ally_summoned", kw("event_unit", "astra_elight:valor")), rs(heal("own_nexus", 2))]),
     ]},
    {"pack": "astra_rev", "region": "The Final Revelation", "archetype": "clockwork", "personality": "control",
     "spells": 6, "key": "rev",
     "style": "The Final Revelation: star-seed cults that petrify and outlast you",
     "foes": [
         ("I", "star_seed_cult", "Star-Seed Cult", "They plant seeds that hatch into stranger things.",
          "Seeded Stars", "common", "Round Start: Summon a Star-Seed.",
          [rs(summon("astra_rev:star_seed"))]),
         ("II", "doomsayers", "Doomsayers", "Their prophecies get worse each round, and truer.",
          "Doom Foretold", "rare", "Round Start: Grant your strongest ally +1|+0. When you summon an ally, grant it +0|+1.",
          [rs(buff("strongest_ally", 1, 0)), on("ally_summoned", buff("event_unit", 0, 1))]),
         ("eII", "preserving_choir", "Preserving Choir", "Elite. Nothing they guard is allowed to end.",
          "Preservation", "rare", "Round Start: Heal your Nexus 2 and grant your weakest ally +0|+2.",
          [rs(heal("own_nexus", 2), buff("weakest_ally", 0, 2))]),
         ("eIII", "petrifying_gaze", "The Petrifying Gaze", "Elite. Whatever it looks at turns to ash and stone.",
          "Ash Gaze", "epic", "When an ally dies, turn the weakest enemy follower into an Ash Statue.",
          [on("ally_dies", {"op": "transform", "target": "weakest_enemy_follower", "card": "astra_rev:ash_statue"},
              restriction=ONCE_A_ROUND)]),
     ]},
    {"pack": "astra_torment", "region": "Reign of Torment", "archetype": "hex", "personality": "control",
     "spells": 6, "key": "torment",
     "style": "Reign of Torment: spiteful courtiers, hexes and the headsman's axe",
     "foes": [
         ("I", "mourning_court", "Mourning Court", "Every tear they shed stings your Nexus.",
          "Bitter Tears", "common", "Round End: Deal 1 to the enemy Nexus.",
          [re_(dmg("enemy_nexus", 1))]),
         ("II", "spiteful_courtiers", "Spiteful Courtiers", "Hurt them, and they hurt you back.",
          "Spite", "rare", "When you summon an ally, grant it Spite.",
          [on("ally_summoned", kw("event_unit", "astra_torment:spite"))]),
         ("eII", "headsmans_block", "The Headsman's Block", "Elite. The weak do not leave this court.",
          "Execution", "rare", "Round End: Kill each enemy with 1 Health or less.",
          [re_({"op": "execute", "amount": 1})]),
         ("eIII", "hag_queen", "The Hag Queen", "Elite. Her curses find your hand before you do.",
          "Hag's Curse", "epic", "Round Start: A random card in the enemy's hand costs 1 more. Deal 1 to the enemy Nexus.",
          [rs({"op": "tax", "cards": "hand", "amount": 1}, dmg("enemy_nexus", 1))]),
     ]},
]
# Second-wave Worlds Beyond sets keep their rows with the rest of each set (tools/worlds2/).
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from worlds2 import build as _worlds2  # noqa: E402
GROUPS += _worlds2.set_field("foes")

# New Worlds Beyond sets of the 63 new champions keep their rows with their kits (tools/champions63/*_set_extras.py).
import champions63  # noqa: E402
GROUPS += champions63.set_rows("foes")

# Astralab "II" encounters stretch to the top tiers (these packs have only four foes each).
TIER_OVERRIDE = {"astra_elight": {"II": [3, 13]}, "astra_rev": {"II": [3, 13]}, "astra_torment": {"II": [3, 13]}}


# ---------- card data ----------
DB = cc.Db()
SC = cc.Scorer(DB)
RAW, DECKS, CHAMPS = {}, {}, []
for root in cc.roots():
    for path in cc.files(root, "cards"):
        with open(path, encoding="utf-8") as f:
            for c in json.load(f)["cards"]:
                RAW[c["id"]] = c
    for path in cc.files(root, "decks"):
        with open(path, encoding="utf-8") as f:
            for d in json.load(f).get("decks", []):
                DECKS[d["id"]] = d
    for path in cc.files(root, "champions"):
        with open(path, encoding="utf-8") as f:
            CHAMPS.extend(json.load(f).get("champions", []))


def usable(c):
    kws = set(c.get("keywords", []))
    return (not c.get("token") and not c.get("champion") and not c.get("loot") and c["id"] not in DB.champion_cards
            and c.get("collectible", True) and c["type"] in ("unit", "spell", "landmark", "equipment")
            and "elusive" not in kws and "win_game" not in json.dumps(c.get("abilities", [])))


def group_pool(g):
    chs = [ch for ch in CHAMPS if (ch.get("region") == g["region"] if "region" in g else ch["name"] in g["champions"])]
    if "champions" in g:
        missing = set(g["champions"]) - {ch["name"] for ch in chs}
        assert not missing, missing
    ids = set()
    for ch in chs:
        ids |= set(DECKS.get(ch["starter_deck"], {}).get("cards", [])) | set(ch.get("support_cards", []))
    return [RAW[i] for i in sorted(ids) if i in RAW and usable(RAW[i])]


GENERAL = [c for c in RAW.values() if c["id"].startswith("base:") and usable(c)]


def ratio(cid):
    return cc.card_ratio(DB, SC, cid)


def build_deck(pool, spells, tier, rnd):
    top = MAX_COST[tier]
    pool = [c for c in pool if c["cost"] <= top]
    rnd.shuffle(pool)
    picks = []

    def take(cands, n_cards, test):
        got = 0
        for c in cands:
            if got >= n_cards:
                break
            if any(p[0]["id"] == c["id"] for p in picks) or not test(c):
                continue
            picks.append([c, 0])
            got += 1

    take(pool, max(1, round(spells / 2.5)), lambda c: c["type"] == "spell")
    take(pool, (TOP_END[tier] + 1) // 2, lambda c: c["type"] != "spell" and c["cost"] >= 5)
    take(pool, 10 - len(picks), lambda c: c["type"] != "spell" and c["cost"] <= 4)
    take(pool + GENERAL, 10 - len(picks), lambda c: c["type"] != "spell" and c["cost"] <= top)
    for p in picks:
        p[1] = 3 if p[0]["cost"] <= 3 else 2
    total = sum(p[1] for p in picks)
    while total > DECK_SIZE:
        p = max((p for p in picks if p[1] > 1), key=lambda p: (p[0]["cost"], p[0]["id"]))
        p[1] -= 1
        total -= 1
    i = 0
    cheap = sorted(picks, key=lambda p: (p[0]["cost"], p[0]["id"]))
    while total < DECK_SIZE:
        p = cheap[i % len(cheap)]
        if p[1] < 3:
            p[1] += 1
            total += 1
        i += 1
    cards = [p[0]["id"] for p in picks for _ in range(p[1])]
    tries = 0
    while cc.deck_ratio(DB, SC, cards) > DECK_LIMIT and tries < 80:
        tries += 1
        used = set(cards)
        worst = max(used, key=lambda cid: (ratio(cid), cid))
        wc = RAW[worst]
        cands = [c for c in pool + GENERAL if c["id"] not in used and c["type"] == wc["type"] and c["cost"] <= top
                 and abs(c["cost"] - wc["cost"]) <= 1 and ratio(c["id"]) < ratio(worst) - 0.05]
        if not cands:
            cands = [c for c in GENERAL if c["id"] not in used and c["cost"] <= top and c["type"] != "spell"
                     and ratio(c["id"]) < ratio(worst) - 0.05]
        if not cands:
            break
        best = max(cands, key=lambda c: (c in pool, -abs(c["cost"] - wc["cost"]), c["id"]))
        cards = [best["id"] if x == worst else x for x in cards]
    return sorted(cards, key=lambda cid: (RAW[cid]["cost"], cid))


CAPTION = {"eII": "Elite power. ", "eIII": "Elite power. "}


def main():
    out = {}   # pack -> (foes, powers)
    worst = 0.0
    for g in GROUPS:
        pack = g["pack"]
        foes, powers = out.setdefault(pack, ([], []))
        pool = group_pool(g)
        key = g.get("key") or g["region"].lower().replace("the ", "").replace(" ", "_")
        rnd = random.Random("foes:" + pack + ":" + key)
        by_tier = {}
        for (tier, pkey, name, desc, pname, rarity, text, abilities) in g["foes"]:
            pid = "%s:foe_%s" % (pack, pkey)
            powers.append({"id": pid, "name": pname, "rarity": rarity, "text": CAPTION.get(tier, "Enemy power. ") + text,
                           "abilities": abilities, "weight": 0, "archetype": "foe_" + g["archetype"]})
            by_tier[tier] = pid
        for (tier, pkey, name, desc, *_rest) in g["foes"]:
            pw = [by_tier[tier]]
            # Elites also carry their group's encounter power (the highest one below them), as base elites do.
            enc = [t for t in ("III", "II", "I") if t in by_tier and t != tier]
            if tier.startswith("e") and enc:
                pw.append(by_tier[enc[0]])
            cards = build_deck(pool, g["spells"], tier, rnd)
            worst = max(worst, cc.deck_ratio(DB, SC, cards))
            foe = {"id": "%s:foe_%s" % (pack, pkey), "name": name, "archetype": g["archetype"], "style": g["style"],
                   "description": desc, "tiers": TIER_OVERRIDE.get(pack, {}).get(tier, TIERS[tier]),
                   "stops": STOPS[tier], "personality": g["personality"], "powers": pw, "cards": cards}
            if "region" in g:
                foe["regions"] = [g["region"]]
            else:   # theme groups: the regions of their champions (pack roads with "foes": "region" use them)
                foe["regions"] = sorted({ch["region"] for ch in CHAMPS if ch["name"] in g["champions"]})
            foes.append(foe)
    for pack, (foes, powers) in out.items():
        base = os.path.join(ROOT, "content/packs", pack)
        for path, kind, data in ((os.path.join(base, "foes/foes_pack1.json"), "foes", foes),
                                 (os.path.join(base, "powers/foe_powers1.json"), "powers", powers)):
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as f:
                json.dump({"schema_version": 1, kind: data}, f, indent=1, ensure_ascii=False)
                f.write("\n")
        print("%s: %d foes, %d powers" % (pack, len(foes), len(powers)))
    print("highest pack foe deck ratio %.3f (line %.3f)" % (worst, cc.ENEMY_DECK_MAX))


if __name__ == "__main__":
    main()
