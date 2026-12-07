"""The Hellbreak pack (own pack, 2026-12-07): everything the pack needs besides its ten champions.

The shared tools read these rows through champions63.set_rows(<field>) (every tools/champions63/*_set_extras.py):
  region_pictures tools/art/region_art.py REGIONS rows {region: (description, "anime")}
  foes            tools/foes_packs.py GROUPS entries
  adventures      tools/pack_adventures.py ADVENTURES entries (the five villains are its bosses), each with "boss_power"
  adventure_art   tools/art/art_list/pack_adventures.csv subjects
  items           tools/items_batch2/new63.py subtype items (Hellforged Arms)
  lore            content/base/codex/lore.json regions entries (--lore writes it)
Music and sound effects are ElevenLabs (tools/audio/music_jobs.py PLACES, sfx_jobs.py), so there is no CC0 music row.

    python tools/champions63/hellbreak_set_extras.py --content   # relics + adventure powers -> content/packs/hellbreak
    python tools/champions63/hellbreak_set_extras.py --lore      # the Codex region entry

Everything is original: invented city, demons, hunters and weapons; no other game's places, names or bosses.
"""
import json
import os
import sys

HB = "The Hellbreak"
X = "hellbreak:"
PACK = "hellbreak"

region_pictures = [{HB: ("a modern city at night split open by glowing cracks into the underworld: rain-slick streets, "
                         "neon signs and streetlights, violet hellfire rising from fissures in the asphalt, broken "
                         "skyscrapers and subway entrances, demon silhouettes on the rooftops", "anime")}]

lore = [{HB: {
    "lore": "One night the ground under the city cracked open, and it never closed. Now the Hellbreak glows violet "
            "under the rain, demons climb out of the subway after midnight, and the hunters who take their jobs for "
            "hire carry weapons forged in the fire below.",
    "unit": ["Nobody asks where a hunter got their weapon. The answer is always the same.",
             "The last train still runs. Nobody who catches it gets off.",
             "In the Hellbreak, everyone owes somebody something."],
    "spell": ["The cracks glow brighter every night. So do the hunters.",
              "Rain on the asphalt, fire underneath, and a job to finish before morning."]}}]


# ---------- shared helpers ----------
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


def _kw(t, k, d="permanent"):
    return _eff("grant_keyword", target=t, keyword=k, duration=d)


def _stacks(t, k, n=1):
    return _eff("add_stacks", target=t, keyword=X + k, amount=n)


def _ge(left, n):
    return {"type": "compare", "left": left, "op": ">=", "right": n}


HAS_ENEMY = _ge({"count": "enemies"}, 1)
CHAMP = {"type": "event_unit_is_champion"}
IS_ARM = {"type": "event_card_subtype", "subtype": "arm"}
CONJURE = _eff("conjure", card_type="equipment", subtype="arm")


def _req(sub, n=2):
    return [{"deck": sub, "at_least": n}]


def _syn(sub, n=2):
    return {"deck": sub, "at_least": n, "times": 3}


# ---------- foes (tools/foes_packs.py GROUPS) ----------
foes = [{
    "pack": PACK, "region": HB, "archetype": "horde", "personality": "aggressive", "spells": 6,
    "style": "The Hellbreak: demons out of the cracks, debt collectors and things from the subway",
    "foes": [
        ("I", "crack_crawlers", "Crack Crawlers", "They come up through the asphalt after midnight.",
         "Out of the Cracks", "common", "Round Start: Grant your weakest ally +1|+1.",
         [_a("round_start", _buff("weakest_ally", 1, 1))]),
        ("II", "debt_runners", "Debt Runners", "The boss wants his money. They want your soul.",
         "Pay Up", "rare", "Round Start: Give the strongest enemy 1 Debt.",
         [_a("round_start", _stacks("strongest_enemy", "debt"), c=HAS_ENEMY)]),
        ("III", "subway_swarm", "The Subway Swarm", "The last carriage is full, and still they come.",
         "Last Carriage", "epic", "Round Start: Summon a Rusted Carriage.",
         [_a("round_start", _eff("summon", card=X + "rusted_carriage"))]),
        ("eII", "lab_escapees", "The Lab Escapees", "Elite. Numbered tags, glowing veins, no more patience.",
         "Bad Batch", "rare", "Round Start: Give your strongest ally 1 Infused.",
         [_a("round_start", _stacks("strongest_ally", "infused"))]),
        ("eIII", "red_smoke_choir", "The Red Smoke Choir", "Elite. One song, and you'll dance for them.",
         "Encore", "epic", "Round Start: Grant your allies +1|+0 this round.",
         [_a("round_start", _buff("all_allies", 1, 0, "round"))]),
    ]}]


# ---------- the pack's adventure (tools/pack_adventures.py ADVENTURES): the five villains are its bosses ----------
adventures = [{
    "id": X + "adv_midnight_on_the_break", "pack": PACK, "region": HB, "difficulty": 7, "walk": 24,
    "name": "Midnight on the Break",
    "description": "The cracks are wide open tonight. Hunt your way across the Hellbreak, from the flooded subway to "
                   "the red-lit club and the lab tower, to the gold vault where the Debt Emperor keeps the city's souls.",
    "art": {"motif": "flame", "hue": 285}, "unlock": {"adventures_won": 4},
    "bosses": [(X + "champ_gorrow", "Gorrow, the Last Train", "Mid-boss: the last train out of the station is hungry."),
               (X + "champ_velvetine", "Velvetine", "Mid-boss: one song in her club, and your hunters dance for her."),
               (X + "champ_harrow", "Harrow Crane", "Mid-boss: the old hunter has picked you as his quarry."),
               (X + "champ_vaultmaw", "Vaultmaw, the Debt Emperor", "Boss: every soul in the city is in his ledger, "
                                                                       "and he has come to collect.")],
    "secret": ({"elites": 2}, X + "champ_cressida", "Cressida's Last Trial",
               "Secret boss: on the top floor of the lab tower, the Director is ready to test her perfect serum.",
               "base:secret_hollow_crown"),
    "names": {
        "enc": [("Flooded Underpass", "The water glows violet."), ("Night Market", "Half the stalls sell demon parts."),
                ("Crack in Fifth Street", "Something is climbing out."), ("Closed Diner", "The neon still flickers."),
                ("Bus Depot", "The night buses have teeth."), ("Rooftop Run", "Watch the gaps between buildings."),
                ("Pawnshop Alley", "Every weapon has a story, and a demon attached."),
                ("Parking Garage", "Level minus six does not exist."), ("Bridge in the Rain", "Halfway across, the "
                                                                                          "lights go out.")],
        "elite": [("The Lab Escapees", "Elite: numbered tags and glowing veins."),
                  ("The Red Smoke Choir", "Elite: one song and you'll dance for them."),
                  ("The Bailiffs", "Elite: they've come to repossess your soul."),
                  ("The Antlered Pack", "Elite: the old hunter's hounds.")],
        "healer": ["All-Night Clinic", "Diner Back Room", "Safehouse Couch"],
        "shop": ["Pawnshop", "Back-Alley Armourer", "Vending Machine That Takes Teeth"],
        "item": ["Garage Workbench", "Gunsmith's Counter"], "power": ["Cracked Shrine", "Demon Phone Booth"],
        "treasure": ["Locked Safe", "Lost Property Office"], "relic": ["Hunter's Lock-Up", "Evidence Room"],
        "upgrade": ["Weapon Forge in the Crack"], "removal": ["Storm Drain"], "gold": ["Bounty Board"]},
    "boss_power": {
        "id": X + "boss_ledger_of_souls", "name": "The Ledger of Souls", "rarity": "legendary",
        "text": "Boss power. Round Start: Give every enemy 1 Debt. At half health: Allies get +2|+2. Heal 4 Nexus.",
        "abilities": [_a("round_start", _stacks("all_enemies", "debt"), c=HAS_ENEMY),
                      _a("nexus_half", _buff("all_allies", 2, 2), _eff("heal", target="own_nexus", amount=4))]},
}]

adventure_art = [{X + "adv_midnight_on_the_break": "a modern city at midnight split by a huge glowing violet crack "
                  "down the middle of a rain-soaked avenue, neon signs, a subway entrance spilling hellfire, a gold-lit "
                  "bank tower at the end of the street, demon silhouettes on the rooftops"}]


# ---------- the pack's relics and adventure powers ----------
# (id, name, rarity, archetype, text, abilities, extra fields, look)
RELICS = [
    ("relic_hunters_licence", "Hunter's Licence", "common", "equipment", "Game Start: Conjure a Hellforged Arm.",
     [_a("game_start", CONJURE)], {"synergy": _syn("arm")},
     "a dog-eared laminated hunter's licence with a demon skull stamp"),
    ("relic_whetstone_of_brimstone", "Brimstone Whetstone", "rare", "equipment",
     "When you equip an ally with an Arm, grant it +1|+0.",
     [_a("ally_equipped", _buff("event_unit", 1, 0), c=IS_ARM)], {"requires": _req("arm")},
     "a black whetstone that leaves a trail of orange sparks"),
    ("relic_spare_magazine", "Spare Magazine", "rare", "equipment",
     "When you equip an ally with a gun, deal 1 to the weakest enemy.",
     [_a("ally_equipped", _eff("damage", target="weakest_enemy", amount=1),
         c=[{"type": "event_card_subtype", "subtype": "gun"}, HAS_ENEMY])], {"requires": _req("gun")},
     "a pistol magazine loaded with glowing violet rounds"),
    ("relic_tool_roll", "Mechanic's Tool Roll", "common", "equipment", "When you summon a champion, grant it Hotblood.",
     [_a("ally_summoned", _kw("event_unit", X + "hotblood"), c=CHAMP)], {},
     "an oily canvas tool roll with spanners and a glowing cyan screwdriver"),
    ("relic_cheap_sunglasses", "Cheap Sunglasses", "rare", "removal",
     "When an ally throws its equipment, Pin the strongest enemy.",
     [_a("ally_throws", _kw("strongest_enemy", X + "pinned"), c=HAS_ENEMY)], {},
     "a pair of cheap mirrored sunglasses crackling with tiny violet sparks"),
    ("relic_ledger_page", "Torn Ledger Page", "rare", "removal",
     "When you cast a spell, give the strongest enemy 1 Debt and your weakest ally +1|+0 this round.",
     [_a("spell_cast", _stacks("strongest_enemy", "debt"), _buff("weakest_ally", 1, 0, "round"), c=HAS_ENEMY)], {},
     "a torn page from a black ledger with names written in gold"),
    ("relic_blood_vial_pendant", "Blood Vial Pendant", "rare", "empower",
     "When you summon a champion, give it 1 Infused.",
     [_a("ally_summoned", _stacks("event_unit", "infused"), c=CHAMP)], {},
     "a small glass vial of glowing violet blood on a silver chain"),
    ("relic_antler_tag", "Antler Tag", "common", "removal", "Round Start: Make the weakest enemy Quarry.",
     [_a("round_start", _kw("weakest_enemy", X + "quarry"), c=HAS_ENEMY)], {},
     "a hunting tag carved from antler, tied with red string"),
    ("relic_club_wristband", "Club Wristband", "common", "swarm", "Game Start: Summon a Velvet Moth.",
     [_a("game_start", _eff("summon", card=X + "velvet_moth"))], {},
     "a red velvet club wristband stamped with a moth"),
    ("relic_subway_token", "Subway Token", "common", "swarm", "Game Start: Summon a Rusted Carriage.",
     [_a("game_start", _eff("summon", card=X + "rusted_carriage"))], {},
     "an old brass subway token with a hole in the middle, glowing faintly"),
    ("relic_hellfire_core", "Hellfire Core", "legendary", "equipment",
     "Round Start: Conjure a Hellforged Arm. Your Arms in hand cost 1 less.",
     [_a("round_start", CONJURE, _eff("reduce_cost", cards="hand_subtype:arm", amount=1))], {},
     "a fist-sized molten core of violet hellfire in a cracked iron cage"),
]

POWERS = [
    ("power_night_shift", "Night Shift", "common", ["base:syn_assault"], "Round Start: Grant your strongest ally +1|+0.",
     [_a("round_start", _buff("strongest_ally", 1, 0))], {}, "a cracked wristwatch reading three in the morning"),
    ("power_neon_rain", "Neon Rain", "common", ["base:syn_evasion"], "Round Start: Grant your weakest ally Elusive this round.",
     [_a("round_start", _kw("weakest_ally", "elusive", "round"))], {}, "neon-coloured rain falling on a dark street"),
    ("power_back_alley_deal", "Back-Alley Deal", "common", ["base:syn_equipment"], "Game Start: Conjure a Hellforged Arm.",
     [_a("game_start", CONJURE)], {}, "a gloved hand passing a glowing blade wrapped in newspaper"),
    ("power_quick_draw_holster", "Shoulder Holster", "common", ["base:syn_equipment"],
     "When you equip an ally, grant it +0|+1.",
     [_a("ally_equipped", _buff("event_unit", 0, 1))], {}, "a worn leather shoulder holster on a chair"),
    ("power_stylish_finish", "Stylish Finish", "rare", ["base:syn_assault"],
     "When an ally kills a unit, gain 1 Flair and grant it +1|+0 this round.",
     [_a("ally_kills", _eff("add_counter", counter="flair", amount=1), _buff("event_unit", 1, 0, "round"))], {},
     "a blade flicked clean in a spray of sparks and rain"),
    ("power_crack_in_the_road", "Crack in the Road", "rare", ["base:syn_removal"],
     "Round Start: Deal 1 to the strongest enemy.",
     [_a("round_start", _eff("damage", target="strongest_enemy", amount=1), c=HAS_ENEMY)], {},
     "a glowing violet crack splitting an asphalt road"),
    ("power_pawned_weapons", "Pawned Weapons", "rare", ["base:syn_equipment"],
     "Your Arms in hand cost 1 less at Round Start.",
     [_a("round_start", _eff("reduce_cost", cards="hand_subtype:arm", amount=1))], {"requires": _req("arm")},
     "a pawnshop window full of glowing demon weapons with price tags"),
    ("power_boomerang_blades", "Boomerang Blades", "rare", ["base:syn_equipment"],
     "When an ally throws its equipment, draw 1.",
     [_a("ally_throws", _eff("draw", amount=1))], {"restriction": {"per_round": 1}},
     "a curved blade spinning back through the rain toward a hand"),
    ("power_red_smoke", "Red Smoke", "rare", ["base:syn_thievery"], "When you borrow a unit, grant it +1|+1.",
     [_a("you_steal", _buff("event_unit", 1, 1))], {}, "a curl of thick red smoke shaped like a beckoning hand"),
    ("power_compound_debt", "Debt Spiral", "rare", ["base:syn_removal"],
     "When an enemy with Debt dies, give the strongest enemy 1 Debt.",
     [_a("enemy_dies", _stacks("strongest_enemy", "debt"),
         c=[{"type": "event_unit_has_stacks", "keyword": X + "debt", "value": 1}, HAS_ENEMY])], {},
     "a spiral of gold coins falling into a black vault"),
    ("power_demon_blood_drip", "Demon Blood Drip", "epic", ["base:syn_empower"], "Round Start: Give your strongest ally 1 Infused.",
     [_a("round_start", _stacks("strongest_ally", "infused"))], {}, "a hospital drip bag of glowing violet blood"),
    ("power_open_season", "Open Season", "epic", ["base:syn_removal"],
     "Round Start: Make the strongest enemy Quarry. When a Quarry dies, grant your allies +1|+0.",
     [_a("round_start", _kw("strongest_enemy", X + "quarry"), c=HAS_ENEMY),
      _a("enemy_dies", _buff("all_allies", 1, 0), c={"type": "event_unit_has_keyword", "keyword": X + "quarry"})], {},
     "a hunting horn hanging on antlers in a city park at night"),
    ("power_hellbreak_unleashed", "The Hellbreak Unleashed", "legendary", ["base:syn_equipment"],
     "Round Start: Conjure a Hellforged Arm and equip your strongest ally with the costliest Arm in your hand for free.",
     [_a("round_start", CONJURE, _eff("equip_from_hand", target="strongest_ally", subtype="arm"))], {},
     "a city street erupting with violet hellfire and weapons rising out of the cracks"),
]

ITEMS = [
    ("item_hellfire_edge", "Hellfire Edge", "rare", "arm", "When equipped: Deal 1 to the weakest enemy.",
     [_a("on_equip", _eff("damage", target="weakest_enemy", amount=1), c=HAS_ENEMY)], 3,
     "a blade edge glowing violet like a hot wire"),
    ("item_quick_release", "Quick-Release Clip", "rare", "arm", "+1|+1.", [], 3,
     "a steel quick-release clip on a weapon strap, sparking"),
    ("item_engraved_grip", "Engraved Grip", "rare", "arm", "When equipped: Gain 1 Flair.",
     [_a("on_equip", _eff("add_counter", counter="flair", amount=1))], 3,
     "a wrapped weapon grip engraved with tiny demon runes"),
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
        e = {"id": X + pid, "name": name, "rarity": rarity, "archetype": "hellbreak", "universal": True,
             "synergies": syn, "text": text, "abilities": abilities}
        if "restriction" in extra:
            for ab in e["abilities"]:
                ab["restriction"] = extra["restriction"]
        if "requires" in extra:
            e["requires"] = extra["requires"]
        powers.append(e)
    return {"relics": relics, "powers": powers}


def looks():
    """{id without prefix: picture subject} for the themed looks file (hellbreak_looks_extras.py)."""
    out = {}
    for row in RELICS + POWERS + ITEMS:
        out[row[0]] = row[-1]
    return out


# Arm items (equipment items: the loader takes subtypes on unit/champion items only, so the deck rule asks for Arms) go through tools/items_batch2/new63.py (kit.item arguments) into hellbreak's items_batch2.json
items = [dict(pack=PACK, slug=iid[len("item_"):], name=name, rarity=rarity, slots=["equipment"], text=text, look=look,
              arch="subtype", abilities=abilities, requires=[{"deck": sub, "at_least": need}],
              **({"power": 1, "health": 1} if text == "+1|+1." else {}))
         for iid, name, rarity, sub, text, abilities, need, look in ITEMS]


def write_content():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    for kind, entries in content().items():
        path = os.path.join(root, "content", "packs", PACK, kind, "hellbreak_set.json")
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
