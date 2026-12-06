"""Subtype items (items batch 2, second part): items that care about unit subtypes ("your Soldiers", "for each
Wraith"). Each one either fits only units of its subtype (field "subtypes") or pays off for the subtype, and is only
offered when the run's deck holds enough of that subtype (requires/synergy on the subtype id). Base subtypes live in
base; pack subtypes (content/packs/<pack>/subtypes.json) only inside their own pack, because a pack's subtypes are
gone while the pack is off. Draws on repeating triggers keep their once-a-round limit (Thomas, 2026-12-06)."""
from .kit import (U, C, UC, S, item, ab, dmg, heal, drain, buff, kw, stacks, op, draw, counter, cond, cmp, needs, syn)


def other(sub):
    """Conditions for "when you summon another <sub>" (ally_summoned also fires for the unit itself)."""
    return [cond("event_is_other"), cond("event_card_subtype", subtype=sub)]


def dead(sub):
    return cond("event_card_subtype", subtype=sub)


def count(sub, where="board"):
    return {"subtype_count": sub, "in": where} if where != "board" else {"subtype_count": sub}


def has(sub, n=1):
    return cmp(count(sub), ">=", n)


def base():
    P = "base"
    I = lambda *a, **k: item(P, *a, **k)
    return [
        I("drill_banner", "Drill Banner", "rare", U, "When summoned: Grant your other Soldiers +1|+0.",
          "a square iron drill banner on a pike", "subtype", subtypes=["soldier"], requires=needs("soldier", 4),
          abilities=[ab("on_summon", buff("other_allies", 1, 0, with_subtype="soldier"))]),
        I("roll_call", "Roll Call", "epic", UC, "When I attack: Summon the first Soldier costing 3 or less from your deck.",
          "a long muster roll of names nailed to a board", "subtype", requires=needs("soldier", 5), synergy=syn("soldier", 7),
          abilities=[ab("on_attack", op("recruit", max_cost=3, subtype="soldier"))]),
        I("grave_lantern", "Grave Lantern", "rare", U, "When another allied Wraith dies, grant me +1|+1.",
          "a cracked green lantern with a ghost flame", "subtype", subtypes=["wraith"], requires=needs("wraith", 4),
          abilities=[ab("ally_dies", buff("self", 1, 1), cond=dead("wraith"))]),
        I("bone_choir", "Bone Choir", "epic", U, "When summoned: Drain 1 from the enemy Nexus for each allied Wraith.",
          "a ring of small skulls singing in green mist", "subtype", requires=needs("wraith", 5), synergy=syn("wraith", 7),
          abilities=[ab("on_summon", drain("enemy_nexus", count("wraith")))]),
        I("pack_totem", "Pack Totem", "rare", U, "When you summon another Beast, grant it +1|+1.",
          "a carved wooden totem of three wolf heads", "subtype", subtypes=["beast"], requires=needs("beast", 4),
          abilities=[ab("ally_summoned", buff("event_unit", 1, 1), cond=other("beast"))]),
        I("alpha_collar", "Alpha Collar", "epic", UC, "When I attack: Grant your attacking Beasts Overwhelm and +1|+0 this round.",
          "a spiked leather collar with an iron wolf tag", "subtype", requires=needs("beast", 5), synergy=syn("beast", 7),
          abilities=[ab("on_attack", buff("attacking_allies", 1, 0, "round", with_subtype="beast"),
                        kw("attacking_allies", "overwhelm", "round", with_subtype="beast"))]),
        I("rime_mantle", "Rime Mantle", "rare", U, "When summoned: Frostbite a random enemy, twice if you have 3 or more Rimeborn.",
          "a frosted fur mantle with ice crystals", "subtype", subtypes=["rimeborn"], requires=needs("rimeborn", 4),
          abilities=[ab("on_summon", op("frostbite", target="random_enemy")),
                     ab("on_summon", op("frostbite", target="random_enemy"), cond=has("rimeborn", 3))]),
        I("gear_heart", "Gear Heart", "rare", U, "When summoned: Grant me +1|+1 for each other allied Construct.",
          "a brass clockwork heart with spinning gears", "subtype", subtypes=["construct"], requires=needs("construct", 4),
          abilities=[ab("on_summon", buff("self", {"sub": [count("construct"), 1]}, {"sub": [count("construct"), 1]}))]),
        I("assembly_line", "Assembly Line", "epic", UC, "Round Start: Grant your Constructs +0|+1 and Tough this round.",
          "a moving brass conveyor belt of small machines", "subtype", requires=needs("construct", 5),
          synergy=syn("construct", 7),
          abilities=[ab("round_start", buff("all_allies", 0, 1, "round", with_subtype="construct"),
                        kw("all_allies", "tough", "round", with_subtype="construct"))]),
        I("jolly_flag", "Jolly Flag", "rare", U, "When I strike the enemy Nexus: Grant your other Pirates +1|+0.",
          "a tattered black sea flag with a grinning skull", "subtype", subtypes=["pirate"], requires=needs("pirate", 4),
          abilities=[ab("on_nexus_strike", buff("other_allies", 1, 0, with_subtype="pirate"))]),
        I("blood_pact_knife", "Blood Pact Knife", "rare", U, "When summoned: Deal 1 to me and grant your Bloodsworn +1|+0.",
          "a curved knife with a red-wrapped grip", "subtype", subtypes=["bloodsworn"], requires=needs("bloodsworn", 4),
          abilities=[ab("on_summon", dmg("self", 1), buff("all_allies", 1, 0, with_subtype="bloodsworn"))]),
        I("tide_pearl", "Tide Pearl", "rare", U, "When summoned: Draw a Deepkin.",
          "a dark blue pearl glowing like deep water", "subtype", subtypes=["deepkin"], requires=needs("deepkin", 5),
          abilities=[ab("on_summon", draw(1, subtype="deepkin"), per_round=1)]),
        I("kindled_core", "Kindled Core", "rare", U, "When I die: Deal 1 to all enemies for each other allied Elemental.",
          "a cracked stone core with lava light inside", "subtype", subtypes=["elemental"], requires=needs("elemental", 4),
          abilities=[ab("on_death", dmg("all_enemies", count("elemental")))]),
        I("master_anvil", "Master Anvil", "epic", UC, "When you summon another Smith, grant your equipped allies +1|+1.",
          "a huge black anvil with a glowing hammer", "subtype", requires=needs("smith", 4), synergy=syn("smith", 6),
          abilities=[ab("ally_summoned", buff("all_equipped_allies", 1, 1), cond=other("smith"))]),
        I("heartwood_ring", "Heartwood Ring", "rare", U, "Round Start: Grant your Treants +0|+1.",
          "a ring of living wood sprouting leaves", "subtype", requires=needs("treant", 4),
          abilities=[ab("round_start", buff("all_allies", 0, 1, with_subtype="treant"))]),
        I("arcane_focus", "Arcane Focus", "rare", U, "When you cast a spell, grant your Mages +1|+0 this round.",
          "a floating crystal focus over an open hand", "subtype", subtypes=["mage"], requires=needs("mage", 4),
          abilities=[ab("spell_cast", buff("all_allies", 1, 0, "round", with_subtype="mage"))]),
        I("arena_crown", "Arena Crown", "epic", UC, "When I kill a unit, grant your Gladiators +1|+1.",
          "a laurel crown of bronze leaves stained with sand", "subtype", requires=needs("gladiator", 4),
          synergy=syn("gladiator", 6), abilities=[ab("on_kill", buff("all_allies", 1, 1, with_subtype="gladiator"))]),
        I("oath_shield", "Oath Shield", "rare", U, "When summoned: Grant your other Knights Barrier this round.",
          "a kite shield painted with a sworn oath", "subtype", subtypes=["knight"], requires=needs("knight", 4),
          abilities=[ab("on_summon", kw("other_allies", "barrier", "round", with_subtype="knight"))]),
        I("titans_belt", "Titan's Belt", "rare", U, "+2|+2. When summoned: Grant your other Giants +1|+1.",
          "a huge belt of stone plates and iron rings", "subtype", subtypes=["giant"], requires=needs("giant", 3),
          power=2, health=2, abilities=[ab("on_summon", buff("other_allies", 1, 1, with_subtype="giant"))]),
        I("star_atlas", "Star Atlas", "rare", U, "When summoned: Create a random Celestial in hand that costs 4 or less.",
          "a rolled star chart glowing with constellations", "subtype", subtypes=["celestial"],
          requires=needs("celestial", 4),
          abilities=[ab("on_summon", op("conjure", card_type="unit", subtype="celestial", max_cost=4), per_round=1)]),
        I("prayer_censer", "Prayer Censer", "rare", U, "When summoned: Heal your Acolytes 2 and grant them +0|+1.",
          "a swinging brass censer with white smoke", "subtype", subtypes=["acolyte"], requires=needs("acolyte", 4),
          abilities=[ab("on_summon", dict(heal("all_allies", 2), with_subtype="acolyte"), buff("all_allies", 0, 1, with_subtype="acolyte"))]),
        I("still_mind_beads", "Still-Mind Beads", "rare", U, "Round End: If I didn't attack this round, grant your Monks +1|+1.",
          "a loop of smooth grey prayer beads", "subtype", subtypes=["monk"], requires=needs("monk", 4),
          abilities=[ab("round_end", buff("all_allies", 1, 1, with_subtype="monk"),
                        cond=cond("not", condition=cond("counter_at_least", counter="attacks_round", value=1)))]),
        I("blueprint_case", "Blueprint Case", "rare", U, "When summoned: Draw a Construct if you have an Inventor.",
          "a leather tube spilling blue blueprints", "subtype", subtypes=["inventor"], requires=needs("construct", 3),
          abilities=[ab("on_summon", draw(1, subtype="construct"), cond=has("inventor", 1), per_round=1)]),
        I("thistle_crown", "Thistle Crown", "rare", U, "When you summon another Thistling, grant it +1|+0.",
          "a tiny crown of purple thistle flowers", "subtype", subtypes=["thistling"], requires=needs("thistling", 4),
          abilities=[ab("ally_summoned", buff("event_unit", 1, 0), cond=other("thistling"))]),
        I("trackers_snare", "Tracker's Snare", "rare", U, "When summoned: Deal 1 to the weakest enemy for each allied Hunter.",
          "a wire snare hidden in tall grass", "subtype", subtypes=["hunter"], requires=needs("hunter", 3),
          abilities=[ab("on_summon", dmg("weakest_enemy", count("hunter")))]),
        I("rat_kings_tail", "Rat King's Tail", "rare", U, "When I die: Summon the first Vermin costing 2 or less from your deck.",
          "a knot of rat tails tied with string", "subtype", subtypes=["vermin"], requires=needs("vermin", 4),
          abilities=[ab("on_death", op("recruit", max_cost=2, subtype="vermin"))]),
        I("hex_doll", "Hex Doll", "rare", U, "When summoned: Give the strongest enemy -1|-0 for each allied Witch.",
          "a stitched cloth doll with pins in it", "subtype", subtypes=["witch"], requires=needs("witch", 3),
          abilities=[ab("on_summon", buff("strongest_enemy", {"mul": [count("witch"), -1]}, 0))]),
    ]


def expansion1():
    P = "expansion1"
    I = lambda *a, **k: item(P, *a, **k)
    return [
        I("knights_pennant", "Knight's Pennant", "rare", U, "When I attack: Grant your other attacking Knights +1|+0.",
          "a long blue pennant on a lance tip", "subtype", subtypes=["knight"], requires=needs("knight", 4),
          abilities=[ab("on_attack", buff("attacking_allies", 1, 0, "round", with_subtype="knight"))]),
        I("crowd_roar", "Crowd's Roar", "rare", U, "When I strike the enemy Nexus: Grant your Gladiators +0|+1.",
          "a cheering arena crowd behind a sand pit", "subtype", subtypes=["gladiator"], requires=needs("gladiator", 4),
          abilities=[ab("on_nexus_strike", buff("all_allies", 0, 1, with_subtype="gladiator"))]),
        I("old_growth_sap", "Old-Growth Sap", "epic", UC, "Round End: Grant your Treants +1|+1.",
          "a jar of golden tree sap with leaves inside", "subtype", requires=needs("treant", 4), synergy=syn("treant", 6),
          abilities=[ab("round_end", buff("all_allies", 1, 1, with_subtype="treant"))]),
        I("coven_bell", "Coven Bell", "rare", U, "When summoned: Deal 1 to the weakest enemy for each allied Witch. With 2 or more, it's also Vulnerable.",
          "a small black bell with a crooked handle", "subtype", subtypes=["witch"], requires=needs("witch", 4),
          abilities=[ab("on_summon", kw("weakest_enemy", "vulnerable"), cond=has("witch", 2)),
                     ab("on_summon", dmg("weakest_enemy", count("witch")))],
          ),
        I("tinkers_spare", "Tinker's Spare", "rare", U, "When I die: Summon the first Construct costing 2 or less from your deck.",
          "a spare brass arm with loose springs", "subtype", subtypes=["construct"], requires=needs("construct", 4),
          abilities=[ab("on_death", op("recruit", max_cost=2, subtype="construct"))]),
        I("spell_tome", "Spell Tome", "rare", U, "When summoned: Draw 1 if you have 2 or more Mages.",
          "a heavy spell tome with a glowing clasp", "subtype", subtypes=["mage"], requires=needs("mage", 4),
          abilities=[ab("on_summon", draw(1), cond=has("mage", 2), per_round=1)]),
        I("boarding_hook", "Boarding Hook", "rare", U, "When I attack: Deal 1 to the enemy Nexus for each allied Pirate.",
          "an iron boarding hook on a frayed rope", "subtype", subtypes=["pirate"], requires=needs("pirate", 4),
          abilities=[ab("on_attack", dmg("enemy_nexus", count("pirate")))]),
        I("shield_wall", "Shield Wall", "epic", UC, "When I block: Grant your Soldiers Tough this round.",
          "a line of overlapping square shields", "subtype", requires=needs("soldier", 4), synergy=syn("soldier", 6),
          abilities=[ab("on_block", kw("all_allies", "tough", "round", with_subtype="soldier"))]),
        I("frost_horn", "Frost Horn", "rare", U, "When I attack: Frostbite the strongest enemy if you have 2 or more Rimeborn.",
          "a curled white horn dripping with frost", "subtype", subtypes=["rimeborn"], requires=needs("rimeborn", 3),
          abilities=[ab("on_attack", op("frostbite", target="strongest_enemy"), cond=has("rimeborn", 2))]),
        I("halo_shard", "Halo Shard", "rare", U, "When summoned: Heal your Nexus 1 for each allied Celestial.",
          "a broken golden halo glowing softly", "subtype", subtypes=["celestial"], requires=needs("celestial", 3),
          abilities=[ab("on_summon", heal("own_nexus", count("celestial")))]),
        I("twin_scabbard", "Twin Scabbard", "rare", U, "When summoned: Grant your other Blades Quick Attack.",
          "a crossed pair of black scabbards", "subtype", subtypes=["blade"], requires=needs("blade", 3),
          abilities=[ab("on_summon", kw("other_allies", "quick_attack", with_subtype="blade"))]),
        I("mourning_shroud", "Mourning Shroud", "rare", U, "When another allied Wraith dies, drain 1 from the enemy Nexus.",
          "a grey burial shroud that floats on its own", "subtype", subtypes=["wraith"], requires=needs("wraith", 4),
          abilities=[ab("ally_dies", drain("enemy_nexus", 1), cond=dead("wraith"))]),
    ]


def astra():
    out = {}
    T, L, R = "astra_torment", "astra_elight", "astra_rev"
    It = lambda *a, **k: item(T, *a, **k)
    Il = lambda *a, **k: item(L, *a, **k)
    Ir = lambda *a, **k: item(R, *a, **k)
    out["content/packs/" + T] = [
        It("cruel_ledger", "Cruel Ledger", "rare", U, "When summoned: Deal 1 to the enemy Nexus for each allied Tormentor.",
           "a black ledger of names written in red ink", "subtype", subtypes=["tormentor"],
           requires=needs("tormentor", 4), abilities=[ab("on_summon", dmg("enemy_nexus", count("tormentor")))]),
        It("whip_of_thorns", "Whip of Thorns", "epic", UC, "When I attack: Grant your attacking Tormentors +1|+0 this round.",
           "a long black whip wrapped in thorns", "subtype", requires=needs("tormentor", 5), synergy=syn("tormentor", 7),
           abilities=[ab("on_attack", buff("attacking_allies", 1, 0, "round", with_subtype="tormentor"))]),
        It("hag_cauldron", "Hag's Cauldron", "rare", U, "Round Start: Give a random enemy Vulnerable if you have a Witch.",
           "a bubbling iron cauldron with green smoke", "subtype", subtypes=["witch"], requires=needs("witch", 3),
           abilities=[ab("round_start", kw("random_enemy", "vulnerable", "round"), cond=has("witch", 1))]),
    ]
    out["content/packs/" + L] = [
        Il("templar_oath", "Templar Oath", "rare", U, "When summoned: Grant your other Templars +0|+1.",
           "a sworn oath scroll sealed with a sun", "subtype", subtypes=["templar"], requires=needs("templar", 4),
           abilities=[ab("on_summon", buff("other_allies", 0, 1, with_subtype="templar"))]),
        Il("sunlit_reliquary", "Sunlit Reliquary", "epic", UC, "When you summon another Templar, grant it Barrier this round.",
           "a golden reliquary shining with morning light", "subtype", requires=needs("templar", 5),
           synergy=syn("templar", 7),
           abilities=[ab("ally_summoned", kw("event_unit", "barrier", "round"), cond=other("templar"))]),
        Il("pilgrim_staff", "Pilgrim Staff", "rare", U, "When summoned: Heal your Nexus 1 for each allied Pilgrim.",
           "a plain wooden walking staff with a bell", "subtype", subtypes=["pilgrim"], requires=needs("pilgrim", 3),
           abilities=[ab("on_summon", heal("own_nexus", count("pilgrim")))]),
    ]
    out["content/packs/" + R] = [
        Ir("heralds_trumpet", "Herald's Trumpet", "rare", U, "When summoned: Grant your other Heralds +1|+0.",
           "a long bone trumpet blowing pale light", "subtype", subtypes=["herald"], requires=needs("herald", 4),
           abilities=[ab("on_summon", buff("other_allies", 1, 0, with_subtype="herald"))]),
        Ir("final_scroll", "Final Scroll", "epic", UC, "Round End: Deal 1 to the enemy Nexus for each allied Herald.",
           "an unrolled scroll burning at both ends", "subtype", requires=needs("herald", 5), synergy=syn("herald", 7),
           abilities=[ab("round_end", dmg("enemy_nexus", count("herald")))]),
        Ir("void_egg", "Void Egg", "rare", U, "When I die: Summon the first Voidborn costing 3 or less from your deck.",
           "a cracked black egg leaking starlight", "subtype", subtypes=["voidborn"], requires=needs("voidborn", 4),
           abilities=[ab("on_death", op("recruit", max_cost=3, subtype="voidborn"))]),
    ]
    return out


def beyond():
    P = "beyond"
    I = lambda *a, **k: item(P, *a, **k)
    return [
        # The Starfall
        I("mothership_link", "Mothership Link", "rare", U, "When summoned: Grant your other Aliens +1|+1.",
          "a glowing alien comm disc linked to the sky", "subtype", subtypes=["alien"], requires=needs("alien", 4),
          abilities=[ab("on_summon", buff("other_allies", 1, 1, with_subtype="alien"))]),
        I("probe_array", "Probe Array", "rare", U, "When summoned: Draw an Alien.",
          "a cluster of small hovering alien probes", "subtype", subtypes=["alien"], requires=needs("alien", 5),
          abilities=[ab("on_summon", draw(1, subtype="alien"), per_round=1)]),
        I("hive_relay", "Hive Relay", "rare", U, "When another allied Drone dies, grant me +1|+1.",
          "a humming hive relay tower of black chitin", "subtype", subtypes=["drone"], requires=needs("drone", 4),
          abilities=[ab("ally_dies", buff("self", 1, 1), cond=dead("drone"))]),
        I("swarm_protocol", "Swarm Protocol", "epic", UC, "Round Start: Summon the first Drone costing 2 or less from your deck.",
          "a holographic swarm pattern of tiny drones", "subtype", requires=needs("drone", 4), synergy=syn("drone", 6),
          abilities=[ab("round_start", op("recruit", max_cost=2, subtype="drone"))]),
        # The Moonward Isles
        I("ancestral_katana", "Ancestral Katana", "rare", U, "When I attack: Grant me +1|+0 this round for each other allied Samurai.",
          "an old katana with a worn silk grip", "subtype", subtypes=["samurai"], requires=needs("samurai", 4),
          abilities=[ab("on_attack", buff("self", {"sub": [count("samurai"), 1]}, 0, "round"))]),
        I("dojo_seal", "Dojo Seal", "epic", UC, "When summoned: Grant your Samurai Challenger.",
          "a red wax dojo seal pressed on rice paper", "subtype", requires=needs("samurai", 4), synergy=syn("samurai", 6),
          abilities=[ab("on_summon", kw("all_allies", "challenger", with_subtype="samurai"))]),
        I("spirit_lantern", "Spirit Lantern", "rare", U, "When you summon another Yokai, grant it Elusive this round.",
          "a paper lantern with a fox face glowing blue", "subtype", subtypes=["yokai"], requires=needs("yokai", 4),
          abilities=[ab("ally_summoned", kw("event_unit", "elusive", "round"), cond=other("yokai"))]),
        I("shrine_offering", "Shrine Offering", "rare", U, "When I die: Grant your Yokai +1|+1.",
          "a small shrine offering of rice and incense", "subtype", subtypes=["yokai"], requires=needs("yokai", 4),
          abilities=[ab("on_death", buff("all_allies", 1, 1, with_subtype="yokai"))]),
        # Hikari Academy
        I("club_badge", "Club Badge", "rare", U, "When summoned: Grant your other Students +0|+1.",
          "a shiny enamel club badge with a star", "subtype", subtypes=["student"], requires=needs("student", 4),
          abilities=[ab("on_summon", buff("other_allies", 0, 1, with_subtype="student"))]),
        I("study_group", "Study Group", "epic", UC, "When you summon another Student, draw 1.",
          "a table of open notebooks and pencils", "subtype", requires=needs("student", 5), synergy=syn("student", 7),
          abilities=[ab("ally_summoned", draw(1), cond=other("student"), per_round=1)]),
        I("frame_upgrade", "Frame Upgrade", "rare", U, "+1|+2. When I attack: Grant me Overwhelm this round.",
          "a bolted armour plate for a giant robot", "subtype", subtypes=["mecha"], requires=needs("mecha", 3),
          power=1, health=2, abilities=[ab("on_attack", kw("self", "overwhelm", "round"))]),
        I("hangar_key", "Hangar Key", "rare", U, "When summoned: Create a random Mecha in hand that costs 5 or less.",
          "a big keycard with a robot hangar logo", "subtype", subtypes=["student"], requires=needs("mecha", 3),
          abilities=[ab("on_summon", op("conjure", card_type="unit", subtype="mecha", max_cost=5), per_round=1)]),
        # The Ashfall Frontier
        I("wanted_gang", "Gang Bandana", "rare", U, "When I strike the enemy Nexus: Grant your other Outlaws +1|+0.",
          "a dusty red bandana knotted at the corner", "subtype", subtypes=["outlaw"], requires=needs("outlaw", 4),
          abilities=[ab("on_nexus_strike", buff("other_allies", 1, 0, with_subtype="outlaw"))]),
        I("loaded_dice", "Loaded Dice", "epic", UC, "When I attack: Deal 1 to the enemy Nexus for each allied Outlaw.",
          "a pair of bone dice on a card table", "subtype", requires=needs("outlaw", 5), synergy=syn("outlaw", 7),
          abilities=[ab("on_attack", dmg("enemy_nexus", count("outlaw")))]),
        I("tin_star", "Tin Star", "rare", U, "When summoned: Stun the strongest enemy if you have 2 or more Lawmen.",
          "a dented tin star badge on a leather vest", "subtype", subtypes=["lawman"], requires=needs("lawman", 3),
          abilities=[ab("on_summon", op("stun", target="strongest_enemy"), cond=has("lawman", 2))]),
        I("posse_whistle", "Posse Whistle", "rare", U, "When I block: Grant your Lawmen +1|+0 this round.",
          "a brass whistle on a leather cord", "subtype", subtypes=["lawman"], requires=needs("lawman", 3),
          abilities=[ab("on_block", buff("all_allies", 1, 0, "round", with_subtype="lawman"))]),
        # The Gaslit Veil
        I("seance_candle", "Seance Candle", "rare", U, "When another allied Phantom dies, drain 1 from the enemy Nexus.",
          "a black candle with a ghostly blue flame", "subtype", subtypes=["phantom"], requires=needs("phantom", 4),
          abilities=[ab("ally_dies", drain("enemy_nexus", 1), cond=dead("phantom"))]),
        I("haunted_mirror", "Haunted Mirror", "epic", UC, "Round Start: Grant your Phantoms Elusive this round.",
          "a cracked oval mirror with a face inside", "subtype", requires=needs("phantom", 4), synergy=syn("phantom", 6),
          abilities=[ab("round_start", kw("all_allies", "elusive", "round", with_subtype="phantom"))]),
        # The Gilded Necropolis
        I("golden_wraps", "Golden Wraps", "rare", U, "When I die: Grant your Mummies +1|+1.",
          "a roll of gold-threaded burial wraps", "subtype", subtypes=["mummy"], requires=needs("mummy", 4),
          abilities=[ab("on_death", buff("all_allies", 1, 1, with_subtype="mummy"))]),
        I("tomb_procession", "Tomb Procession", "epic", UC, "When you summon another Mummy, grant it +1|+0.",
          "a line of torches leading into a tomb", "subtype", requires=needs("mummy", 5), synergy=syn("mummy", 7),
          abilities=[ab("ally_summoned", buff("event_unit", 1, 0), cond=other("mummy"))]),
        I("guardian_glyph", "Guardian Glyph", "rare", U, "When summoned: Grant your other Sentinels Tough.",
          "a carved stone glyph of an open eye", "subtype", subtypes=["sentinel"], requires=needs("sentinel", 4),
          abilities=[ab("on_summon", kw("other_allies", "tough", with_subtype="sentinel"))]),
        I("sphinx_stone", "Sphinx Stone", "rare", U, "+0|+3. When I block: Frostbite the attacker.",
          "a small stone sphinx with glowing eyes", "subtype", subtypes=["sentinel"], requires=needs("sentinel", 3),
          health=3, abilities=[ab("on_block", op("frostbite", target="event_unit"))]),
        I("landing_party", "Landing Party", "epic", UC, "Round Start: If you have 3 or more Aliens, grant them +1|+0.",
          "alien figures stepping out of a glowing hatch", "subtype", requires=needs("alien", 5), synergy=syn("alien", 7),
          abilities=[ab("round_start", buff("all_allies", 1, 0, with_subtype="alien"), cond=has("alien", 3))]),
        I("ink_brush_seal", "Ink Brush Seal", "rare", U, "When you cast a spell, grant your Yokai +0|+1.",
          "an ink brush and a red stone seal", "subtype", subtypes=["yokai"], requires=needs("yokai", 4),
          abilities=[ab("spell_cast", buff("all_allies", 0, 1, with_subtype="yokai"))]),
        I("pilot_suit", "Pilot Suit", "epic", UC, "When summoned: Grant your Mechas +2|+0 and Overwhelm.",
          "a sleek pilot suit with glowing seams", "subtype", requires=needs("mecha", 3), synergy=syn("mecha", 5),
          abilities=[ab("on_summon", buff("all_allies", 2, 0, with_subtype="mecha"),
                        kw("all_allies", "overwhelm", with_subtype="mecha"))]),
        I("colossus_core", "Colossus Core", "epic", UC, "Round Start: Grant your Sentinels +0|+2.",
          "a glowing stone core inside a giant statue", "subtype", requires=needs("sentinel", 4), synergy=syn("sentinel", 6),
          abilities=[ab("round_start", buff("all_allies", 0, 2, with_subtype="sentinel"))]),
    ]


def items():
    out = {"content/base": base(), "content/packs/expansion1": expansion1(), "content/packs/beyond": beyond()}
    out.update(astra())
    return out
