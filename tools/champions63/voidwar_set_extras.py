"""The Void War pack (own pack `voidwar`, 2026-12-10, Thomas): everything the pack needs besides its fifteen champions.

The shared tools read these rows through champions63.set_rows(<field>) (every tools/champions63/*_set_extras.py):
  region_pictures tools/art/region_art.py REGIONS rows {region: (description, style)}
  foes            tools/foes_packs.py GROUPS entries
  adventures      tools/pack_adventures.py ADVENTURES entries, each with "boss_power"
  adventure_art   tools/art/art_list/pack_adventures.csv subjects
  lore            content/base/codex/lore.json regions entries (--lore writes it)
Music and sound effects are ElevenLabs (tools/audio/music_jobs.py PLACES, sfx_jobs.py).

    python tools/champions63/voidwar_set_extras.py --content   # relics + adventure powers -> content/packs/voidwar
    python tools/champions63/voidwar_set_extras.py --lore      # the Codex region entry

Everything is original: an invented three-sided war, no franchise armies, emblems, names or looks.
"""
import json
import os
import sys

VW = "The Void War"
X = "voidwar:"
PACK = "voidwar"

region_pictures = [{VW: ("a vast war-torn frontier in deep space: a shattered moon, the wreck of an armoured battleship, "
                         "crystal spires of an alien citadel and organic hive towers all on one cratered plain under a "
                         "violet nebula, distant flashes of battle", "paint")}]

lore = [{VW: {
    "lore": "At the edge of the known stars three civilisations met over the same dead world: the Iron Covenant, a "
            "human war-machine of powered armour and stubborn soldiers; the Astral Ascendancy, an ancient people of "
            "crystal and light who remember everything; and the Abyssal Brood, living swarms that change shape to "
            "win. None of them came for peace. None of them can leave.",
    "unit": ["Hold the line. There is no other line.",
             "The light remembers. So do we.",
             "It is not the ground that is moving."],
    "spell": ["Three armies, one sky, no retreat.",
              "Every war here ends the same way: with another one."]}}]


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
SUB = lambda s: {"subtype_count": s}
ALL_THREE = [_ge(SUB("covenant"), 1), _ge(SUB("ascendant"), 1), _ge(SUB("brood"), 1)]
FACTIONS = {"add": [{"min": [1, SUB("covenant")]}, {"min": [1, SUB("ascendant")]}, {"min": [1, SUB("brood")]}]}

# ---------- foes (tools/foes_packs.py GROUPS) ----------
foes = [{
    "pack": PACK, "region": VW, "archetype": "legion", "personality": "aggressive", "spells": 6,
    "style": "The Void War: Covenant patrols, Ascendant choirs and Brood swarms fighting over a dead world",
    "foes": [
        ("I", "covenant_patrol", "Covenant Patrol", "Ten soldiers, one order: hold.",
         "Hold Position", "common", "Round Start: Grant your weakest ally Tough this round.",
         [_a("round_start", _kw("weakest_ally", "tough", "round"))]),
        ("II", "ascendant_choir", "The Ascendant Choir", "They sing, and the light does what it is told.",
         "Crystal Hymn", "rare", "When you cast a spell, grant your allies +0|+1 this round.",
         [_a("spell_cast", _buff("all_allies", 0, 1, "round"))]),
        ("III", "brood_tide", "The Brood Tide", "It is not the ground that is moving.",
         "Endless Tide", "epic", "Round Start: Summon a Volatile Husk and grant your allies +1|+0.",
         [_a("round_start", _eff("summon", card=X + "volatile_husk"), _buff("all_allies", 1, 0))]),
        ("eII", "orbital_battery", "The Orbital Battery", "Elite. The sky has guns in it.",
         "Bombardment", "rare", "Round Start: Deal 1 to the weakest enemy, twice.",
         [_a("round_start", _eff("damage", target="weakest_enemy", amount=1),
             _eff("damage", target="weakest_enemy", amount=1), c=HAS_ENEMY)]),
        ("eIII", "rift_reavers", "The Rift Reavers", "Elite. They come through doors that were not there.",
         "Through the Rift", "epic", "Round Start: Grant your strongest ally Elusive and +2|+0 this round.",
         [_a("round_start", _kw("strongest_ally", "elusive", "round"), _buff("strongest_ally", 2, 0, "round"))]),
    ]}]


# ---------- the pack's adventure (tools/pack_adventures.py ADVENTURES): one champion of each faction, then the Mind ----------
adventures = [{
    "id": X + "adv_the_shattered_front", "pack": PACK, "region": VW, "difficulty": 6, "walk": 22,
    "name": "The Shattered Front",
    "description": "Three armies hold three thirds of a dead world, and the front line runs through all of them. Cross "
                   "the Covenant trenches, the Ascendant citadel and the Brood hive-fields to reach the Hive Mind, "
                   "which has begun to speak to every soldier on the plain at once.",
    "art": {"motif": "star", "hue": 220}, "unlock": {"adventures_won": 3},
    "bosses": [(X + "champ_ostrag", "Ostrag", "Mid-boss: the Iron Revenant holds the trench line, and every shot that "
                                              "hits him makes him hotter."),
               (X + "champ_aethurion", "Aethurion", "Mid-boss: six solar blades guard the citadel gate."),
               (X + "champ_vorath", "Vorath", "Mid-boss: the Devourer is hungry, and it is learning from every bite."),
               (X + "champ_nethryx", "Nethryx", "Boss: the Hive Mind has borrowed half the battlefield. It would "
                                                "like the rest.")],
    "secret": ({"elites": 2}, X + "champ_sythrix", "Perfect Adaptation",
               "Secret boss: the Brood's finished work waits at the bottom of the evolution pits, already shaped to "
               "beat you.", "base:secret_hollow_crown"),
    "names": {
        "enc": [("Trench Line", "Mud, wire and a long way down."),
                ("Crashed Dropship", "The engines are still warm."),
                ("Crystal Causeway", "The road hums underfoot."),
                ("Hive Field", "The towers breathe."),
                ("Shattered Moonrock", "Half the sky is a broken moon."),
                ("Signal Relay", "Somebody is still transmitting."),
                ("Rift Scar", "The air here was torn and never healed."),
                ("Spore Marsh", "Do not breathe too deeply."),
                ("Wreck of the Bastion", "A battleship, broken in two.")],
        "elite": [("The Orbital Battery", "Elite: the sky has guns in it."),
                  ("The Rift Reavers", "Elite: doors where there were none."),
                  ("The Ascendant Choir", "Elite: the light obeys them."),
                  ("The Siege Walkers", "Elite: three of them, side by side.")],
        "healer": ["Field Hospital", "Crystal Spring", "Medbay Shuttle"],
        "shop": ["Quartermaster", "Salvage Trader", "Black Market Barge"],
        "item": ["Armoury", "Crystal Forge"], "power": ["Ancient Beacon", "Psionic Well"],
        "treasure": ["Supply Cache", "Sealed Vault"], "relic": ["Relic Shrine", "Wrecked Command Deck"],
        "upgrade": ["Mech Bay"], "removal": ["Airlock"], "gold": ["War Chest"]},
    "boss_power": {
        "id": X + "boss_one_mind_one_war", "name": "One Mind, One War", "rarity": "legendary",
        "text": "Boss power. Round Start: Grant your allies +1|+1. At half health: Allies get +2|+1 and Elusive "
                "this round.",
        "abilities": [_a("round_start", _buff("all_allies", 1, 1)),
                      _a("nexus_half", _buff("all_allies", 2, 1), _kw("all_allies", "elusive", "round"))]},
}]

# Cards kept out of enemy lists: the Formation spells only work with Aethurion's Sunblades.
enemy_skip = [[X + k for k in ("lance_formation", "halo_formation", "corona_formation")]]

adventure_art = [{X + "adv_the_shattered_front": "a cratered battle plain under a violet nebula: an armoured human "
                  "trench line in the foreground, a white crystal citadel on a ridge, organic alien hive towers on "
                  "the horizon, a shattered moon hanging in the sky"}]


# ---------- the pack's relics and adventure powers ----------
# (id, name, rarity, archetype, text, abilities, extra fields, look)
RELICS = [
    ("relic_dog_tags", "Covenant Dog Tags", "common", "bulwark",
     "When you summon an Iron Covenant ally, grant it Tough this round.",
     [_a("ally_summoned", _kw("event_unit", "tough", "round"),
         c={"type": "event_card_subtype", "subtype": "covenant"})], {},
     "a pair of battered steel soldier's tags on a chain, stamped with a riveted gauntlet"),
    ("relic_choir_shard", "Choir Shard", "common", "spells",
     "Round Start: Grant your Ascendant allies +0|+1.",
     [_a("round_start", _buff("all_allies", 0, 1, with_subtype="ascendant"))], {},
     "a slim white crystal shard humming with soft golden light"),
    ("relic_brood_egg", "Brood Egg", "rare", "swarm", "Game Start: Summon a Volatile Husk.",
     [_a("game_start", _eff("summon", card=X + "volatile_husk"))], {},
     "a leathery dark alien egg with amber light glowing through its skin"),
    ("relic_void_compass", "Void Compass", "rare", "engine",
     "Round Start: If you have an ally of each Void War faction, draw 1.",
     [_a("round_start", _eff("draw", amount=1), c=ALL_THREE)], {},
     "a brass compass whose needle splits into three: steel, crystal and chitin"),
    ("relic_grav_flare", "Gravity Flare", "common", "lockdown",
     "When your opponent plays a unit, give it 1 Weighted.",
     [_a("enemy_plays", _stacks("event_unit", "weighted", 1), c={"type": "event_card_type", "card_type": "unit"})], {},
     "an emerald flare canister with a small swirling gravity field inside"),
    ("relic_spore_vial", "Spore Vial", "rare", "removal",
     "Round Start: Give a random enemy 1 Spores.",
     [_a("round_start", _stacks("random_enemy", "spores", 1), c=HAS_ENEMY)], {},
     "a sealed glass vial of glowing teal spores"),
    ("relic_reactor_cell", "Spare Reactor Cell", "rare", "assault",
     "When your champion attacks, grant it +2|+0 this round.",
     [_a("ally_attacks", _buff("event_unit", 2, 0, "round"), c={"type": "event_unit_is_champion"})], {},
     "a heavy glowing orange reactor cell in a riveted steel cage"),
    ("relic_void_crown", "Crown of the Void War", "legendary", "empower",
     "Round Start: Grant your allies +1|+0 per Void War faction among them.",
     [_a("round_start", _buff("all_allies", FACTIONS, 0))], {},
     "a crown of three joined pieces: black steel, white crystal and dark chitin, glowing violet"),
]

POWERS = [
    ("power_orbital_drop", "Orbital Drop", "common", ["base:syn_swarm"], "Game Start: Summon 2 Scrap Drones.",
     [_a("game_start", _eff("summon", card=X + "scrap_drone", count=2))], {},
     "two small amber drones dropping from the sky in a trail of sparks"),
    ("power_holo_screen", "Holo Screen", "rare", ["base:syn_evasion"],
     "When you summon a champion, summon a Phantom Decoy.",
     [_a("ally_summoned", _eff("summon", card=X + "phantom_decoy"), c={"type": "event_unit_is_champion"})], {},
     "a shimmering violet holographic screen hiding a soldier"),
    ("power_crystal_resonance", "Crystal Resonance", "rare", ["base:syn_spells"],
     "When you cast a spell, grant your Ascendant allies +1|+0 this round.",
     [_a("spell_cast", _buff("all_allies", 1, 0, "round", with_subtype="ascendant"))], {},
     "a ring of white crystals ringing with golden sound waves"),
    ("power_hive_spawning", "Hive Spawning", "rare", ["base:syn_death"],
     "When an ally dies, summon a Volatile Husk.",
     [_a("ally_dies", _eff("summon", card=X + "volatile_husk"),
         c={"type": "not", "condition": {"type": "event_card_subtype", "subtype": "husk"}})],
     {"restriction": {"per_round": 2}}, "an organic egg cluster splitting open as acid husks crawl out"),
    ("power_gravity_well", "Gravity Well", "rare", ["base:syn_lockdown"],
     "Round End: Each enemy with Weighted gets 1 more.",
     [_a("round_end", _stacks("all_enemies", "weighted", 1, with_keyword=X + "weighted"))], {},
     "an emerald whirlpool of gravity bending light on a battlefield"),
    ("power_three_fronts", "Three Fronts", "epic", ["base:syn_empower"],
     "Round Start: If you have an ally of each Void War faction, grant your allies +1|+1.",
     [_a("round_start", _buff("all_allies", 1, 1), c=ALL_THREE)], {},
     "three banners side by side: a riveted gauntlet, a golden sun and a fanged maw"),
    ("power_reactor_overcharge", "Reactor Overcharge", "common", ["base:syn_assault"],
     "Game Start: Give your champions 3 Heat.",
     [_a("game_start", _stacks("ally_champions", "heat", 3))], {},
     "an armoured chest reactor glowing white-hot with warning lights flashing"),
    ("power_total_war", "Total War", "legendary", ["base:syn_assault"],
     "Game Start: Buffs and keywords you give allies for a round stay for good.",
     [_a("game_start", _eff("keyword_rule", keyword="buffs", rule="stay", amount=1))], {},
     "three armies charging into each other under a violet sky, sparks and crystal light and red veins"),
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
        e = {"id": X + pid, "name": name, "rarity": rarity, "archetype": "voidwar", "universal": True,
             "synergies": syn, "text": text, "abilities": abilities}
        if "restriction" in extra:
            for ab in e["abilities"]:
                ab["restriction"] = extra["restriction"]
        powers.append(e)
    return {"relics": relics, "powers": powers}


def looks():
    """{id without prefix: picture subject} for the themed looks file (voidwar_looks_extras.py)."""
    out = {}
    for row in RELICS + POWERS:
        out[row[0]] = row[-1]
    return out


def write_content():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    for kind, entries in content().items():
        path = os.path.join(root, "content", "packs", PACK, kind, "voidwar_set.json")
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
