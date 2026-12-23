"""Monster bounties batch 1 (2026-12-22, Thomas picked the idea: "track a named monster over several runs, collecting
clues to its weakness before the big hunt").

Ten named monsters. The bounty board (Quests > Bounties) shows three; you track one. Every adventure then has fresh
tracks of it at a few stops, each clue rules out some of the six hunting tools, and from the second clue on you may go
on the hunt with the tool you trust (src/progression/bounties.gd has the rules, src/ui/bounty_board.gd the pages).

Writes
  assets/bounties/bounties.json             the monsters, the tools with their clue lines and the shared numbers
  content/base/powers/bounties.json         four powers a monster (two, its hide, its rage) and the hunting kits
  content/base/cards/bounty_tools.json      the thrown tools: one that finds the weak spot, one that does not
  content/base/relics/bounty_trophies.json  one trophy relic a monster ("trophy", "bounty": never offered)
  content/base/modes/bounties.json          the hunt itself (mode kind "hunt")
Pictures: tools/art/bounty_art.py. A new monster needs a row here and its painting there. `--check` compares (tests).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from powers3_lib import ab, cmp, create, dmg, heal, kw, op, perm, summon, temp, ROOT, write_json  # noqa: E402

BOUNTY_FILE = "assets/bounties/bounties.json"
POWERS_FILE = "content/base/powers/bounties.json"
CARDS_FILE = "content/base/cards/bounty_tools.json"
RELICS_FILE = "content/base/relics/bounty_trophies.json"
MODES_FILE = "content/base/modes/bounties.json"
MODE = "base:mode_hunt"

NUMBERS = {
    "wins": 4,             # adventures won before the board opens
    "posters": 3,          # monsters on the board
    "tracks": 2,           # stops with fresh tracks in a run ...
    "home_tracks": 3,      # ... and in the monster's own land
    "rules_out": [2, 1, 1, 1],   # tools each clue rules out: six tools, one weakness
    "hunt_at": 2,          # clues needed to set out
    "early": {"2": 50, "3": 25},   # percent more pay for setting out with this few clues
    "sighting": [8, 1],   # Nexus of the first meeting: base + per danger
    "lair": [13, 2],      # ... and in its lair
    "bite": [20, 50],      # percent stronger units and effects than the road's other enemies: first meeting, lair
    "rank_bite": 10,       # ... and more each time it comes back
    "lair_gems": 1,        # extra mana gems it starts with in its lair
    "rank_nexus": 20,      # percent more Nexus each time you have slain it before (up to max_rank times)
    "rank_pay": 25,
    "max_rank": 5,
}

# The tools: key, name, the beast is afraid of ..., what a clue says when it rules the tool out (two lines each), and what
# the last clue says when it is the one. Then its card: cost, text, effects.
TOOLS = [
    ("flame", "Flame Pot", "fire",
     ["The ashes in its den are still warm. It sleeps in the embers.", "It walked straight through a burning barn and never hurried."],
     "It circled the watchfire all night and would not step into the light of the flames.",
     1, "Deal 2 to all enemies.", [dmg("all_enemies", 2)]),
    ("frost", "Frost Snare", "frost",
     ["Its prints cross the frozen lake without one slip.", "Frost on its fur, and not a single shiver mark. Cold is a blanket to it."],
     "It broke off the chase at the first snow and ran for the nearest warm cave.",
     1, "Stun the strongest enemy.", [op("stun", target="strongest_enemy")]),
    ("iron", "Barbed Harpoon", "iron",
     ["Broken spearheads lie all along its trail. Not one of them is bloody.", "It bent the smith's gate like a reed and kept the hinges to chew on."],
     "One old arrowhead was enough: a dark stain, and a limp that never healed.",
     1, "Deal 4 to the strongest enemy.", [dmg("strongest_enemy", 4)]),
    ("sound", "Silver Bell", "sound",
     ["The chapel rang all night. It slept under the tower.", "A hunting horn did nothing but tell it where to find the hunter."],
     "When the temple bell struck noon it dropped its kill and fled, shaking its head.",
     1, "Silence the strongest enemy follower.", [op("silence", target="strongest_enemy_follower")]),
    ("venom", "Bitter Bait", "poison",
     ["It ate the nightshade patch, roots and all, and came back for more.", "Three poisoned sheep, clean bones, and a very healthy beast."],
     "It was sick for two days after a bad mushroom. The trail is hard to miss.",
     1, "Give the strongest enemy -3|-3.", [perm("strongest_enemy", -3, -3)]),
    ("light", "Sun Lantern", "light",
     ["It basks on the hilltop at high noon like a cat.", "The lighthouse beam crossed its eyes. It yawned."],
     "Every print stops at the edge of the shade. It has never once crossed open sunlight.",
     1, "Give all allies +2|+1 this round.", [temp("all_allies", 2, 1)]),
]
WEAK_TEXT = " Weak spot: a deep wound to Nexus and guard."
DUD_TEXT = " The beast shrugs it off."
WEAK = [dmg("enemy_nexus", {"max": [2, {"div": [{"nexus_max": "enemy"}, 9]}]}), op("batter", amount=3)]


def later(n):
    return [{"type": "round_at_least", "value": n}]


# key, name, regions (the first one is where it is hunted), danger 2-5, foe (whose deck it leads), what the poster says,
# powers (name, text, abilities) x2, hide, rage, trophy (key, name, archetype, text, abilities), growls (sighting, lair).
MONSTERS = [
    ("redmaw", "Redmaw", ["Crimson Reach", "The Hellbreak", "Reign of Torment"], 3, "base:foe_hunters_huntmaster",
     "A red hound the size of a barn. It follows armies, and it is never hungry for long.",
     ("Taste for Battle", "When an ally kills a unit, grant it +1|+1.", [ab("ally_kills", [perm("event_unit", 1, 1)])]),
     ("The Red Pack", "Round Start from Round 2: Summon a Spectral Hound.", [ab("round_start", [summon("base:spectral_hound")], later(2))]),
     ("Bloodmatted Hide", "When an ally strikes the enemy Nexus, heal your Nexus 3.", [ab("ally_strikes_nexus", [heal("own_nexus", 3)])]),
     ("The Last Hunt", "Now: Grant all allies +1|+1. Round Start: Give your strongest ally Overwhelm.",
      [ab("nexus_half", [perm("all_allies", 1, 1)]), ab("round_start", [kw("strongest_ally", "overwhelm")])]),
     ("redmaws_tusk", "Redmaw's Tusk", "aggro", "When an ally kills a unit, deal 2 to the enemy Nexus.", [ab("ally_kills", [dmg("enemy_nexus", 2)])]),
     ["A growl you feel in your boots before you hear it.", "It has stopped running. It was never running away."]),
    ("brass_locust", "The Brass Locust", ["Gearhaven", "Neon Verge", "The Starfall"], 3, "base:foe_clockwork_grand_mechanism",
     "It eats engines and lays more of itself. The mill district has gone very quiet.",
     ("Hatching Gears", "Round Start: Summon a Gear Sprite.", [ab("round_start", [summon("base:gear_sprite")])]),
     ("Swarm Hum", "When you summon an ally, deal 1 to a random enemy.", [ab("ally_summoned", [dmg("random_enemy", 1)])]),
     ("Riveted Shell", "Round Start: Give your strongest ally Barrier this round.", [ab("round_start", [kw("strongest_ally", "barrier", "round")])]),
     ("The Swarm Unfolds", "Now: Summon two Gear Sprites. Round Start: Grant all allies +1|+0.",
      [ab("nexus_half", [summon("base:gear_sprite", 2)]), ab("round_start", [perm("all_allies", 1, 0)])]),
     ("locust_mainspring", "Locust Mainspring", "combo", "When you play your third card in a round, refill 2 mana and grant all allies +1|+0.",
      [ab("card_played", [op("refill_mana", amount=2), perm("all_allies", 1, 0)], [cmp({"counter": "cards_played_round"}, "==", 3)])]),
     ["Something in the dark winds itself up, click by click.", "The nest is every machine you ever lost."]),
    ("old_grist", "Old Grist", ["Iron Dominion", "The Void War", "Order of the Eternal Light"], 2, "base:foe_bastion_iron_ranks",
     "Part boar, part millstone. It has ground three border forts to flour.",
     ("Grind to Flour", "Round End: Deal 2 to the enemy Nexus.", [ab("round_end", [dmg("enemy_nexus", 2)])]),
     ("Rolling Charge", "When an ally attacks, grant it +1|+0 this round.", [ab("ally_attacks", [temp("event_unit", 1, 0)])]),
     ("Millstone Back", "Round Start: Grant all allies +0|+1.", [ab("round_start", [perm("all_allies", 0, 1)])]),
     ("The Stone Turns", "Now: Grant your strongest ally +3|+3 and Tough. Round End: Deal 2 to all enemies.",
      [ab("nexus_half", [perm("strongest_ally", 3, 3), kw("strongest_ally", "tough")]), ab("round_end", [dmg("all_enemies", 2)])]),
     ("gristplate", "Gristplate", "defense", "When an ally blocks, grant it +0|+2 and deal 1 to the enemy Nexus.",
      [ab("ally_blocks", [perm("event_unit", 0, 2), dmg("enemy_nexus", 1)])]),
     ["Stone rolls over stone, somewhere uphill. It is getting closer.", "Flour to the knee, and none of it is wheat."]),
    ("rimeantler", "Rimeantler", ["Frostmere", "The Final Revelation"], 3, "base:foe_frost_glacier_court",
     "A stag of blue ice. Where it lowers its head, the village wells freeze for a year.",
     ("Lowered Crown", "Round Start: Frostbite the strongest enemy.", [ab("round_start", [op("frostbite", target="strongest_enemy")])]),
     ("White Stampede", "Round Start from Round 3: Summon a Rime Thrall.", [ab("round_start", [summon("base:rime_thrall")], later(3))]),
     ("Coat of Rime", "When you summon an ally, grant it +0|+2.", [ab("ally_summoned", [perm("event_unit", 0, 2)])]),
     ("Winter Lowers Its Head", "Now: Stun all enemies. Round Start: Frostbite the weakest enemy.",
      [ab("nexus_half", [op("stun", target="all_enemies")]), ab("round_start", [op("frostbite", target="weakest_enemy")])]),
     ("rimeantler_crown", "Rimeantler Crown", "control", "Round Start: Frostbite the strongest enemy and deal 1 to it.",
      [ab("round_start", [op("frostbite", target="strongest_enemy"), dmg("strongest_enemy", 1)])]),
     ["The snow around you rises, very slowly, on antlers.", "It lowers its head. Every breath in the cave turns white."]),
    ("kilnback", "Kilnback", ["Cinderholt", "The Drake Clans"], 4, "base:foe_pyre_furnace_wardens",
     "A salamander with a burning kiln for a spine. It has already baked two towns.",
     ("Spitting Embers", "Round Start: Deal 1 to a random enemy, twice.", [ab("round_start", [dmg("random_enemy", 1), dmg("random_enemy", 1)])]),
     ("Baked Earth", "Round End from Round 2: Deal 3 to the enemy Nexus.", [ab("round_end", [dmg("enemy_nexus", 3)], later(2))]),
     ("Glazed Scales", "When an ally survives damage, grant it +1|+1.", [ab("ally_survives_damage", [perm("event_unit", 1, 1)])]),
     ("Open the Kiln", "Now: Deal 3 to all enemies. Round End: Deal 1 to all enemies.",
      [ab("nexus_half", [dmg("all_enemies", 3)]), ab("round_end", [dmg("all_enemies", 1)])]),
     ("kilnback_ember", "Kilnback Ember", "spells", "When you cast a spell, deal 1 to the enemy Nexus and 1 to the weakest enemy.",
      [ab("spell_cast", [dmg("enemy_nexus", 1), dmg("weakest_enemy", 1)])]),
     ["The ground is warm. The ground should not be warm.", "The kiln door stands open, and something in there blinks."]),
    ("fogspinner", "The Fogspinner", ["Hollowfen", "The Gaslit Veil", "The Forgotten One"], 4, "base:foe_grave_lantern_of_souls",
     "A spider that spins fog. People walk into it to look for the people who walked into it.",
     ("Threads of Fog", "Round Start: Give the strongest enemy -2|-0 this round.", [ab("round_start", [temp("strongest_enemy", -2, 0)])]),
     ("Wrapped for Later", "When an enemy dies, summon a Wisp.", [ab("enemy_dies", [summon("base:wisp")])]),
     ("Veil of Fog", "Round Start: Give your strongest ally Elusive this round.", [ab("round_start", [kw("strongest_ally", "elusive", "round")])]),
     ("The Web Closes", "Now: Summon two Wisps. Round End: Drain 2 from the enemy Nexus.",
      [ab("nexus_half", [summon("base:wisp", 2)]), ab("round_end", [op("drain", target="enemy_nexus", amount=2)])]),
     ("fogsilk_shroud", "Fogsilk Shroud", "evasion", "Round Start: Give your weakest ally +2|+0 and Elusive this round.",
      [ab("round_start", [temp("weakest_ally", 2, 0), kw("weakest_ally", "elusive", "round")])]),
     ["Eight soft steps. You only counted seven.", "Every lantern lost in the fen hangs here, still lit."]),
    ("anchorjaw", "Anchorjaw", ["Saltspire", "The Moonward Isles"], 2, "base:foe_raiders_black_sail_raiders",
     "An eel as long as a pier, with every anchor it ever swallowed still in its teeth.",
     ("Dragging Chains", "Round Start: Stun the weakest enemy.", [ab("round_start", [op("stun", target="weakest_enemy")])]),
     ("Hull Breaker", "When an ally strikes the enemy Nexus, deal 1 to it.", [ab("ally_strikes_nexus", [dmg("enemy_nexus", 1)])]),
     ("Slick Skin", "Round End: Heal all allies 2 and your Nexus 1.", [ab("round_end", [heal("all_allies", 2), heal("own_nexus", 1)])]),
     ("Man the Pumps", "Now: Recall the strongest enemy. Round Start: Grant your weakest ally +1|+1.",
      [ab("nexus_half", [op("recall", target="strongest_enemy")]), ab("round_start", [perm("weakest_ally", 1, 1)])]),
     ("anchor_tooth", "Anchor Tooth", "aggro", "When an ally strikes the enemy Nexus, Stun the weakest enemy.",
      [ab("ally_strikes_nexus", [op("stun", target="weakest_enemy")])]),
     ["The tide goes out much too fast.", "Anchors on the ceiling. You are standing in its mouth."]),
    ("mirror_moth", "The Mirror Moth", ["Starweald", "Hikari Academy", "The Hollow Carnival"], 5, "base:foe_arcane_mirror_adept",
     "Its wings show you somebody you know. Whoever steps closer is not seen again.",
     ("Borrowed Faces", "Round Start from Round 2: Create a copy of your strongest ally.", [ab("round_start", [op("create_copy", target="strongest_ally")], later(2))]),
     ("Powder of Doubt", "Round Start: Give all enemies -1|-0 this round.", [ab("round_start", [temp("all_enemies", -1, 0)])]),
     ("Mirrored Wings", "When you summon an ally, grant it SpellShield.", [ab("ally_summoned", [kw("event_unit", "spellshield")])]),
     ("Every Face at Once", "Now: Grant all allies +2|+1. Round Start: Silence the strongest enemy follower.",
      [ab("nexus_half", [perm("all_allies", 2, 1)]), ab("round_start", [op("silence", target="strongest_enemy_follower")])]),
     ("moth_mirror", "Moth Mirror", "midrange", "Round Start: Create a copy of your weakest follower.",
      [ab("round_start", [op("create_copy", target="weakest_ally_follower")])]),
     ["A friend waves from the treeline. They have been waving for a while.", "A hundred of you look back, and one of them smiles first."]),
    ("burrow_queen", "The Burrow Queen", ["Thornwild", "The Worldspine"], 3, "base:foe_wild_mossback_matriarch",
     "A mole the size of a hill, wearing the forest as a cloak. Farms go missing, houses and all.",
     ("Under Your Feet", "Round End: Deal 1 to all enemies.", [ab("round_end", [dmg("all_enemies", 1)])]),
     ("Brood of the Burrow", "When an ally dies, summon a Bramble Shrew.", [ab("ally_dies", [summon("base:bramble_shrew")], [cmp({"count": "allies"}, "<=", 3)])]),
     ("Mossgrown Fur", "Round End: Heal your Nexus 3.", [ab("round_end", [heal("own_nexus", 3)])]),
     ("The Hill Stands Up", "Now: Deal 4 to the strongest enemy. Round Start: Grant your strongest ally +2|+2.",
      [ab("nexus_half", [dmg("strongest_enemy", 4)]), ab("round_start", [perm("strongest_ally", 2, 2)])]),
     ("burrow_claw", "Burrow Queen's Claw", "swarm", "Round End: If you have 3 or fewer allies, summon two Bramble Shrews.",
      [ab("round_end", [summon("base:bramble_shrew", 2)], [cmp({"count": "allies"}, "<=", 3)])]),
     ["The path sinks a hand's width. Then another.", "Roots, teeth, roots, teeth. The hill opens its eyes."]),
    ("sandgullet", "Sandgullet", ["Cinderholt", "The Ashfall Frontier", "The Gilded Necropolis"], 5, "base:foe_giants_titans_of_pass",
     "A worm that swallowed a caravan road, one caravan at a time. The dunes move when it breathes.",
     ("Swallow Whole", "Round End from Round 3: Kill the weakest enemy.", [ab("round_end", [op("kill", target="weakest_enemy")], later(3))]),
     ("Shifting Dunes", "Round Start: Grant your weakest ally +1|+1.", [ab("round_start", [perm("weakest_ally", 1, 1)])]),
     ("Sand Under the Skin", "When an ally survives damage, heal your Nexus 2.", [ab("ally_survives_damage", [heal("own_nexus", 2)])]),
     ("The Dune Opens", "Now: Deal 2 to all enemies. Round Start: Deal 3 to the enemy Nexus.",
      [ab("nexus_half", [dmg("all_enemies", 2)]), ab("round_start", [dmg("enemy_nexus", 3)])]),
     ("sandgullet_tooth", "Sandgullet Tooth", "control", "Round End: If the enemy has more units than you, kill the weakest one.",
      [ab("round_end", [op("kill", target="weakest_enemy")], [cmp({"count": "enemies"}, ">", {"count": "allies"})])]),
     ["The dune ahead of you breathes in.", "You are not on the sand any more. You are on its tongue."]),
]


def pid(monster, part):
    return "base:bounty_%s_%s" % (monster, part)


def kit(tool, right):
    return "base:bounty_kit_%s%s" % (tool, "" if right else "_dud")


def card(tool, right):
    return "base:bounty_%s%s" % (tool, "" if right else "_dud")


PARTS = [("first", "Monster. "), ("second", "Monster. "), ("hide", "Monster hide. "), ("rage", "Second phase. ")]


def bounties():
    monsters = []
    for m in MONSTERS:
        key, name, regions, danger, foe, about = m[:6]
        monsters.append({"id": key, "name": name, "regions": regions, "danger": danger, "foe": foe, "about": about,
                         "powers": [pid(key, "first"), pid(key, "second")], "hide": pid(key, "hide"), "rage": pid(key, "rage"),
                         "trophy": "base:trophy_" + m[10][0], "growls": m[11]})
    tools = [{"id": t[0], "name": t[1], "fears": t[2], "ruled_out": t[3], "found": t[4], "effect": t[6], "card": card(t[0], True), "card_dud": card(t[0], False),
              "kit": kit(t[0], True), "kit_dud": kit(t[0], False)} for t in TOOLS]
    return {"schema_version": 1, "about": "Monster bounties, written by tools/bounties_batch1.py (src/progression/bounties.gd).",
            "mode": MODE, "numbers": NUMBERS, "tools": tools, "monsters": monsters}


def powers():
    out = []
    for m in MONSTERS:
        for (part, prefix), (name, text, abilities) in zip(PARTS, m[6:10]):
            p = {"id": pid(m[0], part), "name": name, "rarity": "epic", "text": prefix + text, "abilities": abilities, "weight": 0,
                 "bounty": {"monster": m[0], "part": part}}
            if part == "rage":
                p["phase"] = 2
            out.append(p)
    for t in TOOLS:
        for right in (True, False):
            out.append({"id": kit(t[0], right), "name": "Hunting Kit: %s" % t[1], "rarity": "rare",
                        "text": "Hunting Kit. Round Start of Rounds 2, 3 and 4: Create a %s." % t[1],
                        "abilities": [ab("round_start", [create(card(t[0], right))], later(2), {"per_game": 3})], "weight": 0, "bounty": {"tool": t[0]}})
    return {"schema_version": 1, "powers": out}


def cards():
    out = []
    for t in TOOLS:
        for right in (True, False):
            out.append({"id": card(t[0], right), "name": t[1], "type": "spell", "cost": t[5], "speed": "burst", "rarity": "rare", "token": True,
                        "text": t[6] + (WEAK_TEXT if right else DUD_TEXT), "effects": t[7] + (WEAK if right else [])})
    return {"schema_version": 1, "cards": out}


def relics():
    out = []
    for m in MONSTERS:
        key, name, archetype, text, abilities = m[10]
        out.append({"id": "base:trophy_" + key, "name": name, "rarity": "epic", "trophy": True, "bounty": m[0], "archetype": archetype,
                    "text": text, "abilities": abilities})
    return {"schema_version": 1, "relics": out}


def modes():
    return {"schema_version": 1, "modes": [{
        "id": MODE, "name": "Monster Hunt", "kind": "hunt", "order": 90, "difficulty": 3, "columns": 8, "art": "thornwild",
        "description": "The hunt for a monster from your bounty board: eight stops, a first meeting on the way and its lair at the end."}]}


FILES = [(BOUNTY_FILE, bounties), (POWERS_FILE, powers), (CARDS_FILE, cards), (RELICS_FILE, relics), (MODES_FILE, modes)]


def main():
    keys = [m[0] for m in MONSTERS]
    assert len(set(keys)) == len(keys), "duplicate monsters"
    assert sum(NUMBERS["rules_out"]) == len(TOOLS) - 1, "the clues must leave exactly one tool"
    if "--check" in sys.argv:
        for path, build in FILES:
            with open(os.path.join(ROOT, path), encoding="utf-8") as f:
                if json.load(f) != json.loads(json.dumps(build())):
                    print("%s is out of date: run python tools/bounties_batch1.py" % path)
                    sys.exit(1)
        print("bounties ok: %d monsters" % len(MONSTERS))
        return
    for path, build in FILES:
        os.makedirs(os.path.join(ROOT, os.path.dirname(path)), exist_ok=True)
        write_json(path, build())
    print("wrote %d monsters, %d powers" % (len(MONSTERS), len(powers()["powers"])))


if __name__ == "__main__":
    main()
