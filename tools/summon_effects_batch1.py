#!/usr/bin/env python3
"""Summon effects for keyword-only units (gameplay overhaul, Thomas 2026-12-06: more cards with play/summon effects;
before this 249 player units had keywords and nothing else).

Gives 94 of those units (base, Expansion 1, Worlds Beyond) and 25 Astralab court units a small "When summoned:" effect that fits their keywords and set, then trims a stat point
or two where the card would sit far above the power curve (tools/card_curve.py: at most CAP x curve, or the card's
old ratio when it was already higher). Cards that tests, tools or other cards name by id were left out, so engine
tests keep their numbers.

Edits the card JSON in place by id and only touches a card that still has no abilities, so it is safe to re-run
after a batch script rewrites a card file, including tools/astralab_court.py (re-run tools/card_wording.py --check
after it).

  python tools/summon_effects_batch1.py          apply
  python tools/summon_effects_batch1.py --dry    list what would change
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import card_curve as cc                      # noqa: E402
from card_power_pass import write_json       # noqa: E402

CAP = 1.35
MAX_CUT = 2
ASTRA_SLACK = 0.2    # the court cards were already tuned above the curve to match Thomas's packs; trim them less


def dmg(target, amount=1):
    return {"op": "damage", "target": target, "amount": amount}


def buff(target, p, h, duration="permanent", **kw):
    e = {"op": "buff", "target": target, "power": p, "health": h, "duration": duration}
    e.update(kw)
    return e


def kw(target, keyword, duration="permanent"):
    return {"op": "grant_keyword", "target": target, "keyword": keyword, "duration": duration}


def stacks(target, keyword, amount=1):
    return {"op": "add_stacks", "target": target, "keyword": keyword, "amount": amount}


def draw(n=1):
    return {"op": "draw", "amount": n}


def heal(target, amount):
    return {"op": "heal", "target": target, "amount": amount}


def create(card, count=1):
    e = {"op": "create", "card": card}
    if count != 1:
        e["count"] = count
    return e


def summon(card, count=1):
    e = {"op": "summon", "card": card}
    if count != 1:
        e["count"] = count
    return e


def iff(cond, effects):
    return [{"op": "sequence", "conditions": [cond], "effects": effects}]


def buff_hand(cards, p, h):
    return {"op": "buff_hand", "cards": cards, "power": p, "health": h}


def when(cond, effect):
    """A condition on one effect (the Astralab exporter translates these; it has no sequence op)."""
    return dict(effect, conditions=[cond])


SMALL_HAND = {"type": "compare", "left": {"count": "hand"}, "op": "<=", "right": 2}
HALF_NEXUS = {"type": "compare", "left": {"mul": [{"nexus": "own"}, 2]}, "op": "<=", "right": {"nexus_max": "own"}}
CHAMPION_OUT = {"type": "champion_on_board"}
ALLY_DIED = {"type": "counter_at_least", "counter": "allies_died", "value": 1}

# id -> (sentence after "When summoned: ", effects)
EFFECTS = {
    # ---------------------------------------------------------------- base
    "base:blade_initiate": ("Grant your champions +1|+0.", [buff("ally_champions", 1, 0)]),
    "base:burrow_tick": ("Give your weakest other ally Brood 1.", [stacks("weakest_other_ally", "brood")]),
    "base:cutpurse": ("If you have stolen a card this battle, grant me +1|+1.",
                      iff({"type": "counter_at_least", "counter": "cards_stolen", "value": 1}, [buff("self", 1, 1)])),
    "base:raw_levy": ("If you have a champion on the board, grant me +1|+0.", iff(CHAMPION_OUT, [buff("self", 1, 0)])),
    "base:votive_acolyte": ("Heal your Nexus 2.", [heal("own_nexus", 2)]),
    "base:war_drummer": ("Grant your champions +1|+1 this round.", [buff("ally_champions", 1, 1, "round")]),
    "base:gull_thief": ("The enemy discards the top card of their deck.", [{"op": "mill", "side": "enemy", "amount": 1}]),
    "base:ash_guard": ("Deal 1 to the weakest enemy.", [dmg("weakest_enemy")]),
    "base:bitter_contender": ("Grant your other allies with Rivalry +1|+0.",
                              [buff("other_allies", 1, 0, with_keyword="rivalry")]),
    "base:carrion_crow": ("Deal 1 to the weakest enemy.", [dmg("weakest_enemy")]),
    "base:charging_boar": ("Grant your strongest other ally +1|+0.", [buff("strongest_other_ally", 1, 0)]),
    "base:grieving_blade": ("If an ally has died this battle, grant me +1|+1.", iff(ALLY_DIED, [buff("self", 1, 1)])),
    "base:mirror_dancer": ("Grant me Quick Attack.", [kw("self", "quick_attack")]),
    "base:pocket_sage": ("Draw 1.", [draw()]),
    "base:reef_runner": ("Gain 1 spell mana.", [{"op": "gain_spell_mana", "amount": 1}]),
    "base:rooftop_lookout": ("Foresee 2.", [{"op": "foresee", "amount": 2}]),
    "base:runeblade_novice": ("Create a Spark in hand.", [create("base:spark")]),
    "base:saga_singer": ("Grant your champions +1|+1.", iff(CHAMPION_OUT, [buff("ally_champions", 1, 1)])),
    "base:seedling_sprite": ("Give your weakest other ally Bloom 1.", [stacks("weakest_other_ally", "bloom")]),
    "base:steppe_hound": ("Grant the weakest enemy Vulnerable this round.", [kw("weakest_enemy", "vulnerable", "round")]),
    "base:nightmare_foal": ("Give the weakest enemy Wither 1.", [stacks("weakest_enemy", "wither")]),
    "base:ashen_sworn": ("Grant your strongest other ally Challenger.", [kw("strongest_other_ally", "challenger")]),
    "base:edge_warden": ("Grant your allies with Oathbound +0|+1.", [buff("all_allies", 0, 1, with_keyword="oathbound")]),
    "base:feud_hound": ("Deal 1 to the strongest enemy.", [dmg("strongest_enemy")]),
    "base:heir_of_the_fallen": ("Heal your champions 2 and grant them +0|+2.",
                                [heal("ally_champions", 2), buff("ally_champions", 0, 2)]),
    "base:howling_vanguard": ("Grant your other allies +1|+0 this round.", [buff("other_allies", 1, 0, "round")]),
    "base:order_veteran": ("Create an Oathsworn Page in hand.", [create("base:oathsworn_page")]),
    "base:skittering_matron": ("Summon a Broodling.", [summon("base:broodling")]),
    "base:slagbreaker": ("Give your strongest other ally 2 Ember.", [stacks("strongest_other_ally", "ember", 2)]),
    "base:starlit_witness": ("Foresee 3.", [{"op": "foresee", "amount": 3}]),
    "base:thornwild_elk": ("Heal your Nexus 2.", [heal("own_nexus", 2)]),
    "base:tide_warden": ("Stun the weakest enemy.", [{"op": "stun", "target": "weakest_enemy"}]),
    "base:bone_picker": ("Kill each enemy with 1 Health or less.", [{"op": "execute", "amount": 1}]),
    "base:phantom_lancer": ("Summon a Wisp.", [summon("base:wisp")]),
    "base:sworn_challenger": ("Grant the strongest enemy Vulnerable.", [kw("strongest_enemy", "vulnerable")]),
    "base:vengeful_ironclad": ("Grant me +1|+0 for each ally that has died this battle, at most +3.",
                               [buff("self", {"min": [3, {"counter": "allies_died"}]}, 0)]),
    "base:wavebreaker_corsair": ("Filch 1 from the top of the enemy deck.", [{"op": "steal_card", "from": "deck", "amount": 1}]),
    "base:gnarlwood_sentinel": ("Give your allies Bloom 1.", [stacks("all_allies", "bloom")]),
    "base:avalanche_rider": ("Frostbite the strongest enemy.", [{"op": "frostbite", "target": "strongest_enemy"}]),
    "base:chronicle_warden": ("Draw 1.", [draw()]),
    "base:cinder_ram": ("Deal 2 to the strongest enemy.", [dmg("strongest_enemy", 2)]),
    "base:hive_tyrant": ("Summon a Broodling.", [summon("base:broodling")]),
    "base:last_standard": ("Grant your champions Challenger and +1|+1.",
                           [kw("ally_champions", "challenger"), buff("ally_champions", 1, 1)]),
    "base:dawn_choir": ("Heal all allies 3 and your Nexus 3.", [heal("all_allies", 3), heal("own_nexus", 3)]),
    "base:heartwood_giant": ("Give your other allies Bloom 1.", [stacks("other_allies", "bloom")]),
    "base:riptide_colossus": ("Recall the strongest enemy follower.", [{"op": "recall", "target": "strongest_enemy_follower"}]),
    # ---------------------------------------------------------------- Expansion 1
    "expansion1:inkblade_duelist": ("Create a Wet Ink in hand.", [create("expansion1:wet_ink")]),
    "expansion1:steppe_outrider": ("If you have attacked this round, grant me +1|+1.",
                                   iff({"type": "counter_at_least", "counter": "attacks_round", "value": 1}, [buff("self", 1, 1)])),
    "expansion1:hunt_sworn_ranger": ("Deal 1 to the weakest enemy. Add 1 Hunt.",
                                     [dmg("weakest_enemy"), {"op": "add_counter", "counter": "hunt", "amount": 1}]),
    "expansion1:rime_prowler": ("Frostbite the weakest enemy.", [{"op": "frostbite", "target": "weakest_enemy"}]),
    # ---------------------------------------------------------------- Worlds Beyond
    "beyond:bat_swarm": ("Heal your Nexus 1.", [heal("own_nexus", 1)]),
    "beyond:blossom_dancer": ("Grant your weakest other ally +1|+0.", [buff("weakest_other_ally", 1, 0)]),
    "beyond:brush_apprentice": ("The spells in your hand cost 1 less.", [{"op": "reduce_cost", "cards": "hand_spells", "amount": 1}]),
    "beyond:claim_staker": ("Create a Gold Nugget in hand.", [create("beyond:gold_nugget")]),
    "beyond:moonstruck_villager": ("Deal 1 to me.", [dmg("self")]),
    "beyond:orbiting_debris": ("Grant your strongest other ally +0|+2.", [buff("strongest_other_ally", 0, 2)]),
    "beyond:paper_kite": ("Foresee 2.", [{"op": "foresee", "amount": 2}]),
    "beyond:powder_monkey": ("Deal 1 to the weakest enemy.", [dmg("weakest_enemy")]),
    "beyond:rail_worker": ("The costliest card in your hand costs 1 less.",
                           [{"op": "reduce_cost", "cards": "costliest_hand_card", "amount": 1}]),
    "beyond:town_deputy": ("Grant the weakest enemy Vulnerable.", [kw("weakest_enemy", "vulnerable")]),
    "beyond:unbroken_colt": ("Grant your other allies +1|+0 this round.", [buff("other_allies", 1, 0, "round")]),
    "beyond:carapace_drone": ("Grant your weakest other ally Tough.", [kw("weakest_other_ally", "tough")]),
    "beyond:graveyard_mourner": ("Deal 1 to the weakest enemy.", [dmg("weakest_enemy")]),
    "beyond:jackal_priest": ("Heal your Nexus 2.", [heal("own_nexus", 2)]),
    "beyond:posse_rider": ("If you have a champion on the board, grant me +1|+1.", iff(CHAMPION_OUT, [buff("self", 1, 1)])),
    "beyond:sealing_apprentice": ("The weakest enemy gets -1|-0 this round.", [buff("weakest_enemy", -1, 0, "round")]),
    "beyond:smoke_runner": ("Foresee 2.", [{"op": "foresee", "amount": 2}]),
    "beyond:tomb_sphinx": ("Grant your weakest other ally +1|+1.", [buff("weakest_other_ally", 1, 1)]),
    "beyond:card_wardens_owl": ("Draw 1.", [draw()]),
    "beyond:charmed_cobra": ("Deal 1 to the strongest enemy.", [dmg("strongest_enemy")]),
    "beyond:longhorn_bull": ("Grant your other allies +1|+0 this round.", [buff("other_allies", 1, 0, "round")]),
    "beyond:night_priest": ("Give me 1 Sandglass.", [stacks("self", "beyond:sandglass")]),
    "beyond:runaway_mine_cart": ("Deal 2 to the weakest enemy.", [dmg("weakest_enemy", 2)]),
    "beyond:still_water_sentinel": ("Grant your other allies +0|+1.", [buff("other_allies", 0, 1)]),
    "beyond:strict_prefect": ("Stun the weakest enemy.", [{"op": "stun", "target": "weakest_enemy"}]),
    "beyond:tomb_guard": ("Create a Canopic Jar in hand.", [create("beyond:canopic_jar")]),
    "beyond:brute_drone": ("Deal 2 to the weakest enemy.", [dmg("weakest_enemy", 2)]),
    "beyond:crimson_seneschal": ("Drain 2 from the weakest enemy.", [{"op": "drain", "target": "weakest_enemy", "amount": 2}]),
    "beyond:crow_swarm": ("Summon a Carrion Crow.", [summon("beyond:carrion_crow")]),
    "beyond:ink_tiger": ("Create a Spark in hand.", [create("base:spark")]),
    "beyond:carrion_crow": ("Deal 1 to the weakest enemy.", [dmg("weakest_enemy")]),
    "beyond:spine_drone": ("Grant your weakest other ally Quick Attack.", [kw("weakest_other_ally", "quick_attack")]),
    "beyond:bronze_cat": ("Grant your strongest other ally +1|+1.", [buff("strongest_other_ally", 1, 1)]),
    "beyond:gnarled_stalker": ("Deal 1 to me and to the weakest enemy.", [dmg("self"), dmg("weakest_enemy")]),
    "beyond:grieving_widow": ("If an ally has died this battle, draw 1.", iff(ALLY_DIED, [draw()])),
    "beyond:night_watchman": ("Foresee 2.", [{"op": "foresee", "amount": 2}]),
    "beyond:sluice_digger": ("Draw 1.", [draw()]),
    "beyond:great_lioness": ("Deal 2 to the weakest enemy.", [dmg("weakest_enemy", 2)]),
    "beyond:mummified_bull": ("Heal all allies 2.", [heal("all_allies", 2)]),
    "beyond:pack_alpha": ("Deal 1 to all allies, then grant them +1|+0.", [dmg("all_allies"), buff("all_allies", 1, 0)]),
    "beyond:stone_lantern_guard": ("Heal your Nexus 3.", [heal("own_nexus", 3)]),
    "beyond:wailing_wraith": ("Deal 1 to the strongest enemy.", [dmg("strongest_enemy")]),
    "beyond:express_car": ("Draw 1.", [draw()]),
    "beyond:bell_tower_guardian": ("Grant your other allies +0|+1.", [buff("other_allies", 0, 1)]),
    # ---------------------------------------------------------------- Astralab court (Thomas 2026-12-06: the
    # Astralab packs get every overhaul change too). Only words tools/export_astralab.py can translate (no
    # sequence/add_counter), so the .astrapack exports carry the same effects. Units whose own keyword already
    # works when summoned (Anoint, Petrify, Doom, Despair, Strings, Hexcraft) are left alone.
    "astra_elight:banner_page": ("Grant your other allies +1|+0 this round.", [buff("other_allies", 1, 0, "round")]),
    "astra_elight:barefoot_novice": ("If your hand has 2 or fewer cards, grant me +1|+1.", [when(SMALL_HAND, buff("self", 1, 1))]),
    "astra_elight:font_keeper": ("Heal your Nexus 2.", [heal("own_nexus", 2)]),
    "astra_elight:oathsworn_militia": ("If your Nexus is at half health or less, grant me +1|+1.",
                                       [when(HALF_NEXUS, buff("self", 1, 1))]),
    "astra_elight:almoner": ("Grant the units in your hand +0|+1.", [buff_hand("hand_units", 0, 1)]),
    "astra_elight:bulwark_knight": ("Grant your other allies +0|+1.", [buff("other_allies", 0, 1)]),
    "astra_elight:mendicant_knight": ("Deal 2 to the strongest enemy.", [dmg("strongest_enemy", 2)]),
    "astra_elight:siege_veteran": ("Grant your other allies +1|+0.", [buff("other_allies", 1, 0)]),
    "astra_elight:choir_angel": ("Heal your Nexus 3.", [heal("own_nexus", 3)]),
    "astra_elight:unbroken_line": ("Grant your other allies +1|+1.", [buff("other_allies", 1, 1)]),
    "astra_elight:chrism_giant": ("Grant the units in your hand +1|+1.", [buff_hand("hand_units", 1, 1)]),
    "astra_rev:eternal_ember": ("Deal 1 to the weakest enemy.", [dmg("weakest_enemy")]),
    "astra_rev:nebula_larva": ("Grant the costliest unit in your hand +1|+1.", [buff_hand("costliest_hand_unit", 1, 1)]),
    "astra_rev:comet_hatchling": ("Draw 1.", [draw()]),
    "astra_rev:void_monk": ("Deal 1 to the strongest enemy.", [dmg("strongest_enemy")]),
    "astra_rev:mirror_knight": ("Grant your weakest other ally +0|+2.", [buff("weakest_other_ally", 0, 2)]),
    "astra_rev:stillness_warden": ("Stun the strongest enemy.", [{"op": "stun", "target": "strongest_enemy"}]),
    "astra_rev:sky_anchor": ("Grant your other allies +0|+2.", [buff("other_allies", 0, 2)]),
    "astra_rev:moon_leviathan": ("Grant the units in your hand +1|+1.", [buff_hand("hand_units", 1, 1)]),
    "astra_rev:the_last_star": ("Deal 2 to all enemies.", [dmg("all_enemies", 2)]),
    "astra_torment:spiteful_page": ("Deal 1 to both Nexuses.", [dmg("own_nexus"), dmg("enemy_nexus")]),
    "astra_torment:headsmans_guard": ("Deal 1 to the weakest enemy.", [dmg("weakest_enemy")]),
    "astra_torment:thorn_crowned_guard": ("Deal 1 to your Nexus and to all enemies.", [dmg("own_nexus"), dmg("all_enemies")]),
    "astra_torment:vengeful_knight": ("If your Nexus is at half health or less, grant me +2|+2.",
                                      [when(HALF_NEXUS, buff("self", 2, 2))]),
    "astra_torment:hooded_brute": ("Deal 1 to all enemies.", [dmg("all_enemies")]),
}


def ratio(scorer, c):
    scorer.cache.pop((c["id"], False), None)    # the scorer caches by id; score this version of the card
    return scorer.score(c)[0] / cc.curve(c)


def apply(dry):
    db = cc.Db()
    sc = cc.Scorer(db)
    changes = {}
    log = []
    for cid, (sentence, effects) in EFFECTS.items():
        c = db.cards.get(cid)
        if c is None:
            sys.exit("unknown card " + cid)
        if c.get("abilities"):
            continue
        old_ratio = ratio(sc, c)
        new = dict(c)
        new["abilities"] = [{"trigger": "on_summon", "effects": effects}]
        old_text = (c.get("text") or "").strip()
        new["text"] = (old_text + " " if old_text else "") + "When summoned: " + sentence
        cap = max(CAP, old_ratio)
        if cid.startswith("astra_"):
            cap += ASTRA_SLACK
        cuts = 0
        while ratio(sc, new) > cap and cuts < MAX_CUT:
            p, h = new.get("power", 0), new.get("health", 1)
            if p >= h and p > 1:
                new["power"] = p - 1
            elif h > 1:
                new["health"] = h - 1
            elif p > 1:
                new["power"] = p - 1
            else:
                break
            cuts += 1
        log.append("%-32s %d|%d -> %d|%d  %.2f -> %.2f  %s" % (cid, c.get("power", 0), c.get("health", 0), new.get("power", 0),
                                                              new.get("health", 0), old_ratio, ratio(sc, new), new["text"]))
        changes[cid] = new
    print("\n".join(log))
    print("%d units get a summon effect" % len(changes))
    if dry or not changes:
        return
    for path in sorted(set(os.path.join(cc.ROOT, db.where[cid]) for cid in changes)):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        for i, card in enumerate(data["cards"]):
            if card["id"] in changes:
                new = changes[card["id"]]
                card["abilities"] = new["abilities"]
                card["text"] = new["text"]
                card["power"] = new["power"]
                card["health"] = new["health"]
        write_json(path, data)


if __name__ == "__main__":
    apply("--dry" in sys.argv)
