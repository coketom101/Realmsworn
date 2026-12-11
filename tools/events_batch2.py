"""Story events batch 2 (2026-12-10, Thomas: "more events and mid-run choices, so a run has more story moments
between battles"). Our own designs and words.

Writes the story deck that src/adventure/stories.gd deals from (story stops on the map and road moments after a
battle win). Every event here carries "story": true, so MapGenerator never copies it into a map: it only comes
through the deck, which picks by region (the adventure's and the run's champions'), story threads (event field
"after": a flag set by an earlier part) and battles won ("min_wins").

  content/base/stops/events_batch2.json        nine base regions, wanderers, story threads, road moments, pacts
  content/packs/<pack>/stops/events_batch2.json  Worlds Beyond sets, the Astralab packs, Hellbreak, Forgotten

Pictures: every event has its own painted scene, art/scenes/<pack>--story_<key>.jpg (tools/art/event_scenes.py,
2026-12-11); event() points `art` at it when the file exists, else at the regional painting it is given
("region:<slug>_<n>", art/regions). A new event needs a SCENES row there and its picture. Fights copy the cards of an existing foe (content kind foes), so enemy lists stay under
the card curve's enemy line.

Re-run after editing the tables below: `python tools/events_batch2.py` (rewrites its own files only).
`--check` exits 1 when the files on disk differ from what the script would write.
"""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
CONTENT = ROOT / "content"

LEAVE = {"label": "Walk on", "reward": {}}


def slug(region):
    s = region.lower()
    if s.startswith("the "):
        s = s[4:]
    out, gap = "", False
    for ch in s:
        if ch.isalnum():
            if gap and out:
                out += "_"
            out += ch
            gap = False
        else:
            gap = True
    return out


def region_art(region, n):
    return "region:%s_%d" % (slug(region), n)


_FOES = None


def foe_enemy(foe_id, nexus=12):
    """A fight's enemy: the cards and personality of an existing foe (tier one or two)."""
    global _FOES
    if _FOES is None:
        _FOES = {}
        for f in sorted(CONTENT.glob("**/foes/*.json")):
            for x in json.loads(f.read_text(encoding="utf-8"))["foes"]:
                _FOES[x["id"]] = x
    foe = _FOES[foe_id]
    out = {"cards": list(foe["cards"]), "nexus": nexus, "personality": foe.get("personality", "midrange")}
    return out


def event(pack, key, name, region, text, options, art, **extra):
    eid = "%s:story_%s" % (pack, key)
    if (ROOT / "art" / "scenes" / (eid.replace(":", "--") + ".jpg")).exists():
        art = eid   # its own painted scene (tools/art/event_scenes.py), else the regional painting given
    e = {"id": eid, "kind": "event", "name": name, "region": region, "description": text,
         "story": True, "event": {"text": text, "art": art, "options": options}}
    for k, v in extra.items():
        e[k] = v
    return e


def opt(label, reward=None, **more):
    o = {"label": label, "reward": reward or {}}
    o.update(more)
    return o


def gamble(label, cost, outcomes):
    """An option with chance outcomes: outcomes = [(weight, label, text, reward), ...]."""
    return {"label": label, "cost": cost,
            "outcomes": [{"weight": w, "label": l, "text": t, "reward": r} for w, l, t, r in outcomes]}


def fight(label, name, enemy, reward):
    return {"label": label, "fight": {"name": name, "enemy": enemy, "reward": reward}}


# ---------------------------------------------------------------- base: the nine regions (three each)
def base_regions():
    B = "base"
    out = []
    R = "Crimson Reach"
    out += [
        event(B, "reach_blood_oath", "The Blood Oath Stone", R,
              "A stone streaked with old oaths. Swear on it and the Reach remembers you, for better or worse.",
              [opt("Swear to win (take the curse Stubborn Foes: an epic power, more pay at the end)",
                   {"curse": "base:curse_stubborn_foes", "choose": "power", "min_rarity": "epic"}),
               opt("Swear to endure (lose 2 maximum Nexus health: a rare relic)",
                   {"choose": "relic", "count": 3}, cost={"max_nexus": 2}),
               LEAVE], region_art(R, 2), min_wins=1),
        event(B, "reach_pit_fighter", "The Retired Pit Fighter", R,
              "A scarred old fighter sits by the road, sharpening a blade he no longer needs.",
              [opt("Ask him to teach you (upgrade a card)", {"choose": "upgrade", "count": 3}),
               opt("Buy his blade (30 gold: an item for your champion)",
                   {"choose": "item", "target": "champion", "count": 3}, cost={"gold": 30}),
               opt("Share your water (heal 6)", {"heal": 6})], region_art(R, 3), road=True),
        event(B, "reach_red_market", "The Red Market", R,
              "Stalls of iron and blood-red silk. Everything here was won in a fight, and is sold like it.",
              [opt("Haggle (25 gold: choose a card, two copies)", {"choose": "card", "count": 4}, cost={"gold": 25}),
               gamble("Bet on the evening bout (20 gold)", {"gold": 20},
                      [(55, "win 60 gold", "Your fighter stands last.", {"gold": 60}),
                       (45, "lose it", "Your fighter falls in the second round.", {})]),
               LEAVE], region_art(R, 1)),
    ]
    R = "Iron Dominion"
    out += [
        event(B, "dominion_conscription", "The Conscription Post", R,
              "A Dominion officer counts heads at a checkpoint. Every head counted is a soldier for the march.",
              [opt("Lend them your banner (a support champion joins you)", {"choose": "champion", "count": 2}),
               opt("Bribe your way through (40 gold: a rare power)", {"choose": "power", "min_rarity": "rare"},
                   cost={"gold": 40}),
               opt("Show your papers (15 gold for your trouble)", {"gold": 15})], region_art(R, 1)),
        event(B, "dominion_war_college", "The War College", R,
              "Old generals argue over a sand table. They will teach anyone who has already won a battle.",
              [opt("Take the strategy course (needs 2 wins: choose a power)", {"choose": "power", "count": 4},
                   requires={"wins": 2}),
               opt("Sell them your maps (25 gold)", {"gold": 25}),
               LEAVE], region_art(R, 3), min_wins=1),
        event(B, "dominion_iron_tithe", "The Iron Tithe", R,
              "A tax collector in black iron demands a tithe of every traveller: coin, or blood.",
              [opt("Pay in coin (30 gold: he stamps your pass, +1 reroll)", {"rerolls": 1}, cost={"gold": 30}),
               opt("Pay in blood (lose 4 Nexus health: an item)", {"choose": "item", "count": 3}, cost={"nexus": 4}),
               fight("Refuse (a battle for 50 gold and a rare relic)", "The Tithe Guard",
                     foe_enemy("base:foe_legion_drill_squad", 12), {"gold": 50, "choose": "relic", "count": 2}),
               opt("Hide in a turnip cart (sneak past, nothing lost)", {})],
              region_art(R, 2)),
    ]
    R = "Frostmere"
    out += [
        event(B, "frost_sleeping_giant", "The Sleeping Giant", R,
              "A frost giant sleeps under the snow, a sack of plunder tucked under one enormous arm.",
              [gamble("Tiptoe in for the sack (lose 3 Nexus health)", {"nexus": 3},
                      [(65, "a relic", "You slip the sack free.", {"choose": "relic", "count": 3}),
                       (35, "60 gold", "Only coins, but a lot of them.", {"gold": 60})]),
               fight("Wake him (a battle for an epic power)", "The Woken Giant",
                     foe_enemy("base:foe_giants_tall_folk", 14), {"choose": "power", "min_rarity": "epic"}),
               LEAVE], region_art(R, 2)),
        event(B, "frost_ice_mirror", "The Ice Mirror", R,
              "A lake frozen smooth as glass shows you a stronger version of yourself.",
              [opt("Step through (lose 2 maximum Nexus health: upgrade two cards)",
                   {"choose": "upgrade", "count": 3, "then": {"choose": "upgrade", "count": 3}}, cost={"max_nexus": 2}),
               opt("Break the ice (remove a card)", {"remove": 1}),
               opt("Admire it (heal 5)", {"heal": 5})], region_art(R, 4)),
        event(B, "frost_hearth_hall", "The Hearth Hall", R,
              "A longhouse with the doors thrown open and a fire roaring. Strangers are guests until morning.",
              [opt("Rest by the fire (heal 10)", {"heal": 10}),
               opt("Trade stories (a card, and 10 gold)", {"gold": 10, "choose": "card"}),
               opt("Drink with the hunters (+3 maximum Nexus health)", {"max_nexus": 3})], region_art(R, 1),
              road=True),
    ]
    R = "Gearhaven"
    out += [
        event(B, "gear_patent_office", "The Patent Office", R,
              "A clerk buried in blueprints offers to register your deck as an invention, for a fee.",
              [opt("File a patent (35 gold: choose an item, then another)",
                   {"choose": "item", "count": 3, "then": {"choose": "item", "count": 3}}, cost={"gold": 35}),
               opt("Sell a blueprint (remove a card, 20 gold)", {"gold": 20, "remove": 1}),
               LEAVE], region_art(R, 3)),
        event(B, "gear_runaway_automaton", "The Runaway Automaton", R,
              "A little brass automaton has lost its maker. It follows you, clicking hopefully.",
              [gamble("Open it up (lose 2 Nexus health)", {"nexus": 2},
                      [(60, "a rare power", "A tiny power core hums inside.", {"choose": "power", "min_rarity": "rare"}),
                       (40, "spare parts", "Just springs and gears. Useful ones.", {"choose": "item", "count": 2})]),
               opt("Keep it (it sorts your deck: choose a card, two copies)", {"choose": "card", "count": 3}),
               opt("Return it to the guild (35 gold)", {"gold": 35})],
              region_art(R, 1)),
        event(B, "gear_steam_baths", "The Steam Baths", R,
              "Pipes hiss warm steam into tiled pools. A sign reads: Mechanics bathe free.",
              [opt("Oil your gear (20 gold: an item for your champion)", {"choose": "item", "target": "champion", "count": 3},
                   cost={"gold": 20}),
               opt("Soak (heal 8)", {"heal": 8})], "steam_vent", road=True),
    ]
    R = "Cinderholt"
    out += [
        event(B, "cinder_ash_prophet", "The Ash Prophet", R,
              "A prophet smeared in ash reads the future in cinders. She only reads for those who give something up.",
              [opt("Burn a card (remove a card: a rare power)", {"choose": "power", "min_rarity": "rare", "then": {"remove": 1}}),
               opt("Burn your gold (30 gold: an epic power)", {"choose": "power", "min_rarity": "epic"}, cost={"gold": 30}),
               LEAVE], region_art(R, 2)),
        event(B, "cinder_forge_trial", "The Forge Trial", R,
              "The smiths of Cinderholt hand a hammer to every traveller. Strike true and they make you something.",
              [gamble("Swing the hammer", {},
                      [(70, "a forged item", "Clean strike. The smiths cheer.", {"choose": "item", "count": 3}),
                       (30, "a champion's item", "A perfect strike. The master smith takes over.",
                        {"choose": "item", "target": "champion", "count": 3})]),
               opt("Watch and learn (upgrade a card)", {"choose": "upgrade", "count": 3})], region_art(R, 3)),
        event(B, "cinder_lava_crossing", "The Lava Crossing", R,
              "The bridge has burned. Stepping stones glow across a river of slow fire.",
              [opt("Jump the stones (lose 4 Nexus health: 45 gold found on the far bank)", {"gold": 45}, cost={"nexus": 4}),
               opt("Go the long way round (heal 4 on the walk)", {"heal": 4})], region_art(R, 4), road=True,
              road_only=True),
    ]
    R = "Hollowfen"
    out += [
        event(B, "fen_bog_witch", "The Bog Witch's Bargain", R,
              "A witch stirs a pot that smells of rain and old coins. She wants something living for something lasting.",
              [opt("Give her a year (lose 3 maximum Nexus health: an epic relic)",
                   {"choose": "relic", "count": 3, "min_rarity": "epic"}, cost={"max_nexus": 3}),
               opt("Give her a secret (take the curse Quick Hands: choose 2 powers)",
                   {"curse": "base:curse_quick_hands", "choose": "power", "then": {"choose": "power"}}),
               LEAVE], region_art(R, 2), min_wins=1),
        event(B, "fen_will_o_wisps", "The Will-o'-Wisps", R,
              "Little lights bob over the marsh, leading somewhere. They have never led anyone anywhere good. Probably.",
              [gamble("Follow them", {},
                      [(50, "a hidden hoard", "They lead you to a drowned chest!", {"gold": 50, "choose": "relic", "count": 2}),
                       (50, "deep water", "Cold water to the chest. You crawl out shivering.", {})]),
               opt("Catch one in a jar (a card)", {"choose": "card"})], region_art(R, 1)),
        event(B, "fen_frog_court", "The Frog Court", R,
              "A court of frogs in reed crowns is holding a trial. The defendant is a very small, very guilty newt.",
              [opt("Speak for the defence (heal 6, the newt thanks you with a card)", {"heal": 6, "choose": "card"}),
               opt("Speak for the crown (30 gold from the treasury)", {"gold": 30})], region_art(R, 3), road=True),
    ]
    R = "Saltspire"
    out += [
        event(B, "salt_message_bottle", "The Message in a Bottle", R,
              "A bottle washes up with a map inside. The X sits on a rock you can see from here.",
              [opt("Swim for it (lose 3 Nexus health: a rare relic)", {"choose": "relic", "count": 3}, cost={"nexus": 3}),
               opt("Sell the map to a sailor (30 gold)", {"gold": 30})], region_art(R, 1)),
        event(B, "salt_mutiny", "The Mutiny", R,
              "A ship's crew has tied up its captain. Both sides shout for you to settle it.",
              [fight("Side with the captain (a battle: she pays 40 gold and an item)", "The Mutineers",
                     foe_enemy("base:foe_raiders_reef_cutthroats", 12), {"gold": 40, "choose": "item", "count": 3}),
               opt("Side with the crew (they share the hold: a card and 20 gold)", {"gold": 20, "choose": "card"}),
               LEAVE], region_art(R, 2)),
        event(B, "salt_siren_song", "The Siren's Song", R,
              "A voice drifts over the water, sweet enough to forget the road. It knows your name.",
              [opt("Listen (take the curse Warded Champions: a rare relic and 30 gold)",
                   {"curse": "base:curse_warded_champions", "gold": 30, "choose": "relic", "count": 3}),
               opt("Stop your ears with wax (+1 reroll)", {"rerolls": 1}),
               LEAVE], region_art(R, 4), min_wins=1),
    ]
    R = "Starweald"
    out += [
        event(B, "weald_falling_star", "The Falling Star", R,
              "A star streaks low over the trees and lands somewhere close, still singing.",
              [opt("Run to the crater (a power)", {"choose": "power"}),
               opt("Make a wish (heal to full... almost: heal 12)", {"heal": 12})], region_art(R, 2), road=True),
        event(B, "weald_moon_well", "The Moon Well", R,
              "A well that only fills at night. What you drop in comes back changed.",
              [opt("Drop in a card (remove a card, then upgrade one)", {"choose": "upgrade", "count": 3, "then": {"remove": 1}}),
               opt("Drop in a coin (10 gold: +2 maximum Nexus health)", {"max_nexus": 2}, cost={"gold": 10}),
               LEAVE], region_art(R, 3)),
        event(B, "weald_star_cartographer", "The Star Cartographer", R,
              "An astronomer maps the sky above the road. Your path, she says, is written there too.",
              [opt("Ask her to read it (needs 3 powers: an epic power)", {"choose": "power", "min_rarity": "epic"},
                   requires={"powers": 3}),
               opt("Buy a star chart (20 gold: +1 reroll, +1 revive)", {"rerolls": 1, "revives": 1}, cost={"gold": 20}),
               opt("Help her with her charts (a card, two copies)", {"choose": "card"})],
              region_art(R, 1)),
    ]
    R = "Thornwild"
    out += [
        event(B, "thorn_wolf_mother", "The Wolf Mother", R,
              "A great grey wolf blocks the path, her cubs behind her. She is not angry. Yet.",
              [fight("Stand your ground (a battle for a rare power)", "The Wolf Mother",
                     foe_enemy("base:foe_hunters_moor_hounds", 12), {"choose": "power", "min_rarity": "rare"}),
               opt("Toss her your rations (15 gold of food: her cubs bring you a card)", {"choose": "card"},
                   cost={"gold": 15}),
               opt("Kneel and wait (heal 8, she lets you pass)", {"heal": 8})], region_art(R, 2)),
        event(B, "thorn_green_man", "The Green Man", R,
              "A man made of moss and branches offers to graft something wild onto you.",
              [opt("Accept the graft (+4 maximum Nexus health)", {"max_nexus": 4}),
               opt("Ask for seeds instead (choose a card, then another)", {"choose": "card", "then": {"choose": "card"}})],
              region_art(R, 3)),
        event(B, "thorn_bramble_maze", "The Bramble Maze", R,
              "The road vanishes into a maze of thorns. Something glitters at its heart.",
              [gamble("Push through (lose 3 Nexus health)", {"nexus": 3},
                      [(60, "a relic", "Torn and scratched, you reach the heart.", {"choose": "relic", "count": 3}),
                       (40, "an item", "Not quite the heart, but a sword on a skeleton.", {"choose": "item", "count": 3})]),
               opt("Cut a path (remove a card)", {"remove": 1}),
               LEAVE], region_art(R, 1)),
    ]
    return out


# ---------------------------------------------------------------- base: wanderers (any road)
def wanderers():
    B = "base"
    return [
        event(B, "wandering_bard", "The Wandering Bard", "",
              "A bard wants to put your journey in a song. He needs a better ending.",
              [opt("Tell him your story (heal 6, +15 gold from the crowd)", {"heal": 6, "gold": 15}),
               opt("Hire him for the road (30 gold: an epic power)", {"choose": "power", "min_rarity": "epic"},
                   cost={"gold": 30}, requires={"wins": 3}),
               LEAVE], "event", road=True),
        event(B, "crossroads_shrine", "The Crossroads Shrine", "",
              "Three paths, three small shrines. Each asks for something different.",
              [opt("The shrine of plenty (choose a card)", {"choose": "card"}),
               opt("The shrine of mending (heal 8)", {"heal": 8}),
               opt("The shrine of fortune (20 gold)", {"gold": 20})], "wayside_shrine"),
        event(B, "travelling_tinker", "The Travelling Tinker", "",
              "A tinker's cart, pots clanking. She mends anything, even cards.",
              [opt("Mend a card (20 gold: upgrade a card)", {"choose": "upgrade", "count": 3}, cost={"gold": 20}),
               opt("Buy a trinket (40 gold: a relic)", {"choose": "relic", "count": 2}, cost={"gold": 40}),
               LEAVE], "healer"),
        event(B, "deserter", "The Deserter", "",
              "A soldier without a banner begs you not to tell anyone you saw her.",
              [opt("Hire her (25 gold: a support champion joins you)", {"choose": "champion", "count": 2},
                   cost={"gold": 25}),
               opt("Keep her secret (she gives you her charm: an item)", {"choose": "item", "count": 3}),
               opt("Turn her in (40 gold bounty)", {"gold": 40})], "event"),
        event(B, "abandoned_camp", "The Abandoned Camp", "",
              "A camp left in a hurry: a fire still warm, a pot still full, a pack still packed.",
              [opt("Eat and rest (heal 8)", {"heal": 8}),
               opt("Search the packs (a card and 15 gold)", {"gold": 15, "choose": "card"})], "healer", road=True),
        event(B, "riddle_gate", "The Riddle Gate", "",
              "A stone face in a gate asks a riddle. Answer and it opens; fail and it bites.",
              [gamble("Answer it", {},
                      [(60, "it opens", "The gate grinds open on a small vault.", {"choose": "relic", "count": 3}),
                       (40, "it bites", "Wrong. The face bites. Hard.", {})]),
               opt("Pay the toll instead (25 gold: a rare power)", {"choose": "power", "min_rarity": "rare"},
                   cost={"gold": 25}),
               LEAVE], "throne_room_door"),
        event(B, "field_hospital", "The Field Hospital", "",
              "Tents full of wounded travellers. The surgeons are short of hands.",
              [opt("Help with the wounded (heal 6, +1 revive token in thanks)", {"heal": 6, "revives": 1},
                   requires={"wins": 2}),
               opt("Get patched up (only for the wounded, 10 Nexus missing: heal 15)", {"heal": 15},
                   requires={"hurt": 10}),
               LEAVE], "healer", min_wins=1),
        event(B, "old_well", "The Wishing Well", "",
              "Coins glint at the bottom of an old well. Some wishes were bigger than others.",
              [gamble("Toss in 15 gold and wish", {"gold": 15},
                      [(40, "a power", "Something stirs at the bottom.", {"choose": "power"}),
                       (35, "your coin back, twice", "Two coins bob up.", {"gold": 30}),
                       (25, "a card", "A card floats up, dry as bone.", {"choose": "card"})]),
               opt("Fish out a few coins (20 gold)", {"gold": 20})], "whispering_pit"),
        event(B, "masked_duellist", "The Masked Duellist", "",
              "A duellist in a silver mask bows. One battle, no grudges, a prize for the winner.",
              [fight("Accept the duel (a battle for a champion's item and 25 gold)", "The Masked Duellist",
                     foe_enemy("base:foe_bastion_shield_wall", 12),
                     {"gold": 25, "choose": "item", "target": "champion", "count": 3}),
               opt("Bow and decline (she tosses you 10 gold for the courtesy)", {"gold": 10})], "event", min_wins=1),
        event(B, "card_sharp", "The Card Sharp", "",
              "A grinning card sharp offers to swap one of your cards for one of his. No peeking.",
              [opt("Swap (remove a card, then choose one of four)", {"choose": "card", "count": 4, "then": {"remove": 1}}),
               opt("Learn his tricks (+2 rerolls)", {"rerolls": 2}, cost={"gold": 20}),
               LEAVE], "event"),
        event(B, "pilgrims", "The Pilgrims", "",
              "A line of pilgrims walks to a far shrine. They share what little they carry.",
              [opt("Give them 20 gold (they pray for you: a rare power)", {"choose": "power", "min_rarity": "rare"},
                   cost={"gold": 20}),
               opt("Walk with them a while (heal 6, +2 maximum Nexus health)", {"heal": 6, "max_nexus": 2})],
              "frozen_shrine", road=True),
        event(B, "dark_bargain", "The Stranger at the Fire", "",
              "A stranger with no shadow sits at your fire. He offers a gift that is not quite a gift.",
              [opt("Take his gift (take the curse Iron Skin: a legendary power)",
                   {"curse": "base:curse_iron_skin", "choose": "power", "min_rarity": "legendary"}),
               opt("Take a smaller gift (take the curse Restless Dead: an epic power and 30 gold)",
                   {"curse": "base:curse_restless_dead", "gold": 30, "choose": "power", "min_rarity": "epic"}),
               LEAVE], "whispering_pit", min_wins=2, weight=8),
    ]


# ---------------------------------------------------------------- base: story threads (parts follow each other)
def threads():
    B = "base"
    return [
        # The torn map: three pieces, one treasure.
        event(B, "torn_map_1", "A Torn Map", "",
              "Under a stone you find a third of a map. The rest must be out there somewhere.",
              [opt("Keep the piece (it may lead somewhere, +10 gold)", {"gold": 10}, flags=["map_piece_1"]),
               opt("Use it as kindling (heal 4)", {"heal": 4})], "event"),
        event(B, "torn_map_2", "The Second Piece", "",
              "A peddler is selling a scrap of old map. It fits yours exactly.",
              [opt("Buy it (15 gold)", {}, cost={"gold": 15}, flags=["map_piece_2"]),
               opt("Snatch it and run (lose 2 Nexus health)", {}, cost={"nexus": 2}, flags=["map_piece_2"],
                   text="You run. Nobody chases you very far."),
               LEAVE], "event", after="map_piece_1"),
        event(B, "torn_map_3", "X Marks the Spot", "",
              "Two pieces of map, one landmark. You dig where the X falls.",
              [opt("Dig (an epic relic and 60 gold)", {"gold": 60, "choose": "relic", "count": 3, "min_rarity": "epic"},
                   requires={"flag": "map_piece_2", "hint": "You need the second piece of the map."}),
               opt("Dig with half a map (a rare power)", {"choose": "power", "min_rarity": "rare"})], "event",
              after="map_piece_1"),
        # The stray: feed it once and it comes back.
        event(B, "stray_1", "The Stray", "",
              "A thin, clever-eyed stray follows you for a mile, then sits and stares at your pack.",
              [opt("Feed it (5 gold of food)", {}, cost={"gold": 5}, flags=["stray_fed"],
                   text="It eats, licks your hand and trots off into the trees."),
               opt("Shoo it away (+10 gold you save)", {"gold": 10})], "event", road=True, road_only=True),
        event(B, "stray_2", "The Stray Returns", "",
              "The stray is back, tail wagging, something shiny in its mouth.",
              [opt("Take its gift (a relic)", {"choose": "relic", "count": 2}, flags=["stray_friend"]),
               opt("Let it keep the trinket and give it a scratch (heal 6)", {"heal": 6}, flags=["stray_friend"])],
              "event", after="stray_fed", road=True),
        event(B, "stray_3", "The Pack", "",
              "Your stray leads a whole pack out of the trees. They have adopted you, and they guard their own.",
              [opt("Run with the pack (+1 revive token, +3 maximum Nexus health)", {"revives": 1, "max_nexus": 3}),
               opt("Let them hunt for you (50 gold)", {"gold": 50})], "event", after="stray_friend", road=True),
        # The debt: borrow now, the collector comes later.
        event(B, "debt_1", "The Moneylender", "",
              "A smiling moneylender offers a purse. Pay me back when you can, he says. I will find you.",
              [opt("Borrow (60 gold now)", {"gold": 60}, flags=["debt_owed"]),
               LEAVE], "throne_room_door", min_wins=1),
        event(B, "debt_2", "The Collector", "",
              "The moneylender's collector steps out of the shadows. He has found you, as promised.",
              [opt("Pay him back (70 gold: he respects that, +1 reroll)", {"rerolls": 1}, cost={"gold": 70},
                   flags=["debt_paid"]),
               fight("Refuse (a battle: win and keep everything, plus his purse)", "The Collector",
                     foe_enemy("base:foe_raiders_quartermaster", 14), {"gold": 40, "choose": "item", "count": 3}),
               opt("Pay in blood (lose 6 Nexus health)", {}, cost={"nexus": 6}, flags=["debt_paid"]),
               opt("Slip away into the crowd (keep the gold, lose his trust)", {})],
              "throne_room_door", after="debt_owed", weight=30),
        event(B, "debt_3", "An Honest Debtor", "",
              "Word has spread that you pay your debts. A merchant guild offers you their trust, and their stock.",
              [opt("Take their stock (choose a relic of four)", {"choose": "relic", "count": 4}),
               opt("Take their credit (80 gold)", {"gold": 80})], "event", after="debt_paid"),
        # The rival: the same champion keeps coming back, stronger.
        event(B, "rival_1", "The Rival", "",
              "A young champion blocks the road. They have heard of you, and want to see if the stories are true.",
              [fight("Fight (a battle for a rare power)", "The Rival",
                     foe_enemy("base:foe_legion_drill_squad", 12), {"choose": "power", "min_rarity": "rare"}),
               opt("Wave them off (they swear to find you again)", {}, flags=["rival_met"])], "event",
              flags_note=None),
        event(B, "rival_2", "The Rival Returns", "",
              "Your rival is back, with new scars and a new deck. This time they will not leave.",
              [fight("Fight (a battle for an epic power and 40 gold)", "The Rival, Hardened",
                     foe_enemy("base:foe_legion_drill_sergeant", 15), {"gold": 40, "choose": "power", "min_rarity": "epic"}),
               opt("Offer a truce (they join you: a support champion)", {"choose": "champion", "count": 2})],
              "event", after="rival_met", min_wins=3),
    ]


# ---------------------------------------------------------------- base: road moments (after a battle win)
def road_moments():
    B = "base"
    return [
        event(B, "road_spoils", "Spoils of the Fight", "",
              "The battle is won. Something useful lies among what the enemy left behind.",
              [opt("Search the field (a card)", {"choose": "card"}),
               opt("Count the purses (20 gold)", {"gold": 20})], "defeat", road=True, road_only=True),
        event(B, "road_wounded_foe", "A Wounded Foe", "",
              "One of the enemy is still alive, too hurt to run. They look at you and wait.",
              [opt("Spare them (they tell you where their camp hid its gold: 30 gold)", {"gold": 30}),
               opt("Take their weapon (an item)", {"choose": "item", "count": 3})], "defeat", road=True,
              road_only=True),
        event(B, "road_camp", "Camp for the Night", "",
              "Night falls after the fight. Time for a fire, a meal, and a choice of how to spend the evening.",
              [opt("Sleep (heal 8)", {"heal": 8}),
               opt("Practise by firelight (upgrade a card)", {"choose": "upgrade", "count": 3}),
               opt("Sort your deck (remove a card)", {"remove": 1})], "healer", road=True, road_only=True),
        event(B, "road_shortcut", "A Shortcut", "",
              "A goat track runs straight up the cliff. Faster, if you do not fall.",
              [opt("Climb it (lose 3 Nexus health: 40 gold from a hermit's hidden cache)", {"gold": 40},
                   cost={"nexus": 3}),
               LEAVE], "event", road=True, road_only=True),
        event(B, "road_peddler", "A Peddler on the Road", "",
              "A peddler heard the fighting and came running. Business is business.",
              [opt("Buy something sharp (30 gold: an item)", {"choose": "item", "count": 3}, cost={"gold": 30}),
               opt("Buy something warm (10 gold: heal 8)", {"heal": 8}, cost={"gold": 10}),
               LEAVE], "event", road=True, road_only=True),
        event(B, "road_victory_song", "A Victory Song", "",
              "Villagers who watched the fight come out singing. They bring bread and a little coin.",
              [opt("Join the song (heal 6, +10 gold)", {"heal": 6, "gold": 10})], "event", road=True, road_only=True),
        event(B, "road_lucky_coin", "A Lucky Coin", "",
              "A coin lies heads-up in the mud where the enemy fell.",
              [gamble("Flip it", {},
                      [(50, "heads: 40 gold", "Heads. Your luck holds.", {"gold": 40}),
                       (50, "tails: a reroll", "Tails. A second chance, then.", {"rerolls": 1})]),
               opt("Pocket it (10 gold)", {"gold": 10})], "event", road=True, road_only=True),
        event(B, "road_old_soldier", "An Old Soldier's Advice", "",
              "An old soldier watched your battle from the hill. She has notes.",
              [opt("Listen (remove a card)", {"remove": 1}),
               opt("Show her your best card (upgrade a card)", {"choose": "upgrade", "count": 3})], "event",
              road=True, road_only=True, min_wins=2),
        event(B, "road_messenger", "The Messenger Bird", "",
              "A bird lands on your shoulder with a message: an ally on the road wants to join you.",
              [opt("Send back yes (a support champion joins you)", {"choose": "champion", "count": 2}),
               opt("Send back gold for their trouble (a card)", {"choose": "card"})], "event", road=True,
              road_only=True, min_wins=2, weight=6),
        event(B, "road_broken_wagon", "A Broken Wagon", "",
              "A merchant's wagon has lost a wheel in the ditch. The merchant looks at you hopefully.",
              [opt("Lift it out (lose 2 Nexus health: choose a relic)", {"choose": "relic", "count": 2},
                   cost={"nexus": 2}),
               opt("Point the way to town (10 gold)", {"gold": 10})], "event", road=True, road_only=True),
        event(B, "road_trophy", "The Trophy", "",
              "The enemy leader dropped a banner, a helm, a ring. Take one to remember the day.",
              [opt("The banner (+2 maximum Nexus health)", {"max_nexus": 2}),
               opt("The helm (an item for your champion)", {"choose": "item", "target": "champion", "count": 2}),
               opt("The ring (25 gold)", {"gold": 25})], "defeat", road=True, road_only=True, min_wins=1),
        event(B, "road_rain", "Sudden Rain", "",
              "Rain pours down as the fight ends. A cave, or keep walking?",
              [opt("Shelter in the cave (heal 6, a card painted on the wall)", {"heal": 6, "choose": "card"}),
               opt("Walk in the rain (the next stop is closer: +15 gold saved on food)", {"gold": 15})], "event",
              road=True, road_only=True),
    ]


# ---------------------------------------------------------------- packs
def beyond_sets():
    P = "beyond"
    out = []
    sets = [
        ("The Starfall", "beyond:foe_drone_scouts",
         ("crash_beacon", "The Crash Beacon",
          "A pod half buried in glassy sand pulses a beacon. Something inside is still awake.",
          [opt("Answer the beacon (a power from the stars)", {"choose": "power", "min_rarity": "rare"}),
           opt("Strip the hull (40 gold of rare alloy)", {"gold": 40}),
           LEAVE]),
         ("spore_bloom", "A Spore Bloom",
          "Strange blue spores drift up from the crater where the enemy fell.",
          [opt("Breathe deep (+3 maximum Nexus health)", {"max_nexus": 3}),
           opt("Bottle some (an item)", {"choose": "item", "count": 3})])),
        ("The Moonward Isles", "beyond:foe_lantern_foxes",
         ("tea_ceremony", "The Tea Ceremony",
          "An old master pours tea by a moonlit shrine. Every cup is a lesson, if you are patient.",
          [opt("Drink slowly (heal 8, upgrade a card)", {"heal": 8, "choose": "upgrade", "count": 3}),
           fight("Ask for a sparring match (a battle for a champion's item)", "The Old Master",
                 None, {"choose": "item", "target": "champion", "count": 3}),
           LEAVE]),
         ("paper_lanterns", "Paper Lanterns",
          "Villagers float paper lanterns on the water for those who fell today.",
          [opt("Float one for the fallen (heal 6)", {"heal": 6}),
           opt("Make a wish on one (a card)", {"choose": "card"})])),
        ("Hikari Academy", "beyond:foe_track_club",
         ("school_festival", "The School Festival",
          "Stalls, music and a talent show. The student council invites you to take part.",
          [opt("Enter the talent show (a rare power)", {"choose": "power", "min_rarity": "rare"}),
           opt("Run a stall (35 gold)", {"gold": 35}),
           opt("Eat everything (heal 8)", {"heal": 8})]),
         ("love_letter", "A Letter in Your Locker",
          "Someone slipped a letter into your pack. It is signed only with a heart.",
          [opt("Write back (a support champion joins you)", {"choose": "champion", "count": 2}),
           opt("Keep it close (+2 maximum Nexus health)", {"max_nexus": 2})])),
        ("The Ashfall Frontier", "beyond:foe_dust_riders",
         ("poker_table", "The Saloon Poker Table",
          "Five strangers, one empty chair and a pot of gold. The dealer slides you a hand.",
          [gamble("Buy in (30 gold)", {"gold": 30},
                  [(45, "win the pot: 90 gold", "Four of a kind. The table goes quiet.", {"gold": 90}),
                   (35, "split it: 35 gold", "A split pot. Fair enough.", {"gold": 35}),
                   (20, "a marked deck: a card", "You leave with the dealer's marked deck.", {"choose": "card", "count": 4})]),
           LEAVE]),
         ("wanted_poster", "A Wanted Poster",
          "The outlaw you just beat is on a poster nailed to a post. Dead or alive.",
          [opt("Claim the bounty (45 gold)", {"gold": 45}),
           opt("Tear it down, let them ride (they leave you their spurs: an item)", {"choose": "item", "count": 3})])),
        ("The Gaslit Veil", "beyond:foe_graveyard_crows",
         ("seance_parlour", "The Seance Parlour",
          "A medium beckons you into a parlour lit by one blue candle. The dead have something to say.",
          [opt("Sit at the table (take the curse Restless Dead: an epic relic)",
               {"curse": "base:curse_restless_dead", "choose": "relic", "count": 3, "min_rarity": "epic"}),
           opt("Ask one small question (a card)", {"choose": "card"}),
           LEAVE]),
         ("fog_lamp", "A Lamp in the Fog",
          "A lamplighter offers to walk you through the fog, for a price or a story.",
          [opt("Pay him (15 gold: heal 10)", {"heal": 10}, cost={"gold": 15}),
           opt("Tell him a ghost story (he laughs: +1 reroll)", {"rerolls": 1})])),
        ("The Gilded Necropolis", "beyond:foe_scarab_swarm",
         ("weighing_hall", "The Hall of Weighing",
          "Golden scales stand in a silent hall. On one side, a feather. The other side waits for you.",
          [gamble("Place your heart on the scale", {},
                  [(65, "lighter than the feather", "The scale tips your way. The tomb opens.",
                    {"choose": "relic", "count": 3}),
                   (35, "heavier", "Heavy with deeds. The guardians still let you take a coin.", {"gold": 30})]),
           opt("Place gold instead (30 gold: a rare power)", {"choose": "power", "min_rarity": "rare"}, cost={"gold": 30}),
           LEAVE]),
         ("sand_glass", "A Buried Hourglass",
          "Sand slides away from an hourglass taller than you. It is still running.",
          [opt("Turn it over (+1 revive token)", {"revives": 1}),
           opt("Break it (40 gold of gold dust)", {"gold": 40})])),
        ("The Drake Clans", "beyond:foe_wild_whelps",
         ("egg_nest", "The Unguarded Nest",
          "A nest of warm drake eggs, and no mother in sight. For now.",
          [gamble("Take an egg (lose 3 Nexus health)", {"nexus": 3},
                  [(70, "it hatches into a friend", "A whelp hatches and imprints on you.", {"choose": "champion", "count": 2}),
                   (30, "the mother returns", "You flee with a scale instead.", {"choose": "item", "count": 3})]),
           opt("Keep watch until the mother returns (heal 6, she leaves you a gift: a card)", {"heal": 6, "choose": "card"})]),
         ("clan_feast", "The Clan Feast",
          "The drake riders roast a whole boar over dragonfire and wave you over.",
          [opt("Feast (heal 10)", {"heal": 10}),
           opt("Arm-wrestle the chief (+3 maximum Nexus health)", {"max_nexus": 3})])),
        ("The Hollow Carnival", "beyond:foe_balloon_barkers",
         ("fortune_machine", "The Fortune Machine",
          "A mechanical fortune teller in a glass box. Insert coin. Receive destiny.",
          [gamble("Insert a coin (10 gold)", {"gold": 10},
                  [(40, "a fortune: a power", "The card reads: GREATNESS AWAITS.", {"choose": "power"}),
                   (35, "a ticket: 30 gold", "A prize ticket rolls out.", {"gold": 30}),
                   (25, "a curse... and a relic", "The card reads: BEWARE. A trinket drops anyway.",
                    {"choose": "relic", "count": 2})]),
           LEAVE]),
         ("ring_toss", "The Ring Toss",
          "A barker with too many teeth holds out three rings. Everybody wins, he says. Nobody ever wins.",
          [gamble("Play (5 gold)", {"gold": 5},
                  [(50, "win a prize", "Ringer! He looks genuinely surprised.", {"choose": "item", "count": 3}),
                   (50, "a consolation sweet", "Close. Have a sweet.", {"heal": 4})]),
           LEAVE])),
        ("Neon Verge", "beyond:foe_chrome_gang",
         ("black_clinic", "The Back-Alley Clinic",
          "A ripperdoc with steady hands and an unsteady licence offers upgrades, no questions asked.",
          [opt("Get chrome (lose 3 maximum Nexus health: an epic power)", {"choose": "power", "min_rarity": "epic"},
               cost={"max_nexus": 3}),
           opt("Get patched (20 gold: heal 12)", {"heal": 12}, cost={"gold": 20}),
           LEAVE]),
         ("data_shard", "A Dropped Data Shard",
          "Your foe dropped a glowing data shard. Someone will pay for what is on it.",
          [opt("Sell it (40 gold)", {"gold": 40}),
           opt("Crack it open (+2 rerolls)", {"rerolls": 2})])),
        ("The Worldspine", "beyond:foe_hill_clan",
         ("titan_footprint", "The Titan's Footprint",
          "A footprint the size of a lake, filled with clear rainwater and old bones.",
          [opt("Drink from it (+4 maximum Nexus health)", {"max_nexus": 4}),
           opt("Search the bones (a relic)", {"choose": "relic", "count": 2}),
           LEAVE]),
         ("rockslide", "A Rockslide",
          "The mountain shrugs. Rocks thunder down the path just behind you.",
          [opt("Dig out the buried cart (lose 2 Nexus health: an item and 20 gold)",
               {"gold": 20, "choose": "item", "count": 3}, cost={"nexus": 2}),
           opt("Climb on (heal 4)", {"heal": 4})])),
    ]
    for i, (region, foe, ev, road) in enumerate(sets):
        key, name, text, options = ev
        options = [dict(o) for o in options]
        for o in options:
            if "fight" in o and o["fight"]["enemy"] is None:
                o["fight"] = dict(o["fight"], enemy=foe_enemy(foe, 12))
        out.append(event(P, key, name, region, text, options, region_art(region, 2 + i % 3)))
        rkey, rname, rtext, roptions = road
        out.append(event(P, rkey, rname, region, rtext, roptions, region_art(region, 1 + (i + 1) % 4), road=True,
                         road_only=True))
    return out


def astralab():
    out = []
    E = "Order of the Eternal Light"
    out += [
        event("astra_elight", "vigil_chapel", "The Vigil Chapel", E,
              "Candles that never go out light a chapel of white stone. A knight keeps watch alone.",
              [opt("Keep the vigil with him (heal 10, +1 revive token)", {"heal": 10, "revives": 1}),
               opt("Take his blessing (a rare power)", {"choose": "power", "min_rarity": "rare"}),
               LEAVE], region_art(E, 2)),
        event("astra_elight", "road_alms", "Alms on the Road", E,
              "Pilgrims of the Light hand out bread and blessings to anyone who fought well today.",
              [opt("Take the bread (heal 8)", {"heal": 8}),
               opt("Take the blessing (an item)", {"choose": "item", "count": 3})], region_art(E, 3), road=True,
              road_only=True),
    ]
    R = "The Final Revelation"
    out += [
        event("astra_rev", "last_prophecy", "The Last Prophecy", R,
              "A prophet counts down to the end of all things. He offers to show you your part in it.",
              [opt("Look (take the curse Early Embers: a legendary power)",
                   {"curse": "base:curse_early_embers", "choose": "power", "min_rarity": "legendary"}),
               opt("Ask only for today (a card, two copies)", {"choose": "card"}),
               LEAVE], region_art(R, 2), min_wins=2),
        event("astra_rev", "road_omen", "An Omen", R,
              "The sky splits for a moment after the battle, and something looks back.",
              [opt("Look back (an epic power, lose 3 Nexus health)", {"choose": "power", "min_rarity": "epic"},
                   cost={"nexus": 3}),
               opt("Look away (+1 reroll)", {"rerolls": 1})], region_art(R, 3), road=True, road_only=True),
    ]
    T = "Reign of Torment"
    out += [
        event("astra_torment", "thorned_court", "The Thorned Court", T,
              "A court of thorns holds a feast in your honour. The food is very good. The hosts are very hungry.",
              [opt("Feast (lose 2 maximum Nexus health: a rare relic and 40 gold)",
                   {"gold": 40, "choose": "relic", "count": 3}, cost={"max_nexus": 2}),
               fight("Overturn the table (a battle for an epic power)", "The Hungry Court",
                     foe_enemy("astra_torment:foe_mourning_court", 13), {"choose": "power", "min_rarity": "epic"}),
               LEAVE], region_art(T, 2)),
        event("astra_torment", "road_chains", "Broken Chains", T,
              "The enemy kept prisoners. Their chains broke when the enemy fell.",
              [opt("Free them (a support champion joins you)", {"choose": "champion", "count": 2}),
               opt("Take the keys (25 gold)", {"gold": 25})], region_art(T, 3), road=True, road_only=True),
    ]
    return out


def hellbreak():
    H = "The Hellbreak"
    return [
        event("hellbreak", "pawn_shop", "The All-Night Pawn Shop", H,
              "A neon sign flickers OPEN. Behind the counter, a demon with reading glasses buys and sells.",
              [opt("Pawn a card (remove a card, 30 gold)", {"gold": 30, "remove": 1}),
               opt("Buy a hellforged trinket (35 gold: a relic)", {"choose": "relic", "count": 3}, cost={"gold": 35}),
               LEAVE], region_art(H, 2)),
        event("hellbreak", "road_hellcrack", "A Crack in the Street", H,
              "Fire breathes up through a crack in the asphalt where the demon fell.",
              [opt("Reach in (lose 3 Nexus health: an epic power)", {"choose": "power", "min_rarity": "epic"},
                   cost={"nexus": 3}),
               opt("Kick a manhole cover over it (heal 4)", {"heal": 4})], region_art(H, 3), road=True,
              road_only=True),
    ]


def forgotten():
    F = "The Forgotten One"
    return [
        event("forgotten", "games_night", "Games Night", F,
              "A kitchen table, a board game left mid-turn, and a pot of tea still warm. Someone saved you a seat.",
              [opt("Finish the game (a power)", {"choose": "power"}),
               opt("Make more tea (heal 10)", {"heal": 10}),
               opt("Raid the biscuit tin (20 gold of change from under it)", {"gold": 20})], region_art(F, 2)),
        event("forgotten", "road_walk_home", "The Walk Home", F,
              "Streetlights, cold air and two dogs pulling at their leads, keen to get home.",
              [opt("Let the dogs lead (heal 6, they find a lost wallet: 15 gold)", {"heal": 6, "gold": 15}),
               opt("Take the long way (+2 maximum Nexus health)", {"max_nexus": 2})], region_art(F, 3), road=True,
              road_only=True),
    ]


def voidwar():
    V = "The Void War"
    return [
        event("voidwar", "derelict_cruiser", "The Derelict Cruiser", V,
              "A dead warship drifts past the front, its hangar doors open and its lights still blinking.",
              [opt("Strip the armoury (lose 4 Nexus health: an epic relic)", {"choose": "relic", "min_rarity": "epic"},
                   cost={"nexus": 4}),
               opt("Salvage the fuel cells (35 gold)", {"gold": 35}),
               opt("Patch your hull in its med bay (heal 8)", {"heal": 8})], region_art(V, 2)),
        event("voidwar", "truce_beacon", "A Truce Beacon", V,
              "Three faction flags hang on one beacon. For one hour, nobody fires.",
              [opt("Trade with all three sides (a power)", {"choose": "power"}),
               opt("Rest under the truce (heal 10)", {"heal": 10})], region_art(V, 3)),
        event("voidwar", "road_falling_wreck", "Falling Wreckage", V,
              "Burning debris from a battle high above streaks down around your path.",
              [opt("Dive for the cargo pod (lose 3 Nexus health: 40 gold)", {"gold": 40}, cost={"nexus": 3}),
               opt("Take cover and wait it out (heal 5)", {"heal": 5})], region_art(V, 4), road=True,
              road_only=True),
    ]


def _strip(events):
    for e in events:
        e.pop("flags_note", None)
    return events


def files():
    base = _strip(base_regions() + wanderers() + threads() + road_moments())
    beyond = _strip(beyond_sets())
    astra = _strip(astralab())
    out = {CONTENT / "base/stops/events_batch2.json": base,
           CONTENT / "packs/beyond/stops/events_batch2.json": beyond,
           CONTENT / "packs/hellbreak/stops/events_batch2.json": _strip(hellbreak()),
           CONTENT / "packs/forgotten/stops/events_batch2.json": _strip(forgotten()),
           CONTENT / "packs/voidwar/stops/events_batch2.json": _strip(voidwar())}
    for pack in ("astra_elight", "astra_rev", "astra_torment"):
        out[CONTENT / ("packs/%s/stops/events_batch2.json" % pack)] = [e for e in astra if e["id"].startswith(pack + ":")]
    return out


def render(events):
    return json.dumps({"schema_version": 1, "stops": events}, indent=1, ensure_ascii=False) + "\n"


def main():
    check = "--check" in sys.argv
    bad = []
    total = 0
    for path, events in files().items():
        text = render(events)
        total += len(events)
        if check:
            if not path.exists() or path.read_text(encoding="utf-8") != text:
                bad.append(str(path.relative_to(ROOT)))
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
    if check:
        if bad:
            print("events_batch2: out of date, run python tools/events_batch2.py:", ", ".join(bad))
            sys.exit(1)
        print("events_batch2: %d story events up to date" % total)
    else:
        print("events_batch2: wrote %d story events" % total)


if __name__ == "__main__":
    main()
