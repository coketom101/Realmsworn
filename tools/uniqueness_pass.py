"""Uniqueness pass (2026-12-07): rewrites relics and card items that read like another relic, item, Mark or star.

Thomas: "each of the star powers [relics, items] unique to the champion and very powerful ... reduce the amount of
repeats as possible". tools/uniqueness_check.py finds the repeats; this pass rewrites one side of each pair here,
by id, in whatever file holds the entry (generated fragments and hand-tuned JSON alike), guarded by the old text:
an entry is only rewritten while its text is still the old one, so a later hand edit is never overwritten. No
rewrite is weaker than what it replaces (Thomas's rule: never nerf).

Generators that write these entries call fix_entries() on their output (tools/make_items_batch2.py,
tools/relics_batch2.py), so re-running them keeps the new versions; the others (champions63 and worlds2 builders,
keywords_content2.py, hand-written base relics.json/items.json) are covered by re-running this script, which
tools/champions63/run_chain.sh does. Champion Marks and signature relics are rewritten in their kits instead
(tools/kits/, tools/champions63/, tools/worlds2/).

    python tools/uniqueness_pass.py           # apply to the content files
    python tools/uniqueness_pass.py --check   # exit 1 when an entry still has its old text (tests/test_uniqueness.py)
"""
import glob
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from relic_designs.dsl import (A, RS, RE, dmg, heal, buff, rbuff, kw, rkw, stacks, draw, create, summon, refill,  # noqa: E402
                               frost, stun, advance, cost, hand_buff, gold, stat, has_kw, card_type, card_sub, is_champ, counter)

ALL = "all_allies"


def cmp(left, op, right):
    return {"type": "compare", "left": left, "op": op, "right": right}


def not_(c):
    return {"type": "not", "condition": c}


EVENT_COST = {"event_cost": True}
HAS_ENEMY = cmp({"count": "enemies"}, ">=", 1)


def W(old, text, **fields):
    """A rewrite: the old text (guard), the new text and the fields to set (None removes a field)."""
    return {"old": old, "text": text, "fields": fields}


REWRITES = {
    # ---------- relics ----------
    "beyond:relic_starfall_shard": W(
        "Round Start: Deal 1 to the enemy Nexus.",
        "Round Start: Deal 1 to the weakest enemy and the enemy Nexus.",
        abilities=[RS(dmg("weakest_enemy", 1), dmg("enemy_nexus", 1))]),
    "base:relic_martyrs_brand": W(
        "When an ally survives damage, grant it +2|+2.",
        "Round Start: Grant all allies +1|+1, then deal 1 to them.",
        abilities=[RS(buff(ALL, 1, 1), dmg(ALL, 1))]),
    "beyond:relic_full_moon_locket": W(
        "When an ally survives damage, grant it +1|+1.",
        "When an ally survives damage, double its Power this round.",
        abilities=[A("ally_survives_damage", rbuff("event_unit", stat("power"), 0))]),
    "beyond:relic_neon_tattoo": W(
        "When you summon a champion, grant it Quick Attack.",
        "When you summon a champion, grant your other allies +1|+0 and Quick Attack this round.",
        abilities=[A("ally_summoned", rbuff("other_allies", 1, 0), rkw("other_allies", "quick_attack"),
                     c=[{"type": "event_card_is_champion"}])]),
    "beyond:relic_hull_plating": W(
        "When you summon a champion, grant it +0|+3.",
        "When your Nexus takes damage, heal your champions 3.",
        abilities=[A("nexus_damaged", heal("ally_champions", 3))]),
    "beyond:relic_spare_chrome": W(
        "When you summon a champion, grant it +1|+1.",
        "When your champion levels up, refill 3 mana.",
        abilities=[A("champion_levels_up", refill(3))]),
    "beyond:relic_moss_blanket": W(
        "When you summon a champion, grant it +0|+3.",
        "Round End: Heal all your allies 2.",
        abilities=[RE(heal(ALL, 2))]),
    "astra_rev:relic_incubator_stone": W(
        "Round Start: Grant the units in your hand +0|+1.",
        "When you draw a unit, grant it +1|+1.",
        abilities=[A("card_drawn", hand_buff("newest_hand_card", 1, 1), c=card_type("unit"))]),
    "base:relic_lurking_hourglass": W(
        "Round Start: Grant the units in your hand +1|+0.",
        "When you summon an ally, grant the units in your hand +1|+0.",
        abilities=[A("ally_summoned", hand_buff("hand_units", 1, 0))]),
    "astra_elight:relic_anointing_oil": W(
        "Round Start: Grant the costliest unit in your hand +1|+1.",
        "When you summon an ally that costs 4 or more, grant it Barrier this round and heal your Nexus 2.",
        abilities=[A("ally_summoned", rkw("event_unit", "barrier"), heal("own_nexus", 2),
                     c=cmp(stat("cost"), ">=", 4))]),
    "base:relic_patient_ledger": W(
        "Round Start: Grant the costliest unit in your hand +2|+2.",
        "When you summon an ally that costs 5 or more, draw 1. Once a round.",
        abilities=[A("ally_summoned", draw(1), c=cmp(stat("cost"), ">=", 5), once=1)]),
    "beyond:relic_titan_tooth": W(
        "Round Start: Grant your strongest ally +1|+1.",
        "When an ally with 6 or more Power attacks, deal 1 to all enemies.",
        abilities=[A("ally_attacks", dmg("all_enemies", 1), c=cmp(stat("power"), ">=", 6))]),
    "beyond:relic_prize_plush": W(
        "When an ally dies, grant your strongest ally +0|+2.",
        "When an ally dies, deal 1 to a random enemy.",
        abilities=[A("ally_dies", dmg("random_enemy", 1), c=HAS_ENEMY)]),
    "expansion1:relic_greywall_brick": W(
        "When an ally blocks, grant it +0|+2.",
        "When an ally blocks, heal it 3 and grant it +0|+2.",
        abilities=[A("ally_blocks", heal("event_unit", 3), buff("event_unit", 0, 2))]),
    "beyond:relic_vigil_candle": W(
        "When an ally blocks, grant it +1|+1.",
        "When an ally blocks, grant it +1|+1 and Tough this round.",
        abilities=[A("ally_blocks", buff("event_unit", 1, 1), rkw("event_unit", "tough"))]),
    "base:relic_scar_salve": W(
        "When an ally survives damage, grant it +1|+0 and heal your Nexus 1.",
        "When an ally survives damage, heal it 2 and heal your Nexus 1.",
        abilities=[A("ally_survives_damage", heal("event_unit", 2), heal("own_nexus", 1))]),
    "beyond:relic_psi_headband": W(
        "When you summon an ally, the strongest enemy gets -1|-0 this round.",
        "When you cast a spell, the strongest enemy gets -1|-0 this round.",
        abilities=[A("spell_cast", rbuff("strongest_enemy", -1, 0))]),
    "beyond:relic_veil_of_the_desert": W(
        "When you summon an ally, the strongest enemy gets -1|-0.",
        "When you summon an ally, the weakest enemy gets -1|-1.",
        abilities=[A("ally_summoned", buff("weakest_enemy", -1, -1), c=HAS_ENEMY)]),
    "base:relic_tinderbox": W(
        "When you discard a card, deal 2 to the enemy Nexus.",
        "When you discard a card, deal 1 to all enemies.",
        abilities=[A("card_discarded", dmg("all_enemies", 1))]),
    "astra_torment:relic_strings_of_dominion": W(
        "Round Start: Take the weakest enemy follower until Round End.",
        "Round Start: Take a random enemy follower with 3 or less Power until Round End.",
        abilities=[RS({"op": "steal_unit", "target": "random_enemy_follower", "until": "round_end", "max_power": 3})]),
    "beyond:relic_lava_horn": W(
        "When you summon an ally with Roar, grant it +1|+0.",
        "When an ally with Roar attacks, deal 1 to the enemy Nexus.",
        abilities=[A("ally_attacks", dmg("enemy_nexus", 1), c=has_kw("beyond:roar"))]),
    "expansion1:relic_mirelight_veil": W(
        "Round Start: Grant your weakest ally Elusive this round and +1|+0.",
        "When an Elusive ally strikes the enemy Nexus, heal your Nexus 2.",
        abilities=[A("ally_strikes_nexus", heal("own_nexus", 2), c=has_kw("elusive"))]),
    "beyond:relic_gold_rush_claim": W(
        "Round Start: Create a Fleeting Gold Nugget in hand.",
        "When you play a Gold Nugget, gain 3 gold and grant your strongest ally +1|+1.",
        abilities=[A("card_played", gold(3), buff("strongest_ally", 1, 1),
                     c={"type": "event_card_is", "card": "beyond:gold_nugget"})]),
    "beyond:relic_brood_ember": W(
        "When an allied countdown ends, grant your Drakes +1|+0.",
        "When you summon a Drake, advance your landmarks 1.",
        abilities=[A("ally_summoned", advance(1), c=card_sub("drake"))]),
    "base:relic_rising_tide_gauge": W(
        "Round Start: Grant your strongest ally +1|+1.",
        "Round End: Heal your strongest ally 3 and grant it +1|+1.",
        abilities=[RE(heal("strongest_ally", 3), buff("strongest_ally", 1, 1))]),
    "base:relic_war_horn": W(
        "When an ally survives damage, grant it +2|+0.",
        "When an ally survives damage, grant your other allies +1|+1 this round.",
        abilities=[A("ally_survives_damage", rbuff("other_allies", 1, 1))]),
    "base:relic_grief_token": W(
        "When an ally dies, grant your champions +2|+2.",
        "When a follower ally dies, create a Fleeting copy of it in hand.",
        abilities=[A("ally_dies", {"op": "copy_to_hand", "fleeting": True},
                     c=not_({"type": "event_card_is_champion"}))]),
    "base:relic_starchart_globe": W(
        "When you Foresee, grant your strongest ally +1|+1.",
        "When you Foresee, grant the units in your hand +1|+0.",
        abilities=[A("foreseen", hand_buff("hand_units", 1, 0))]),
    "base:relic_scribes_candle": W(
        "Round Start: Create a Fleeting Spark in hand.",
        "When you cast your second spell each round, create a Fleeting Spark in hand.",
        abilities=[A("spell_cast", create("base:spark", fleeting=True), c=cmp({"counter": "spells_cast_round"}, "==", 2))]),
    "beyond:relic_taiko_mallet": W(
        "When you summon a champion, grant it 2 Drumbeat.",
        "When an ally with Drumbeat attacks, grant your attacking allies +1|+0 this round.",
        abilities=[A("ally_attacks", rbuff("attacking_allies", 1, 0), c=has_kw("beyond:drumbeat"))]),
    "beyond:relic_sheriffs_badge": W(
        "When an ally kills a unit, grant it +1|+1.",
        "When an ally kills a unit, gain 5 gold.",
        abilities=[A("ally_kills", gold(5))]),
    "base:relic_rally_whistle": W(
        "When you summon an ally, grant it +2|+0 this round.",
        "When you summon an ally, grant it +1|+0 and Quick Attack this round.",
        abilities=[A("ally_summoned", rbuff("event_unit", 1, 0), rkw("event_unit", "quick_attack"))]),
    "beyond:relic_hourglass_of_sand": W(
        "Round Start: Give your strongest ally 1 Sandglass.",
        "Round End: Give every ally with Sandglass 1 more Sandglass.",
        abilities=[RE(dict(stacks(ALL, "beyond:sandglass", 1), with_keyword="beyond:sandglass"))]),
    "beyond:relic_quarantine_seal": W(
        "Round End: Enemies with Virus get -1|-0 for good.",
        "Round End: Deal 1 to each enemy with Virus.",
        abilities=[RE(dmg("all_enemies", 1, with_keyword="beyond:virus"))]),

    # ---------- card items ----------
    "expansion1:item_sea_glass_charm": W(
        "When summoned: Heal your Nexus 2.",
        "When summoned: Heal all your allies 2 and heal your Nexus 1.",
        abilities=[A("on_summon", heal(ALL, 2), heal("own_nexus", 1))]),
    "astra_elight:item_overflowing_chalice": W(
        "When summoned: Heal your Nexus 4.",
        "When summoned: Heal your Nexus 4. Round End: Heal your Nexus 1.",
        abilities=[A("on_summon", heal("own_nexus", 4)), RE(heal("own_nexus", 1))]),
    "astra_rev:item_echo_charm": W(
        "Last Breath: Draw 1.",
        "Last Breath: Draw 1 and grant the units in your hand +1|+0.",
        abilities=[A("on_death", draw(1), hand_buff("hand_units", 1, 0))]),
    "astra_rev:item_long_night_lantern": W(
        "Round Start: Grant your strongest ally +1|+1.",
        "Round Start: Grant your strongest ally Elusive this round and +1|+1.",
        abilities=[RS(rkw("strongest_ally", "elusive"), buff("strongest_ally", 1, 1))]),
    "astra_rev:item_void_shard": W(
        "When summoned: Deal 2 to the strongest enemy.",
        "When summoned: Deal 2 to the strongest enemy and 1 to the enemy Nexus. Add 1 Void Shard.",
        abilities=[A("on_summon", dmg("strongest_enemy", 2), dmg("enemy_nexus", 1), counter("void", 1))]),
    "astra_rev:item_ash_urn": W("Petrify.", "+0|+2 and Petrify.", health=2),
    "astra_rev:item_gestation_pod": W("Gestate.", "+1|+1 and Gestate.", power=1, health=1),
    "astra_rev:item_balance_weight": W("Tough. +0|+2.", "+0|+4 and Tough.", health=4),
    "beyond:item_dermal_plating": W("+0|+2 and Tough.", "+1|+2 and Tough.", power=1),
    "beyond:item_abduction_beam": W("Abduct.", "+1|+0 and Abduct.", power=1),
    "beyond:item_sun_disk": W("Solar.", "+1|+1 and Solar.", power=1, health=1),
    "base:item_heirloom_pommel": W("+1|+1. Costs 1 less.", "+2|+1. Costs 1 less.", power=2),
    "base:item_leviathan_pearl": W(
        "When summoned: Give me Bloom 2.",
        "When summoned: Give me Bloom 2 and give your other allies Bloom 1.",
        abilities=[A("on_summon", stacks("self", "bloom", 2), stacks("other_allies", "bloom", 1))]),
    "beyond:item_graduation_crown": W(
        "When I level up: Grant your allies +2|+2.",
        "When I level up: Grant your allies +2|+2 and Barrier this round.",
        abilities=[A("champion_levels_up", buff(ALL, 2, 2), rkw(ALL, "barrier"),
                     c=[not_({"type": "event_is_other"})])]),
    "expansion1:item_safety_lever": W(
        "When I attack: Grant me +2|+0 this round.",
        "When I attack: Grant me +2|+0 and Overwhelm this round.",
        abilities=[A("on_attack", rbuff("self", 2, 0), rkw("self", "overwhelm"))]),
    "expansion1:item_black_wax_seal": W(
        "When summoned: Advance your landmarks 1.",
        "When summoned: Advance your landmarks 1 for each other ally you have.",
        abilities=[A("on_summon", advance({"sub": [{"count": "allies"}, 1]}), {"op": "add_counter", "counter": "rite", "amount": 1})]),
    "beyond:item_signal_booster": W(
        "When summoned: Advance your landmarks 1.",
        "When I attack: Advance your landmarks 1.",
        abilities=[A("on_attack", advance(1))]),
    "beyond:item_golden_revolver": W(
        "When summoned: Give me Rounds 6.",
        "When summoned: Give me Rounds 4. When I kill a unit: Give me Rounds 2.",
        abilities=[A("on_summon", stacks("self", "beyond:rounds", 4)), A("on_kill", stacks("self", "beyond:rounds", 2))]),
    "expansion1:item_grafting_knife": W(
        "When summoned: Graft your weakest other ally into me.",
        "When summoned: Graft your strongest other ally into me.",
        abilities=[A("on_summon", {"op": "graft", "target": "strongest_other_ally", "into": "self"})]),
    "base:item_kindling_rune": W(
        "Also deal 1 to the strongest enemy.", "Also deal 1 to all enemies.",
        effects=[dmg("all_enemies", 1)]),
    "base:item_battering_glyph": W(
        "Siege. Also deal 1 to the enemy Nexus.",
        "Siege. Also Stun the weakest enemy and deal 1 to the enemy Nexus.",
        effects=[stun("weakest_enemy"), dmg("enemy_nexus", 1)]),
    "beyond:item_dynamite_glyph": W(
        "Siege. Also deal 2 to the strongest enemy.",
        "Siege. Also deal 1 to all enemies and 1 to the enemy Nexus.",
        effects=[dmg("all_enemies", 1), dmg("enemy_nexus", 1)]),
    "base:item_summoners_ink": W(
        "Also summon a Wisp.", "Also summon 2 Wisps.",
        effects=[summon("base:wisp", 2)]),
    "base:item_spur_of_glory": W(
        "When summoned: Grant your other allies +1|+0 this round.",
        "When summoned: Grant your other allies +1|+0 and Quick Attack this round.",
        abilities=[A("on_summon", rbuff("other_allies", 1, 0), rkw("other_allies", "quick_attack"))]),
    "base:item_glacier_shard": W(
        "When summoned: Frostbite the strongest enemy.",
        "When I block: Frostbite the attacker.",
        abilities=[A("on_block", frost("event_unit"))]),
    "expansion1:item_boarding_hook": W(
        "When I attack: Deal 1 to the enemy Nexus for each allied Pirate.",
        "When I attack: Grant your other Pirates +1|+0 and Overwhelm this round.",
        abilities=[A("on_attack", rbuff("other_allies", 1, 0, with_subtype="pirate"),
                     rkw("other_allies", "overwhelm", with_subtype="pirate"))]),
    "beyond:item_organ_stop": W(
        "When summoned: Stun the strongest enemy.",
        "When summoned: Stun every enemy with 2 or less Power.",
        abilities=[A("on_summon", dict(stun("all_enemies"), max_power=2), c=HAS_ENEMY)]),
    "astra_elight:item_sunlance_glyph": W(
        "Siege. Also heal your Nexus 2.",
        "Siege. Also heal your allies 2 and your Nexus 1.",
        effects=[heal(ALL, 2), heal("own_nexus", 1)]),
    "beyond:item_brood_bond": W(
        "When summoned: Grant me +1|+1 for each other allied Drake.",
        "When summoned: Each other allied Drake gets +1|+1.",
        abilities=[A("on_summon", buff("other_allies", 1, 1, with_subtype="drake"))]),
    "expansion1:item_halo_shard": W(
        "When summoned: Heal your Nexus 1 for each allied Celestial.",
        "When summoned: Grant your Celestial allies Barrier this round.",
        abilities=[A("on_summon", rkw(ALL, "barrier", with_subtype="celestial"))]),
    "base:item_lionheart_gorget": W(
        "+1|+2. When I survive damage, grant me +1|+0.",
        "+1|+2. When I survive damage, deal 1 to the strongest enemy.",
        abilities=[A("on_survive_damage", dmg("strongest_enemy", 1), c=HAS_ENEMY)]),
    "base:item_bannerlords_clasp": W(
        "Round Start: Grant your weakest ally +1|+1.",
        "Round Start: Grant your weakest ally +1|+1 and Challenger this round.",
        abilities=[RS(buff("weakest_ally", 1, 1), rkw("weakest_ally", "challenger"))]),
    "base:item_hearthstone_base": W(
        "Round Start: Heal your Nexus 1.",
        "Round Start: Heal your Nexus 1 and advance your landmarks 1.",
        abilities=[RS(heal("own_nexus", 1), advance(1))]),
    "base:item_arcane_focus": W(
        "When you cast a spell, grant your Mages +1|+0 this round.",
        "When you cast a spell, grant your Mages +1|+0 and SpellShield this round.",
        abilities=[A("spell_cast", rbuff(ALL, 1, 0, with_subtype="mage"), rkw(ALL, "spellshield", with_subtype="mage"))]),
    "base:item_rallying_banner": W(
        "When summoned: Grant your other allies +2|+2.",
        "When summoned: Grant your other allies +2|+2 and Challenger this round.",
        abilities=[A("on_summon", buff("other_allies", 2, 2), rkw("other_allies", "challenger"))]),
    "base:item_quickstone": W(
        "Countdown -1.", "Countdown -1. When my countdown ends, draw 1. Once a round.",
        abilities=[A("on_countdown", draw(1), once=1)]),
    "astra_rev:relic_second_genesis": W(
        "Round Start: Grant the units in your hand +1|+1.",
        "When you play a unit, grant the units still in your hand +1|+1.",
        abilities=[A("card_played", hand_buff("hand_units", 1, 1), c=card_type("unit"))]),
}

# Adventure powers (direction 2 of Thomas's power directions): their rewrites live in tools/power_rewrites.py.
from power_rewrites import POWER_REWRITES  # noqa: E402
REWRITES.update(POWER_REWRITES)
# Step 3 (2026-12-08): a second stage, guarded by the text the first stage left (tools/twin_rewrites.py).
from twin_rewrites import TWIN_REWRITES  # noqa: E402
STAGES = [REWRITES, TWIN_REWRITES]


def stages(eid):
    return [st[eid] for st in STAGES if eid in st]


def final_texts():
    """id -> the text the last stage leaves."""
    out = {}
    for st in STAGES:
        out.update({k: w["text"] for k, w in st.items()})
    return out


def fix_entry(e):
    """Rewrites one relic, item or power in place when it still has an old text; returns True when it changed.
    The stages run in order, so an entry written by a generator gets every rewrite in one go."""
    changed = False
    for w in stages(e.get("id")):
        if e.get("text") != w["old"]:
            continue
        e["text"] = w["text"]
        for k, v in w["fields"].items():
            if k == "trigger_swap":  # same effects, another trigger (powers moved off "Round Start")
                for a in e.get("abilities", []):
                    if a.get("trigger") == v[0]:
                        a["trigger"] = v[1]
            elif v is None:
                e.pop(k, None)
            else:
                e[k] = json.loads(json.dumps(v))
        if w.get("add"):
            e["abilities"] = list(e.get("abilities", [])) + json.loads(json.dumps(w["add"]))
        changed = True
    return changed


def fix_entries(entries):
    n = 0
    for e in entries:
        if isinstance(e, dict) and fix_entry(e):
            n += 1
    return n


def _files():
    out = []
    for pack in [os.path.join(ROOT, "content", "base")] + sorted(glob.glob(os.path.join(ROOT, "content", "packs", "*"))):
        for kind in ("relics", "items", "powers"):
            if os.path.exists(os.path.join(pack, kind + ".json")):
                out.append((kind, os.path.join(pack, kind + ".json")))
            out += [(kind, f) for f in sorted(glob.glob(os.path.join(pack, kind, "*.json")))]
    return out


def _layout(raw, data):
    for indent in (2, 1, "\t", None):
        text = json.dumps(data, indent=indent, ensure_ascii=False)
        if raw == text + "\n":
            return indent, "\n"
        if raw == text:
            return indent, ""
    return 2, "\n"


def apply_all(check=False, quiet=False):
    """Applies every rewrite to the content files (or, with check, lists entries still holding their old text).
    Returns (ids found, ids still old, entries changed)."""
    seen, stale, changed = set(), [], 0
    for kind, path in _files():
        with open(path, encoding="utf-8") as f:
            raw = f.read()
        data = json.loads(raw)
        entries = data.get(kind, [])
        ids = {e.get("id") for e in entries if isinstance(e, dict)}
        seen |= ids & (set(REWRITES) | set(TWIN_REWRITES))
        if check:
            stale += [e["id"] for e in entries if isinstance(e, dict)
                      and any(e.get("text") == w["old"] for w in stages(e.get("id")))]
            continue
        indent, tail = _layout(raw, data)
        n = fix_entries(entries)
        if n:
            with open(path, "w", encoding="utf-8") as f:
                f.write(json.dumps(data, indent=indent, ensure_ascii=False) + tail)
            changed += n
            if not quiet:
                print("%-60s %d rewritten" % (os.path.relpath(path, ROOT), n))
    return seen, stale, changed


def main():
    check = "--check" in sys.argv
    seen, stale, changed = apply_all(check)
    missing = sorted((set(REWRITES) | set(TWIN_REWRITES)) - seen)
    if missing:
        print("not found (renamed or removed?):", ", ".join(missing))
    if check:
        if stale:
            print("still the old text, run python tools/uniqueness_pass.py:", ", ".join(sorted(stale)))
            sys.exit(1)
        print("uniqueness pass: %d rewrites in place" % len(seen))
        return
    print("%d entries rewritten" % changed)


if __name__ == "__main__":
    main()
