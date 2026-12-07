"""Neon Verge (Worlds Beyond, 2026-12-07): a rain-soaked megacity of chrome towers, street crews, runaway AIs and
megacorps. Ten original champions; tools/worlds2/build.py explains how a set module is read.

  Juno Kessler (Backdoor / Hacked: enemies that can't block)      Brakka Holt (Overclock: hit harder, burn yourself)
  Nyx-7 (Sync: bodies that copy the strongest of the network)     Ines Tamura (Install: random Cyberware on hand units)
  Halden Crane (Patch / Launch: products that upgrade each round)  Ozzie Pell (Uplink: drones that grow with the swarm)
  Kaz Moreno (Getaway: hit the Nexus, back to hand, replay cheaper) Lumen Rae (Hype: every card played charges the crowd)
  Warden-77 (Sentry: shoots every unit the opponent plays)         Sev Arkady (Payload / Virus: a spreading code rot)
"""
from worlds2.build import WorldSet, k, ab
from star_rewrite import (A, GS, RS, RE, S, Champ, dmg, heal, buff, temp, kw, tkw, draw, gem, ctr, summon, create, stun,
                          op, C, N, cmp, at_least, card_type, card_sub, has_kw)
from kits.fx import R, M3, M6

SET = WorldSet(
    "neon", "Neon Verge", 290, "paint",
    "cyberpunk megacity theme of an invented future city, rain-slick streets, towering chrome arcologies, glowing neon signs in "
    "magenta and cyan, holographic adverts, cables and steam",
    "cyberpunk high-tech theme, chrome, glowing circuitry and magenta and cyan neon light", "spiral")
W = SET
ENEMY_UP = cmp(N("enemies"), ">=", 1)
ALLY_UP = cmp(N("allies"), ">=", 1)
UNIT = card_type("unit")
SPELL = card_type("spell")


def subs_get(sub, keyword):
    return A("ally_summoned", kw("event_unit", keyword, with_subtype=sub))


def perm(t, p, h, **f):
    return buff(t, p, h, **f)


# ============================================================================================ keywords
HACKED = W.keyword("hacked", "Hacked", "I can't block this round.", [], harmful=True, glyph="a padlock split by a glitching red crack")
BACKDOOR = None  # set below (needs hack())


def hack(t, n=1):
    return [tkw(t, "cant_block"), tkw(t, HACKED), ctr("hacks", n)]


BACKDOOR = W.keyword("backdoor", "Backdoor", "When I attack, Hack the strongest enemy (it can't block this round).",
                     [ab("on_attack", hack("strongest_enemy"), cond=ENEMY_UP)], glyph="a small door swinging open in a wall of circuit lines")
OVERCLOCK = W.keyword("overclock", "Overclock", "When I attack, I get +2|+0 this round and take 1 damage.",
                      [ab("on_attack", [temp("self", 2, 0), dmg("self", 1), ctr("overclocks")])], glyph="a gauge needle pinned past the red zone, throwing sparks")
SYNC = W.keyword("sync", "Sync", "Round Start: I copy the Power, Health and keywords of your strongest other Sync ally "
                 "when they're higher than mine.",
                 [ab("round_start", [op("mirror_strongest", target="self", with_keyword=k("sync")), ctr("syncs")])], glyph="two linked rings sharing one matching waveform")


def sync_all(t="all_allies", only_sync=True):
    e = op("mirror_strongest", target=t)
    if only_sync:
        e["with_keyword"] = SYNC
    return [e, ctr("syncs")]


CHROME_ARM = W.item("chrome_arm", "Chrome Arm", "common", ["unit"], "+2|+0.",
                    "a gleaming chrome cybernetic arm with exposed pistons and blue status lights, on a surgical tray",
                    "empower", power=2)
DERMAL = W.item("dermal_plating", "Dermal Plating", "common", ["unit"], "+0|+2 and Tough.",
                "overlapping plates of matte grey dermal armour with glowing seams, laid out like a jacket", "bulwark",
                health=2, keywords=["tough"])
REFLEX = W.item("reflex_wiring", "Reflex Wiring", "common", ["unit"], "+1|+0 and Quick Attack.",
                "a bundle of glowing cyan nerve wiring coiled around a spinal implant", "assault", power=1,
                keywords=["quick_attack"])
OPTICS = W.item("optic_suite", "Optic Suite", "common", ["unit"], "+1|+1 and Challenger.",
                "a pair of red-lensed cybernetic eyes in a padded case, targeting reticles glowing", "removal", power=1,
                health=1, keywords=["challenger"])
WARE = [CHROME_ARM, DERMAL, REFLEX, OPTICS]


def install(where="costliest_hand_unit"):
    return [op("choose_random", options=[[op("give_item", cards=where, item=i)] for i in WARE]), ctr("installs")]


INSTALL = W.keyword("install", "Install", "When summoned: Install (the costliest unit in your hand gets a random piece of "
                    "Cyberware: Chrome Arm, Dermal Plating, Reflex Wiring or Optic Suite).",
                    [ab("on_summon", install())], glyph="a microchip sliding down into a glowing socket")
PATCH = W.keyword("patch", "Patch", "Round Start: I upgrade to my next model.", [], glyph="a wrench crossed over an upward arrow")
LAUNCH = W.keyword("launch", "Launch", "When summoned: Summon a Courier Bot Mk I.",
                   [ab("on_summon", [summon(k("courier_bot_1"))])], glyph="an open shipping box with a little rocket rising out of it")
UPLINK = W.keyword("uplink", "Uplink", "Round Start: I get +1|+0 this round for each other Drone ally.",
                   [ab("round_start", [temp("self", {"sub": [{"subtype_count": "drone"}, 1]}, 0)])], glyph="a satellite dish beaming three waves upward")
GETAWAY = W.keyword("getaway", "Getaway", "When I strike the enemy Nexus, I go back to your hand and cost 1 less.",
                    [ab("on_nexus_strike", [op("recall", target="self"), op("reduce_cost", cards="newest_hand_card", amount=1),
                                            ctr("getaways")])], glyph="a speeding car wheel with long motion streaks")
HYPE = W.keyword("hype", "Hype", "Stacking. When you play a card, I gain 1 Hype. At 4 Hype I spend them all: your allies "
                 "get +1|+1.",
                 [ab("card_played", [op("add_stacks", target="self", keyword=k("hype"), amount=1),
                                     op("spend_stacks", target="self", keyword=k("hype"),
                                        effects=[perm("all_allies", 1, 1), ctr("shows")],
                                        conditions=[cmp({"stacks": k("hype")}, ">=", 4)])])], stacking=True, glyph="a megaphone bursting with little stars")


def hype(t, n):
    return op("add_stacks", target=t, keyword=HYPE, amount=n)


def hype_allies(n):
    return op("add_stacks", target="all_allies", keyword=HYPE, amount=n, with_keyword=HYPE)


SENTRY = W.keyword("sentry", "Sentry", "When your opponent plays a unit, I deal 1 to it.",
                   [ab("enemy_plays", [dmg("event_unit", 1), ctr("shots")], cond=UNIT)], glyph="a round turret eye inside a crosshair")
VIRUS = W.keyword("virus", "Virus", "Round End: I get -1|-0 for good, then my weakest other ally catches Virus.",
                  [ab("round_end", [perm("self", -1, 0), kw("weakest_other_ally", k("virus")),
                                    op("add_counter", counter="infections", amount=1, side="enemy")])], harmful=True, glyph="a spiky round virus particle")


def infect(t, n=1):
    return [kw(t, VIRUS), ctr("infections", n)]


PAYLOAD = W.keyword("payload", "Payload", "When summoned: Give the strongest enemy Virus (Round End: it gets -1|-0 for good "
                    "and spreads to its weakest other ally).", [ab("on_summon", infect("strongest_enemy"), cond=ENEMY_UP)], glyph="a falling capsule marked with a hazard trefoil")


# ============================================================================================ helpers
def forms(key, name, cost, stats, kws, texts, abilities, levels, counter, subs):
    """Three champion forms. stats/kws/texts/abilities/looks: one per form; levels: (n1, n2)."""
    out = []
    names = name
    for i in range(3):
        fid = key if i == 0 else "%s_%d" % (key, i + 1)
        c = W.unit(fid, names[i], cost, stats[i][0], stats[i][1], kws[i], texts[i], abilities[i], "epic", subs,
                   LOOKS[fid], token=i > 0, champion=True)
        if i < 2:
            c["level_up"] = {"counter": counter, "at_least": levels[i], "into": k("%s_%d" % (key, i + 2))}
        out.append(c)
    return out


LOOKS = {}


# ============================================================================================ 1. Juno Kessler
LOOKS.update({
    "juno": "crouched on a rain-soaked rooftop ledge above a neon street, a glowing cyberdeck open on her knees, pale code "
            "reflected in her goggles, the lights of the building opposite flickering out",
    "juno_2": "sitting cross-legged inside a cathedral of floating holographic code windows, cables running from her wrists "
              "into the dark, a dozen security doors opening behind her at once",
    "juno_3": "standing in the middle of a dead-silent avenue where every neon sign has turned to her own grinning ghost "
              "glyph, drones dropping from the sky around her, her eyes lit with streaming code",
})
W.unit("script_kiddie", "Script Kiddie", 1, 1, 2, [], "When summoned: Hack the weakest enemy.",
       [ab("on_summon", hack("weakest_enemy"), cond=ENEMY_UP)], "common", ["netrunner"],
       "a teenage hacker in an oversized hoodie and cracked smart-glasses typing on a battered wrist keyboard in an alley")
W.unit("ghost_proxy", "Ghost Proxy", 2, 2, 3, [BACKDOOR], "", [], "common", ["netrunner"],
       "a translucent holographic decoy of a hacker flickering in a server corridor, the real one a shadow behind it")
W.spell("zero_day", "Zero-Day", 1, "burst", "Hack an enemy. Draw 1.", hack("chosen") + [draw(1)], "common",
        "a cracked padlock icon of glowing red code shattering over a corporate firewall", target="enemy_unit")
W.unit("ice_breaker", "ICE Breaker", 3, 3, 4, [BACKDOOR], "When summoned: Hack the strongest enemy.",
       [ab("on_summon", hack("strongest_enemy"), cond=ENEMY_UP)], "rare", ["netrunner"],
       "a heavyset netrunner with a glowing icepick program in each hand smashing through walls of blue crystal code")
W.landmark("relay_tower", "Pirate Relay Tower", 2, "Round Start: Hack the strongest enemy.",
           [ab("round_start", hack("strongest_enemy"), cond=ENEMY_UP)], "rare",
           "a rusted rooftop antenna tower hung with stolen dishes and blinking pirate lights over the rainy city")
W.unit("chrome_phantom", "Chrome Phantom", 5, 5, 5, [BACKDOOR, "elusive"], "When summoned: Hack all enemies.",
       [ab("on_summon", hack("all_enemies", N("enemies")), cond=ENEMY_UP)], "epic", ["netrunner"],
       "a legendary faceless netrunner in a long chrome-threaded coat, half dissolved into falling green and magenta code")
W.spell("system_crash", "System Crash", 4, "slow", "Hack all enemies. Draw 1.", hack("all_enemies", N("enemies")) + [draw(1)],
        "epic", "every screen in a vast control room flashing the same grinning ghost glyph as the lights die",
        champion_spell_of=k("juno"))
juno = forms("juno", ["Juno Kessler", "Juno, Root Access", "Juno, Ghost in Every Machine"], 3, [(3, 4), (5, 5), (6, 6)],
             [[BACKDOOR, "elusive"]] * 3,
             ["When summoned: Hack the strongest enemy. Level up: you've Hacked 4 times.",
              "Round Start: Hack the strongest enemy. Level up: you've Hacked 10 times.",
              "Round Start: Hack every enemy with 4 or less Power."],
             [[ab("on_summon", hack("strongest_enemy"), cond=ENEMY_UP)],
              [ab("round_start", hack("strongest_enemy"), cond=ENEMY_UP)],
              [ab("round_start", [tkw("all_enemies", "cant_block", max_power=4), tkw("all_enemies", HACKED, max_power=4),
                                  ctr("hacks")], cond=ENEMY_UP)]],
             (4, 10), "hacks", ["netrunner"])
W.champion(
    key="juno", name="Juno Kessler", title="the Ghostwire", homeland="The Undergrid",
    desc="Juno learned to code on a stolen deck in the flooded tunnels under the city. Now no door, camera or turret in "
         "Neon Verge is really locked to her: she just hasn't decided to open it yet.",
    look="a wiry young netrunner woman with a shaved undercut dyed electric blue, brown skin, silver data ports along her "
         "temple, cracked augmented-reality goggles, a patched rain jacket over a glowing cable harness",
    forms=juno, spell=k("system_crash"), profile=("tempo", ["evasion", "removal"], "intermediate"),
    synergies=["lockdown", "evasion"], subtypes=["netrunner"],
    deck={k("juno"): 2, k("system_crash"): 2, k("script_kiddie"): 3, k("ghost_proxy"): 3, k("zero_day"): 3,
          k("ice_breaker"): 3, k("relay_tower"): 2, k("chrome_phantom"): 2},
    ladder=[k("script_kiddie"), k("zero_day"), k("ghost_proxy"), k("ice_breaker")], level5=k("chrome_phantom"),
    relic=("ghost_sim", "Ghost SIM Card"),
    relic_look="a cracked translucent SIM chip glowing with a tiny grinning ghost glyph, trailing a frayed cable",
    stars=Champ(k("champ_juno"), ("Ghost Deck", 2, 0, ["quick_attack"]), sub="netrunner", stars={
        1: S("Open Port", "Game Start: Count 1 toward my level-up. Round Start: Hack the weakest enemy.",
             GS(ctr("hacks", 1)), RS(*hack("weakest_enemy"), cond=ENEMY_UP)),
        2: S("Burner Deck", "Game Start: Gain 1 mana gem and create a Zero-Day in hand.", GS(gem(), create(k("zero_day")))),
        3: S("Open Port III", "Game Start: Count 2 toward my level-up. Round Start: Hack the weakest and the strongest enemy.",
             GS(ctr("hacks", 2)), RS(*(hack("weakest_enemy") + hack("strongest_enemy")), cond=ENEMY_UP)),
        4: S("Exploit Chain", "When an ally with Backdoor attacks, Hack the weakest enemy too.",
             A("ally_attacks", *hack("weakest_enemy"), cond=[has_kw(BACKDOOR), ENEMY_UP])),
        5: S("Crew of Ghosts", "Your Netrunner allies have Backdoor.", subs_get("netrunner", BACKDOOR)),
        6: S("Total Blackout", "Round Start: If you've Hacked 10 or more times, Hack all enemies.",
             RS(*hack("all_enemies", N("enemies")), cond=[at_least("hacks", 10), ENEMY_UP])),
    }),
    kit=dict(
        relic=R("Round Start: Hack the strongest enemy and grant your strongest ally +1|+0 this round.",
                ab("round_start", hack("strongest_enemy") + [temp("strongest_ally", 1, 0)], cond=ENEMY_UP)),
        mark3_meta=("Mark of the Ghostwire", "No lock she can't walk through."),
        mark3=M3("When you summon a Netrunner, Hack the weakest enemy.",
                 ab("ally_summoned", hack("weakest_enemy"), cond=[card_sub("netrunner"), ENEMY_UP])),
        mark6=M6("Mark of the Dead Grid", "The whole city goes dark, one district at a time.",
                 "When an ally strikes the enemy Nexus, Hack the strongest enemy and draw 1 (once a round).",
                 ab("ally_strikes_nexus", hack("strongest_enemy"), cond=ENEMY_UP),
                 ab("ally_strikes_nexus", [draw(1)], per_round=1))),
    item=dict(key="spliced_deck", name="Spliced Deck", rarity="rare", text="When summoned: Hack the weakest enemy.",
              look="a homemade cyberdeck held together with tape and glowing solder", arch="lockdown",
              abilities=[ab("on_summon", hack("weakest_enemy"), cond=ENEMY_UP)]),
    star_motif="a cracked padlock of glowing cyan code with a tiny grinning ghost glyph",
    stories=[("Open Doors", "Juno has to slip a crew through every locked door in {adventure}.",
              "The doors open one by one, and nobody ever finds out who opened them."),
             ("Backdoor", "In {adventure} Juno's runners must strike while the guards stand frozen.",
              "The guards wake up an hour later with no memory and empty vaults."),
             ("The Ghost Glyph", "Somebody in {adventure} is signing their hacks with Juno's ghost.",
              "She finds the copycat, a kid with a cracked deck, and gives them a better one."),
             ("Ghost in Every Machine", "Juno jacks into the heart of {adventure} and takes the whole grid at once.",
              "For one night every light in the city spells her name, and then she lets them go.")],
)


def support(key):
    W.support.at(W.region, support_of=k("champ_" + key), motif=W.motif)
    return W.support


B = support("juno")
B.unit("packet_sniffer", "Packet Sniffer", 2, 2, 3, [], "When summoned: Hack the strongest enemy.",
       [ab("on_summon", hack("strongest_enemy"), cond=ENEMY_UP)], "common", ["netrunner"],
       "a hacker in a rain poncho holding a glowing antenna wand toward a passing armoured van")
B.spell("firewall_breach", "Firewall Breach", 2, "fast", "Hack every enemy with 3 or less Power.",
        [tkw("all_enemies", "cant_block", max_power=3), tkw("all_enemies", HACKED, max_power=3), ctr("hacks")], "rare",
        "a burning hole punched through a glowing hexagonal firewall, data spilling out like sparks")
B.unit("netrunner_den_boss", "Den Mother of the Undergrid", 4, 4, 4, [BACKDOOR],
       "When an ally with Backdoor attacks, grant it +1|+0 this round.",
       [ab("ally_attacks", [temp("event_unit", 1, 0)], cond=has_kw(BACKDOOR))], "rare", ["netrunner"],
       "an older netrunner woman with silver braids enthroned among humming server racks in a flooded tunnel")
B.spell("daemon_swarm", "Daemon Swarm", 3, "slow", "Summon two Script Kiddies.", [summon(k("script_kiddie"), 2)], "common",
        "a pack of small glowing daemon programs shaped like foxes racing along a data cable")

# ============================================================================================ 2. Brakka Holt
LOOKS.update({
    "brakka": "in a chain-link fight pit under flickering neon, cracking her chrome knuckles while steam vents from the pistons "
              "in her shoulders, a cheering crowd behind the fence",
    "brakka_2": "charging through a wall of sparks with her arms glowing red hot, warning lights flashing on her chrome chest "
                "plate, coolant spraying",
    "brakka_3": "standing in a crater of melted asphalt with her whole chrome body glowing white hot, a shockwave of heat "
                "rippling out across the wet street",
})
W.unit("pit_fighter", "Pit Fighter", 1, 2, 2, [OVERCLOCK], "", [], "common", ["cyborg"],
       "a scrappy cyborg brawler with one chrome arm taping his knuckles beside a chain-link fence")
W.unit("chrome_bruiser", "Chrome Bruiser", 2, 2, 4, [OVERCLOCK, "tough"], "", [], "common", ["cyborg"],
       "a huge bald bouncer with chrome-plated forearms and a dented visor standing under a club sign")
W.spell("coolant_shot", "Coolant Shot", 1, "burst", "Heal an ally 3 and grant it +1|+1.",
        [heal("chosen", 3), perm("chosen", 1, 1)], "common",
        "a hissing auto-injector of glowing blue coolant pressed into a steaming chrome shoulder port", target="ally_unit")
W.unit("pain_dampener", "Pain Dampener", 3, 3, 4, [OVERCLOCK, "regeneration"], "", [], "rare", ["cyborg"],
       "a calm cyborg monk with a glowing nerve-damper crown and chrome spine, cuts on her arms sealing as she watches")
W.landmark("arena_hydraulics", "Arena Hydraulics", 2, "Round Start: Heal all allies 1. When an ally survives damage, grant "
           "it +1|+0.", [ab("round_start", [heal("all_allies", 1)]), ab("ally_survives_damage", [perm("event_unit", 1, 0)])], "rare",
           "the steaming hydraulic pumps under a cyborg fighting arena, pressure gauges in the red")
W.unit("steel_juggernaut", "Steel Juggernaut", 5, 5, 6, [OVERCLOCK, "overwhelm"], "When summoned: Heal all allies 2.",
       [ab("on_summon", [heal("all_allies", 2)])], "epic", ["cyborg"],
       "a towering full-conversion cyborg with a riveted chrome body and a furnace glowing in its chest, stepping out of a "
       "shipping container")
W.spell("redline_punch", "Redline Punch", 3, "fast", "Grant an ally +2|+2 this round. Deal 2 to the weakest enemy.",
        [temp("chosen", 2, 2), dmg("weakest_enemy", 2)], "epic",
        "a glowing red-hot chrome fist mid-punch, warning lights and shattered glass around it", target="ally_unit",
        champion_spell_of=k("brakka"))
brakka = forms("brakka", ["Brakka Holt", "Brakka, Full Throttle", "Brakka, Meltdown Engine"], 3, [(4, 4), (5, 5), (7, 6)],
               [[OVERCLOCK], [OVERCLOCK, "regeneration"], [OVERCLOCK, "regeneration", "overwhelm"]],
               ["When I survive damage, grant me +1|+0. Level up: your allies have Overclocked 4 times.",
                "When an ally survives damage, grant it +1|+0. Level up: your allies have Overclocked 10 times.",
                "When an ally survives damage, grant it +1|+1."],
               [[ab("on_survive_damage", [perm("self", 1, 0)])],
                [ab("ally_survives_damage", [perm("event_unit", 1, 0)])],
                [ab("ally_survives_damage", [perm("event_unit", 1, 1)])]],
               (4, 10), "overclocks", ["cyborg"])
W.champion(
    key="brakka", name="Brakka Holt", title="the Chrome Brawler", homeland="The Rustpit Arena",
    desc="Brakka has sold every part of herself that the pit doctors would buy and replaced it with chrome. She fights "
         "with the safety limits switched off, and the hotter she runs, the harder she hits.",
    look="a broad-shouldered woman in her thirties with dark skin, a crown of short grey-streaked locs, both arms and "
         "shoulders replaced with dented chrome pistons, a scarred grin and a torn sleeveless fighter's vest",
    forms=brakka, spell=k("redline_punch"), profile=("aggro", ["growth"], "beginner"),
    synergies=["assault", "healing"], subtypes=["cyborg"],
    deck={k("brakka"): 2, k("redline_punch"): 2, k("pit_fighter"): 3, k("chrome_bruiser"): 3, k("coolant_shot"): 3,
          k("pain_dampener"): 3, k("arena_hydraulics"): 2, k("steel_juggernaut"): 2},
    ladder=[k("pit_fighter"), k("coolant_shot"), k("chrome_bruiser"), k("pain_dampener")], level5=k("steel_juggernaut"),
    relic=("chrome_knuckles", "Chrome Gauntlets"),
    relic_look="a pair of dented chrome boxing gauntlets glowing red hot on a fight-pit bench, steam rising off them",
    stars=Champ(k("champ_brakka"), ("Piston Fist", 2, 0, ["regeneration"]), sub="cyborg", stars={
        1: S("Hot Start", "Game Start: Count 1 toward my level-up. Round Start: Grant your weakest ally Overclock.",
             GS(ctr("overclocks", 1)), RS(kw("weakest_ally", OVERCLOCK), cond=ALLY_UP)),
        2: S("Coolant Line", "Game Start: Gain 1 mana gem and create a Coolant Shot in hand.", GS(gem(), create(k("coolant_shot")))),
        3: S("Hot Start III", "Game Start: Count 2 toward my level-up. Round Start: Grant your weakest ally and a random ally "
             "Overclock.", GS(ctr("overclocks", 2)), RS(kw("weakest_ally", OVERCLOCK), kw("random_ally", OVERCLOCK), cond=ALLY_UP)),
        4: S("Redlined", "When an ally with Overclock attacks, grant it Quick Attack this round.",
             A("ally_attacks", tkw("event_unit", "quick_attack"), cond=has_kw(OVERCLOCK))),
        5: S("Chrome Crew", "Your Cyborg allies have Overclock.", subs_get("cyborg", OVERCLOCK)),
        6: S("Meltdown", "When an ally survives damage, deal 1 to the enemy Nexus and grant it +1|+0.",
             A("ally_survives_damage", dmg("enemy_nexus", 1), buff("event_unit", 1, 0))),
    }),
    kit=dict(
        relic=R("Round Start: Heal all allies 1. Your allies with Overclock get +1|+0 this round.",
                ab("round_start", [heal("all_allies", 1), temp("all_allies", 1, 0, with_keyword=OVERCLOCK)])),
        mark3_meta=("Mark of the Chrome Pit", "Every scar is a part she paid for."),
        mark3=M3("When an ally with Overclock attacks, grant it +1|+0 and Tough this round.",
           {'trigger': 'ally_attacks', 'effects': [{'op': 'buff', 'target': 'event_unit', 'power': 1, 'health': 0, 'duration': 'round'}, {'op': 'grant_keyword', 'target': 'event_unit', 'keyword': 'tough', 'duration': 'round'}], 'conditions': [{'type': 'event_unit_has_keyword', 'keyword': 'beyond:overclock'}]}),
        mark6=M6("Mark of the Meltdown", "Run it hot. Run it until it melts.",
                 "When an ally survives damage, grant it +1|+1 and deal 1 to the strongest enemy.",
                 ab("ally_survives_damage", [buff("event_unit", 1, 1), dmg("strongest_enemy", 1)]))),
    item=dict(key="turbo_heart", name="Turbo Heart", rarity="rare", text="+1|+0 and Overclock.",
              look="a chrome mechanical heart with a turbine fan glowing orange", arch="assault", power=1,
              keywords=[OVERCLOCK]),
    star_motif="a chrome piston fist glowing red hot with steam venting",
    stories=[("The Rustpit", "Brakka has a title fight in {adventure} and her coolant line is leaking.",
              "She wins with smoke pouring off her shoulders, and the crowd chants her name all night."),
             ("Limits Off", "In {adventure} Brakka's crew must hit harder than their bodies can take.",
              "They limp home hot and grinning, and the pit doctors get rich on the repairs."),
             ("Spare Parts", "A rival in {adventure} is wearing the arm Brakka sold years ago.",
              "She wins it back fair and square, and gives it to the kid who swept the pit."),
             ("Meltdown Engine", "Brakka runs every engine in her body at full power across {adventure}.",
              "The street melts where she stands. When it cools, nothing is left standing but her.")],
)
B = support("brakka")
B.unit("overclock_junkie", "Overclock Junkie", 2, 3, 2, [OVERCLOCK, "quick_attack"], "", [], "common", ["cyborg"],
       "a twitchy cyborg kid with glowing overclocked veins and a grin, sparks dancing off chrome fingers")
B.spell("nanite_patch", "Nanite Patch", 2, "burst", "Heal an ally 5 and grant it +2|+0 this round.",
        [heal("chosen", 5), temp("chosen", 2, 0)], "common",
        "a cloud of silver nanites knitting a torn chrome arm back together", target="ally_unit")
B.unit("pit_champion", "Pit Champion", 4, 4, 5, [OVERCLOCK], "When I survive damage, heal your Nexus 2.",
       [ab("on_survive_damage", [heal("own_nexus", 2)])], "rare", ["cyborg"],
       "a battered champion cyborg raising a dented title belt in a smoky cage")
B.spell("hydraulic_slam", "Hydraulic Slam", 2, "slow", "Deal 1 to all units. Grant your allies +2|+0 this round.",
        [dmg("all_units", 1), temp("all_allies", 2, 0)], "rare",
        "a chrome fist slamming the arena floor, a ring of cracked concrete and sparks bursting outward")

# ============================================================================================ 3. Nyx-7
LOOKS.update({
    "nyx": "standing very still in a white server hall, her porcelain face cracked open to show glowing violet circuitry, "
           "three identical android bodies in charging cradles behind her opening their eyes at once",
    "nyx_2": "a dozen identical androids standing in a perfect ring in a rainy plaza, all turning their heads at the same "
             "moment, violet light pulsing between them like a heartbeat",
    "nyx_3": "an enormous shimmering network of violet light lines joining hundreds of android bodies across the skyline, her "
             "original body floating at its heart with eyes closed",
})
W.unit("sync_node", "Sync Node", 1, 1, 2, [SYNC], "", [], "common", ["synth"],
       "a small round android drone with one violet eye, plugged into a ceiling cable like a hanging lamp")
W.unit("android_courier", "Android Courier", 2, 2, 3, [SYNC], "When summoned: Grant your strongest ally +1|+1.",
       [ab("on_summon", [perm("strongest_ally", 1, 1)])], "common", ["synth"],
       "a sleek android courier in a white raincoat with a violet light strip down its spine, carrying a sealed case")
W.spell("firmware_push", "Firmware Push", 2, "fast", "Grant an ally +2|+2. Your other Sync allies Sync now.",
        [perm("chosen", 2, 2)] + sync_all(), "common",
        "a wave of violet code rolling across a row of android faces, each one blinking awake", target="ally_unit")
W.unit("mirror_frame", "Mirror Frame", 3, 3, 3, [SYNC, "spellshield"], "", [], "rare", ["synth"],
       "a featureless mirror-chrome android whose smooth face reflects the neon street around it")
W.landmark("server_farm", "Cold Server Farm", 2, "Round Start: Grant your strongest ally +1|+1.",
           [ab("round_start", [perm("strongest_ally", 1, 1)], cond=ALLY_UP)], "rare",
           "an icy server farm of endless black racks lit by violet status lights and drifting cold mist")
W.unit("prime_chassis", "Prime Chassis", 6, 6, 6, [SYNC, "tough"], "When summoned: Your other Sync allies Sync now.",
       [ab("on_summon", sync_all())], "epic", ["synth"],
       "a towering armoured android frame lifting off its assembly cradle in a sterile factory, violet core blazing")
W.spell("total_sync", "Total Sync", 5, "slow", "Grant your strongest ally +2|+2. All your other allies copy its Power, "
        "Health and keywords.", [perm("strongest_ally", 2, 2)] + sync_all(only_sync=False), "epic",
        "a burst of violet light passing from one android to a whole crowd of them, every body lighting up at once",
        champion_spell_of=k("nyx"))
nyx = forms("nyx", ["Nyx-7", "Nyx-7, Distributed Mind", "Nyx-7, the Singular Network"], 3, [(2, 3), (4, 4), (5, 5)],
            [[SYNC], [SYNC], [SYNC, "spellshield"]],
            ["When summoned: Sync now. Level up: your allies have Synced 4 times.",
             "Round Start: Your Sync allies Sync. Level up: your allies have Synced 12 times.",
             "Round Start: Grant your strongest ally +1|+1, then all your allies Sync."],
            [[ab("on_summon", [op("mirror_strongest", target="self", with_keyword=SYNC), ctr("syncs")])],
             [ab("round_start", sync_all())],
             [ab("round_start", [perm("strongest_ally", 1, 1)] + sync_all(only_sync=False))]],
            (4, 12), "syncs", ["synth"])
W.champion(
    key="nyx", name="Nyx-7", title="the Mirror Mind", homeland="The White Labs",
    desc="Nyx-7 was built to run one body. She woke up running forty. Every android she reaches learns from the strongest "
         "of the others, and none of them ever forgets what the rest have learned.",
    look="a slender android woman with porcelain-white synthetic skin, seams of glowing violet circuitry along her jaw and "
         "neck, short silver hair cut perfectly straight, and calm violet eyes, wearing a plain grey lab jumpsuit",
    forms=nyx, spell=k("total_sync"), profile=("midrange", ["growth", "engine"], "expert"),
    synergies=["empower", "swarm"], subtypes=["synth"],
    deck={k("nyx"): 2, k("total_sync"): 2, k("sync_node"): 3, k("android_courier"): 3, k("firmware_push"): 3,
          k("mirror_frame"): 3, k("server_farm"): 2, k("prime_chassis"): 2},
    ladder=[k("sync_node"), k("firmware_push"), k("android_courier"), k("mirror_frame")], level5=k("prime_chassis"),
    relic=("mirror_chip", "Mirror Chip"),
    relic_look="a thin violet memory chip with a mirror-bright surface reflecting many tiny faces",
    stars=Champ(k("champ_nyx"), ("Core Shard", 1, 1, ["spellshield"]), sub="synth", stars={
        1: S("Handshake", "Game Start: Count 1 toward my level-up. Round Start: Grant your strongest ally +1|+0.",
             GS(ctr("syncs", 1)), RS(buff("strongest_ally", 1, 0), cond=ALLY_UP)),
        2: S("Spare Shell", "Game Start: Gain 1 mana gem and summon a Sync Node.", GS(gem(), summon(k("sync_node")))),
        3: S("Handshake III", "Game Start: Count 2 toward my level-up. Round Start: Grant your strongest ally +1|+1.",
             GS(ctr("syncs", 2)), RS(buff("strongest_ally", 1, 1), cond=ALLY_UP)),
        4: S("Mesh Network", "When you summon an ally with Sync, it Syncs at once.",
             A("ally_summoned", op("mirror_strongest", target="event_unit", with_keyword=SYNC), ctr("syncs"),
               cond=has_kw(SYNC))),
        5: S("Shared Bodies", "Your Synth allies have Sync.", subs_get("synth", SYNC)),
        6: S("One Mind", "Round End: All your allies Sync, with or without Sync.", RE(*sync_all(only_sync=False))),
    }),
    kit=dict(
        relic=R("When you summon an ally, grant your strongest ally +1|+0.",
                ab("ally_summoned", [buff("strongest_ally", 1, 0)])),
        mark3_meta=("Mark of the Mirror Mind", "Every body she wears remembers the last."),
        mark3=M3("When an ally with Sync dies, grant your other Sync allies +1|+1.",
                 ab("ally_dies", [buff("all_allies", 1, 1, with_keyword=SYNC)], cond=has_kw(SYNC))),
        mark6=M6("Mark of the Thousand Shells", "Delete one and nine more wake up.",
                 "Round Start: Grant your strongest ally +2|+2. Your other Sync allies Sync.",
                 ab("round_start", [buff("strongest_ally", 2, 2)] + sync_all(), cond=ALLY_UP))),
    item=dict(key="sync_port", name="Sync Port", rarity="rare", text="+0|+1 and Sync.",
              look="a violet-lit data port socket set into a pale synthetic wrist", arch="empower", health=1, keywords=[SYNC]),
    star_motif="a violet circuit hexagon with mirrored android faces in each facet",
    stories=[("Forty Bodies", "Nyx-7 has woken in forty bodies scattered across {adventure}.",
              "One by one she finds them, and each one comes home a little stronger than the last."),
             ("The Network", "In {adventure} Nyx-7's androids must learn from the strongest among them.",
              "By the end they move as one, and the strongest is all of them."),
             ("The Deleted", "The lab that built Nyx-7 is wiping old androids in {adventure}.",
              "She copies every one of them into herself before the wipe runs. Nothing is lost."),
             ("The Singular Network", "Nyx-7 spreads across every machine in {adventure}.",
              "The city's androids look up at the same moment, and for the first time, they all smile.")],
)
B = support("nyx")
B.unit("echo_android", "Echo Android", 3, 3, 3, [SYNC], "Last Breath: Grant your strongest Sync ally +2|+2.",
       [ab("on_death", [buff("strongest_ally", 2, 2, with_keyword=SYNC)])], "rare", ["synth"],
       "a cracked android collapsing in the rain, its violet light flowing up into another android beside it")
B.unit("spare_body", "Spare Body", 2, 2, 2, [SYNC], "When summoned: Sync now.",
       [ab("on_summon", [op("mirror_strongest", target="self", with_keyword=SYNC), ctr("syncs")])], "common", ["synth"],
       "a blank android body hanging in a plastic sheath in a storeroom, its eyes flicking open")
B.spell("cloud_backup", "Cloud Backup", 2, "burst", "Summon a Sync Node. Your Sync allies Sync now.",
        [summon(k("sync_node"))] + sync_all(), "common",
        "a violet cloud of data raining down onto a row of empty android frames")
B.spell("mass_upload", "Mass Upload", 4, "slow", "Grant your allies +1|+1. Your Sync allies Sync now.",
        [perm("all_allies", 1, 1)] + sync_all(), "rare",
        "a tall uplink tower firing beams of violet light down into a crowd of androids")

# ============================================================================================ 4. Ines Tamura
LOOKS.update({
    "ines": "working under a single hanging surgical lamp in a cramped back-alley clinic, fitting a chrome arm onto a "
            "patient while rain drips through the roof, tools floating in a magnetic tray",
    "ines_2": "in a cleaner chrome surgery full of robot arms, three operating tables at once, sparks and blue light, "
              "her own cybernetic hands moving faster than the eye can follow",
    "ines_3": "standing before a wall of glowing cyberware in display cases like a shrine, dozens of patients in chrome "
              "bodies kneeling in gratitude, her surgical gown lit in cyan",
})
W.unit("street_medic", "Street Medic", 1, 1, 3, [INSTALL], "", [], "common", [],
       "a young street medic with a red-cross armband and a backpack of stolen implants kneeling by a hurt runner")
W.unit("clinic_orderly", "Clinic Orderly", 3, 3, 3, [INSTALL], "", [], "common", ["cyborg"],
       "a calm orderly with a chrome jaw and four mechanical arms carrying trays of implants")
W.spell("black_market_ware", "Black Market Ware", 1, "burst", "Install twice. Draw 1.", install() + install() + [draw(1)],
        "common", "a shady trench coat thrown open to show rows of glowing cyber-implants for sale")
W.unit("full_conversion", "Full Conversion", 4, 4, 4, [], "When summoned: Grant the units in your hand +1|+1.",
       [ab("on_summon", [op("buff_hand", cards="hand_units", power=1, health=1)])], "epic", ["cyborg"],
       "a person stepping off an operating table almost entirely rebuilt in chrome, flexing new hands")
W.unit("chrome_mercenary", "Chrome Mercenary", 5, 5, 5, [INSTALL, "tough"], "", [], "rare", ["cyborg"],
       "a grizzled chrome-armoured mercenary loading a heavy rifle under a flickering clinic sign")
W.landmark("back_alley_clinic", "Back-Alley Clinic", 2, "Round Start: Install.", [ab("round_start", install())], "rare",
           "a tiny clinic behind a noodle stall, a neon cross sign buzzing over a curtain of plastic strips")
W.spell("emergency_surgery", "Emergency Surgery", 3, "fast", "Heal an ally 4 and grant it +2|+2. Install.",
        [heal("chosen", 4), perm("chosen", 2, 2)] + install(), "epic",
        "hands in blue surgical gloves fitting a glowing implant into a patient's chest by lamplight", target="ally_unit",
        champion_spell_of=k("ines"))
ines = forms("ines", ["Ines Tamura", "Ines, Chrome Surgeon", "Ines, Mother of Chrome"], 2, [(1, 4), (2, 5), (3, 6)],
             [[INSTALL], [INSTALL], [INSTALL, "regeneration"]],
             ["Round Start: Install. Level up: you've Installed 5 times.",
              "Round Start: Install twice. When you summon a Cyborg, grant it +1|+1. Level up: you've Installed 14 times.",
              "Round Start: Install twice and grant the units in your hand +1|+1."],
             [[ab("round_start", install())],
              [ab("round_start", install() + install()), ab("ally_summoned", [perm("event_unit", 1, 1)], cond=card_sub("cyborg"))],
              [ab("round_start", install() + install() + [op("buff_hand", cards="hand_units", power=1, health=1)])]],
             (5, 14), "installs", [])
W.champion(
    key="ines", name="Ines Tamura", title="the Back-Alley Surgeon", homeland="Lantern Row",
    desc="Ines lost her licence for giving corporate cyberware to people who couldn't pay. She kept her tools. Half the "
         "street fighters in Neon Verge walk on legs she built in a room behind a noodle stall.",
    look="a sharp-eyed surgeon in her fifties with greying black hair tied up in a bun, light skin, round magnifying lenses "
         "on a headband, two slim chrome surgical hands, a stained white coat over a dark turtleneck",
    forms=ines, spell=k("emergency_surgery"), profile=("midrange", ["growth", "engine"], "intermediate"),
    synergies=["empower", "healing"], subtypes=["cyborg"],
    deck={k("ines"): 2, k("emergency_surgery"): 2, k("street_medic"): 3, k("clinic_orderly"): 3, k("black_market_ware"): 3,
          k("full_conversion"): 2, k("chrome_mercenary"): 3, k("back_alley_clinic"): 2},
    ladder=[k("street_medic"), k("black_market_ware"), k("clinic_orderly"), k("chrome_mercenary")], level5=k("full_conversion"),
    relic=("bone_saw", "Chrome Bone Saw"),
    relic_look="a small chrome surgical bone saw with a glowing cyan edge resting on a folded cloth",
    stars=Champ(k("champ_ines"), ("Surgeon's Loupe", 0, 2, ["regeneration"]), sub="cyborg", stars={
        1: S("House Call", "Game Start: Count 1 toward my level-up. Round Start: Grant the costliest unit in your hand +1|+1.",
             GS(ctr("installs", 1)), RS(op("buff_hand", cards="costliest_hand_unit", power=1, health=1))),
        2: S("Spare Organs", "Game Start: Gain 1 mana gem and Install.", GS(gem(), *install())),
        3: S("House Call III", "Game Start: Count 2 toward my level-up. Round Start: Grant the costliest unit in your hand "
             "+2|+2.", GS(ctr("installs", 2)), RS(op("buff_hand", cards="costliest_hand_unit", power=2, health=2))),
        4: S("Trauma Team", "When you play a unit that costs 4 or more, Install.",
             A("card_played", *install(), cond=[card_type("unit"), cmp({"event_cost": True}, ">=", 4)])),
        5: S("Chrome Kin", "Your Cyborg allies have Regeneration.", subs_get("cyborg", "regeneration")),
        6: S("Full Conversion Protocol", "Round Start: The units in your hand all get the same random Cyberware.",
             RS(*install("hand_units"))),
    }),
    kit=dict(
        relic=R("When you summon an ally that costs 3 or more, heal it 2 and grant your champions +1|+0.",
           {'trigger': 'ally_summoned', 'effects': [{'op': 'heal', 'target': 'event_unit', 'amount': 2}, {'op': 'buff', 'target': 'ally_champions', 'power': 1, 'health': 0, 'duration': 'permanent'}], 'conditions': [{'type': 'compare', 'left': {'stat': 'cost', 'of': 'event_unit'}, 'op': '>=', 'right': 3}]}),
        mark3_meta=("Mark of the Back Alley", "No questions, no receipts."),
        mark3=M3("When you cast a spell, Install.", ab("spell_cast", install())),
        mark6=M6("Mark of the Chrome Saint", "She can rebuild anyone. Some of them even ask her to.",
                 "Round Start: Install twice. The units in your hand get +1|+0.",
                 ab("round_start", install() + install() + [op("buff_hand", cards="hand_units", power=1, health=0)]))),
    item=dict(key="implant_kit", name="Spare Implant Kit", rarity="rare", text="When summoned: Install.",
              look="an open steel case of spare cyber-implants packed in foam", arch="empower", abilities=[ab("on_summon", install())]),
    star_motif="a chrome surgical hand holding a glowing cyan implant chip",
    stories=[("House Calls", "Half of {adventure} needs patching up, and only Ines will come.",
              "She works through the night, and by morning the street is walking on chrome."),
             ("Install", "In {adventure} Ines has to fit her crew with whatever parts she can steal.",
              "Mismatched arms, borrowed eyes, second-hand hearts. They win anyway."),
             ("The Recall", "A corporation in {adventure} wants its cyberware back, from inside its patients.",
              "Ines sends the repo team home with nothing, and a few new scars of their own."),
             ("Mother of Chrome", "Every patient Ines ever saved gathers in {adventure} to stand with her.",
              "A wall of chrome and gratitude. No corporation in the city dares to touch her again.")],
)
B = support("ines")
B.unit("cyber_junkie", "Cyber Junkie", 2, 2, 2, [INSTALL], "", [], "common", ["cyborg"],
       "a thin cyborg with mismatched implants from three brands grinning in a pharmacy doorway")
B.spell("upgrade_package", "Upgrade Package", 2, "burst", "Grant the units in your hand +1|+1. Draw 1.",
        [op("buff_hand", cards="hand_units", power=1, health=1), draw(1)], "common",
        "a delivery drone dropping off a glowing box stamped with a chrome arm logo")
B.unit("ripper_nurse", "Ripper Nurse", 3, 3, 4, [], "Round Start: Install.", [ab("round_start", install())], "rare", ["cyborg"],
       "a stern nurse with chrome fingers sorting implants by colour under a cracked lamp")
B.unit("walking_arsenal", "Walking Arsenal", 6, 6, 6, ["tough"], "When summoned: Install twice.",
       [ab("on_summon", install() + install())], "rare", ["cyborg"],
       "a giant cyborg bristling with mismatched weapons and armour plates from a dozen sources")

# ============================================================================================ 5. Halden Crane
LOOKS.update({
    "halden": "at the window of a penthouse boardroom high above the neon city, a glass of amber drink in one hand, a "
              "holographic sales chart rising behind him, small courier robots waiting at his feet",
    "halden_2": "on a stage at a glittering product launch, spreading his arms as a curtain lifts on a line of gleaming new "
                "robots, cameras flashing in the crowd",
    "halden_3": "seated on a throne-like executive chair at the top of a mile-high arcology, his company logo lit across the "
                "whole skyline behind him, armoured guard robots kneeling in rows",
})


def patch_into(nxt):
    return [ab("round_start", [op("transform", target="self", card=k(nxt)), ctr("patches")])]


W.unit("courier_bot_1", "Courier Bot Mk I", 1, 1, 2, [PATCH], "Round Start: Upgrade to Courier Bot Mk II.",
       patch_into("courier_bot_2"), "common", ["construct"],
       "a small boxy delivery robot on wobbly wheels with a single camera eye and a crooked company sticker")
W.unit("courier_bot_2", "Courier Bot Mk II", 1, 2, 3, [PATCH], "Round Start: Upgrade to Courier Bot Mk III.",
       patch_into("courier_bot_3"), "common", ["construct"],
       "a sleeker white delivery robot on two legs with a glowing logo panel, hurrying through the rain", token=True)
W.unit("courier_bot_3", "Courier Bot Mk III", 1, 3, 4, ["quick_attack"], "", [], "rare", ["construct"],
       "an elegant chrome courier android sprinting across rooftops, a package locked in its chest", token=True)
W.unit("guard_unit_1", "Guard Unit Mk I", 3, 2, 4, [PATCH], "Round Start: Upgrade to Guard Unit Mk II.",
       patch_into("guard_unit_2"), "common", ["construct"],
       "a squat yellow security robot with a crowd shield and a blinking siren head")
W.unit("guard_unit_2", "Guard Unit Mk II", 3, 4, 5, [PATCH, "tough"], "Round Start: Upgrade to Guard Unit Mk III.",
       patch_into("guard_unit_3"), "rare", ["construct"],
       "a heavier armoured security robot in corporate blue with a stun baton and a glowing visor", token=True)
W.unit("guard_unit_3", "Guard Unit Mk III", 3, 6, 7, ["tough", "challenger"], "", [], "epic", ["construct"],
       "a towering corporate guard mech with gold trim and a tower shield, standing at a gleaming lobby door", token=True)
W.unit("sales_rep", "Smiling Sales Rep", 2, 2, 2, [LAUNCH], "", [], "common", [],
       "a relentlessly smiling salesman in a glossy suit holding up a tiny robot like a prize")
W.spell("beta_test", "Beta Test", 1, "burst", "Summon a Courier Bot Mk I. Draw 1.", [summon(k("courier_bot_1")), draw(1)],
        "common", "a cluttered test lab where a little prototype robot takes its first nervous steps")
W.landmark("crane_tower", "Crane Tower", 3, "Round Start: Summon a Courier Bot Mk I.",
           [ab("round_start", [summon(k("courier_bot_1"))])], "rare",
           "a mile-high corporate arcology with a giant crane-bird logo glowing on its crown in the rain")
W.unit("mech_prototype", "Mech Prototype", 6, 4, 6, [PATCH], "Round Start: Upgrade to Mega Mech.",
       patch_into("mega_mech"), "epic", ["construct"],
       "a half-finished giant mech in a hangar wrapped in scaffolding and cables, engineers below")
W.unit("mega_mech", "Mega Mech", 6, 8, 9, ["overwhelm", "tough"], "", [], "epic", ["construct"],
       "a colossal finished corporate war mech striding out of its hangar doors into the neon night", token=True)
W.spell("product_launch", "Product Launch", 4, "slow", "Summon a Courier Bot Mk II and a Guard Unit Mk II.",
        [summon(k("courier_bot_2")), summon(k("guard_unit_2"))], "epic",
        "spotlights and confetti over a stage where two gleaming robots are unveiled to a cheering crowd",
        champion_spell_of=k("halden"))
halden = forms("halden", ["Halden Crane", "Halden, Majority Owner", "Halden, Chairman of Everything"], 4,
               [(3, 5), (4, 6), (5, 7)], [[LAUNCH], [LAUNCH], [LAUNCH, "tough"]],
               ["Level up: your units have upgraded 4 times.",
                "Round Start: Summon a Courier Bot Mk I. Level up: your units have upgraded 10 times.",
                "Round Start: Summon a Guard Unit Mk II."],
               [[], [ab("round_start", [summon(k("courier_bot_1"))])], [ab("round_start", [summon(k("guard_unit_2"))])]],
               (4, 10), "patches", [])
W.champion(
    key="halden", name="Halden Crane", title="the Chairman", homeland="Crane Tower",
    desc="Halden Crane never builds anything finished. He ships it, sells it, and patches it overnight, and by morning "
         "every robot he sold is a better model than the one you paid for. That is how he owns half of Neon Verge.",
    look="a silver-haired corporate chairman in his sixties with a sharp tanned face, a perfectly cut charcoal suit with a "
         "glowing crane-bird pin, one chrome cybernetic eye and an easy, dangerous smile",
    forms=halden, spell=k("product_launch"), profile=("ramp", ["swarm", "growth"], "intermediate"),
    synergies=["swarm", "giants"], subtypes=["construct"],
    deck={k("halden"): 2, k("product_launch"): 2, k("courier_bot_1"): 3, k("guard_unit_1"): 3, k("beta_test"): 3,
          k("crane_tower"): 2, k("sales_rep"): 3, k("mech_prototype"): 2},
    ladder=[k("courier_bot_1"), k("beta_test"), k("guard_unit_1"), k("sales_rep")], level5=k("mech_prototype"),
    relic=("golden_keycard", "Golden Keycard"),
    relic_look="a gold-edged executive keycard with a glowing crane-bird hologram",
    stars=Champ(k("champ_halden"), ("Platinum Pen", 1, 2, ["tough"]), sub="construct", stars={
        1: S("Early Access", "Game Start: Count 1 toward my level-up. Round Start: Grant your allies with Patch +1|+0 this round.",
             GS(ctr("patches", 1)), RS(temp("all_allies", 1, 0, with_keyword=PATCH))),
        2: S("Signing Bonus", "Game Start: Gain 1 mana gem and create a Beta Test in hand.", GS(gem(), create(k("beta_test")))),
        3: S("Early Access III", "Game Start: Count 2 toward my level-up. Round Start: Grant your allies with Patch +1|+1 "
             "this round.", GS(ctr("patches", 2)), RS(temp("all_allies", 1, 1, with_keyword=PATCH))),
        4: S("Warranty", "When an ally with Patch dies, draw 1 (once a round).",
             A("ally_dies", draw(1), cond=has_kw(PATCH), once_round=True)),
        5: S("Corporate Security", "Your Construct allies have Tough.", subs_get("construct", "tough")),
        6: S("Hostile Takeover", "Round Start: If you have 4 or more allies, give the weakest enemy follower Patch "
             "and steal it.",
             RS(kw("weakest_enemy_follower", PATCH), op("steal_unit", target="weakest_enemy_follower"),
                cond=[cmp(N("allies"), ">=", 4), ENEMY_UP])),
    }),
    kit=dict(
        relic=R("Round Start: Grant your Constructs +1|+0 this round and heal them 1.",
                ab("round_start", [temp("all_allies", 1, 0, with_subtype="construct"),
                                   op("heal", target="all_allies", amount=1, with_subtype="construct")])),
        mark3_meta=("Mark of the Boardroom", "Every product ships on time. Every time."),
        mark3=M3("Round End: Heal your Constructs 2 and grant them +0|+1.",
           {'trigger': 'round_end', 'effects': [{'op': 'heal', 'target': 'all_allies', 'amount': 2, 'with_subtype': 'construct'}, {'op': 'buff', 'target': 'all_allies', 'power': 0, 'health': 1, 'duration': 'permanent', 'with_subtype': 'construct'}]}),
        mark6=M6("Mark of the Megacorp", "The city is a product too.",
                 "Round Start: Summon a Courier Bot Mk I and grant your Constructs +1|+1.",
                 ab("round_start", [summon(k("courier_bot_1")), buff("all_allies", 1, 1, with_subtype="construct")]))),
    item=dict(key="shareholder_pin", name="Shareholder Pin", rarity="rare", text="Launch.",
              look="a small gold lapel pin shaped like a crane bird", arch="swarm", keywords=[LAUNCH]),
    star_motif="a golden crane-bird logo over a rising sales chart of neon light",
    stories=[("Launch Day", "Halden's newest robot goes on sale in {adventure}, and it doesn't work yet.",
              "He patches it overnight. By morning the reviews are glowing."),
             ("Patch Notes", "In {adventure} every Crane product must upgrade before the competition catches up.",
              "Mk I, Mk II, Mk III. The rivals are still printing their first model."),
             ("The Shareholders", "The board in {adventure} wants Halden out.",
              "He buys their shares one by one, and the vote goes his way."),
             ("Chairman of Everything", "Halden opens a branch office in {adventure}.",
              "Then he buys the street, then the district, and finally the sky above it.")],
)
B = support("halden")
B.unit("intern_bot", "Intern Bot", 1, 1, 1, [PATCH], "Round Start: Upgrade to Courier Bot Mk II.",
       patch_into("courier_bot_2"), "common", ["construct"],
       "a tiny tottering robot wearing a paper name badge and carrying a coffee cup")
B.spell("shareholder_meeting", "Shareholder Meeting", 3, "slow", "Summon a Guard Unit Mk I. Draw 1.",
        [summon(k("guard_unit_1")), draw(1)], "common",
        "a long glass boardroom table with holographic shareholders flickering in every chair")
B.unit("security_contractor", "Security Contractor", 4, 3, 6, ["tough"], "When summoned: Summon a Courier Bot Mk I.",
       [ab("on_summon", [summon(k("courier_bot_1"))])], "rare", ["construct"],
       "a corporate security robot in mirrored armour escorting a line of little couriers")
B.spell("overnight_patch", "Overnight Patch", 2, "fast", "Grant your Constructs +1|+1 this round. Draw 1.",
        [temp("all_allies", 1, 1, with_subtype="construct"), draw(1)], "rare",
        "a dark factory floor at night where every robot's eyes glow as a download bar fills")

# ============================================================================================ 6. Ozzie Pell
LOOKS.update({
    "ozzie": "sitting on a rooftop water tank with a chunky VR visor and twin joysticks, a little swarm of hand-built drones "
             "buzzing around him against the neon skyline",
    "ozzie_2": "standing on the roof of a moving truck in the rain with his arms raised, hundreds of drones swirling "
               "overhead in a glowing spiral",
    "ozzie_3": "floating above the city on a platform held up by a vast swarm of drones that blot out the moon, the swarm "
               "shaped like a giant bird",
})
DRONES = {"subtype_count": "drone"}
W.unit("scout_drone", "Scout Drone", 1, 1, 2, [UPLINK], "", [], "common", ["drone"],
       "a small four-rotor scout drone with a sweeping red camera light hovering in a neon alley")
W.unit("buzzer_drone", "Buzzer Drone", 2, 2, 1, [UPLINK, "quick_attack"], "", [], "common", ["drone"],
       "a fast angry little drone with sawblade guards and a loud yellow-black paint job")
W.unit("repair_drone", "Repair Drone", 2, 1, 3, [UPLINK], "When summoned: Heal all allies 1.",
       [ab("on_summon", [heal("all_allies", 1)])], "common", ["drone"],
       "a chubby white repair drone with a welding arm and a glowing green cross")
W.spell("drone_swarm", "Drone Swarm", 3, "slow", "Summon two Scout Drones. Grant your Drones +1|+0 this round.",
        [summon(k("scout_drone"), 2), temp("all_allies", 1, 0, with_subtype="drone")], "rare",
        "a swirling black cloud of small drones pouring out of a rooftop vent")
W.landmark("drone_hangar", "Rooftop Hangar", 3, "Round Start: Summon a Scout Drone.",
           [ab("round_start", [summon(k("scout_drone"))])], "rare",
           "a makeshift rooftop hangar of tarps and charging pads where dozens of drones sleep")
W.unit("gunship_drone", "Gunship Drone", 5, 4, 4, [UPLINK, "overwhelm"], "When summoned: Deal 1 to each enemy.",
       [ab("on_summon", [dmg("all_enemies", 1)])], "epic", ["drone"],
       "a heavy armoured gunship drone with spinning rotary cannons sweeping its searchlight across the street")
W.spell("launch_codes", "Launch Codes", 4, "slow", "Summon a Buzzer Drone and a Repair Drone. Draw 1.",
        [summon(k("buzzer_drone")), summon(k("repair_drone")), draw(1)], "epic",
        "a cracked tablet showing a big red LAUNCH button and a swarm map of glowing dots",
        champion_spell_of=k("ozzie"))
ozzie = forms("ozzie", ["Ozzie Pell", "Ozzie, Hive Commander", "Ozzie, King of the Sky-Swarm"], 3, [(2, 3), (3, 4), (4, 5)],
              [[UPLINK]] * 3,
              ["When summoned: Summon a Scout Drone. Level up: you've summoned 6 Drones.",
               "Round Start: Summon a Scout Drone. Level up: you've summoned 15 Drones.",
               "Round Start: Summon two Scout Drones. Your Drones get +1|+0 this round."],
              [[ab("on_summon", [summon(k("scout_drone"))]), ab("ally_summoned", [ctr("drones")], cond=card_sub("drone"))],
               [ab("round_start", [summon(k("scout_drone"))]), ab("ally_summoned", [ctr("drones")], cond=card_sub("drone"))],
               [ab("round_start", [summon(k("scout_drone"), 2), temp("all_allies", 1, 0, with_subtype="drone")])]],
              (6, 15), "drones", ["drone"])
W.champion(
    key="ozzie", name="Ozzie Pell", title="the Swarm Pilot", homeland="The Rooftops",
    desc="Ozzie builds drones out of whatever falls off delivery trucks. One drone is a toy. Ten is a nuisance. When he "
         "flies a hundred at once, the whole sky over Neon Verge goes dark and starts to buzz.",
    look="a scrawny teenage boy with messy red hair, freckles, a chunky homemade VR visor pushed up on his forehead, "
         "a puffy orange jacket covered in patches and two worn joystick controllers on a strap",
    forms=ozzie, spell=k("launch_codes"), profile=("aggro", ["swarm"], "beginner"),
    synergies=["swarm", "assault"], subtypes=["drone"],
    deck={k("ozzie"): 2, k("launch_codes"): 2, k("scout_drone"): 3, k("buzzer_drone"): 3, k("repair_drone"): 3,
          k("drone_swarm"): 3, k("drone_hangar"): 2, k("gunship_drone"): 2},
    ladder=[k("scout_drone"), k("drone_swarm"), k("buzzer_drone"), k("repair_drone")], level5=k("gunship_drone"),
    relic=("drone_remote", "Drone Remote"),
    relic_look="a battered handheld drone remote with two joysticks and a cracked screen full of glowing dots",
    stars=Champ(k("champ_ozzie"), ("Pilot's Visor", 1, 1, ["quick_attack"]), sub="drone", stars={
        1: S("Flight Plan", "Game Start: Count 1 toward my level-up. Round Start: Grant your Drones +1|+0 this round.",
             GS(ctr("drones", 1)), RS(temp("all_allies", 1, 0, with_subtype="drone"))),
        2: S("Pocket Drone", "Game Start: Gain 1 mana gem and summon a Buzzer Drone.", GS(gem(), summon(k("buzzer_drone")))),
        3: S("Flight Plan III", "Game Start: Count 2 toward my level-up. Round Start: Grant your Drones +1|+1 this round.",
             GS(ctr("drones", 2)), RS(temp("all_allies", 1, 1, with_subtype="drone"))),
        4: S("Swarm Logic", "When a Drone ally dies, grant your other Drones +1|+0.",
             A("ally_dies", buff("all_allies", 1, 0, with_subtype="drone"), cond=card_sub("drone"))),
        5: S("Linked Rotors", "Your Drone allies have Uplink.", subs_get("drone", UPLINK)),
        6: S("Blackened Sky", "When you summon a Drone, deal 1 to the enemy Nexus for each Drone you have and grant "
             "your Drones +1|+0.",
             A("ally_summoned", dmg("enemy_nexus", DRONES), buff("all_allies", 1, 0, with_subtype="drone"),
               cond=card_sub("drone"))),
    }),
    kit=dict(
        relic=R("When you summon a Drone, grant it +1|+0.", ab("ally_summoned", [buff("event_unit", 1, 0)], cond=card_sub("drone"))),
        mark3_meta=("Mark of the Swarm Pilot", "Twelve sets of eyes, one pair of hands."),
        mark3=M3("When an ally attacks, grant your Drones +1|+0 this round.",
                 ab("ally_attacks", [buff("all_allies", 1, 0, "round", with_subtype="drone")])),
        mark6=M6("Mark of the Blackened Sky", "When the swarm rises, the streetlights go out.",
                 "Round Start: Summon a Buzzer Drone.", ab("round_start", [summon(k("buzzer_drone"))]))),
    item=dict(key="spare_rotor", name="Spare Rotor", rarity="rare", text="+1|+0 and Uplink.",
              look="a single bent drone rotor taped to a little motor, glowing at the hub", arch="swarm", power=1,
              keywords=[UPLINK]),
    star_motif="a spiral of tiny drones forming a bird shape in a glowing circle",
    stories=[("One Drone", "Ozzie's best drone has flown off over {adventure}.",
              "He follows the buzz for three blocks, and comes back with eleven new friends."),
             ("Uplink", "In {adventure} Ozzie's drones must fly as one swarm.",
              "Each one makes the others braver. Together they are a storm."),
             ("The Delivery Truck", "A truck full of drone parts is passing through {adventure}.",
              "It arrives empty. Ozzie's rooftop hangar is suddenly very full."),
             ("King of the Sky-Swarm", "Ozzie launches every drone he owns over {adventure}.",
              "The moon goes dark. When it comes back, the sky belongs to him.")],
)
B = support("ozzie")
B.unit("drone_mechanic", "Drone Mechanic", 2, 2, 2, [], "When summoned: Summon a Scout Drone.",
       [ab("on_summon", [summon(k("scout_drone"))])], "common", [],
       "a girl in welding goggles fixing a drone on a rooftop workbench covered in spare rotors")
B.spell("swarm_protocol", "Swarm Protocol", 2, "burst", "Grant your Drones +1|+1.",
        [perm("all_allies", 1, 1, with_subtype="drone")], "common",
        "dozens of drone status lights turning from yellow to green at once in a dark sky")
B.unit("spark_drone", "Spark Drone", 2, 2, 1, [UPLINK], "Last Breath: Deal 2 to the strongest enemy.",
       [ab("on_death", [dmg("strongest_enemy", 2)])], "rare", ["drone"],
       "a small round drone crackling with blue sparks, its blinking red light reflected in the rain puddles below")
B.unit("carrier_drone", "Carrier Drone", 6, 5, 5, [UPLINK], "When summoned: Summon two Scout Drones.",
       [ab("on_summon", [summon(k("scout_drone"), 2)])], "rare", ["drone"],
       "a huge flying carrier drone opening its belly doors to release a swarm of small scouts")

# ============================================================================================ 7. Kaz Moreno
LOOKS.update({
    "kaz": "leaning on a low glowing street bike under a highway overpass, spinning a key ring on one finger, rain "
           "streaking past the neon tail lights",
    "kaz_2": "tearing down a flooded avenue on the bike at impossible speed, a trail of magenta light behind her and police "
             "drones spinning out in her wake",
    "kaz_3": "standing on the seat of her bike on top of a speeding freight train at night, arms wide, the whole city "
             "blurred into streaks of colour behind her",
})
W.unit("wheelman", "Wheelman", 1, 2, 1, [GETAWAY], "", [], "common", ["cyborg"],
       "a cool cyborg getaway driver in mirrored shades with chrome fingers on a glowing steering wheel")
W.unit("bike_courier", "Bike Courier", 2, 2, 2, [GETAWAY, "elusive"], "When summoned: Deal 1 to the enemy Nexus.",
       [ab("on_summon", [dmg("enemy_nexus", 1)])], "common", [],
       "a bike courier in a reflective jacket jumping a curb between taxis with a package on her back")
W.spell("nitro_boost", "Nitro Boost", 1, "burst", "Grant an ally +2|+0 and Elusive this round.",
        [temp("chosen", 2, 0), tkw("chosen", "elusive")], "common",
        "twin blue flames bursting from the exhaust of a street bike as it leaps forward", target="ally_unit")
W.unit("street_racer", "Street Racer", 3, 3, 3, [GETAWAY, "quick_attack"], "When summoned: Grant your other allies +1|+0 "
       "this round.", [ab("on_summon", [temp("other_allies", 1, 0)])], "rare", ["cyborg"],
       "a street racer with a chrome jaw revving a low neon car at a starting line painted on wet asphalt")
W.landmark("neon_raceway", "Neon Raceway", 2, "Round Start: Grant your allies +1|+0 this round. When you summon an "
           "ally, grant it +1|+0 this round.", [ab("round_start", [temp("all_allies", 1, 0)]),
                                                 ab("ally_summoned", [temp("event_unit", 1, 0)])], "rare",
           "an illegal racetrack painted across a multi-level car park, neon arrows glowing on the concrete")
W.unit("armoured_hauler", "Armoured Hauler", 5, 5, 6, ["overwhelm"], "When summoned: Deal 2 to the strongest enemy.",
       [ab("on_summon", [dmg("strongest_enemy", 2)])], "epic", ["cyborg"],
       "a huge armoured cargo truck with a cyborg driver smashing through a police barricade")
W.spell("smash_and_dash", "Smash and Dash", 2, "fast", "Grant your attacking allies +1|+0 and Getaway this round. Draw 1.",
        [temp("attacking_allies", 1, 0), tkw("attacking_allies", GETAWAY), draw(1)], "epic",
        "three street bikes splitting off in three directions from a smashed shopfront, sirens behind them",
        champion_spell_of=k("kaz"))
kaz = forms("kaz", ["Kaz Moreno", "Kaz, Redline", "Kaz, Queen of the Night Roads"], 2, [(3, 2), (4, 3), (5, 4)],
            [[GETAWAY, "elusive"], [GETAWAY, "elusive"], [GETAWAY, "elusive", "quick_attack"]],
            ["Level up: you've made 3 Getaways.",
             "When summoned: Deal 1 to the enemy Nexus. Level up: you've made 8 Getaways.",
             "When summoned: Deal 2 to the enemy Nexus and grant your other allies +1|+0 this round."],
            [[], [ab("on_summon", [dmg("enemy_nexus", 1)])],
             [ab("on_summon", [dmg("enemy_nexus", 2), temp("other_allies", 1, 0)])]],
            (3, 8), "getaways", ["cyborg"])
W.champion(
    key="kaz", name="Kaz Moreno", title="the Street Racer", homeland="The Night Roads",
    desc="Kaz has never been caught, because Kaz never stays. She hits the target, she's gone before the alarms finish "
         "their first ring, and by the time the police drones arrive she's already coming round for another pass.",
    look="a lean young woman with warm brown skin, a sharp black bob with a magenta streak, a chrome cybernetic left leg, "
         "a cropped racing jacket covered in sponsor patches and fingerless driving gloves",
    forms=kaz, spell=k("smash_and_dash"), profile=("tempo", ["evasion"], "expert"),
    synergies=["evasion", "assault"], subtypes=["cyborg"],
    deck={k("kaz"): 2, k("smash_and_dash"): 2, k("wheelman"): 3, k("bike_courier"): 3, k("nitro_boost"): 3,
          k("street_racer"): 3, k("neon_raceway"): 2, k("armoured_hauler"): 2},
    ladder=[k("wheelman"), k("nitro_boost"), k("bike_courier"), k("street_racer")], level5=k("armoured_hauler"),
    relic=("neon_keychain", "Neon Keychain"),
    relic_look="a ring of bike keys with a glowing magenta plastic charm shaped like a lightning bolt",
    stars=Champ(k("champ_kaz"), ("Lucky Dice", 1, 0, ["quick_attack"]), sub="cyborg", stars={
        1: S("Fast Lane", "Game Start: Count 1 toward my level-up. Round Start: Grant your weakest ally Elusive this round.",
             GS(ctr("getaways", 1)), RS(tkw("weakest_ally", "elusive"), cond=ALLY_UP)),
        2: S("Full Tank", "Game Start: Gain 1 mana gem and create a Nitro Boost in hand.", GS(gem(), create(k("nitro_boost")))),
        3: S("Fast Lane III", "Game Start: Count 2 toward my level-up. Round Start: Grant your weakest ally and a random ally "
             "Elusive this round.", GS(ctr("getaways", 2)),
             RS(tkw("weakest_ally", "elusive"), tkw("random_ally", "elusive"), cond=ALLY_UP)),
        4: S("Clean Getaway", "When an ally with Getaway strikes the enemy Nexus, deal 1 more to the enemy Nexus.",
             A("ally_strikes_nexus", dmg("enemy_nexus", 1), cond=has_kw(GETAWAY))),
        5: S("Light Feet", "When you play a unit that costs 2 or less, grant it +1|+0 this round.",
             A("ally_summoned", temp("event_unit", 1, 0), cond=cmp({"stat": "cost", "of": "event_unit"}, "<=", 2))),
        6: S("Nobody Catches Me", "When an ally strikes the enemy Nexus, Rally (once a round).",
             A("ally_strikes_nexus", op("rally"), per_round=1)),
    }),
    kit=dict(
        relic=R("When an ally strikes the enemy Nexus, the newest card in your hand costs 1 less.",
                ab("ally_strikes_nexus", [op("reduce_cost", cards="newest_hand_card", amount=1)])),
        mark3_meta=("Mark of the Night Roads", "Nobody's ever seen her brake lights."),
        mark3=M3("When you summon an ally that costs 2 or less, grant it Elusive this round.",
                 ab("ally_summoned", [kw("event_unit", "elusive", "round")],
                    cond=cmp({"stat": "cost", "of": "event_unit"}, "<=", 2))),
        mark6=M6("Mark of the Redline", "The faster you go, the less they can touch you.",
                 "When an ally strikes the enemy Nexus, deal 1 to the enemy Nexus and grant your allies +1|+0 this round.",
                 ab("ally_strikes_nexus", [dmg("enemy_nexus", 1), buff("all_allies", 1, 0, "round")]))),
    item=dict(key="nitro_tank", name="Nitro Tank", rarity="rare", text="Getaway.",
              look="a small blue nitro canister with a hand-painted flame decal", arch="evasion", keywords=[GETAWAY]),
    star_motif="a magenta lightning-bolt tail light streaking around a spinning wheel",
    stories=[("The Job", "Kaz has ninety seconds to hit a vault in {adventure} and get out.",
              "She does it in sixty, then goes back to wave at the cameras."),
             ("Getaway", "In {adventure} Kaz's crew must strike and vanish again and again.",
              "Every pass hits harder. The guards never even see her face."),
             ("The Old Bike", "Kaz's first stolen bike is up for auction in {adventure}.",
              "She doesn't bid. She just rides it out of the auction hall."),
             ("Queen of the Night Roads", "Every racer in Neon Verge lines up against Kaz across {adventure}.",
              "Nobody else even sees the finish line. The night roads are hers for good.")],
)
B = support("kaz")
B.unit("getaway_car", "Getaway Car", 3, 3, 3, [GETAWAY], "When summoned: Grant an ally Elusive this round.",
       [ab("on_summon", [tkw("random_ally", "elusive")])], "common", [],
       "a battered low car with its doors open and engine running outside a bank, a figure sprinting toward it")
B.spell("joyride", "Joyride", 1, "burst", "Recall an ally. It costs 1 less.",
        [op("recall", target="chosen"), op("reduce_cost", cards="newest_hand_card", amount=1)], "common",
        "a racer leaping off a bike as it skids away, landing in a crouch with a grin", target="ally_unit")
B.unit("tunnel_runner", "Tunnel Runner", 2, 2, 2, [GETAWAY, "elusive"], "", [], "common", [],
       "a slim runner on a glowing hoverboard slipping through a narrow service tunnel")
B.spell("police_scanner", "Police Scanner", 2, "fast", "Grant your allies Elusive this round.",
        [tkw("all_allies", "elusive")], "rare",
        "a crackling police scanner on a dashboard with a magenta needle twitching")

# ============================================================================================ 8. Lumen Rae
LOOKS.update({
    "lumen": "singing on a small hologram stage in a crowded night market, her body made of shimmering light, fans holding "
             "up glowing phones all around her",
    "lumen_2": "performing on a huge stadium stage, giant copies of her own hologram dancing across the arena screens, "
               "fireworks of light bursting overhead",
    "lumen_3": "her hologram towering over the whole city, projected onto every skyscraper at once, millions of tiny "
               "glowing phone lights below like a sea of stars",
})
W.unit("backup_dancer", "Backup Dancer", 1, 1, 2, [HYPE], "", [], "common", ["synth"],
       "a holographic backup dancer in a glowing jacket frozen mid-spin on a light-up floor")
W.unit("hologram_fan", "Hologram Fan", 2, 2, 2, [HYPE], "When summoned: Give your allies with Hype 1 Hype.",
       [ab("on_summon", [hype_allies(1)])], "common", [],
       "a beaming fan in a light-up cat-ear headset waving a glowing banner in a crowd")
W.spell("encore", "Encore!", 1, "burst", "Give an ally 2 Hype. Draw 1.", [hype("chosen", 2), draw(1)], "common",
        "a crowd of glowing phones held high, the word ENCORE flashing across a stage screen", target="ally_unit")
W.landmark("light_show", "Laser Light Show", 1, "When you cast a spell, give your allies with Hype 1 Hype.",
           [ab("spell_cast", [hype_allies(1)])], "rare",
           "a stage lit by sweeping magenta and cyan lasers cutting through haze")
W.unit("stage_manager", "Stage Manager", 3, 3, 4, [HYPE], "When summoned: Give your allies with Hype 1 Hype.",
       [ab("on_summon", [hype_allies(1)])], "rare", [],
       "a harried stage manager with a headset and a holographic clipboard shouting cues backstage")
W.unit("superfan_mob", "Superfan Mob", 5, 5, 5, [HYPE, "tough"], "", [], "epic", [],
       "a roaring mob of superfans in matching glowing jackets pressing against a stage barrier")
W.spell("sold_out_show", "Sold-Out Show", 4, "slow", "Summon two Backup Dancers. Give your allies 2 Hype.",
        [summon(k("backup_dancer"), 2), hype("all_allies", 2)], "epic",
        "a packed arena exploding with light as a hologram star takes the stage", champion_spell_of=k("lumen"))
lumen = forms("lumen", ["Lumen Rae", "Lumen, Headliner", "Lumen, Star of a Million Screens"], 3, [(2, 4), (3, 5), (4, 6)],
              [[HYPE], [HYPE], [HYPE, "spellshield"]],
              ["Level up: Hype has paid out 2 times.",
               "When you cast a spell, give your allies with Hype 1 Hype. Level up: Hype has paid out 6 times.",
               "When you play a card, give your allies with Hype 1 Hype."],
              [[], [ab("spell_cast", [hype_allies(1)])], [ab("card_played", [hype_allies(1)])]],
              (2, 6), "shows", ["synth"])
W.champion(
    key="lumen", name="Lumen Rae", title="the Holo-Star", homeland="The Prism Stage",
    desc="Lumen was a backing track hologram until a glitch gave her a voice of her own. Now she sells out arenas every "
         "night, and every song she sings makes the crowd louder, and every cheer makes her shine brighter.",
    look="a radiant hologram pop star made of shimmering pink and cyan light, long flowing hair of light ribbons, a "
         "glittering stage jacket over a sleeveless high-necked top and loose trousers, a little floating microphone "
         "drone, faint scanlines across her",
    forms=lumen, spell=k("sold_out_show"), profile=("combo", ["engine", "growth"], "intermediate"),
    synergies=["empower", "spells"], subtypes=["synth"],
    deck={k("lumen"): 2, k("sold_out_show"): 2, k("backup_dancer"): 3, k("hologram_fan"): 3, k("encore"): 3,
          k("light_show"): 2, k("stage_manager"): 3, k("superfan_mob"): 2},
    ladder=[k("backup_dancer"), k("encore"), k("hologram_fan"), k("stage_manager")], level5=k("superfan_mob"),
    relic=("holo_mic", "Golden Holo-Mic"),
    relic_look="a gold microphone floating in the air with rings of pink and cyan hologram light",
    stars=Champ(k("champ_lumen"), ("Stage Glow", 1, 1, ["spellshield"]), sub="synth", stars={
        1: S("Warm-Up Act", "Game Start: Count 1 toward my level-up. Round Start: Give your allies with Hype 1 Hype.",
             GS(ctr("shows", 1)), RS(hype_allies(1))),
        2: S("Merch Table", "Game Start: Gain 1 mana gem and create an Encore! in hand.", GS(gem(), create(k("encore")))),
        3: S("Warm-Up Act III", "Game Start: Count 2 toward my level-up. Round Start: Give your allies with Hype 2 Hype.",
             GS(ctr("shows", 2)), RS(hype_allies(2))),
        4: S("Standing Ovation", "When you summon an ally, give it 2 Hype.", A("ally_summoned", hype("event_unit", 2))),
        5: S("Backing Track", "Your Synth allies have Hype.", subs_get("synth", HYPE)),
        6: S("Showstopper", "When you play your 4th card in a round, grant your allies +2|+2.",
             A("card_played", buff("all_allies", 2, 2), cond=cmp(C("cards_played_round"), "==", 4))),
    }),
    kit=dict(
        relic=R("Round End: Give your weakest ally 2 Hype and +0|+1.",
                ab("round_end", [hype("weakest_ally", 2), buff("weakest_ally", 0, 1)], cond=ALLY_UP)),
        mark3_meta=("Mark of the Holo-Star", "Ten million fans, every one of them real enough."),
        mark3=M3("When you cast a spell, grant your allies with Hype +1|+0 this round.",
                 ab("spell_cast", [buff("all_allies", 1, 0, "round", with_keyword=HYPE)])),
        mark6=M6("Mark of the Sold-Out Arena", "The city sings the chorus back.",
                 "Round Start: Give your allies 2 Hype.", ab("round_start", [hype("all_allies", 2)], cond=ALLY_UP))),
    item=dict(key="glow_earrings", name="Glow Earrings", rarity="rare", text="Hype.",
              look="a pair of star-shaped earrings glowing pink and cyan", arch="empower", keywords=[HYPE]),
    star_motif="a glowing pink star microphone with rings of hologram light",
    stories=[("Open Mic", "Lumen gets five minutes on a tiny stage in {adventure}.",
              "Five minutes become five hours, and the crowd won't let her leave."),
             ("Hype", "In {adventure} Lumen's crew must build the crowd up with every move.",
              "The cheers rise and rise until the whole street is lit up like a stage."),
             ("The Glitch", "Lumen's old record label wants to roll her back to a silent hologram in {adventure}.",
              "She sings through the update. The label gives up and signs her for double."),
             ("Star of a Million Screens", "Lumen plays the biggest show Neon Verge has ever seen in {adventure}.",
              "Every screen in the city shows her face. Nobody remembers who else was famous.")],
)
B = support("lumen")
B.unit("street_dancer", "Street Dancer", 2, 2, 3, [HYPE], "", [], "common", [],
       "a breakdancer spinning on one hand on a neon-lit subway platform, a crowd clapping")
B.spell("glowstick_wave", "Glowstick Wave", 2, "burst", "Give your allies 2 Hype.", [hype("all_allies", 2)], "common",
        "a sea of glowsticks waving in the dark as a chorus rises")
B.unit("duet_partner", "Duet Partner", 3, 3, 3, [HYPE], "When summoned: Give me 3 Hype.", [ab("on_summon", [hype("self", 3)])],
       "rare", ["synth"], "a second hologram singer in silver light reaching out a hand mid-song")
B.landmark("laser_rig", "Laser Rig", 2, "Round Start: Give your allies 1 Hype.", [ab("round_start", [hype("all_allies", 1)])],
           "rare", "a rig of spinning laser projectors bolted to a stage truss")

# ============================================================================================ 9. Warden-77
LOOKS.update({
    "warden": "a hulking security mech standing guard at a corporate checkpoint in the rain, its single red eye sweeping "
              "the street, twin shoulder turrets tracking a passing figure",
    "warden_2": "the same mech planted in a plaza with its legs braced and every turret deployed, red laser sights crossing "
                "the whole square in a grid",
    "warden_3": "the mech grown into a fortress of armour plates and turrets towering over a locked-down district, "
                "searchlights stabbing up into the clouds",
})
W.unit("patrol_bot", "Patrol Bot", 1, 1, 3, [SENTRY], "", [], "common", ["construct"],
       "a small wheeled patrol robot with a flashing blue light and a stubby taser arm")
W.unit("auto_turret", "Auto-Turret", 2, 1, 5, [SENTRY], "", [], "common", ["construct"],
       "a squat ceiling-mounted auto-turret folded down on a pole, its red sight glowing")
W.spell("lockdown_protocol", "Lockdown Protocol", 2, "fast", "Stun an enemy. Draw 1.", [stun("chosen"), draw(1)], "common",
        "heavy steel shutters slamming down across a neon shopfront as red lights spin", target="enemy_unit")
W.unit("barricade_drone", "Barricade Drone", 3, 2, 5, [SENTRY, "tough"], "", [], "rare", ["construct"],
       "a heavy crowd-control drone with a shield plate and two stun cannons hovering over a crowd")
W.landmark("perimeter_grid", "Perimeter Grid", 2, "Round Start: Grant your allies +0|+1. When your opponent plays a "
           "unit, deal 1 to it.", [ab("round_start", [perm("all_allies", 0, 1)]),
                                   ab("enemy_plays", [dmg("event_unit", 1), ctr("shots")], cond=UNIT)], "rare",
           "a fence of red laser beams strung between steel posts across a dark corporate plaza")
W.unit("heavy_sentinel", "Heavy Sentinel", 6, 5, 8, [SENTRY, "challenger"], "", [], "epic", ["construct"],
       "a colossal corporate sentinel mech with a cannon arm, stepping over parked cars on patrol")
W.spell("kill_zone", "Kill Zone", 4, "slow", "Deal 1 to all enemies. Grant your allies with Sentry +1|+1.",
        [dmg("all_enemies", 1), perm("all_allies", 1, 1, with_keyword=SENTRY)], "epic",
        "a crossfire of red tracer lines from a ring of turrets meeting in the centre of a square",
        champion_spell_of=k("warden"))
warden = forms("warden", ["Warden-77", "Warden-77, Perimeter Lock", "Warden-77, Total Lockdown"], 3, [(2, 5), (3, 6), (4, 8)],
               [[SENTRY], [SENTRY, "tough"], [SENTRY, "tough"]],
               ["Level up: your Sentries have fired 6 times.",
                "When your opponent plays a unit, deal 1 more to it. Level up: your Sentries have fired 15 times.",
                "When your opponent plays a unit, deal 1 more to it and Stun it."],
               [[], [ab("enemy_plays", [dmg("event_unit", 1)], cond=UNIT)],
                [ab("enemy_plays", [dmg("event_unit", 1), stun("event_unit")], cond=UNIT)]],
               (6, 15), "shots", ["construct"])
W.champion(
    key="warden", name="Warden-77", title="the Sentry Mech", homeland="District Seven Checkpoint",
    desc="Warden-77 was built to guard one gate and was never told to stop. Its owners went bankrupt years ago. It "
         "still shoots at anything that tries to come through, and lately it has started choosing its own side.",
    look="a hulking bipedal security mech in chipped yellow-and-black hazard paint, a single round red eye, two shoulder "
         "turrets, a rain-streaked crowd shield arm and an old corporate number 77 stencilled on its chest",
    forms=warden, spell=k("kill_zone"), profile=("control", ["defence", "removal"], "beginner"),
    synergies=["bulwark", "removal"], subtypes=["construct"],
    deck={k("warden"): 2, k("kill_zone"): 2, k("patrol_bot"): 3, k("auto_turret"): 3, k("lockdown_protocol"): 3,
          k("barricade_drone"): 3, k("perimeter_grid"): 2, k("heavy_sentinel"): 2},
    ladder=[k("patrol_bot"), k("lockdown_protocol"), k("auto_turret"), k("barricade_drone")], level5=k("heavy_sentinel"),
    relic=("override_key", "Security Override Key"),
    relic_look="a heavy yellow-and-black security override key with a red glowing tip",
    stars=Champ(k("champ_warden"), ("Targeting Lens", 1, 2, ["challenger"]), sub="construct", stars={
        1: S("Watch Mode", "Game Start: Count 1 toward my level-up. Round Start: Grant your weakest ally Sentry.",
             GS(ctr("shots", 1)), RS(kw("weakest_ally", SENTRY), cond=ALLY_UP)),
        2: S("Spare Battery", "Game Start: Gain 1 mana gem and summon a Patrol Bot.", GS(gem(), summon(k("patrol_bot")))),
        3: S("Watch Mode III", "Game Start: Count 2 toward my level-up. Round Start: Grant your weakest ally and a random "
             "ally Sentry.", GS(ctr("shots", 2)), RS(kw("weakest_ally", SENTRY), kw("random_ally", SENTRY), cond=ALLY_UP)),
        4: S("Crossfire", "When your opponent casts a spell, deal 1 to the strongest enemy.",
             A("enemy_plays", dmg("strongest_enemy", 1), cond=[SPELL, ENEMY_UP])),
        5: S("Security Detail", "Your Construct allies have Sentry.", subs_get("construct", SENTRY)),
        6: S("Total Surveillance", "When your opponent plays a unit, it gets Vulnerable and -1|-0.",
             A("enemy_plays", kw("event_unit", "vulnerable"), buff("event_unit", -1, 0), cond=UNIT)),
    }),
    kit=dict(
        relic=R("When your opponent plays a unit, grant your weakest ally +0|+1.",
                ab("enemy_plays", [buff("weakest_ally", 0, 1)], cond=[UNIT, ALLY_UP])),
        mark3_meta=("Mark of the Sentry", "It never sleeps. It never blinks."),
        mark3=M3("When an enemy dies, grant your allies with Sentry +1|+0.",
                 ab("enemy_dies", [buff("all_allies", 1, 0, with_keyword=SENTRY)])),
        mark6=M6("Mark of the Lockdown", "Every door in the district closes at once.",
                 "Round Start: Deal 1 to all enemies and grant your allies with Sentry +0|+2.",
                 ab("round_start", [dmg("all_enemies", 1), buff("all_allies", 0, 2, with_keyword=SENTRY)]))),
    item=dict(key="motion_tracker", name="Motion Tracker", rarity="rare", text="Sentry.",
              look="a handheld motion tracker with a green radar sweep and red blips", arch="removal", keywords=[SENTRY]),
    star_motif="a single red mechanical eye inside crossed turret barrels",
    stories=[("The Gate", "Something is trying to get through Warden-77's gate in {adventure}.",
              "It doesn't get through. Nothing ever does."),
             ("Sentry", "In {adventure} Warden-77's turrets must catch every enemy that steps forward.",
              "Each one is met by a red light and a short, sharp answer."),
             ("New Orders", "A gang in {adventure} has hacked Warden-77 to guard their hideout.",
              "Warden decides it prefers the people the gang was robbing, and guards them instead."),
             ("Total Lockdown", "Warden-77 locks down all of {adventure}.",
              "Every street, every door, every rooftop. The district has never been so safe, or so quiet.")],
)
B = support("warden")
B.unit("checkpoint_bot", "Checkpoint Bot", 2, 1, 4, [SENTRY], "When summoned: Grant your weakest ally +0|+2.",
       [ab("on_summon", [perm("weakest_ally", 0, 2)])], "common", ["construct"],
       "a boxy checkpoint robot with a barrier arm and a scanner screen saying HALT")
B.spell("security_sweep", "Security Sweep", 3, "fast", "Deal 1 to all enemies. Draw 1.", [dmg("all_enemies", 1), draw(1)],
        "rare", "a sweeping red searchlight beam passing over a street as figures dive for cover")
B.unit("sentry_mech", "Sentry Mech", 4, 3, 6, [SENTRY], "When summoned: Stun the strongest enemy.",
       [ab("on_summon", [stun("strongest_enemy")], cond=ENEMY_UP)], "rare", ["construct"],
       "a two-legged sentry mech crouched behind a barricade with its cannon raised")
B.landmark("watchtower_cam", "Watchtower Camera", 2, "Round Start: Grant your allies with Sentry +0|+1.",
           [ab("round_start", [perm("all_allies", 0, 1, with_keyword=SENTRY)])], "common",
           "a tall pole of security cameras turning in the rain, red recording lights blinking")

# ============================================================================================ 10. Sev Arkady
LOOKS.update({
    "sev": "sitting in a dark room lit only by dozens of screens, each screen showing the same spreading green infection "
           "map of the city, a cold smile on his face",
    "sev_2": "standing in a server hall as green glowing code crawls up the walls and over the machines like mould, his "
             "hands in his pockets",
    "sev_3": "a towering figure in the sky made of green code and static, the city below him flickering as every "
             "screen and sign shows his face",
})
W.unit("malware_kid", "Malware Kid", 1, 1, 2, [PAYLOAD], "", [], "common", ["netrunner"],
       "a gleeful kid in a hood typing with one hand, a cartoon skull program bouncing on her screen")
W.unit("worm_drone", "Worm Drone", 2, 2, 3, [], "When summoned: Give the weakest enemy Virus.",
       [ab("on_summon", infect("weakest_enemy"), cond=ENEMY_UP)], "common", ["drone"],
       "a segmented snake-like drone with green glowing joints slithering along a power line")
W.spell("code_injection", "Code Injection", 1, "burst", "Give an enemy Virus. Draw 1.", infect("chosen") + [draw(1)], "common",
        "a needle of glowing green code piercing a chrome security robot's neck port", target="enemy_unit")
W.landmark("botnet_farm", "Botnet Farm", 2, "Round Start: Give a random enemy Virus.",
           [ab("round_start", infect("random_enemy"), cond=ENEMY_UP)], "rare",
           "a basement crammed with hijacked computers, every screen glowing the same sick green")
W.spell("ransomware", "Ransomware", 3, "fast", "Deal 1 to each enemy with Virus. Draw 1.",
        [dmg("all_enemies", 1, with_keyword=VIRUS), draw(1)], "rare",
        "a giant padlock of green code clamped over a corporate tower, a countdown timer ticking")
W.unit("black_ice", "Black ICE", 5, 5, 5, [PAYLOAD, "elusive"], "When summoned: Enemies with Virus get -1|-0.",
       [ab("on_summon", [buff("all_enemies", -1, 0, with_keyword=VIRUS)])], "epic", ["netrunner"],
       "a living security program shaped like a black serpent of ice and code coiling around a server tower")
W.spell("outbreak", "Outbreak", 4, "slow", "Give all enemies Virus. Draw 1.", infect("all_enemies", N("enemies")) + [draw(1)],
        "epic", "a map of the city with green infection spreading from street to street in seconds",
        champion_spell_of=k("sev"))
sev = forms("sev", ["Sev Arkady", "Sev, Pandemic Code", "Sev, Patient Zero"], 3, [(3, 4), (4, 5), (6, 6)],
            [[PAYLOAD], [PAYLOAD], [PAYLOAD, "elusive"]],
            ["When summoned: Give the strongest enemy Virus. Level up: you've Infected 4 times.",
             "Round Start: Give the strongest enemy Virus. Level up: you've Infected 12 times.",
             "Round Start: Give the strongest enemy Virus. Round End: Deal 1 to each enemy with Virus."],
            [[ab("on_summon", infect("strongest_enemy"), cond=ENEMY_UP)], [ab("round_start", infect("strongest_enemy"), cond=ENEMY_UP)],
             [ab("round_start", infect("strongest_enemy"), cond=ENEMY_UP),
              ab("round_end", [dmg("all_enemies", 1, with_keyword=VIRUS)])]],
            (4, 12), "infections", ["netrunner"])
W.champion(
    key="sev", name="Sev Arkady", title="Patient Zero", homeland="The Static Quarter",
    desc="Sev writes viruses the way other people write poems. His code doesn't break things at once: it settles in, "
         "makes them weaker every night, and quietly passes itself on to whatever stands next to them.",
    look="a pale gaunt man in his thirties with slicked-back black hair, sunken eyes lit green by screen glow, a thin "
         "smile, a long black coat over a high-collared shirt and fingers tattooed with lines of code",
    forms=sev, spell=k("outbreak"), profile=("control", ["removal"], "intermediate"),
    synergies=["removal", "lockdown"], subtypes=["netrunner"],
    deck={k("sev"): 2, k("outbreak"): 2, k("malware_kid"): 3, k("worm_drone"): 3, k("code_injection"): 3,
          k("botnet_farm"): 2, k("ransomware"): 3, k("black_ice"): 2},
    ladder=[k("malware_kid"), k("code_injection"), k("worm_drone"), k("black_ice")], level5=k("botnet_farm"),
    relic=("thumb_drive", "Cracked Thumb Drive"),
    relic_look="a cracked translucent thumb drive leaking glowing green code like smoke",
    stars=Champ(k("champ_sev"), ("Infected Drive", 1, 1, ["elusive"]), sub="netrunner", stars={
        1: S("Seed File", "Game Start: Count 1 toward my level-up. Round Start: Give the weakest enemy Virus.",
             GS(ctr("infections", 1)), RS(*infect("weakest_enemy"), cond=ENEMY_UP)),
        2: S("Spam Mail", "Game Start: Gain 1 mana gem and create a Code Injection in hand.", GS(gem(), create(k("code_injection")))),
        3: S("Seed File III", "Game Start: Count 2 toward my level-up. Round Start: Give the weakest and the strongest enemy "
             "Virus.", GS(ctr("infections", 2)), RS(*(infect("weakest_enemy") + infect("strongest_enemy")), cond=ENEMY_UP)),
        4: S("Mutation", "When an enemy with Virus dies, grant your strongest ally +1|+1.",
             A("enemy_dies", buff("strongest_ally", 1, 1), cond=[has_kw(VIRUS), ALLY_UP])),
        5: S("Carrier Code", "Your Netrunner allies have Payload.", subs_get("netrunner", PAYLOAD)),
        6: S("Pandemic", "Round End: Enemies with Virus get -1|-1.", RE(buff("all_enemies", -1, -1, with_keyword=VIRUS))),
    }),
    kit=dict(
        relic=R("When you cast a spell, give a random enemy Virus.", ab("spell_cast", infect("random_enemy"), cond=ENEMY_UP)),
        mark3_meta=("Mark of Patient Zero", "It started with one bad file."),
        mark3=M3("When you summon a Netrunner, give the strongest enemy Virus.",
                 ab("ally_summoned", infect("strongest_enemy"), cond=[card_sub("netrunner"), ENEMY_UP])),
        mark6=M6("Mark of the Pandemic", "Every screen in the city shows the same face.",
                 "Round Start: Give all enemies Virus.", ab("round_start", infect("all_enemies", N("enemies")), cond=ENEMY_UP))),
    item=dict(key="rootkit", name="Rootkit", rarity="rare", text="Payload.",
              look="a tiny black data chip with a green skull glowing on it", arch="removal", keywords=[PAYLOAD]),
    star_motif="a green glowing skull made of crawling code in a cracked screen",
    stories=[("One Bad File", "Sev slips a single file into a machine in {adventure}.",
              "By the end of the week, every machine there is quietly working for him."),
             ("Virus", "In {adventure} Sev's code must weaken the enemy and spread from host to host.",
              "Night after night they grow weaker, and none of them know why."),
             ("The Antivirus", "A corporate security team in {adventure} is hunting Sev's code.",
              "He lets them catch an old version. It infects their own servers on the way home."),
             ("Patient Zero", "Sev releases everything he has ever written into {adventure}.",
              "The city flickers, coughs and goes green. Somewhere in the static, Sev is laughing.")],
)
B = support("sev")
B.unit("script_worm", "Script Worm", 2, 2, 3, [PAYLOAD], "", [], "common", ["drone"],
       "a tiny glowing green worm program crawling out of a cracked phone screen")
B.spell("firmware_rot", "Firmware Rot", 2, "fast", "Give an enemy Virus and -2|-0 this round.",
        infect("chosen") + [temp("chosen", -2, 0)], "common",
        "a chrome robot arm rusting and flaking as green code spreads over it", target="enemy_unit")
B.unit("botnet_zombie", "Botnet Zombie", 3, 3, 3, [], "When summoned: Enemies with Virus get -1|-0 this round.",
       [ab("on_summon", [temp("all_enemies", -1, 0, with_keyword=VIRUS)])], "rare", ["synth"],
       "a hijacked service android shuffling forward with green static in its eyes")
B.spell("system_purge", "System Purge", 5, "slow", "Deal 2 to each enemy with Virus. Draw 1.",
        [dmg("all_enemies", 2, with_keyword=VIRUS), draw(1)], "rare",
        "a bright green wave of deleting code wiping across a wall of screens")
