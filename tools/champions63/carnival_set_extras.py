"""The Hollow Carnival as a Worlds Beyond set (2026-12-07): everything the set needs besides its champions.

The shared tools read these rows through champions63.set_rows(<field>) (every tools/champions63/*_set_extras.py):
  music          tools/music/region_music.py TRACKS rows (CC0, OpenGameArt; licence checked on each page 2026-12-07)
  region_picturestools/art/region_art.py REGIONS rows {region: description}
  foes           tools/foes_packs.py GROUPS entries
  adventures     tools/pack_adventures.py ADVENTURES entries, each with its "boss_power"
  lore           content/base/codex/lore.json regions entries (tools/champions63/carnival_set_extras.py --lore writes it)

Everything is original: no clown in a raincoat, no single red balloon, no storm drains or sewers.
"""
import json
import os
import sys

HC = "The Hollow Carnival"
X = "beyond:"

music = [
    ("carnival_map", HC, "map", "Spooky Waltz (Music Box)", "Aureolus_Omicron",
     "4-music-box-tracks", "musicbox1_spooky_waltz.ogg", None),
    ("carnival_battle", HC, "battle", "Ring Master (Battle)", "Bobjt",
     "ring-master", "battle - ring master black.mp3", None),
]

music_mono = ["carnival_map", "carnival_battle"]   # mono keeps assets/music under the size test
region_pictures = [{HC: "a sinister travelling carnival at night in an invented land, striped big-top tents and painted wagons, "
                   "a creaking ferris wheel, strings of warm bulbs and gas lamps, coloured paper lanterns, fog drifting across "
                   "a muddy midway lit purple and amber"}]

lore = [{HC: {
    "lore": "A travelling carnival that arrives with the fog and leaves before the sun. Its tents are always lit, its "
            "barkers always smiling, and every ticket costs a little more than the coin you paid for it.",
    "unit": ["Step right up. Step right in. Nobody steps out.",
             "The music never stops. Neither do they.",
             "Every performer here once bought a ticket."],
    "spell": ["The show must go on, whether you stay or not.",
              "Somewhere a calliope plays three notes, and the whole midway turns to look."]}}]


# ---------- foes (tools/foes_packs.py GROUPS) ----------
def _rs(*effects, **kw):
    return dict(trigger="round_start", effects=list(effects), **kw)


def _on(trigger, *effects, **kw):
    return dict(trigger=trigger, effects=list(effects), **kw)


def _buff(target, p, h, duration="permanent"):
    return {"op": "buff", "target": target, "power": p, "health": h, "duration": duration}


foes = [{
    "pack": "beyond", "region": HC, "archetype": "horde", "personality": "aggressive", "spells": 6,
    "style": "Hollow Carnival: balloons that pop for more, strongmen and knife throwers",
    "foes": [
        ("I", "balloon_barkers", "Balloon Barkers", "One for you, one for me, one more for the road.",
         "Free Balloons", "common", "Round Start: Summon a Balloon.",
         [_rs({"op": "balloon"})]),
        ("II", "midway_strongmen", "Midway Strongmen", "Ring the bell and win a prize. Nobody rings the bell.",
         "Ring the Bell", "rare", "Round Start: Grant your weakest ally +0|+2.",
         [_rs(_buff("weakest_ally", 0, 2))]),
        ("III", "knife_wheel_act", "The Knife Wheel Act", "The wheel spins. The knives do not miss twice.",
         "Thirteen Blades", "epic", "When you cast a spell, deal 1 to a random enemy.",
         [_on("spell_cast", {"op": "damage", "target": "random_enemy", "amount": 1})]),
        ("eII", "ringmasters_troupe", "The Ringmaster's Troupe", "Elite. The spotlight always finds the star.",
         "Centre Ring", "rare", "Round Start: Your strongest ally gets +2|+1 this round.",
         [_rs(_buff("strongest_ally", 2, 1, "round"))]),
        ("eIII", "sleepless_calliope", "The Sleepless Calliope", "Elite. Its song puts the audience to sleep, one by one.",
         "Last Lullaby", "epic", "Round Start: Put the strongest enemy to Sleep.",
         [_rs({"op": "grant_keyword", "target": "strongest_enemy", "keyword": X + "asleep", "duration": "permanent"},
              {"op": "stun", "target": "strongest_enemy"})]),
    ]}]


# ---------- the set's adventure (tools/pack_adventures.py ADVENTURES) ----------
def _ab(trigger, effects):
    return {"trigger": trigger, "effects": effects}


adventures = [{
    "id": X + "adv_carnival_midnight", "pack": "beyond", "region": HC, "difficulty": 6, "walk": 22,
    "name": "Midnight at the Hollow Carnival",
    "description": "The carnival has come to town for one night only. Walk the midway past the tents, the cages and the "
                   "fire-eaters to the big top, where the Ringmaster is waiting for his final act.",
    "art": {"motif": "spiral", "hue": 300}, "unlock": {"adventures_won": 4},
    "bosses": [(X + "champ_otto", "Iron Otto", "Mid-boss: the strongest man in the world, and he wants a rematch."),
               (X + "champ_vesper", "Vesper Knell", "Mid-boss: stand still against the wheel and hope she misses."),
               (X + "champ_mirthmaker", "The Mirthmaker", "Mid-boss: the toymaker who winds his audience up."),
               (X + "champ_corvo", "Ringmaster Corvo Lurch", "Boss: the show never ends while he holds the ring.")],
    "secret": ({"flawless": 2}, X + "champ_calliope", "Calliope's Last Verse",
               "Secret boss: nobody who hears the last verse stays awake for the end.", "base:secret_glass_choir"),
    "names": {
        "enc": [("Ticket Booth", "Admit one, keep the stub."), ("Midway", "Games of chance, and no chance at all."),
                ("Hall of Mirrors", "Your reflection waves first."), ("Candy Floss Stand", "Sticky fingers, sharper teeth."),
                ("Ring Toss", "Every ring lands on a blade."), ("Freak Wagon Row", "The painted wagons are breathing."),
                ("Carousel", "The horses turn their heads."), ("Shooting Gallery", "The tin ducks shoot back."),
                ("Backstage", "The performers are warming up.")],
        "elite": [("The Clockwork Band", "Elite: a band of tin soldiers that never stops."),
                  ("The Trapeze Family", "Elite: they fly, and they land on you."),
                  ("The Menagerie Wagons", "Elite: the cages are open."),
                  ("The Fire-Eaters' Row", "Elite: they swallow fire and spit it back.")],
        "healer": ["First Aid Tent", "Fortune Teller's Fire", "Water Trough"],
        "shop": ["Prize Booth", "Souvenir Stall", "Peddler's Wagon"],
        "item": ["Costume Wagon", "Prop Maker"], "power": ["Fortune Teller's Tent", "The Wheel of Fate"],
        "treasure": ["Lost and Found", "The Ringmaster's Strongbox"], "relic": ["Curiosity Tent", "Wagon of Wonders"],
        "upgrade": ["Rehearsal Ring"], "removal": ["Bonfire Pit"], "gold": ["Coin Pusher"]},
    "boss_power": {
        "id": X + "boss_grand_finale", "name": "The Grand Finale", "rarity": "legendary",
        "text": "Boss power. Round Start: Summon a Balloon of your strongest ally. At half health: Allies get +2|+1. Heal 4 Nexus.",
        "abilities": [_ab("round_start", [{"op": "balloon", "target": "strongest_ally"}]),
                      _ab("nexus_half", [_buff("all_allies", 2, 1), {"op": "heal", "target": "own_nexus", "amount": 4}])]},
}]

# the adventure's tile and map background (tools/art/art_list/pack_adventures.csv)
adventure_art = [{X + "adv_carnival_midnight": "a vast striped big-top tent glowing from within at the end of a foggy "
                  "carnival midway at midnight, a dark ferris wheel against the moon, strings of bulbs, empty game booths "
                  "and painted wagons lining the muddy path, purple and amber light"}]


def write_lore():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    path = os.path.join(root, "content", "base", "codex", "lore.json")
    text = open(path, encoding="utf-8").read()
    doc = json.loads(text)
    for row in lore:
        doc["regions"].update(row)
    with open(path, "w", encoding="utf-8") as f:
        f.write(json.dumps(doc, indent=1, ensure_ascii=False) + ("\n" if text.endswith("\n") else ""))


if __name__ == "__main__":
    if "--lore" in sys.argv:
        write_lore()
        print("lore written")


# ---------- set relics, adventure powers and subtype items (like the other Worlds Beyond sets) ----------
# Written by `python tools/champions63/carnival_set_extras.py --content` into content/packs/beyond/{relics,powers,items}/
# carnival_set.json; their picture subjects go into tools/art/themed_looks/carnival.json (carnival_looks_extras.py).
def _eff(opname, **kw):
    e = {"op": opname}
    e.update(kw)
    return e


def _a(trigger, *effects, c=None):
    ab = {"trigger": trigger, "effects": list(effects)}
    if c is not None:
        ab["conditions"] = c if isinstance(c, list) else [c]
    return ab


def _perm(t, p, h):
    return _buff(t, p, h)


def _tmp(t, p, h):
    return _buff(t, p, h, "round")


def _kw(t, k, d="permanent"):
    return _eff("grant_keyword", target=t, keyword=k, duration=d)


def _sleep(t):
    return [_kw(t, X + "asleep"), _eff("stun", target=t)]


def _plant():
    return _eff("choose_random", options=[[_eff("shuffle_into_deck", side="enemy", card=X + c)] for c in
                                          ("fortune_falling_tent", "fortune_empty_chair", "fortune_cracked_mirror")])


CHAMP = {"type": "event_unit_is_champion"}


def _haskw(k):
    return {"type": "event_unit_has_keyword", "keyword": X + k}


def _sub(s):
    return {"type": "event_card_subtype", "subtype": s}


def _ge(left, n):
    return {"type": "compare", "left": left, "op": ">=", "right": n}


def _req(k, n=2):
    return [{"deck": X + k, "at_least": n}]


def _syn(k, n=2):
    return {"deck": X + k, "at_least": n, "times": 3}


# (id, name, rarity, archetype, text, abilities, extra fields, look)
RELICS = [
    ("relic_golden_ticket", "Golden Ticket", "common", "pop", "Game Start: Summon a Balloon.",
     [_a("game_start", _eff("balloon"))], {"synergy": _syn("pop")},
     "a gilded carnival admission ticket with a torn stub, glowing faintly"),
    ("relic_helium_tank", "Helium Tank", "rare", "pop", "When you summon a champion, grant it Pop.",
     [_a("ally_summoned", _kw("event_unit", X + "pop"), c=CHAMP)], {},
     "a dented brass helium tank with a hissing valve and a bunch of striped balloons tied to it"),
    ("relic_confetti_cannon", "Confetti Cannon", "rare", "pop", "When one of your Balloons pops, deal 1 to a random enemy.",
     [_a("balloon_pops", _eff("damage", target="random_enemy", amount=1))], {"requires": _req("pop")},
     "a small brass confetti cannon on wheels mid-blast, paper confetti everywhere"),
    ("relic_limelight_lamp", "Limelight Lamp", "common", "spotlight", "Round Start: Your middle ally gets +1|+0 this round.",
     [_a("round_start", _tmp("centre_ally", 1, 0))], {"synergy": _syn("spotlight")},
     "an old theatre limelight lamp throwing a hard white circle of light"),
    ("relic_crystal_ball", "Crystal Ball", "rare", "tarot", "Game Start: Plant a random Fortune in the enemy deck.",
     [_a("game_start", _plant())], {"requires": _req("tarot")},
     "a smoky crystal ball on a velvet cushion with a tarot card reflected inside it"),
    ("relic_strength_bell", "Strength Bell", "common", "strongman", "When you summon a champion, grant it Strongman.",
     [_a("ally_summoned", _kw("event_unit", X + "strongman"), c=CHAMP)], {},
     "the brass bell at the top of a carnival strength tester, freshly rung"),
    ("relic_chalk_bag", "Chalk Bag", "rare", "strongman", "When an ally with Strongman attacks, grant it +0|+2.",
     [_a("ally_attacks", _perm("event_unit", 0, 2), c=_haskw("strongman"))], {"requires": _req("strongman")},
     "a worn leather strongman's chalk bag spilling white chalk dust"),
    ("relic_knife_belt", "Knife Belt", "rare", "knives", "When you summon a champion, grant it Knives.",
     [_a("ally_summoned", _kw("event_unit", X + "knives"), c=CHAMP)], {},
     "a leather bandolier of thin throwing knives hanging on a painted target board"),
    ("relic_spare_mainspring", "Spare Mainspring", "rare", "clockwork", "When an enemy Toy dies, draw 1.",
     [_a("enemy_dies", _eff("draw", amount=1), c=_sub("toy"))], {"requires": _req("clockwork")},
     "a coiled brass mainspring sprung loose from a broken tin toy"),
    ("relic_trapeze_bar", "Trapeze Bar", "rare", "leap", "When you summon a champion, grant it Leap.",
     [_a("ally_summoned", _kw("event_unit", X + "leap"), c=CHAMP)], {},
     "a wooden trapeze bar wrapped in tape, hanging from two ropes in the dark of a big top"),
    ("relic_tamers_stool", "Tamer's Stool", "common", "tamer", "When you summon a Beast, grant it +1|+1.",
     [_a("ally_summoned", _perm("event_unit", 1, 1), c=_sub("beast"))], {"synergy": _syn("tamer")},
     "a scratched red and gold lion tamer's stool with claw marks on its legs"),
    ("relic_brass_music_box", "Brass Music Box", "epic", "lullaby", "Round Start: Put the weakest enemy to Sleep.",
     [_a("round_start", *_sleep("weakest_enemy"))], {"requires": _req("lullaby")},
     "an open brass music box with a tiny dancer turning, soft blue notes floating out"),
    ("relic_lamp_oil_flask", "Lamp Oil Flask", "rare", "swallow", "When you summon a champion, grant it Swallow.",
     [_a("ally_summoned", _kw("event_unit", X + "swallow"), c=CHAMP)], {},
     "a stoppered glass flask of glowing lamp oil with a flame flickering at the cork"),
    ("relic_ring_of_fire", "Ring of Fire", "epic", "swallow",
     "Round End: If you cast 2 or more spells this round, deal 2 to the enemy Nexus.",
     [_a("round_end", _eff("damage", target="enemy_nexus", amount=2), c=_ge({"counter": "spells_cast_round"}, 2))],
     {"requires": _req("swallow")}, "a hoop of roaring fire on an iron stand in a sawdust ring"),
    ("relic_big_top_banner", "Big Top Banner", "epic", "swarm",
     "Round Start: If you have 4 or more allies, grant all allies +1|+0 this round.",
     [_a("round_start", _tmp("all_allies", 1, 0), c=_ge({"count": "allies"}, 4))], {},
     "a long striped carnival banner flapping above a tent pole in the night wind"),
    ("relic_prize_plush", "Prize Plush", "common", "death", "When an ally dies, grant your strongest ally +0|+2.",
     [_a("ally_dies", _perm("strongest_ally", 0, 2))], {},
     "a patched stuffed bear prize with mismatched button eyes hanging from a booth hook"),
    ("relic_ringmasters_top_hat", "The Ringmaster's Top Hat", "legendary", "pop",
     "Round Start: Summon a Balloon of your strongest ally. When a Balloon pops, grant all allies +1|+0 this round.",
     [_a("round_start", _eff("balloon", target="strongest_ally")), _a("balloon_pops", _tmp("all_allies", 1, 0))], {},
     "a tall crimson top hat with a gold band, confetti and balloons rising out of it"),
]

POWERS = [
    ("power_midway_lights", "Midway Lights", "common", ["base:syn_assault"], "Round Start: Your middle ally gets +1|+1 this round.",
     [_a("round_start", _tmp("centre_ally", 1, 1))], {}, "a string of warm carnival bulbs glowing over a muddy midway"),
    ("power_candy_floss", "Candy Floss", "common", ["base:syn_healing"], "When one of your Balloons pops, heal your Nexus 1.",
     [_a("balloon_pops", _eff("heal", target="own_nexus", amount=1))], {"requires": _req("pop")},
     "a swirl of pink candy floss on a paper cone"),
    ("power_ring_toss", "Ring Toss", "common", ["base:syn_removal"], "Round Start: Deal 1 to the strongest enemy.",
     [_a("round_start", _eff("damage", target="strongest_enemy", amount=1))], {}, "a wooden ring spinning toward a row of bottle necks"),
    ("power_test_your_strength", "Test Your Strength", "common", ["base:syn_bulwark"],
     "When you summon an ally with 5 or more Health, grant it +1|+0.",
     [_a("ally_summoned", _perm("event_unit", 1, 0), c=_ge({"stat": "health", "of": "event_unit"}, 5))], {},
     "a carnival strength tester with its puck shooting up toward the bell"),
    ("power_stilt_walkers", "Stilt Walkers", "common", ["base:syn_giants"],
     "When you summon an ally with 5 or more Power, grant it +0|+2.",
     [_a("ally_summoned", _perm("event_unit", 0, 2), c=_ge({"stat": "power", "of": "event_unit"}, 5))], {},
     "a pair of tall striped stilts leaning against a wagon"),
    ("power_tightrope", "Tightrope", "common", ["base:syn_evasion"], "Round Start: Grant your weakest ally Barrier and +1|+0 this round.",
     [_a("round_start", _kw("weakest_ally", "barrier", "round"), _tmp("weakest_ally", 1, 0))], {}, "a taut rope stretched high across a dark big top"),
    ("power_fortune_tent", "Fortune Tent", "rare", ["base:syn_spells"], "Round Start: Plant a random Fortune in the enemy deck.",
     [_a("round_start", _plant())], {"requires": _req("tarot")}, "a small purple fortune teller's tent with a glowing eye on its flap"),
    ("power_knife_wheel", "The Knife Wheel", "rare", ["base:syn_spells"], "When you cast a spell, deal 1 to a random enemy.",
     [_a("spell_cast", _eff("damage", target="random_enemy", amount=1))], {}, "a spinning painted wheel studded with thrown knives"),
    ("power_house_of_mirrors", "House of Mirrors", "rare", ["base:syn_swarm"], "When you summon a champion, summon a Balloon of it.",
     [_a("ally_summoned", _eff("balloon", target="event_unit"), c=CHAMP)], {}, "a crooked carnival mirror reflecting a dozen floating balloons"),
    ("power_strongmans_breakfast", "Strongman's Breakfast", "rare", ["base:syn_bulwark"], "Round Start: Grant your strongest ally +0|+2.",
     [_a("round_start", _perm("strongest_ally", 0, 2))], {}, "a huge iron skillet of eggs beside a pair of dumbbells"),
    ("power_safety_net", "Safety Net", "rare", ["base:syn_evasion"], "When an ally with Leap attacks, grant it Barrier this round.",
     [_a("ally_attacks", _kw("event_unit", "barrier", "round"), c=_haskw("leap"))], {"requires": _req("leap")},
     "a wide rope safety net strung under a trapeze"),
    ("power_menagerie_wagon", "Menagerie Wagon", "rare", ["base:syn_landmarks"], "Game Start: Create a Caged Tiger in hand.",
     [_a("game_start", _eff("create", card=X + "caged_tiger"))], {}, "a painted menagerie wagon with tiger stripes showing between its bars"),
    ("power_steam_calliope", "Steam Calliope", "rare", ["base:syn_landmarks"], "When an allied countdown ends, draw 1.",
     [_a("ally_countdown_completes", _eff("draw", amount=1))], {"restriction": {"per_round": 1}},
     "a brass steam organ with whistling pipes puffing white steam"),
    ("power_last_lullaby", "Lullaby Hour", "rare", ["base:syn_lockdown"], "Round Start: Put a random enemy to Sleep.",
     [_a("round_start", *_sleep("random_enemy"))], {}, "a crescent moon over a sleeping carousel"),
    ("power_fire_breath", "Fire Breath", "epic", ["base:syn_spells"], "When you cast a spell, grant your strongest ally +1|+0.",
     [_a("spell_cast", _perm("strongest_ally", 1, 0))], {}, "a plume of fire blown across a dark ring"),
    ("power_wind_up_parade", "Wind-Up Parade", "epic", ["base:syn_swarm"], "Round Start: Summon a Wind-up Toy.",
     [_a("round_start", _eff("summon", card=X + "windup_toy"))], {}, "a line of little tin wind-up soldiers marching on a drum"),
    ("power_grand_parade", "Grand Parade", "epic", ["base:syn_empower"], "Round End: Grant all allies +0|+1.",
     [_a("round_end", _perm("all_allies", 0, 1))], {}, "a parade of painted wagons under strings of lanterns"),
    ("power_showstopper", "Showstopper", "legendary", ["base:syn_empower"], "When one of your Balloons pops, grant all allies +1|+1.",
     [_a("balloon_pops", _perm("all_allies", 1, 1))], {}, "a giant golden balloon bursting into a shower of confetti and light"),
]

ITEMS = [
    ("item_greasepaint_kit", "Greasepaint Kit", "rare", "performer", "When summoned: Grant your other Performers +1|+1.",
     [_a("on_summon", dict(_perm("other_allies", 1, 1), with_subtype="performer"))], 4,
     "an open tin of stage greasepaint with brushes and a cracked hand mirror"),
    ("item_ticket_roll", "Ticket Roll", "rare", "performer", "When summoned: Draw a Performer.",
     [dict(_a("on_summon", _eff("draw", amount=1, subtype="performer")), restriction={"per_round": 1})], 5,
     "a roll of red carnival admission tickets unspooling"),
    ("item_extra_string", "Extra String", "rare", "performer", "When summoned: Summon a Balloon.",
     [_a("on_summon", _eff("balloon"))], 3, "a spool of thin balloon string with a brass weight"),
    ("item_spare_key", "Spare Key", "rare", "toy", "When summoned: Grant your Toys +1|+1.",
     [_a("on_summon", dict(_perm("all_allies", 1, 1), with_subtype="toy"))], 3, "a small brass wind-up key on a ribbon"),
]


def content():
    relics = []
    for rid, name, rarity, arch, text, abilities, extra, _look in RELICS:
        e = {"id": X + rid, "name": name, "rarity": rarity, "archetype": arch, "universal": True, "text": text,
             "abilities": abilities}
        e.update(extra)
        relics.append(e)
    powers = []
    for pid, name, rarity, syn, text, abilities, extra, _look in POWERS:
        e = {"id": X + pid, "name": name, "rarity": rarity, "archetype": "carnival", "universal": True, "synergies": syn,
             "text": text, "abilities": abilities}
        if "restriction" in extra:
            for ab in e["abilities"]:
                ab["restriction"] = extra["restriction"]
        if "requires" in extra:
            e["requires"] = extra["requires"]
        powers.append(e)
    return {"relics": relics, "powers": powers}


def looks():
    """{id without prefix: picture subject} for the themed looks file."""
    out = {}
    for row in RELICS + POWERS:
        out[row[0]] = row[-1]
    return out


# subtype items go through tools/items_batch2/new63.py (kit.item arguments) into beyond's items_batch2.json
items = [dict(pack="beyond", slug=iid[len("item_"):], name=name, rarity=rarity, slots=["unit"], text=text, look=look,
              arch="subtype", abilities=abilities, subtypes=[sub], requires=[{"deck": sub, "at_least": need}])
         for iid, name, rarity, sub, text, abilities, need, look in ITEMS]


def write_content():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    for kind, entries in content().items():
        path = os.path.join(root, "content", "packs", "beyond", kind, "carnival_set.json")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write(json.dumps({"schema_version": 1, kind: entries}, indent=1, ensure_ascii=False) + "\n")
        print("%s: %d" % (path, len(entries)))


if __name__ == "__main__" and "--content" in sys.argv:
    write_content()
