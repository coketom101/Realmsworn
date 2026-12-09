"""The Forgotten One pack (own pack, 2026-12-09): everything the pack needs besides its eight champions.

The shared tools read these rows through champions63.set_rows(<field>) (every tools/champions63/*_set_extras.py):
  region_pictures tools/art/region_art.py REGIONS rows {region: (description, style)}
  foes            tools/foes_packs.py GROUPS entries
  adventures      tools/pack_adventures.py ADVENTURES entries, each with "boss_power"
  adventure_art   tools/art/art_list/pack_adventures.csv subjects
  lore            content/base/codex/lore.json regions entries (--lore writes it)
Music and sound effects are ElevenLabs (tools/audio/music_jobs.py PLACES, sfx_jobs.py).

    python tools/champions63/forgotten_set_extras.py --content   # relics + adventure powers -> content/packs/forgotten
    python tools/champions63/forgotten_set_extras.py --lore      # the Codex region entry

Everything is original: an invented town and its people, drawn from broad traits only.
"""
import json
import os
import sys

FO = "The Forgotten One"
X = "forgotten:"
PACK = "forgotten"

region_pictures = [{FO: ("an ordinary modern town the maps forgot, at night in soft drizzle: terraced houses with warm "
                         "lit windows, streetlamps, a corner shop, a school, a park with a bandstand, wet pavements "
                         "glowing, a faint magical shimmer over the rooftops", "paint")}]

lore = [{FO: {
    "lore": "Nobody remembers drawing the town off the map. One rainy night its people woke with powers shaped by "
            "who they already were: the shy dog-lover, the carpet fitter, the chemist, the teacher. Now the lights "
            "stay on a little later on every street, and nobody here is ever quite ordinary again.",
    "unit": ["Wipe your feet. Then we'll talk.",
             "Every house on the street has a light in the window. Every one of them is someone's.",
             "Nothing happens here. That's what they thought, anyway."],
    "spell": ["Kettle on. Doors locked. Ready.",
              "Small town, big hearts, and a very long memory."]}}]


def _eff(opname, **kw):
    e = {"op": opname}
    e.update(kw)
    return e


def _a(trigger, *effects, c=None):
    ab = {"trigger": trigger, "effects": list(effects)}
    if c is not None:
        ab["conditions"] = c if isinstance(c, list) else [c]
    return ab


def _buff(t, p, h, duration="permanent", **kw):
    return _eff("buff", target=t, power=p, health=h, duration=duration, **kw)


def _kw(t, k, d="permanent", **kw):
    return _eff("grant_keyword", target=t, keyword=k, duration=d, **kw)


def _stacks(t, k, n=1, **kw):
    return _eff("add_stacks", target=t, keyword=X + k, amount=n, **kw)


def _ge(left, n):
    return {"type": "compare", "left": left, "op": ">=", "right": n}


HAS_ENEMY = _ge({"count": "enemies"}, 1)
CHAMP = {"type": "event_unit_is_champion"}
KIN = {"type": "event_card_subtype", "subtype": "kin"}


def _spot(k):
    return _eff("mark_spot", side="enemy", at="next_empty", keyword=X + k)


def _rug(t, k):
    return _eff("mark_spot", target=t, keyword=X + k)


# ---------- foes (tools/foes_packs.py GROUPS) ----------
foes = [{
    "pack": PACK, "region": FO, "archetype": "legion", "personality": "defensive", "spells": 6,
    "style": "The Forgotten One: nosy neighbours, the parish council and things in the fog at the end of the street",
    "foes": [
        ("I", "nosy_neighbours", "Nosy Neighbours", "They saw everything. They'll tell everyone.",
         "Twitching Curtains", "common", "Round Start: Grant your weakest ally +0|+2.",
         [_a("round_start", _buff("weakest_ally", 0, 2))]),
        ("II", "parish_council", "The Parish Council", "Item seven: you. Motion carried.",
         "Any Other Business", "rare", "Round Start: Give the strongest enemy -1|-0 this round.",
         [_a("round_start", _buff("strongest_enemy", -1, 0, "round"), c=HAS_ENEMY)]),
        ("III", "fog_at_the_end_of_the_street", "The Fog at the End of the Street",
         "The streetlamps go out one by one.", "Lamps Out", "epic", "Round Start: Grant your allies +1|+1.",
         [_a("round_start", _buff("all_allies", 1, 1))]),
        ("eII", "school_run_stampede", "The School Run Stampede", "Elite. Eight-fifteen, and nobody is giving way.",
         "Late for School", "rare", "Round Start: Grant your allies Quick Attack this round.",
         [_a("round_start", _kw("all_allies", "quick_attack", "round"))]),
        ("eIII", "car_boot_sale", "The Midnight Car Boot Sale", "Elite. Everything's for sale. Even you.",
         "Bargain Bin", "epic", "Round Start: Grant your strongest ally +2|+0 and Tough this round.",
         [_a("round_start", _buff("strongest_ally", 2, 0, "round"), _kw("strongest_ally", "tough", "round"))]),
    ]}]


# ---------- the pack's adventure (tools/pack_adventures.py ADVENTURES): friendly family rivals as bosses ----------
adventures = [{
    "id": X + "adv_family_games_night", "pack": PACK, "region": FO, "difficulty": 6, "walk": 22,
    "name": "Family Games Night",
    "description": "Once a month the whole family gathers for games night, and tonight the stakes are real. Win your "
                   "way across town, from the park to the garage to the spotless front room, to the Professor's study "
                   "where the last game is waiting.",
    "art": {"motif": "lantern", "hue": 35}, "unlock": {"adventures_won": 3},
    "bosses": [(X + "champ_tamlin", "Tamlin Hearthwell", "Mid-boss: he's losing at the board game, and his Patience "
                                                         "is running out."),
               (X + "champ_jalena", "Jalena Goldcrest", "Mid-boss: she is right about the rules, and she will keep "
                                                        "saying so."),
               (X + "champ_juleth", "Juleth Hearthwell", "Mid-boss: shoes off at the door. Her house, her rules."),
               (X + "champ_professor", "Professor Hearthwell", "Boss: he has studied every move you made tonight, and "
                                                                "written down the answer.")],
    "secret": ({"elites": 2}, X + "champ_jarek", "Jarek's Last Game",
               "Secret boss: the head of the house always plays the last game of the night, and he never lets the "
               "family lose.", "base:secret_hollow_crown"),
    "names": {
        "enc": [("Park Bandstand", "The lamps are on, but the band went home."),
                ("Corner Shop", "Open till late. Very late."), ("Bus Stop in the Rain", "The night bus is early."),
                ("Allotments", "Something has been at the marrows."), ("School Gates", "After hours, the school hums."),
                ("Back Alley", "The bins have been knocked over again."),
                ("Garage Workshop", "Something is still running in here."),
                ("Church Hall", "Bring and buy, and fight."), ("Canal Towpath", "The water is very still tonight.")],
        "elite": [("The School Run Stampede", "Elite: eight-fifteen, and nobody is giving way."),
                  ("The Midnight Car Boot Sale", "Elite: everything's for sale."),
                  ("The Parish Council", "Elite: motion carried."), ("The Bin Day Brawl", "Elite: wrong bin.")],
        "healer": ["Kitchen Table", "Mum's Sofa", "Late-Night Chippy"],
        "shop": ["Corner Shop", "Charity Shop", "Car Boot Stall"],
        "item": ["Garden Shed", "Hardware Store"], "power": ["Old Phone Box", "Wishing Fountain"],
        "treasure": ["The Loft", "Under the Stairs"], "relic": ["Grandma's Cabinet", "The Attic"],
        "upgrade": ["Garage Workbench"], "removal": ["The Tip"], "gold": ["Pay Day"]},
    "boss_power": {
        "id": X + "boss_last_game_of_the_night", "name": "The Last Game of the Night", "rarity": "legendary",
        "text": "Boss power. Round Start: Grant your allies +1|+1. At half health: Allies get +2|+2 and Tough. Heal 5 "
                "Nexus.",
        "abilities": [_a("round_start", _buff("all_allies", 1, 1)),
                      _a("nexus_half", _buff("all_allies", 2, 2), _kw("all_allies", "tough"),
                         _eff("heal", target="own_nexus", amount=5))]},
}]

# Cards kept out of enemy lists: Lessons only teach Evelune, and Tad's build cards are his own engine.
enemy_skip = [[X + k for k in ("lesson_courage", "lesson_kindness", "lesson_patience", "lesson_stand_tall",
                               "lesson_never_give_up", "lesson_speak_up", "lesson_look_both_ways", "spare_parts_box", "scrap_collector",
                               "science_fair_kid", "glue_gun", "duct_tape",
                               "sketchbook", "belly_rubs", "groomer", "big_hug", "cosy_blanket", "dog_walker")]]

adventure_art = [{X + "adv_family_games_night": "a cosy terraced house at night seen from the street in drizzle, every "
                  "window warmly lit, a board game glowing on a front-room table through the window, streetlamps, a "
                  "faint magical shimmer over the roof"}]


# ---------- the pack's relics and adventure powers ----------
# (id, name, rarity, archetype, text, abilities, extra fields, look)
RELICS = [
    ("relic_spare_house_key", "Spare House Key", "common", "bulwark",
     "Game Start: Lay an Underlay on your next empty spot.",
     [_a("game_start", _eff("mark_spot", side="own", at="next_empty", keyword=X + "underlay"))], {},
     "a brass spare house key on a fob shaped like a little house"),
    ("relic_fridge_magnet", "Fridge Magnet", "common", "empower",
     "When you summon a Kin ally, grant it +0|+1.",
     [_a("ally_summoned", _buff("event_unit", 0, 1), c=KIN)], {},
     "a cheerful fridge magnet shaped like a house, holding up a child's drawing"),
    ("relic_wet_floor_sign", "Wet Floor Sign", "rare", "lockdown",
     "Round Start: Mark a Wet Floor on the enemy's next empty spot.",
     [_a("round_start", _spot("wet_floor"))], {}, "a yellow folding wet-floor warning sign, glowing faintly"),
    ("relic_tea_cosy", "Knitted Tea Cosy", "rare", "healing",
     "Round End: Heal your allies 1 and your Nexus 1.",
     [_a("round_end", _eff("heal", target="all_allies", amount=1), _eff("heal", target="own_nexus", amount=1))], {},
     "a lumpy hand-knitted tea cosy on a brown teapot, steam curling out"),
    ("relic_school_report", "Glowing School Report", "rare", "empower",
     "Your first spell each round grants your allies +1|+0 this round.",
     [_a("spell_cast", _buff("all_allies", 1, 0, duration="round"),
         c={"type": "compare", "left": {"counter": "spells_cast_round"}, "op": "==", "right": 1})], {}, "a school report card covered in gold stars"),
    ("relic_dog_lead", "Double Dog Lead", "rare", "swarm", "Game Start: Summon a Rescue Pup.",
     [_a("game_start", _eff("summon", card=X + "rescue_pup"))], {},
     "a double dog lead with two clips, one black and one gold"),
    ("relic_parking_ticket", "Parking Ticket", "common", "removal",
     "Game Start: Give the strongest enemy 2 Insisted.",
     [_a("game_start", _stacks("strongest_enemy", "insisted", 2), c=HAS_ENEMY)], {},
     "a bright yellow parking ticket under a wiper blade in the rain"),
    ("relic_family_heirloom", "Family Heirloom Clock", "legendary", "bulwark",
     "Round Start: Grant your allies Barrier this round and +1|+1.",
     [_a("round_start", _kw("all_allies", "barrier", "round"), _buff("all_allies", 1, 1))], {},
     "an old wooden mantel clock that glows warm gold, its hands at midnight"),
]

POWERS = [
    ("power_kettle_on", "Kettle On", "common", ["base:syn_healing"], "Round Start: Give your allies Regeneration this round.",
     [_a("round_start", _eff("grant_keyword", target="all_allies", keyword="regeneration", duration="round"))], {}, "a steaming kettle on a hob at night"),
    ("power_streetlamp", "Streetlamp Glow", "common", ["base:syn_empower"],
     "Round Start: Grant your Kin allies +0|+1.",
     [_a("round_start", _buff("all_allies", 0, 1, with_subtype="kin"))], {}, "a lone streetlamp glowing warm in the drizzle"),
    ("power_doorstep_chat", "Doorstep Chat", "common", ["base:syn_engine"],
     "When you summon a Kin ally, draw 1.",
     [_a("ally_summoned", _eff("draw", amount=1), c=KIN)], {"restriction": {"per_round": 1}},
     "two neighbours chatting on a doorstep under an umbrella"),
    ("power_neighbourhood_watch", "Neighbourhood Watch", "rare", ["base:syn_lockdown"],
     "Round Start: Mark a random Spot on the enemy's next empty spot.",
     [_a("round_start", _eff("choose_random", options=[[_spot(k)] for k in
                                                        ["wet_floor", "bleach", "polish", "dust_sheet", "tidy_away"]]))],
     {}, "a neighbourhood watch sign on a lamppost with an open eye"),
    ("power_new_carpet", "New Carpet Smell", "rare", ["base:syn_bulwark"],
     "When you summon an ally, lay a Thick Pile under it.",
     [_a("ally_summoned", _rug("event_unit", "thick_pile"))], {}, "a freshly fitted carpet with a glowing pile"),
    ("power_good_dogs", "Very Good Dogs", "rare", ["base:syn_empower"],
     "Round Start: Your dogs gain 1 Devoted.",
     [_a("round_start", _stacks("all_allies", "devoted", 1, with_subtype="dog"))], {},
     "two dog bowls with paw prints, one black and one gold"),
    ("power_say_it_again", "Say It Again", "rare", ["base:syn_removal"],
     "After you cast your second spell each round, give every enemy 1 Insisted.",
     [_a("spell_cast", _stacks("all_enemies", "insisted", 1), c=[HAS_ENEMY, {"type": "compare", "left": {"counter": "spells_cast_round"}, "op": "==", "right": 2}])], {},
     "a speech bubble with an exclamation mark, repeated three times"),
    ("power_garage_tinkering", "Garage Tinkering", "rare", ["base:syn_swarm"],
     "Round Start: Summon a Wind-Up Bot.",
     [_a("round_start", _eff("summon", card=X + "windup_bot"))], {}, "a tin wind-up robot on a garage workbench"),
    ("power_field_research", "Field Research", "epic", ["base:syn_engine"],
     "Game Start: Open your Notebook. When you summon a follower, grant it a Notebook keyword.",
     [_a("game_start", _eff("add_counter", counter="notebook_open", amount=1)),
      _a("ally_summoned", _eff("grant_studied", target="event_unit", count=1),
         c={"type": "not", "condition": CHAMP})], {},
     "a scientist's notebook full of sketched monsters and glowing formulas"),
    ("power_home_sweet_home", "Home Sweet Home", "legendary", ["base:syn_bulwark"],
     "Round Start: Lay a random Rug under each ally. Grant your allies Barrier this round.",
     [_a("round_start", _eff("choose_random", options=[[_rug("all_allies", k)] for k in
                                                        ["underlay", "thick_pile", "doormat", "hearth_rug"]]),
         _kw("all_allies", "barrier", "round"))], {},
     "a warm glowing house with every window lit, a welcome mat at the door"),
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
        e = {"id": X + pid, "name": name, "rarity": rarity, "archetype": "forgotten", "universal": True,
             "synergies": syn, "text": text, "abilities": abilities}
        if "restriction" in extra:
            for ab in e["abilities"]:
                ab["restriction"] = extra["restriction"]
        powers.append(e)
    return {"relics": relics, "powers": powers}


def looks():
    """{id without prefix: picture subject} for the themed looks file (forgotten_looks_extras.py)."""
    out = {}
    for row in RELICS + POWERS:
        out[row[0]] = row[-1]
    return out


def write_content():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    for kind, entries in content().items():
        path = os.path.join(root, "content", "packs", PACK, kind, "forgotten_set.json")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write(json.dumps({"schema_version": 1, kind: entries}, indent=1, ensure_ascii=False) + "\n")
        print("%s: %d" % (path, len(entries)))


def write_lore():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    path = os.path.join(root, "content", "base", "codex", "lore.json")
    text = open(path, encoding="utf-8").read()
    doc = json.loads(text)
    for row in lore:
        doc["regions"].update(row)
    with open(path, "w", encoding="utf-8") as f:
        f.write(json.dumps(doc, indent=1, ensure_ascii=False) + ("\n" if text.endswith("\n") else ""))
    print("lore written")


if __name__ == "__main__":
    if "--content" in sys.argv:
        write_content()
    if "--lore" in sys.argv:
        write_lore()
