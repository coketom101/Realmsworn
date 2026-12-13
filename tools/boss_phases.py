"""Boss phases (2026-12-10, Thomas: every final boss gets a second phase at half Nexus health that changes its form or
rules, with a clear moment on screen and a line from the boss).

Writes one "second phase" power per final boss (and a small shared pool for secret bosses, generated maps and any boss
without its own) into content/<pack>/powers/boss_phases.json, plus their icon looks (tools/art/themed_looks/
boss_phases.json). A phase power has "phase": 2: it sleeps until the boss's Nexus first falls to half
(Combat._fire_powers), then its "nexus_half" abilities go off at once (the form change: "Now:") and its other
abilities stay on for the rest of the battle (the new rule). AdventureRun.boss_phase picks it for the stop that ends a
map by "phase_bosses" (stop names) or from the "phase_pool". Enemy powers only: weight 0, never offered.

The bosses keep their own boss power and its one-off half-health burst; this adds the lasting second phase on top.
Balance goes by enemy power only (Thomas's rule): nothing here touches the player's side.

    python tools/boss_phases.py           write the files
    python tools/boss_phases.py --check   exit 1 when the files differ from this script, or a final boss has none
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FRAGMENT = "boss_phases.json"
LOOKS = os.path.join(ROOT, "tools", "art", "themed_looks", "boss_phases.json")


# ---------- effect helpers ----------
def now(*effects):
    return {"trigger": "nexus_half", "effects": list(effects)}


def on(trigger, *effects, conditions=None):
    ab = {"trigger": trigger, "effects": list(effects)}
    if conditions:
        ab["conditions"] = conditions
    return ab


def summon(card, count=1):
    e = {"op": "summon", "card": card}
    if count != 1:
        e["count"] = count
    return e


def buff(target, power, health, duration="permanent"):
    return {"op": "buff", "target": target, "power": power, "health": health, "duration": duration}


def kw(target, keyword, duration="permanent"):
    return {"op": "grant_keyword", "target": target, "keyword": keyword, "duration": duration}


def dmg(target, amount):
    return {"op": "damage", "target": target, "amount": amount}


def heal(amount):
    return {"op": "heal", "target": "own_nexus", "amount": amount}


def draw(amount=1):
    return {"op": "draw", "amount": amount}


def op(name, **params):
    e = {"op": name}
    e.update(params)
    return e


# ---------- the phases ----------
# (pack, slug, name, bosses, rarity, text, abilities, icon look)
PHASES = [
    # Base adventures
    ("base", "warden_unbound", "Warden Unbound", ["The Iron Warden"], "epic",
     "Second phase. Now: Your champions get +2|+2. Round Start: Summon a Wisp.",
     [now(buff("ally_champions", 2, 2)), on("round_start", summon("base:wisp"))],
     "an iron gatekeeper's helm cracked open with pale wisps pouring out"),
    ("base", "winter_unending", "Winter Unending", ["The Rime Matron", "The Pale Sovereign"], "epic",
     "Second phase. Now: Summon a Rime Thrall. Round Start: Frostbite the strongest enemy.",
     [now(summon("base:rime_thrall")), on("round_start", op("frostbite", target="strongest_enemy"))],
     "a crown of frozen spikes over a blizzard that never ends"),
    # Engagement round 39: the Rime Matron's hunt (Frostmere's final boss from enemy rules 17; the stop names it with
    # enemy "phase", so bosses is None: no stop name picks it and it never joins the pool). Her frost wall made every
    # fight 11-15 rounds; this phase pushes forward instead of freezing your strongest unit each round.
    ("base", "winter_hunt", "The Winter Hunt", None, "epic",
     "Second phase. Now: Summon a Rime Thrall. Round Start: My strongest ally gets +1|+0.",
     [now(summon("base:rime_thrall")), on("round_start", buff("strongest_ally", 1, 0))],
     "a pack of frost wolves running beneath a pale winter moon"),
    ("base", "overtime_shift", "Overtime Shift", ["The Brass Foreman"], "epic",
     "Second phase. Now: Your champions get +1|+1 and Tough. Round Start: Summon a Gear Sprite.",
     [now(buff("ally_champions", 1, 1), kw("ally_champions", "tough")), on("round_start", summon("base:gear_sprite"))],
     "a brass factory whistle venting steam over spinning gears"),
    ("base", "hollow_court", "The Hollow Court", ["The Hollow King"], "epic",
     "Second phase. Now: Revive your latest dead ally. When an ally dies, your strongest ally gets +1|+1.",
     [now(op("revive", count=1)), on("ally_dies", buff("strongest_ally", 1, 1))],
     "an empty throne of bone surrounded by hollow-eyed courtiers"),
    ("base", "crown_of_cinders", "Crown of Cinders", ["The Ash Tyrant"], "legendary",
     "Second phase. Now: Your champions get +2|+2. Round End: Deal 1 to all enemies.",
     [now(buff("ally_champions", 2, 2)), on("round_end", dmg("all_enemies", 1))],
     "a tyrant's crown crumbling into glowing cinders and falling ash"),
    ("base", "thorns_awaken", "Thorns Awaken", ["The Bramble Warden"], "rare",
     "Second phase. Now: Your allies get Thorns. Round Start: Your weakest ally gets +1|+1.",
     [now(kw("all_allies", "thorns")), on("round_start", buff("weakest_ally", 1, 1))],
     "a thicket of briars bursting into bloom with sharp black thorns"),
    ("base", "bell_tolls_twice", "The Bell Tolls Twice", ["The Drowned Bell"], "epic",
     "Second phase. Now: Your allies get +0|+2. Round End: Draw 1.",
     [now(buff("all_allies", 0, 2)), on("round_end", draw(1))],
     "a barnacled bronze bell ringing under dark water"),
    ("base", "eye_of_the_storm", "Eye of the Storm", ["The Storm Lantern"], "epic",
     "Second phase. Round Start: Gain 1 spell mana and deal 1 to the strongest enemy.",
     [on("round_start", op("gain_spell_mana", amount=1), dmg("strongest_enemy", 1))],
     "a lantern holding a captured lightning storm at its calm centre"),
    ("base", "hunt_begins", "The Hunt Begins", ["The Moor Shepherd"], "epic",
     "Second phase. Now: Summon two Spectral Hounds. Allies you summon get Fearsome.",
     [now(summon("base:spectral_hound", 2)), on("ally_summoned", kw("event_unit", "fearsome"))],
     "a shepherd's crook glowing green as spectral hounds race across a moor"),
    ("base", "written_in_stars", "Written in the Stars", ["The Star Reader"], "epic",
     "Second phase. Round Start: Draw 1 and grant your strongest ally Barrier this round.",
     [on("round_start", draw(1), kw("strongest_ally", "barrier", "round"))],
     "an astrolabe whose rings spell out a fate in burning stars"),
    ("base", "martial_law", "Martial Law", ["The Iron Chancellor"], "epic",
     "Second phase. Now: Rally. Allies you summon get +1|+1.",
     [now(op("rally")), on("ally_summoned", buff("event_unit", 1, 1))],
     "an iron seal stamping a decree beside crossed spears"),
    ("base", "white_hot_anvil", "White-Hot Anvil", ["The Forge Sovereign"], "epic",
     "Second phase. Round Start: Your strongest ally gets +2|+0 and Overwhelm.",
     [on("round_start", buff("strongest_ally", 2, 0), kw("strongest_ally", "overwhelm"))],
     "an anvil glowing white-hot with sparks fountaining from a hammer strike"),
    ("base", "undying_pyre", "Undying Pyre", ["The Unquenched Flame"], "epic",
     "Second phase. Now: Revive your latest dead ally. When an ally dies, deal 1 to the strongest enemy.",
     [now(op("revive", count=1)), on("ally_dies", dmg("strongest_enemy", 1))],
     "a funeral pyre whose flames rise again into a burning phoenix shape"),
    ("base", "blood_frenzy", "Blood Frenzy", ["The Crimson Champion"], "legendary",
     "Second phase. Now: Your allies get Fury. Round Start: Your strongest ally gets +1|+1 and Overwhelm.",
     [now(kw("all_allies", "fury")), on("round_start", buff("strongest_ally", 1, 1), kw("strongest_ally", "overwhelm"))],
     "a blood-red arena banner torn by claws over a roaring crowd"),
    ("base", "ninth_mask", "The Ninth Mask", ["The Masked Herald"], "legendary",
     "Second phase. Now: Your champions get +3|+3 and Elusive. Round Start: Your allies get +1|+0.",
     [now(buff("ally_champions", 3, 3), kw("ally_champions", "elusive")), on("round_start", buff("all_allies", 1, 0))],
     "nine masks in a ring with the last one cracking open to show starlight"),
    # Astralab packs
    ("astra_elight", "dawn_ascendant", "Dawn Ascendant", ["Aurelian the Lightbringer"], "legendary",
     "Second phase. Now: Your champions get +2|+2 and Barrier. Round Start: Heal your Nexus 2.",
     [now(buff("ally_champions", 2, 2), kw("ally_champions", "barrier")), on("round_start", heal(2))],
     "a sunburst halo rising behind a winged golden sword"),
    ("astra_rev", "last_revelation", "The Last Revelation", ["Eternus"], "legendary",
     "Second phase. Now: Your champions get +3|+3. Round Start: Your allies get +1|+1.",
     [now(buff("ally_champions", 3, 3)), on("round_start", buff("all_allies", 1, 1))],
     "a final star collapsing into a white eye at the end of all things"),
    ("astra_torment", "throne_of_agony", "Throne of Agony", ["Malachar, King of Torment"], "legendary",
     "Second phase. Now: Your champions get +2|+2. Round End: Deal 1 to all enemies.",
     [now(buff("ally_champions", 2, 2)), on("round_end", dmg("all_enemies", 1))],
     "a throne of black thorns dripping with violet fire"),
    # Worlds Beyond
    ("beyond", "mountain_erupts", "The Mountain Erupts", ["Thorvaxis the Mountain"], "legendary",
     "Second phase. Now: Your champions get +2|+2. Round Start: Deal 1 to all enemies.",
     [now(buff("ally_champions", 2, 2)), on("round_start", dmg("all_enemies", 1))],
     "a dragon-shaped volcano erupting with molten rock"),
    ("beyond", "emergency_session", "Emergency Session", ["President Reiko"], "epic",
     "Second phase. Now: Your allies get +1|+1. Round Start: Summon a Hall Monitor.",
     [now(buff("all_allies", 1, 1)), on("round_start", summon("beyond:hall_monitor"))],
     "a student council gavel striking a desk under a red alarm light"),
    ("beyond", "second_blade", "The Second Blade", ["Hayato Kirisame"], "epic",
     "Second phase. Now: Your champions get +1|+1. When an ally attacks, it gets +1|+0 this round.",
     [now(buff("ally_champions", 1, 1)), on("ally_attacks", buff("event_unit", 1, 0, "round"))],
     "two katanas crossed in falling rain, the second blade newly drawn"),
    ("beyond", "abduction_beam", "Abduction Beam", ["Quorra-Vel"], "epic",
     "Second phase. Round Start: Summon a Probe Drone. Round End: Draw 1.",
     [on("round_start", summon("beyond:probe_drone")), on("round_end", draw(1))],
     "a flying saucer's tractor beam lifting rocks into the night sky"),
    ("beyond", "last_duel_at_dusk", "Last Duel at Dusk", ["Silas Crowe"], "epic",
     "Second phase. Round Start: Deal 2 to the strongest enemy.",
     [on("round_start", dmg("strongest_enemy", 2))],
     "a revolver and a pocket watch at sunset on a dusty main street"),
    ("beyond", "danse_macabre", "Danse Macabre", ["Morwen Ashgrave"], "epic",
     "Second phase. Round Start: Drain 1 from the strongest enemy. Your allies get +1|+0.",
     [on("round_start", op("drain", target="strongest_enemy", amount=1), buff("all_allies", 1, 0))],
     "a ghostly ballroom where skeletal dancers waltz under a broken chandelier"),
    ("beyond", "eternal_tithe", "Eternal Tithe", ["Vizier Teremun"], "epic",
     "Second phase. Now: Your allies get Tough. Round Start: Heal your Nexus 2.",
     [now(kw("all_allies", "tough")), on("round_start", heal(2))],
     "golden scales weighing a heart against sand in a tomb"),
    ("beyond", "total_lockdown", "Total Lockdown", ["Warden-77"], "epic",
     "Second phase. Round Start: Stun the strongest enemy follower.",
     [on("round_start", op("stun", target="strongest_enemy_follower"))],
     "a neon prison gate slamming shut with red warning lights"),
    ("beyond", "spine_rises", "The Spine Rises", ["Ommu"], "epic",
     "Second phase. Now: Your champions get +2|+2 and Overwhelm. Round Start: Your allies get +0|+2.",
     [now(buff("ally_champions", 2, 2), kw("ally_champions", "overwhelm")), on("round_start", buff("all_allies", 0, 2))],
     "a mountain range rising like a giant's spine from the earth"),
    ("beyond", "encore", "Encore! Encore!", ["Ringmaster Corvo Lurch"], "epic",
     "Second phase. Round End: Summon a Balloon of your strongest ally.",
     [on("round_end", op("balloon", target="strongest_ally"))],
     "a ringmaster's top hat spilling balloons under a spotlight"),
    ("beyond", "brood_hatches", "The Brood Hatches", ["Broodmother Vashka"], "epic",
     "Second phase. Round Start: Summon an Ember Whelp.",
     [on("round_start", summon("beyond:ember_whelp"))],
     "a clutch of glowing drake eggs cracking open in a nest of embers"),
    ("beyond", "moot_unanimous", "The Moot Is Unanimous", ["Ysra, Voice of the Moot"], "legendary",
     "Second phase. Round Start: Summon a Clan Whelp. Your allies get +1|+0.",
     [on("round_start", summon("beyond:clan_whelp"), buff("all_allies", 1, 0))],
     "a ring of dragon-headed standing stones roaring as one"),
    ("beyond", "feeding_time", "Feeding Time", ["Barnaby and the Menagerie"], "epic",
     "Second phase. Round Start: Summon a Laughing Hyena.",
     [on("round_start", summon("beyond:laughing_hyena"))],
     "an open circus cage with a feeding bucket and claw marks"),
    ("beyond", "last_verse", "The Last Verse", ["Calliope, the Last Verse"], "legendary",
     "Second phase. Round Start: Stun the strongest enemy.",
     [on("round_start", op("stun", target="strongest_enemy"))],
     "a steam calliope playing glowing notes that drift like sleep"),
    ("beyond", "calling_in_favours", "Calling in Favours", ["Ines Tamura"], "epic",
     "Second phase. Round Start: Draw 1 and gain 1 spell mana.",
     [on("round_start", draw(1), op("gain_spell_mana", amount=1))],
     "a neon phone screen full of debts and favours owed"),
    ("beyond", "fork_bomb", "Fork Bomb", ["Nyx-7, Every Copy at Once"], "legendary",
     "Second phase. Round Start: Summon two Sync Nodes.",
     [on("round_start", summon("beyond:sync_node", 2))],
     "a holographic code tree splitting into endless glowing copies"),
    ("beyond", "stampede", "Stampede", ["Brunhar Ironhoof"], "epic",
     "Second phase. Now: Your allies get +1|+0 and Overwhelm. Round Start: Summon a Titan Foal.",
     [now(buff("all_allies", 1, 0), kw("all_allies", "overwhelm")), on("round_start", summon("beyond:titan_foal"))],
     "giant hooves shaking the ground in a cloud of dust"),
    ("beyond", "spine_awake", "The Spine Awake", ["Kethra, Caller of the Spine"], "legendary",
     "Second phase. Round End: Your allies get +1|+1.",
     [on("round_end", buff("all_allies", 1, 1))],
     "a titan's eye opening in a cliff face of living stone"),
    # Expansion 1 and the newer packs
    ("expansion1", "wyrm_awake", "The Wyrm Awake", ["Wenna Hushfoot"], "epic",
     "Second phase. Now: Frostbite all enemies. Round Start: Your strongest ally gets +2|+2.",
     [now(op("frostbite", target="all_enemies")), on("round_start", buff("strongest_ally", 2, 2))],
     "a frost wyrm's eye opening beneath a cracked frozen lake"),
    ("forgotten", "one_more_round", "One More Round", ["Professor Hearthwell"], "epic",
     "Second phase. Round Start: Draw 1. Allies you summon get +1|+1.",
     [on("round_start", draw(1)), on("ally_summoned", buff("event_unit", 1, 1))],
     "a board game mid-play with dice rolling by candlelight"),
    ("hellbreak", "compound_interest", "Compound Interest", ["Vaultmaw, the Debt Emperor"], "legendary",
     "Second phase. Now: Your champions get +2|+2. Round Start: Give every enemy 1 Debt.",
     [now(buff("ally_champions", 2, 2)), on("round_start", op("add_stacks", target="all_enemies", keyword="hellbreak:debt", amount=1))],
     "a demonic ledger whose numbers multiply in burning ink"),
    ("voidwar", "swarm_remembers", "The Swarm Remembers", ["Nethryx"], "legendary",
     "Second phase. Round End: Revive your latest dead ally.",
     [on("round_end", op("revive", count=1))],
     "a hive mind's glowing brain reforming fallen drones"),
    # Shared pool: secret bosses, generated-map bosses and any final boss without its own phase.
    ("base", "pool_second_wind", "Second Wind", [], "epic",
     "Second phase. Now: Heal your Nexus 4. Round Start: Your strongest ally gets +1|+1.",
     [now(heal(4)), on("round_start", buff("strongest_ally", 1, 1))],
     "a gust of silver wind lifting a fallen banner"),
    ("base", "pool_cornered", "Cornered", [], "epic",
     "Second phase. Now: Your allies get +2|+0. Round Start: Your strongest ally gets Quick Attack.",
     [now(buff("all_allies", 2, 0)), on("round_start", kw("strongest_ally", "quick_attack"))],
     "a wounded beast's eyes glowing in a dark corner"),
    ("base", "pool_unbroken", "Unbroken", [], "epic",
     "Second phase. Now: Your allies get Tough. Round End: Heal your Nexus 2.",
     [now(kw("all_allies", "tough")), on("round_end", heal(2))],
     "a cracked shield held together by golden light"),
    ("base", "pool_darkening_sky", "Darkening Sky", [], "epic",
     "Second phase. Round Start: Deal 1 to all enemies.",
     [on("round_start", dmg("all_enemies", 1))],
     "storm clouds swallowing the sun over a battlefield"),
    ("base", "pool_rising_tide", "Rising Tide", [], "epic",
     "Second phase. Now: Your champions get +2|+2. Round Start: Draw 1.",
     [now(buff("ally_champions", 2, 2)), on("round_start", draw(1))],
     "a dark tide rising over a ruined seawall"),
    ("base", "pool_last_stand", "Last Stand", [], "epic",
     "Second phase. Now: Rally. Round Start: Summon a Wisp.",
     [now(op("rally")), on("round_start", summon("base:wisp"))],
     "a lone standard planted on a hill as wisps gather around it"),
    ("base", "pool_cold_resolve", "Cold Resolve", [], "epic",
     "Second phase. Round Start: Frostbite the strongest enemy. Your allies get +0|+1.",
     [on("round_start", op("frostbite", target="strongest_enemy"), buff("all_allies", 0, 1))],
     "a frozen heart glowing blue inside a gauntlet"),
    ("base", "pool_shattered_crown", "Shattered Crown", [], "epic",
     "Second phase. Now: Your champions get +2|+2. When an ally dies, your strongest ally gets +1|+0.",
     [now(buff("ally_champions", 2, 2)), on("ally_dies", buff("strongest_ally", 1, 0))],
     "a broken crown whose shards float in a red glow"),
]


def pack_dir(pack):
    return os.path.join(ROOT, "content", "base") if pack == "base" else os.path.join(ROOT, "content", "packs", pack)


def build():
    files = {}
    looks = {}
    for pack, slug, name, bosses, rarity, text, abilities, look in PHASES:
        pid = "%s:phase_%s" % (pack, slug)
        entry = {"id": pid, "name": name, "rarity": rarity, "text": text, "phase": 2, "weight": 0}
        if bosses:
            entry["phase_bosses"] = bosses
        elif bosses is not None:   # None: only a stop that names it (enemy "phase") gets it
            entry["phase_pool"] = True
        entry["abilities"] = abilities
        files.setdefault(pack, []).append(entry)
        looks[pid] = look
    out = {}
    for pack, entries in files.items():
        path = os.path.join(pack_dir(pack), "powers", FRAGMENT)
        out[path] = json.dumps({"schema_version": 1, "powers": entries}, indent=2, ensure_ascii=False) + "\n"
    look_file = {"prefix": "", "region": "Boss phases", "theme": "ominous boss emblem, dark painted fantasy",
                 "object_theme": "menacing red and black glow", "powers": looks}
    out[LOOKS] = json.dumps(look_file, indent=2, ensure_ascii=False) + "\n"
    return out


def final_bosses():
    """(adventure id, stop name, secret?) for every stop that ends a fixed map in every bundled pack."""
    rows = []
    dirs = [os.path.join(ROOT, "content", "base")] + [os.path.join(ROOT, "content", "packs", p)
                                                     for p in sorted(os.listdir(os.path.join(ROOT, "content", "packs")))]
    for d in dirs:
        files = [os.path.join(d, "adventures.json")]
        sub = os.path.join(d, "adventures")
        if os.path.isdir(sub):
            files += [os.path.join(sub, f) for f in sorted(os.listdir(sub)) if f.endswith(".json")]
        for f in files:
            if not os.path.exists(f):
                continue
            for a in json.load(open(f, encoding="utf-8")).get("adventures", []):
                for n in a.get("nodes", []):
                    if n.get("type") == "boss" and not n.get("next"):
                        rows.append((a["id"], n.get("name", ""), bool(n.get("secret_boss"))))
    return rows


def problems():
    named = {}
    for pack, slug, name, bosses, *_ in PHASES:
        for b in bosses or []:
            named[b] = "%s:phase_%s" % (pack, slug)
    out = []
    for adv, name, secret in final_bosses():
        if not secret and name not in named:
            out.append("%s: final boss %r has no phase of its own (add it to PHASES)" % (adv, name))
    for pack, slug, name, bosses, rarity, text, abilities, look in PHASES:
        if not text.startswith("Second phase. "):
            out.append("%s: text must start with 'Second phase. '" % slug)
        if len(text) > 100:
            out.append("%s: text is %d characters (100 at most)" % (slug, len(text)))
    return out


def main():
    files = build()
    if "--check" in sys.argv:
        bad = problems()
        for path, text in files.items():
            if not os.path.exists(path) or open(path, encoding="utf-8").read() != text:
                bad.append("%s is out of date: run python tools/boss_phases.py" % os.path.relpath(path, ROOT))
        for b in bad:
            print(b)
        sys.exit(1 if bad else 0)
    for path, text in files.items():
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
    for b in problems():
        print("problem:", b)
    print("wrote %d phase powers in %d files" % (len(PHASES), len(files) - 1))


if __name__ == "__main__":
    main()
