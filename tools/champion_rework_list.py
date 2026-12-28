"""The ten weakest champions reworked (2026-12-28, Thomas: "Ok rework these champions", about the ten worst champions of
27 December: strong with all six stars, but weak with none to three, where a player starts).

Each lost for a reason of its own kit, so each kit gets an answer of its own on the champion's card (its first form
already), and tools/star_dynamic/rework_ten.py gives its first stars a unit to stand behind:

  Hulda      a hand full of Ingots and nobody to carry them      every Ingot you equip calls another smith
  Bridget    guns without anybody to hold them                   she arms your weakest ally by herself each round
  Thorvaxis  costs 7 and comes to a lost board                   his landing hits every enemy; his forms bring drakes
  Ul-Shen    copies the strongest enemy but leaves it standing   what he Studies shrinks, and the copy is cheaper
  Cyrene     Unweaves and Silences, but removes nothing          she Silences each round, and the Silenced shrink
  Ysmeine    a slow choir with no answer to the enemy board      every Crescendo hits all enemies
  Orla       every weapon on one unit                            the rack arms your strongest and your weakest ally
  Draxon     Grafts eat his own units                            a Graft brings a new Scrap Drone
  Pascal     only pays off with the right spell                  every spell hits the weakest enemy
  Dreadmaw   all attack, loses the race                          every hit on the enemy Nexus heals yours

Level-up counters, keywords, costs and token ids stay, and nothing is taken away (Thomas never wants a champion nerfed):
each form keeps what it did and gains. The patches go through tools/champion_buffs.py; a field an earlier list patched
too is applied there first, then here. Report docs/balance/rework_ten_2026-12-28.md.
"""
import copy

from champion_identity_list import STAMPED, ab, buff, counter, dmg, has_enemies

PATCHES = []   # (card id, path, before, after)


def put(cid, **fields):
    for path, value in fields.items():
        PATCHES.append((cid, path.replace("__", "."), STAMPED, value))


def add(cid, ability):
    """Appends an ability."""
    PATCHES.append((cid, "abilities.+", None, ability))


X1, BY, HB, EL, VW, AT, B = "expansion1:", "beyond:", "hellbreak:", "astra_elight:", "voidwar:", "astra_torment:", "base:"


def summon(card):
    return {"op": "summon", "card": card}


# ------------------------------------------------------------------------------------------ Hulda: the shift comes in
def _shift(smith):
    return ab("ally_equipped", [summon(X1 + smith)], [{"type": "event_card_is", "card": X1 + "ingot"}])


add(X1 + "hulda", _shift("smelting_apprentice"))
add(X1 + "hulda_2", _shift("smelting_apprentice"))
add(X1 + "hulda_3", _shift("slag_pit_worker"))
put(X1 + "hulda", text="When an enemy dies: I get +1|+0. Equip an Ingot: Summon a Smelting Apprentice. Level up: Smelt 3 Ingots.")
put(X1 + "hulda_2", text="Round Start: Create an Ingot. Equip one: Summon a Smelting Apprentice. Enemy dies: I get +1|+0. "
                         "Level up: Smelt 7.")
put(X1 + "hulda_3", text="When an enemy dies and Round Start: Create an Ingot. When you equip one: Summon a Slag Pit Worker.")

# ----------------------------------------------------------------------------------------- Bridget: the quartermaster
_ARM = ab("round_start", [{"op": "equip_from_hand", "target": "weakest_ally", "pick": "costliest", "subtype": "gun"}])
for form in ("bridget", "bridget_2", "bridget_3"):
    add(HB + form, _ARM)
put(HB + "bridget", text="Round Start: Your weakest ally takes a gun from hand. Equip a gun: 1 to the strongest enemy. "
                         "Level up: 3 guns.")
put(HB + "bridget_2", text="Round Start: Twinbore Pistols; your weakest ally takes a gun. Equip: 2 to the strongest enemy. Level "
                           "up: 7 guns.")
put(HB + "bridget_3", text="Equip a gun: 2 to the strongest enemy, 1 to all. Round Start: Twinbore Pistols; your weakest ally "
                           "takes a gun.")

# --------------------------------------------------------------------------------------------- Thorvaxis: the landing
add(BY + "thorvaxis", ab("on_summon", [dmg("all_enemies", 2)], has_enemies()))
for form in ("thorvaxis_2", "thorvaxis_3"):
    add(BY + form, ab("round_start", [summon(BY + "ridge_drake")]))
put(BY + "thorvaxis", text="When summoned: Deal 2 to all enemies, your other drakes get Everywhere +1|+1. Level up: 6 Wyrmcalls.")
put(BY + "thorvaxis_2", text="Attack: Other drakes +2|+0. Round Start: A Ridge Drake, costliest unit costs 1 less. Level "
                             "up: 12 Wyrmcalls.")
put(BY + "thorvaxis_3", text="Attack: Attackers +3|+0, Overwhelm this round. Round Start: A Ridge Drake, costliest unit in hand "
                             "costs 2 less.")

# -------------------------------------------------------------------------------------- Ul-Shen: what he reads shrinks


def _study(targets, n):
    """Round Start: a copy of each target that costs n less, then each target gets -n|-n."""
    out = []
    for t in targets:
        out += [{"op": "create_copy", "target": t}, counter("studied"), {"op": "reduce_cost", "cards": "newest_hand_card", "amount": n}]
    return [ab("round_start", out + [buff(t, -n, -n) for t in targets], has_enemies())]


put(BY + "ulshen", abilities=_study(["strongest_enemy"], 1),
    text="Round Start: Study again: that enemy gets -1|-1, the copy costs 1 less. Level up: you've Studied 4 enemies.")
put(BY + "ulshen_2", abilities=_study(["strongest_enemy"], 2),
    text="Round Start: Study the strongest enemy: it gets -2|-2, the copy costs 2 less. Level up: you've Studied 9.")
put(BY + "ulshen_3", abilities=_study(["strongest_enemy", "weakest_enemy"], 2),
    text="Round Start: Study the strongest and the weakest enemy: they get -2|-2, the copies cost 2 less.")

# ------------------------------------------------------------------------------------------------ Cyrene: the sentence
_SILENCE = [{"op": "silence", "target": "strongest_enemy"}, buff("reached", -2, -1), counter("unwoven")]
add(X1 + "cyrene", ab("round_start", _SILENCE, has_enemies()))
add(X1 + "cyrene_2", ab("round_start", _SILENCE, has_enemies()))
put(X1 + "cyrene_2", abilities__1__effects__0__amount=2)
put(X1 + "cyrene_3", abilities__1__effects__0__amount=2)
add(X1 + "cyrene_3", ab("round_start", [buff("strongest_enemy", -2, -1)], has_enemies()))   # the one just Silenced
put(X1 + "cyrene", text="When summoned: Create a Snip the Thread. Round Start: Silence the strongest enemy, -2|-1. "
                        "Level up: 3 Unweaves.")
put(X1 + "cyrene_2", text="Round Start: Snip the Thread; Silence the strongest enemy, -2|-1. Spells: 2 to it, 1 to Nexus. "
                          "Level up: 7 Unweaves.")
put(X1 + "cyrene_3", text="Round Start: A Fleeting Unweave; Silence the strongest enemy, -2|-1. Spells: 2 to all enemies, 1 to "
                          "their Nexus.")

# ------------------------------------------------------------------------------------- Ysmeine: the note that breaks glass


def _crescendo(n):
    sung = {"counter_steps": "crescendos", "every": 1}
    return ab("counter_added", [dmg("all_enemies", n)], [{"type": "compare", "left": sung, "op": ">=", "right": 1}])


add(EL + "ysmeine", _crescendo(2))
add(EL + "ysmeine_2", _crescendo(2))
add(EL + "ysmeine_3", _crescendo(3))
put(EL + "ysmeine", text="Round Start: Create a Fleeting Opening Note. Crescendo: Deal 2 to all enemies. Level up: Sing 2 "
                         "Crescendos.")
put(EL + "ysmeine_2", text="Round Start: Create a Fleeting Opening Note, I get +1|+1. Crescendo: 2 to all enemies. Level up: "
                           "Sing 5 Crescendos.")
put(EL + "ysmeine_3", text="Round Start: Create a Fleeting Opening Note and Rising Note in hand. Crescendo: Deal 3 to all enemies.")

# ------------------------------------------------------------------------------------------------ Orla: the whole rack
_TWO = [{"type": "compare", "left": {"count": "allies"}, "op": ">=", "right": 2}]
for form in ("orla", "orla_2", "orla_3"):
    for i, weapon in enumerate(("iron_edge", "hearthsteel_hammer", "oath_plate")):
        turn = {"type": "compare", "left": {"mod": [{"round": True}, 3]}, "op": "==", "right": (i + 1) % 3}
        add(B + form, ab("round_start", [{"op": "create", "card": B + weapon},
                                         {"op": "equip_from_hand", "target": "weakest_other_ally", "pick": "newest"}],
                         [turn] + copy.deepcopy(_TWO)))
put(B + "orla", text="Play: Create an Iron Edge. Round Start: The rack arms your strongest and weakest ally. Level up: equip "
                     "3 times.")
put(B + "orla_2", text="Round Start: Equipped allies +1|+1; the rack arms your strongest and weakest ally. Level up: equip 7 "
                       "times.")
put(B + "orla_3", text="Round Start: Equipped allies +2|+1; arm your strongest and weakest. Equip: Quick Attack, first a round "
                       "draws 1.")

# ------------------------------------------------------------------------------------------ Draxon: the line never stops
_DRONE = summon(VW + "scrap_drone")
for form in ("draxon", "draxon_2", "draxon_3"):
    add(VW + form, ab("ally_grafted", [_DRONE]))
put(VW + "draxon", text="Round Start: Summon a Scrap Drone. When you Graft: Summon another one. Level up: 4 Grafts.")
put(VW + "draxon_2", text="Round Start: Summon 2 Scrap Drones. Graft: The receiver gets +1|+1, summon a Scrap Drone. Level up: "
                          "11 Grafts.")
put(VW + "draxon_3", text="Round Start: Summon 2 Scrap Drones. Graft: The receiver gets +2|+2 and Overwhelm, summon a Scrap Drone.")

# --------------------------------------------------------------------------------------------- Pascal: any song will do
for form, n in (("pascal", 2), ("pascal_2", 2), ("pascal_3", 3)):
    add(X1 + form, ab("spell_cast", [dmg("weakest_enemy", n)], has_enemies()))
put(X1 + "pascal", text="When summoned: Reprise your last spell, costing 1 less. Spells: 2 to the weakest enemy. Level up: 3 "
                        "Reprises.")
put(X1 + "pascal_2", text="Summoned, Round Start: Reprise your last spell, 1 cheaper. Spells: 2 to the weakest enemy. Level "
                          "up: 6 Reprises.")
put(X1 + "pascal_3", text="Round Start: Reprise your last 2 spells, costing 1 less. Spells: I get +1|+0, 3 to the weakest enemy.")

# ----------------------------------------------------------------------------------------- Dreadmaw: it feeds on fright
for form, n in (("dreadmaw", 2), ("dreadmaw_2", 2), ("dreadmaw_3", 3)):
    add(AT + form, ab("ally_strikes_nexus", [{"op": "heal", "target": "own_nexus", "amount": n}]))
put(AT + "dreadmaw", text="Round Start: I get +1|+0. When an ally strikes their Nexus: Heal yours 2. Level up: 4 ally Nexus hits.")
put(AT + "dreadmaw_2", text="Round Start: Allies +1|+0. Nexus Strike: Terror allies +1|+1. Ally Nexus hits heal yours 2. Level up: "
                            "10 hits.")
put(AT + "dreadmaw_3", text="Round Start: Grant all allies +2|+0. You summon an ally: It gets Terror. Ally Nexus hits heal yours 3.")
