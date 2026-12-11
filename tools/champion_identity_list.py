"""Champion identity reworks (2026-12-11, Thomas: "check all the champions that are redundant and are basically the same
champions and change them up, like make them focus on tribal or have a different win con such as spell burn").

tools/kit_review.py fingerprints every champion by what its forms, champion spell, keywords and tokens do and lists the
near-twins (cosine of the fingerprints). The champions below shared their plan with another champion: "mark the
strongest enemy, grow when it dies", "Round Start: give every ally stacks", "Attack: attackers get +1|+0", "Round Start:
create a token", or the same hand-buff engine. Each one now has its own way to win or a tribe of its own:

  win conditions   Vexa (the Crowd crowns her: an alt win), Ourin (the Hourglass: survive to a late round and win),
                   Sev (deck wipe: Virus deaths wipe the enemy deck, an empty deck burns), Seratha (plague burn:
                   Contagion deaths hit the enemy Nexus), Glimmerscale (dragonfire: every Hoard Coin spent burns)
  tribes           Ada (lawmen: Bounties call Deputies, Lawmen grow), Hask (soldiers: recruits Soldiers from the deck),
                   Wren (beasts: a herd of Mustangs, Beasts stampede), Tsubaki (yokai: Foxfire per Yokai ally),
                   Xyra (brood: Spored deaths hatch Puffball Mites, Brood grow),
                   Daigo (samurai: every Samurai gets an extra Drumbeat each round)
  burn             Silas (every 2-3 Rounds his gang fires also hit the enemy Nexus; Brannoc keeps plain stacks)
  engines          Ilyth (cost cheat: the costliest unit in hand gets cheaper; Celestine keeps the hand buffs),
                   Jed (ramp: Gold Nuggets you play become mana gems; Mereku keeps the buffing Canopic Jars),
                   Velvetine (her charm lasts: the weakest enemy follower stays; Casimir keeps the puppets),
                   Gaurok (earthshaker: every Roar you count damages enemies, from a level-1 form that was blank)

Every level-up counter, pack keyword and token id stays, so stars, Marks, relics and the big-unit cards still fit.
Nothing gets weaker in sum (Thomas's Power Fantasy rule): each form trades its old effect for one at least as strong,
checked with tools/balance_sweep.py (docs/balance/champion_identity_2026-12-11.md).

The patches go through tools/champion_buffs.py (STAMPED: the old value is stored by `--stamp` in
tools/champion_identity_before.json), so they survive re-runs of the kit scripts the same way the buffs do.
"""

STAMPED = "<stamped>"
DELETE = "<delete>"
PATCHES = []   # (card id, path, STAMPED, new value)


def put(cid, **fields):
    for path, value in fields.items():
        PATCHES.append((cid, path.replace("__", "."), STAMPED, value))


def has_enemies():
    return [{"type": "compare", "left": {"count": "enemies"}, "op": ">=", "right": 1}]


def ab(trigger, effects, conditions=None, **extra):
    out = {"trigger": trigger, "effects": effects}
    if conditions:
        out["conditions"] = conditions
    out.update(extra)
    return out


def buff(target, p, h, duration="permanent", **kw):
    out = {"op": "buff", "target": target, "power": p, "health": h, "duration": duration}
    out.update(kw)
    return out


def counter(name, amount=1):
    return {"op": "add_counter", "counter": name, "amount": amount}


def dmg(target, amount, **kw):
    out = {"op": "damage", "target": target, "amount": amount}
    out.update(kw)
    return out


def has_kw(k):
    return {"type": "event_unit_has_keyword", "keyword": k}


def card_sub(s):
    return {"type": "event_card_subtype", "subtype": s}


def win(reason):
    return {"op": "win_game", "reason": reason}


# ---------------------------------------------------------------------------------------------- Vexa: the Crowd crowns
# Was: "Attack: attackers get Challenger" like a dozen aggro champions. Now every kill by any ally feeds the Crowd from
# her first form, and her last form wins the battle when the Crowd reaches 16 (aggro with a finish line of its own).
X1 = "expansion1:"
_ALLY_KILL_CROWD = ab("ally_kills", [counter("crowd")], [{"type": "event_is_other"}])
put(X1 + "vexa",
    text="Attack: Other attackers get Challenger this round. An ally kills an enemy: 1 Crowd. Level up: Crowd 4.",
    abilities=[ab("on_attack", [{"op": "grant_keyword", "target": "attacking_allies", "keyword": "challenger",
                                  "duration": "round"}]), _ALLY_KILL_CROWD])
put(X1 + "vexa_2",
    text="Attack: Attackers get +1|+1 and Challenger this round. An ally kills an enemy: 1 Crowd. Level up: 9 Crowd.",
    abilities=[ab("on_attack", [{"op": "grant_keyword", "target": "attacking_allies", "keyword": "challenger",
                                  "duration": "round"}, buff("attacking_allies", 1, 1, "round")]),
               _ALLY_KILL_CROWD])
put(X1 + "vexa_3",
    text="Attack: Attackers get Challenger, +2|+0 this round. Ally kills: 1 Crowd. Round Start: Rally. "
         "Crowd 16: You win.",
    abilities=[ab("on_attack", [{"op": "grant_keyword", "target": "attacking_allies", "keyword": "challenger",
                                  "duration": "round"}, buff("attacking_allies", 2, 0, "round")]),
               _ALLY_KILL_CROWD,
               ab("round_start", [{"op": "rally"}]),
               ab("counter_added", [win("The Crowd crowned Vexa")],
                  [{"type": "counter_at_least", "counter": "crowd", "value": 16}])])

# ------------------------------------------------------------------------------------------- Ourin: the Twelfth Hour
# Was: "Round Start: give allies stacks" (Daigo, Silas, Brannoc). Now the Hourglass is a clock: hold out long enough and
# Ourin wins at Round End. His first form wins from Round 12, the second from 10, the last from 8.
BY = "beyond:"


def _hour(n):
    return ab("round_end", [win("The Hourglass ran out for them")], [{"type": "round_at_least", "value": n}])


put(BY + "ourin",
    text="Round End: If it's Round 12 or later, you win. Level up: your Sandglass has struck 3 times.",
    abilities=[_hour(12)])
put(BY + "ourin_2",
    text="Round Start: Gain 1 more Sandglass. Round End: Round 10 or later: You win. "
         "Level up: Sandglass struck 12 times.",
    abilities=[ab("round_start", [{"op": "add_stacks", "target": "self", "keyword": BY + "sandglass", "amount": 1}]),
               _hour(10)])
put(BY + "ourin_3",
    text="Round Start: 1 more Sandglass for me and 1 for your other allies. Round End: If it's Round 8+, you win.",
    abilities=[ab("round_start", [{"op": "add_stacks", "target": "self", "keyword": BY + "sandglass", "amount": 1},
                                  {"op": "add_stacks", "target": "other_allies", "keyword": BY + "sandglass",
                                   "amount": 1}]),
               _hour(8)])

# ------------------------------------------------------------------------------------------------ Sev: deck wipe
# Was: "Round Start: a harmful keyword on the strongest enemy" (Odessa, Tsubaki, Xyra, Juno). Now Virus eats their
# deck: Sev wipes cards off the top of the enemy deck, and once it is empty her last form burns their Nexus.
_VIRUS = BY + "virus"


def _virus(target="strongest_enemy"):
    return [{"op": "grant_keyword", "target": target, "keyword": _VIRUS, "duration": "permanent"},
            counter("infections")]


def _wipe(n):
    return {"op": "mill", "amount": n, "side": "enemy"}


put(BY + "sev",
    text="When summoned: Virus the strongest enemy and wipe the top 2 cards of their deck. "
         "Level up: 4 Infected.",
    abilities=[ab("on_summon", _virus(), has_enemies()), ab("on_summon", [_wipe(2)])])
put(BY + "sev_2",
    text="Round Start: Virus the strongest enemy. A Virus enemy dies: Wipe the top 2 of their deck. "
         "Level up: 12 Infected.",
    abilities=[ab("round_start", _virus(), has_enemies()),
               ab("enemy_dies", [_wipe(2)], [has_kw(_VIRUS)])])
put(BY + "sev_3",
    text="Round Start: Virus the strongest enemy. A Virus enemy dies: Wipe 3. Round End: Empty enemy deck: 3 to "
         "their Nexus.",
    abilities=[ab("round_start", _virus(), has_enemies()),
               ab("enemy_dies", [_wipe(3)], [has_kw(_VIRUS)]),
               ab("round_end", [dmg("enemy_nexus", 3)],
                  [{"type": "compare", "left": {"count": "enemy_deck"}, "op": "<=", "right": 0}])])
# Outbreak keeps no mill: foes play it too, and foe decks hold no milling cards (balance pass 2026-12-06).

# --------------------------------------------------------------------------------------------- Seratha: plague burn
# Was: "mark an enemy, grow when it dies" (Vel'Zhar, Seskra, Ada, Harrow). Now every Contagion death hits the enemy
# Nexus, harder each form, and the plague jumps to another enemy.
AT = "astra_torment:"
_CONT = AT + "contagion"


def _contagion(target):
    return [{"op": "grant_keyword", "target": target, "keyword": _CONT, "duration": "permanent"},
            counter("contagion")]


put(AT + "seratha",
    text="When summoned: Contagion the strongest enemy. One dies: 1 to their Nexus, I get +1|+1. Level up: 6 spreads.",
    abilities=[ab("on_summon", _contagion("strongest_enemy"), has_enemies()),
               ab("enemy_dies", [dmg("enemy_nexus", 1), buff("self", 1, 1)], [has_kw(_CONT)])])
put(AT + "seratha_2",
    text="Round Start: Contagion a random enemy. One dies: 2 to their Nexus, allies +1|+0, it spreads. Level up: 14 spreads.",
    abilities=[ab("round_start", _contagion("random_enemy"), has_enemies()),
               ab("enemy_dies", [dmg("enemy_nexus", 2)] + _contagion("random_enemy"), [has_kw(_CONT)]),
               ab("enemy_dies", [buff("all_allies", 1, 0)], [has_kw(_CONT)])])
put(AT + "seratha_3",
    text="Round Start: The strongest and a random enemy get Contagion. One dies: 3 to their Nexus, allies +1|+1.",
    abilities=[ab("round_start", _contagion("strongest_enemy") + _contagion("random_enemy"), has_enemies()),
               ab("enemy_dies", [buff("all_allies", 1, 1), dmg("enemy_nexus", 3)] + _contagion("random_enemy"),
                  [has_kw(_CONT)])])

# -------------------------------------------------------------------------------------- Glimmerscale: dragonfire coins
# Was: "Round Start: create a token" (Jed's Gold Nuggets did the same job). Now every Hoard Coin she spends breathes
# fire at the enemy Nexus: a treasure-burn deck.
_COIN = BY + "hoard_coin"
_COIN_PLAYED = [{"type": "event_card_is", "card": _COIN}]
put(BY + "glimmerscale",
    text="When summoned: Create 2 Hoard Coins. Play a Hoard Coin: 1 to the enemy Nexus. "
         "Level up: 4 Hoard Coins spent.",
    abilities=[ab("on_summon", [{"op": "create", "card": _COIN, "count": 2}]),
               ab("card_played", [dmg("enemy_nexus", 1)], _COIN_PLAYED)])
put(BY + "glimmerscale_2",
    text="Round Start: Create a Hoard Coin. Play a Coin: 1 to the enemy Nexus and strongest enemy. Level up: 10 Coins spent.",
    abilities=[ab("round_start", [{"op": "create", "card": _COIN}]),
               ab("card_played", [dmg("enemy_nexus", 1), dmg("strongest_enemy", 1)], _COIN_PLAYED)])
put(BY + "glimmerscale_3",
    text="Round Start: Create a Hoard Coin. Play a Hoard Coin: 2 to the enemy Nexus. Attack: Allies +1|+0 per Coin "
         "in hand.",
    abilities=[ab("round_start", [{"op": "create", "card": _COIN}]),
               ab("card_played", [dmg("enemy_nexus", 2)], _COIN_PLAYED),
               ab("on_attack", [buff("attacking_allies", {"subtype_count": "hoard", "in": "hand"}, 0, "round")])])
put(BY + "glittering_breath",
    text="Create 2 Hoard Coins. Deal 1 to the enemy Nexus per Hoard Coin in your hand.",
    effects=[{"op": "create", "card": _COIN, "count": 2},
             dmg("enemy_nexus", {"subtype_count": "hoard", "in": "hand"})])
PATCHES.append((BY + "glittering_breath", "target", STAMPED, DELETE))

# ------------------------------------------------------------------------------------------------- Ilyth: cost cheat
# Was the same hand-buff engine as Mother Celestine (her last form's text was word for word Celestine's). Celestine
# keeps the stats; Ilyth now ripens the costliest unit in hand into a cheap early drop and the big ones land stronger.
AR = "astra_rev:"
put(AR + "ilyth",
    text="When summoned: Your costliest unit in hand costs 2 less. Level up: your Gestate units have grown 8 times.",
    abilities=[ab("on_summon", [{"op": "reduce_cost", "cards": "costliest_hand_unit", "amount": 2}])])
put(AR + "ilyth_2",
    text="Round Start: Your costliest unit in hand costs 1 less. Level up: your Gestate units have grown 20 times.",
    abilities=[ab("round_start", [{"op": "reduce_cost", "cards": "costliest_hand_unit", "amount": 1},
                                  counter("gestated")])])
put(AR + "ilyth_3",
    text="Round Start: Your costliest unit in hand costs 2 less. You summon a unit costing 6+: It gets +2|+2.",
    abilities=[ab("round_start", [{"op": "reduce_cost", "cards": "costliest_hand_unit", "amount": 2},
                                  counter("gestated")]),
               ab("ally_summoned", [buff("event_unit", 2, 2)],
                  [{"type": "compare", "left": {"event_cost": True}, "op": ">=", "right": 6}])])

# ---------------------------------------------------------------------------------------------- Ada: the posse (lawmen)
# Was: "Bounty the strongest enemy, I grow when it dies" (Harrow's Quarry; Quenna's gold). Now each Bounty collected
# swears in a Tin-Star Deputy (who posts the next Bounty) and the posse of Lawmen grows everywhere.
_BOUNTY = [{"op": "grant_keyword", "target": "strongest_enemy", "keyword": BY + "bounty", "duration": "permanent"},
           {"op": "grant_keyword", "target": "strongest_enemy", "keyword": "vulnerable", "duration": "permanent"}]
_BOUNTY_WEAK = [dict(e, target="weakest_enemy") for e in _BOUNTY]
_DEPUTY = {"op": "summon", "card": BY + "tin_star_deputy"}
_LAWMEN = buff("all_allies", 1, 1, with_subtype="lawman", everywhere=True)
put(BY + "ada",
    text="Round Start: Bounty the strongest enemy. A Bounty dies: Summon a Tin-Star Deputy, 1 gold. Level up: 3 Bounties.",
    abilities=[ab("round_start", _BOUNTY),
               ab("enemy_dies", [_DEPUTY, {"op": "gain_gold", "amount": 1}], [has_kw(BY + "bounty")])])
put(BY + "ada_2",
    text="Round Start: Bounty the strongest enemy. One dies: Summon a Deputy, Lawmen Everywhere +1|+1. Level up: 7 Bounties.",
    abilities=[ab("round_start", _BOUNTY),
               ab("enemy_dies", [_DEPUTY, _LAWMEN], [has_kw(BY + "bounty")])])
put(BY + "ada_3",
    text="Round Start: Bounty the strongest and weakest enemy. One dies: Summon a Deputy, Lawmen Everywhere +1|+1.",
    abilities=[ab("round_start", _BOUNTY + _BOUNTY_WEAK),
               ab("enemy_dies", [_DEPUTY, _LAWMEN], [has_kw(BY + "bounty")])])
# Posse Ride stays as it is: foes play it too (a Deputy in it lifted two foe decks over their curve line).

# ------------------------------------------------------------------------------------------- Hask: the drill yard
# Was: "Attack: other attackers get +1|+0" (Dagny, Wren, Tilda, Hallam...). Now he calls Soldiers out of the deck and
# drills the whole regiment: a Soldier tribe deck.
_RECRUIT = {"op": "recruit", "count": 1, "max_cost": 2, "subtype": "soldier"}
put(X1 + "hask",
    text="When summoned: Recruit a Soldier costing 2 or less. Attack: Your Soldiers get +1|+0 this round. "
         "Level up: 2 Drills.",
    abilities=[ab("on_summon", [_RECRUIT]),
               ab("on_attack", [buff("all_allies", 1, 0, "round", with_subtype="soldier")])])
put(X1 + "hask_2",
    text="Round Start: Recruit a Soldier costing 3 or less. Attack: Your Soldiers get +1|+1 this round. "
         "Level up: 5 Drills.",
    abilities=[ab("round_start", [dict(_RECRUIT, max_cost=3)]),
               ab("on_attack", [buff("all_allies", 1, 1, "round", with_subtype="soldier")])])
put(X1 + "hask_3",
    text="Round Start: Recruit 2 Soldiers costing 3 or less. Attack: Your Soldiers get +2|+1 this round.",
    abilities=[ab("round_start", [dict(_RECRUIT, count=2, max_cost=3)]),
               ab("on_attack", [buff("all_allies", 2, 1, "round", with_subtype="soldier")])])

# ---------------------------------------------------------------------------------------------- Wren: the herd (beasts)
# Was: "Attack: attackers get +X" like the other aggro twins. Now she drives a herd: Mustangs join every round and the
# Beasts are the ones that charge.
_MUSTANG = {"op": "summon", "card": BY + "wild_mustang"}
put(BY + "wren",
    text="When summoned: Summon a Wild Mustang. Level up: Stampede has charged 3 times.",
    abilities=[ab("on_summon", [_MUSTANG])])
put(BY + "wren_2",
    text="Round Start: Summon a Wild Mustang. Attack: Attacking Beasts get +1|+1 this round. "
         "Level up: 8 Stampedes.",
    abilities=[ab("round_start", [_MUSTANG]),
               ab("on_attack", [buff("attacking_allies", 1, 1, "round", with_subtype="beast")])])
put(BY + "wren_3",
    text="Round Start: Summon a Wild Mustang. Attack: Attacking Beasts get +2|+1 and Overwhelm this round.",
    abilities=[ab("round_start", [_MUSTANG]),
               ab("on_attack", [buff("attacking_allies", 2, 1, "round", with_subtype="beast"),
                                {"op": "grant_keyword", "target": "attacking_allies", "keyword": "overwhelm",
                                 "duration": "round", "with_subtype": "beast"}])])

# ------------------------------------------------------------------------------------- Tsubaki: the lantern procession
# Was: "Round Start: a harmful stack on the strongest enemy" (Odessa's Venom, Xyra's Spores). Now the fire grows with
# the procession: each Yokai ally adds Foxfire, and summoning a Yokai lights more.
_FOX = BY + "foxfire"
_YOKAI = {"max": [1, {"subtype_count": "yokai"}]}


def _fire(target, amount):
    return [{"op": "add_stacks", "target": target, "keyword": _FOX, "amount": amount},
            counter("foxfire_lit", amount)]


put(BY + "tsubaki",
    text="Round Start: Light 1 Foxfire on the strongest enemy per Yokai ally (at least 1). "
         "Level up: you've lit 8 Foxfire.",
    abilities=[ab("round_start", _fire("strongest_enemy", _YOKAI), has_enemies())])
put(BY + "tsubaki_2",
    text="Round Start: 1 Foxfire on every enemy. Another Yokai is summoned: 1 more on the strongest. Level up: 20 Foxfire.",
    abilities=[ab("round_start", _fire("all_enemies", 1), has_enemies()),
               ab("ally_summoned", _fire("strongest_enemy", 1),
                  has_enemies() + [{"type": "event_is_other"}, card_sub("yokai")])])
put(BY + "tsubaki_3",
    text="Round Start: Light Foxfire on every enemy, 1 per Yokai ally. You summon a Yokai: 1 Foxfire on every enemy.",
    abilities=[ab("round_start", _fire("all_enemies", _YOKAI), has_enemies()),
               ab("ally_summoned", _fire("all_enemies", 1),
                  has_enemies() + [{"type": "event_is_other"}, card_sub("yokai")])])

# ----------------------------------------------------------------------------------------------- Xyra: the hatchery
# Was: the third "harmful stacks on enemies" champion. Now Spored enemies hatch Brood: each one that dies summons a
# Puffball Mite (which spreads Spores again when it dies), and the Brood grow.
VW = "voidwar:"
_SPORES = VW + "spores"
_MITE = {"op": "summon", "card": VW + "puffball_mite"}
_BROOD = buff("all_allies", 1, 0, with_subtype="brood", everywhere=True)


def _spore(target):
    return {"op": "add_stacks", "target": target, "keyword": _SPORES, "amount": 1, "count_as": "spores_spread"}


put(VW + "xyra",
    text="Round Start: Spore the strongest and weakest enemy. A Spored one dies: Summon a Puffball Mite. Level up: 4 Spores.",
    abilities=[ab("round_start", [_spore("strongest_enemy"), _spore("weakest_enemy")], has_enemies()),
               ab("enemy_dies", [_MITE], [has_kw(_SPORES)])])
put(VW + "xyra_2",
    text="Round Start: Spore every enemy. A Spored enemy dies: Summon a Mite, Brood Everywhere +1|+0. Level up: 14 Spores.",
    abilities=[ab("round_start", [_spore("all_enemies")], has_enemies()),
               ab("enemy_dies", [_MITE, _BROOD], [has_kw(_SPORES)])])
put(VW + "xyra_3",
    text="Round Start: Spore every enemy. An enemy dies: Spore every enemy. Spored ones: Mite, Brood Everywhere +1|+0.",
    abilities=[ab("round_start", [_spore("all_enemies")], has_enemies()),
               ab("enemy_dies", [_spore("all_enemies")], has_enemies()),
               ab("enemy_dies", [_MITE, _BROOD], [has_kw(_SPORES)])])


# ------------------------------------------------------------------------------------------- Silas: the shootout (burn)
# Was: "Round Start: give allies stacks, they spend them when they fight" like Daigo and Brannoc. Now every Round his
# gang fires also counts toward a shot at the enemy Nexus: a gunslinger who wins by Nexus burn.
_ROUNDS = BY + "rounds"


def _shots(every):
    steps = {"counter_steps": "shots_fired", "every": every}
    return ab("counter_added", [dmg("enemy_nexus", steps)],
              [{"type": "compare", "left": steps, "op": ">=", "right": 1}])


put(BY + "silas",
    text="When summoned: Load 3. Round Start: Load 2. Every 3 Rounds fired: 1 to the enemy Nexus. "
         "Level up: 6 Rounds fired.",
    abilities=[ab("on_summon", [{"op": "add_stacks", "target": "self", "keyword": _ROUNDS, "amount": 3}]),
               ab("round_start", [{"op": "add_stacks", "target": "self", "keyword": _ROUNDS, "amount": 2}]),
               _shots(3)])
put(BY + "silas_2",
    text="Round Start: Load 1 on every ally and 1 more on me. Every 2 Rounds fired: 1 to the enemy Nexus. "
         "Level up: 16 fired.",
    abilities=[ab("round_start", [{"op": "add_stacks", "target": "all_allies", "keyword": _ROUNDS, "amount": 1},
                                  {"op": "add_stacks", "target": "self", "keyword": _ROUNDS, "amount": 1}]),
               _shots(2)])
put(BY + "silas_3",
    text="Round Start: Load 2 on every ally. Every 2 Rounds your units fire: 1 to the enemy Nexus.",
    abilities=[ab("round_start", [{"op": "add_stacks", "target": "all_allies", "keyword": _ROUNDS, "amount": 2}]),
               _shots(2)])

# ---------------------------------------------------------------------------------------------- Daigo: the war band
# Was: the same "Round Start: stacks on every ally" as Silas and Brannoc. Now the drums beat loudest for Samurai: every
# Samurai gets an extra Drumbeat each round (a Samurai tribe deck; Daigo himself keeps his old count).
_DRUM = BY + "drumbeat"


def _beat(every, samurai):
    return ab("round_start", [{"op": "add_stacks", "target": "all_allies", "keyword": _DRUM, "amount": every},
                              {"op": "add_stacks", "target": "all_allies", "keyword": _DRUM, "amount": samurai,
                               "with_subtype": "samurai"}])


put(BY + "daigo",
    text="Round Start: Beat 1 on every ally and 1 more on each Samurai. Level up: your allies spent 8 Drumbeats.",
    abilities=[_beat(1, 1)])
put(BY + "daigo_2",
    text="Round Start: Beat 2 on every ally and 1 more on each Samurai. Level up: allies spent 22 Drumbeats.",
    abilities=[_beat(2, 1)])
put(BY + "daigo_3",
    text="Round Start: Beat 2 on every ally and 2 more on each Samurai.",
    abilities=[_beat(2, 2)])

# -------------------------------------------------------------------------------------------- Velvetine: the charmer
# Was: "Round Start: take an enemy follower until Round End" like Casimir (and Nethryx). Casimir keeps the puppets that
# go home; Velvetine's charm lasts: from her second form the weakest enemy follower stays on her side for good.
HB = "hellbreak:"
_ROOM = {"type": "compare", "left": {"count": "enemies"}, "op": ">=", "right": 1}


def _charm():
    return ab("round_start", [{"op": "steal_unit", "target": "weakest_enemy_follower", "mark": HB + "bewitched"},
                              counter("units_borrowed")], [_ROOM])


put(HB + "velvetine_2",
    text="Round Start: Charm the weakest enemy follower for good and summon a Velvet Moth. Level up: Take 7 units.",
    abilities=[_charm(), ab("round_start", [{"op": "summon", "card": HB + "velvet_moth"}])])
put(HB + "velvetine_3",
    text="Round Start: Charm the weakest enemy follower for good, borrow the strongest till Round End, "
         "summon a Velvet Moth.",
    abilities=[_charm(),
               ab("round_start", [{"op": "steal_unit", "target": "strongest_enemy_follower", "until": "round_end",
                                   "mark": HB + "bewitched"}], [_ROOM]),
               ab("round_start", [{"op": "summon", "card": HB + "velvet_moth"}]),
               ab("you_steal", [buff("event_unit", 1, 0)])])

# -------------------------------------------------------------------------------------------------- Jed: the gold rush
# Was: "create a token each round, it buffs" like Mereku's Canopic Jars. Now Jed is real ramp: the Gold Nuggets you play
# turn into mana gems (every third from his first form, every second later), so his big Outlaws come down early.
_NUGGET = BY + "gold_nugget"
_PLAYED = ab("card_played", [counter("nuggets_played")], [{"type": "event_card_is", "card": _NUGGET}])


def _rush(every):
    steps = {"counter_steps": "nuggets_played", "every": every}
    return ab("counter_added", [{"op": "gain_gem", "amount": steps}],
              [{"type": "compare", "left": steps, "op": ">=", "right": 1}])


put(BY + "jed",
    text="Every 3 Gold Nuggets you play: Gain a mana gem. Level up: you've dug up 4 Gold Nuggets.",
    abilities=[_PLAYED, _rush(3)])
put(BY + "jed_2",
    text="Play a Gold Nugget: I get +1|+0. Every 2 you play: Gain a mana gem. Level up: you've dug up 9 Gold Nuggets.",
    abilities=[ab("card_played", [buff("self", 1, 0), counter("nuggets_played")],
                  [{"type": "event_card_is", "card": _NUGGET}]), _rush(2)])
put(BY + "jed_3",
    text="Play a Gold Nugget: Allies +1|+0. Every 2 you play: Gain a mana gem. Round Start: Dig up an extra Nugget.",
    abilities=[ab("card_played", [buff("all_allies", 1, 0), counter("nuggets_played")],
                  [{"type": "event_card_is", "card": _NUGGET}]), _rush(2),
               ab("round_start", [{"op": "create", "card": _NUGGET}])])

# ------------------------------------------------------------------------------------------ Gaurok: the earthshaker
# Was: "Round Start: allies +1|+0 this round", the plain aggro buff a dozen champions share, and a blank first form.
# Now every Roar you count also shakes the ground under the enemy: his Roar decks clear the enemy board as they buff.
_ROAR_STEPS = {"counter_steps": "roars", "every": 1}


def _quake(target):
    return ab("counter_added", [dmg(target, _ROAR_STEPS)], [{"type": "compare", "left": _ROAR_STEPS, "op": ">=",
                                                              "right": 1}])


put(BY + "gaurok",
    text="Each Roar you count: Deal 1 to the weakest enemy. Level up: you've Roared 4 times.",
    abilities=[_quake("weakest_enemy")])
put(BY + "gaurok_2",
    text="Round Start: Allies +1|+0 this round. Each Roar you count: 1 to the strongest enemy. Level up: 12 Roars.",
    abilities=[ab("round_start", [buff("all_allies", 1, 0, "round"), counter("roars")]),
               _quake("strongest_enemy")])
put(BY + "gaurok_3",
    text="Round Start: Allies +2|+1 this round and Quick Attack, Overwhelm or Tough. Each Roar: 1 to every enemy.",
    abilities=[ab("round_start", [buff("all_allies", 2, 1, "round"), counter("roars"),
                                  {"op": "choose_random", "options": [
                                      [{"op": "grant_keyword", "target": "all_allies", "keyword": k,
                                        "duration": "round"}] for k in ("quick_attack", "overwhelm", "tough")]}]),
               _quake("all_enemies")])

# ----------------------------------------------------------------------------- champion filters (themes, playstyle)
# The champions whose profile lives in tools/champion_profiles.py (Ourin, Ada, Wren, Tsubaki) are changed there.
put(X1 + "champ_vexa", themes=["alt_win", "growth"])
put(AT + "champ_seratha", themes=["removal", "death"])
put(BY + "champ_glimmerscale", themes=["engine", "spells"])
put(X1 + "champ_hask", themes=["swarm", "growth"])
put(VW + "champ_xyra", themes=["swarm", "removal"])
