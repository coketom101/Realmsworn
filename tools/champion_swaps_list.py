"""Champion playstyle swaps (2026-12-18, Thomas: "Yep do the swap").

The playstyle check of 18 Dec (thread "Check our champions cover LoR playstyles") found three broad playstyles none of
our champions plays and eight that only one champion plays in part. Ten champions that shared their plan with another
champion (by card text) take one of those styles. Only broad playstyles: every mechanic and every word is our own.

  Tamsin    Backlash: every 3 non-combat damage the enemy Nexus takes hits every enemy (spell pings punish the board)
  Vesna     Ash Ledger, her champion spell, burns 1 more for every Ledger cast this adventure (up to +4)
  Nerra     The Haul: after an ally strikes the enemy Nexus this round, allies summoned later that round get stronger
  Orla      The Weapon Rack: Round Start arms your strongest ally with the next weapon of a rotating set
  Hrodna    The finisher: her Attack bonus also grows with the damage the enemy Nexus has taken
  Dagny     Outriders: Round Start brings Ephemeral Steppe Outriders; her Attack buff gives Ephemeral riders more
  Lyss      The double: Attack sends a Phantom Decoy copy of her into the attack with her Power
  Vorath    He keeps the helpful keywords and stacks of everything he kills (strikes and devours)
  Abaket    Underdogs: attackers weaker than the strongest enemy get +2|+2 (her Temple Kittens most of all)
  Koharu    Dusk: units you play after your first card each round arrive stronger (Ilse plays the first card)

Every level-up counter, keyword and token id stays and nothing is taken away: each form only gains (Thomas's Power
Fantasy rule). Added abilities are appended (path "abilities.+"), whole texts and changed numbers are stamped in
tools/champion_identity_before.json by `python tools/champion_buffs.py --stamp`.
Report docs/balance/champion_swaps_2026-12-18.md.
"""

from champion_identity_list import STAMPED, ab, buff, counter, dmg

PATCHES = []   # (card id, path, before, after)


def put(cid, **fields):
    for path, value in fields.items():
        PATCHES.append((cid, path.replace("__", "."), STAMPED, value))


def add(cid, path, value):
    """Appends one entry to a list (an ability, an effect of an on_win list)."""
    PATCHES.append((cid, path + ".+", None, value))


B, X1, BY, VW = "base:", "expansion1:", "beyond:", "voidwar:"

# ------------------------------------------------------------------------------------------------- Tamsin: Backlash
# Was: "When you cast a spell, deal 1 to the enemy Nexus", the same spell ping as Saphiri. Now every bit of non-combat
# damage the enemy Nexus takes (her pings, burn spells, Shards) builds Backlash, and each 3 (2 at her last form) hits
# every enemy unit: her spell burn also clears the board.


def _backlash(every):
    steps = {"counter_steps": "backlash", "every": every}
    return [ab("enemy_nexus_damaged", [counter("backlash", {"event_amount": True})],
               [{"type": "damage_is_noncombat"}]),
            ab("counter_added", [dmg("all_enemies", steps)], [{"type": "compare", "left": steps, "op": ">=", "right": 1}])]


for cid, every in ((B + "tamsin", 3), (B + "tamsin_2", 3), (B + "tamsin_3", 2)):
    for a in _backlash(every):
        add(cid, "abilities", a)
put(B + "tamsin", text="Spell cast: 1 to the enemy Nexus. Each 3 non-combat damage it takes: 1 to all "
                       "enemies. Level up: 4 spells.")
put(B + "tamsin_2", text="Spell cast: 1 to their Nexus, a Ticking Shard. Each 3 non-combat damage there: 1 "
                         "to all enemies. Level up: 6 spells.")
put(B + "tamsin_3", text="Round Start: +1 spell mana. Spell cast: 2 to their Nexus, a Ticking Shard. Each 2 "
                         "non-combat damage there: 1 to all enemies.")

# ------------------------------------------------------------------------------------------- Vesna: the Burning Page
# Was: discard pings like Skarn. Now her champion spell Ash Ledger keeps every cast for the whole adventure: 1 more
# damage to every enemy for each Ledger cast before (up to +4), and discarding a Ledger to her engine counts too.
_LEDGER = {"counter": "ledger", "scope": "adventure"}
put(B + "ash_ledger",
    effects__1__amount={"add": [2, {"min": [_LEDGER, 4]}]},
    text="Discard your 2 cheapest. Deal 2 to all enemies, +1 per Ledger cast this adventure (max 6).")
add(B + "ash_ledger", "effects", {"op": "add_counter", "counter": "ledger", "amount": 1, "scope": "adventure"})
_LEDGER_BURNS = ab("card_discarded", [{"op": "add_counter", "counter": "ledger", "amount": 1, "scope": "adventure"}],
                   [{"type": "event_card_is", "card": B + "ash_ledger"}])
for cid in (B + "vesna", B + "vesna_2", B + "vesna_3"):
    add(cid, "abilities", _LEDGER_BURNS)
put(B + "vesna", text="When you discard a card, deal 1 to the weakest enemy. A discarded Ash Ledger still "
                      "grows. Level up: 5 discards.")
put(B + "vesna_2", text="Discard: 2 to the weakest enemy. Round Start: Discard cheapest, draw 1. Discarded "
                        "Ash Ledgers grow. Level up: 9 discards.")
put(B + "vesna_3", text="Discard: 2 to the weakest enemy, 1 to their Nexus (Ash Ledger grows). Round Start: "
                        "Discard your cheapest, draw 2.")

# ---------------------------------------------------------------------------------------------- Nerra: the Haul
# Was: "allies strike the Nexus, Rally", as Tavi's first form. Now a Nexus strike is a raid: once an ally has struck
# the enemy Nexus this round, every ally summoned later that round arrives with a share of the haul.


def _haul(p, h, extra=None):
    effects = [buff("event_unit", p, h)] + (extra or [])
    return ab("ally_summoned", effects, [{"type": "compare", "left": {"counter": "nexus_strikes_round"}, "op": ">=",
                                          "right": 1}])


add(B + "nerra", "abilities", _haul(1, 0))
add(B + "nerra_2", "abilities", _haul(1, 1))
add(B + "nerra_3", "abilities", _haul(2, 1))
put(B + "nerra", text="When an ally strikes the enemy Nexus, I get +1|+0 and later summons this round +1|+0. "
                      "Level up: 3 Nexus strikes.")
put(B + "nerra_2", text="Nexus Strike: Rally (once a round). After a Nexus strike, later summons this round "
                        "get +1|+1. Level up: 5 strikes.")
put(B + "nerra_3", text="Allies deal 1 more to the enemy Nexus. Nexus Strike: Rally, others Elusive (once a "
                        "round). Later summons +2|+1.")

# ----------------------------------------------------------------------------------------- Orla: the Weapon Rack
# Was: "equip allies, equipped allies grow", as Hessa. Now her rack turns every Round Start: Iron Edge, Hearthsteel
# Hammer, Oathbound Plate, then round again, each straight onto your strongest ally (it stays in hand without one).
_RACK = [B + "iron_edge", B + "hearthsteel_hammer", B + "oath_plate"]


def _rack(**create):
    """Round Start: the next weapon off the rack goes straight onto your strongest ally (a worn one goes back to hand)."""
    out = []
    for i, weapon in enumerate(_RACK):
        out.append(ab("round_start", [dict({"op": "create", "card": weapon}, **create),
                                      {"op": "equip_from_hand", "target": "strongest_ally", "pick": "newest"}],
                      [{"type": "compare", "left": {"mod": [{"round": True}, 3]}, "op": "==", "right": (i + 1) % 3}]))
    return out


for cid, create in ((B + "orla", {}), (B + "orla_2", {}), (B + "orla_3", {})):
    for a in _rack(**create):
        add(cid, "abilities", a)
put(B + "orla", text="Play: Create an Iron Edge. Round Start: Arm your strongest ally with the next rack "
                     "weapon. Level up: equip 3 times.")
put(B + "orla_2", text="Round Start: Equipped allies +1|+1, arm your strongest with the next rack weapon. "
                       "Level up: equip 7 times.")
put(B + "orla_3", text="Round Start: Equipped allies +2|+1; arm your strongest from the rack. Equip: "
                       "Quick Attack, first a round draws 1.")

# ------------------------------------------------------------------------------------------ Hrodna: the finisher
# Was: "attackers get +1|+0 per enemy", the attack buff a dozen champions share. Now she grows as the enemy Nexus
# falls: +1|+0 per enemy and +1|+0 per 4 damage the enemy Nexus has taken; at her last form a wounded Nexus calls a
# second attack each round.
_PER_ENEMY_AND_WOUND = {"add": [{"count": "enemies"},
                                {"div": [{"sub": [{"nexus_max": "enemy"}, {"nexus": "enemy"}]}, 4]}]}
put(X1 + "hrodna", abilities__0__effects__0__power=_PER_ENEMY_AND_WOUND,
    text="Attack: I get +1|+0 this round per enemy and per 4 damage the enemy Nexus has taken. Level up: "
         "Rampage deals 6.")
put(X1 + "hrodna_2", abilities__0__effects__0__power=_PER_ENEMY_AND_WOUND,
    text="Attack: +1|+0 per enemy and per 4 enemy Nexus damage. 5+ Power allies attack: Rampage. Level up: "
         "Rampage deals 16.")
put(X1 + "hrodna_3", abilities__0__effects__1__power=_PER_ENEMY_AND_WOUND,
    text="Attack: Attackers get Rampage, +1|+0 per enemy and per 4 enemy Nexus damage. Round Start: Rally if "
         "it is at half.")
add(X1 + "hrodna_3", "abilities", ab("round_start", [{"op": "rally"}], [
    {"type": "compare", "left": {"mul": [{"nexus": "enemy"}, 2]}, "op": "<=", "right": {"nexus_max": "enemy"}}]))

# ------------------------------------------------------------------------------------------ Dagny: the Outriders
# Was: "Attack: allies +1|+0", as Hask and Hallam. Now she leads a rolling column of Ephemeral riders: Round Start
# brings Steppe Outriders that ride once, and her Attack gives Ephemeral allies an extra share.
_OUTRIDER = X1 + "steppe_outrider"


def _outriders(n):
    return ab("round_start", [{"op": "summon", "card": _OUTRIDER, "count": n},
                              {"op": "grant_keyword", "target": "summoned", "keyword": "ephemeral",
                               "duration": "permanent"}])


_RIDERS_CHARGE = ab("on_attack", [buff("all_allies", 1, 1, "round", with_keyword="ephemeral")])
for cid, n in ((X1 + "dagny", 1), (X1 + "dagny_2", 1), (X1 + "dagny_3", 2)):
    add(cid, "abilities", _outriders(n))
    add(cid, "abilities", _RIDERS_CHARGE)
put(X1 + "dagny", text="Round Start: An Ephemeral Outrider. Attack: Allies +1|+0 this round, Ephemeral "
                       "+2|+1, a Gallop. Level up: 2 Gallops.")
put(X1 + "dagny_2", text="Round Start: An Ephemeral Outrider. Attack: Allies +1|+0, Ephemeral +2|+1, a "
                         "Gallop; Rally once a round. Level up: 4 Gallops.")
put(X1 + "dagny_3", text="Round Start: 2 Ephemeral Outriders. Attack: Allies +1|+1 (Ephemeral +2|+2); first "
                         "attack each round: Rally, draw 1.")

# ---------------------------------------------------------------------------------------------- Lyss: the double
# Was: Holograms from Nexus strikes only. Now each time she attacks, a Phantom Decoy copy of her rides in beside her with
# her Power (two at her last form): a shadow double that splits the blockers.


def _double(n):
    return ab("on_attack", [{"op": "volley", "card": VW + "phantom_decoy", "count": n,
                             "power": {"max": [0, {"sub": [{"stat": "power", "of": "self"}, 2]}]}}])


add(VW + "lyss", "abilities", _double(1))
add(VW + "lyss_2", "abilities", _double(1))
add(VW + "lyss_3", "abilities", _double(2))
put(VW + "lyss", text="Summon: Lock On the strongest enemy. Attack: A Decoy with my Power. Nexus Strike: A "
                      "Decoy. Level up: 4 Holograms.")
put(VW + "lyss_2", text="Round Start: Lock On the strongest. Attack: A Decoy with my Power. Nexus Strike: 2 "
                        "Decoys. Level up: 8 Holograms.")
put(VW + "lyss_3", text="Round Start: Lock On the strongest enemy, 2 Decoys. Attack: 2 Decoys with my Power. "
                        "Holograms +1|+0 Everywhere.")

# ------------------------------------------------------------------------------------------ Vorath: what he eats
# Was: devour + random mutation, as other growers. Now whatever he kills, by striking or by devouring, leaves him its
# helpful keywords and their stacks (never harmful ones or Ephemeral).
_KEEP = {"op": "inherit", "target": "self", "helpful": True}
_KEEP_DEVOURER = {"op": "inherit", "target": "event_unit", "helpful": True}
for cid in (VW + "vorath", VW + "vorath_2", VW + "vorath_3"):
    add(cid, "abilities", ab("on_kill", [_KEEP]))
add(VW + "vorath", "abilities.0.effects.0.on_win", _KEEP_DEVOURER)
add(VW + "vorath_2", "abilities.0.effects.0.on_win", _KEEP_DEVOURER)
add(VW + "vorath_3", "abilities.1.effects.0.on_win", _KEEP_DEVOURER)
put(VW + "vorath", text="Summon: Devour the weakest enemy follower. I keep the helpful keywords of what I "
                        "kill. Level up: 3 mutations.")
put(VW + "vorath_2", text="Attack: Devour the weakest enemy follower. I keep the helpful keywords of what I "
                          "kill. Level up: 6 mutations.")
put(VW + "vorath_3", text="Round Start: A random mutation. Attack: Devour the weakest enemy follower. I keep "
                          "helpful keywords of my kills.")

# ---------------------------------------------------------------------------------------------- Abaket: underdogs
# Was: Round Start token + team buff, as Tibbet. Now small cats punch up: any attacker with less Power than the strongest
# enemy gets +2|+1 this round (+3|+1, then +3|+2 later), her Temple Kittens first of all.


def _underdog(p, h):
    return ab("ally_attacks", [buff("event_unit", p, h, "round")],
              [{"type": "compare", "left": {"stat": "power", "of": "event_unit"}, "op": "<",
                "right": {"stat": "power", "of": "strongest_enemy"}}])


add(BY + "abaket", "abilities", _underdog(2, 2))
add(BY + "abaket_2", "abilities", _underdog(3, 1))
add(BY + "abaket_3", "abilities", _underdog(3, 2))
put(BY + "abaket", text="Attackers with less Power than the strongest enemy get +2|+2 this round. Level up: "
                        "allies Pounce 3 times.")
put(BY + "abaket_2", text="Round Start: A Temple Kitten. Attackers weaker than the strongest enemy get +3|+1 "
                          "this round. Level up: 10 Pounces.")
put(BY + "abaket_3", text="Round Start: A Temple Kitten, other allies +1|+0 this round. Attackers weaker "
                          "than the strongest enemy: +3|+2.")

# ---------------------------------------------------------------------------------------------- Koharu: Dusk
# Was: a blank first form and "play cards, grow" like other Tempo champions. Now she plays the late cards: a unit you
# play after your first card of the round (Dusk) arrives with +1|+0 (+1|+1 later). Ilse keeps the first card (Dawn).


def _dusk(p, h):
    return ab("ally_summoned", [buff("event_unit", p, h)],
              [{"type": "compare", "left": {"counter": "cards_played_round"}, "op": ">=", "right": 2}])


add(BY + "koharu", "abilities", _dusk(1, 0))
add(BY + "koharu_2", "abilities", _dusk(1, 1))
add(BY + "koharu_3", "abilities", _dusk(1, 1))
put(BY + "koharu", text="Allies summoned after your first card each round get +1|+0. Level up: you've built 4 Tempo.")
put(BY + "koharu_2", text="When you play a card, I get +1|+0 this round. Later summons each round get +1|+1. "
                          "Level up: 10 Tempo.")
put(BY + "koharu_3", text="Play a card: I get +1|+0, other allies +1|+0 this round once. Summons after your "
                          "first card each round +1|+1.")
