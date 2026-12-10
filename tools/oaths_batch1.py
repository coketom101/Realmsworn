"""Oaths batch 1 (2026-12-10, idea 2 of the patch-notes research; Thomas chose to build all eight ideas).

An Oath is a harmful power you may swear after an elite or a boss (not the final stop). Win 3 more battles and it
turns into its Vow, a paired power stronger than a normal legendary. Lose a battle first and the Oath is broken: the
harm stays for the rest of the run and the Vow never comes. The pattern (take a drawback that later becomes a boon)
comes from a Path of Champions event; every name, number and line here is our own.

Writes content/base/powers/oaths.json and the icon looks in tools/art/oath_looks.json. Oath powers carry
"oath": {"becomes": <vow id>, "wins": 3}; Vows carry "vow_of": <oath id>. Neither is "universal" and no adventure
lists them, so they only arrive through the "oaths" reward pool (src/adventure/oaths.gd). Harms that hurt your Nexus
skip when it is low, so an Oath never ends a battle by itself.
Re-run after changing this script, then tools/card_wording.py, tools/uncap_pass.py --check and
tools/uniqueness_check.py.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from powers3_lib import ab, cmp, dmg, heal, kw, op, perm, temp, ROOT, write_json  # noqa: E402

OUT = "content/base/powers/oaths.json"
LOOKS = "tools/art/oath_looks.json"
WINS = 3


def nexus_at_least(n):
    return cmp({"nexus": "own"}, ">=", n)


# key, oath name, oath text, oath abilities, oath run, vow name, vow text, vow abilities, vow run, oath look, vow look
OATHS = [
    ("embers", "Oath of Embers", "Game Start: Deal 4 to your Nexus.",
     [ab("game_start", [dmg("own_nexus", 4)], [nexus_at_least(9)])], None,
     "Ember Vow", "Round Start: Deal 1 to all enemies. When an enemy dies, deal 1 to the enemy Nexus.",
     [ab("round_start", [dmg("all_enemies", 1)]), ab("enemy_dies", [dmg("enemy_nexus", 1)])], None,
     "a cracked iron oath-ring glowing with smouldering embers",
     "a crown of living flame resting on a blackened anvil"),
    ("empty_purse", "Oath of the Empty Purse", "Shop and trader prices are 50% higher.",
     [], {"price_percent": 50},
     "Golden Vow", "Prices are 30% lower and battles pay 30% more gold. Game Start: Gain 1 mana gem.",
     [ab("game_start", [op("gain_gem", amount=1)])], {"price_percent": -30, "gold_percent": 30},
     "an empty leather coin purse tied shut with a red oath cord",
     "a golden coin stamped with a clasped-hands sigil, shining"),
    ("scars", "Oath of Scars", "Healers heal half as much.",
     [], {"heal_percent": -50},
     "Unbroken Vow", "Healers heal twice as much. Round End: Heal all allies 3 and your Nexus 2.",
     [ab("round_end", [heal("all_allies", 3), heal("own_nexus", 2)])], {"heal_percent": 100},
     "a scarred forearm wrapped in a knotted oath ribbon",
     "a white stone heart bound with silver thread, glowing softly"),
    ("hunted", "Oath of the Hunted", "Round Start: Grant the strongest enemy +2|+0 this round.",
     [ab("round_start", [temp("strongest_enemy", 2, 0)])], None,
     "Huntmaster's Vow", "Round Start: Deal 3 to the strongest enemy, then grant your strongest ally +2|+2.",
     [ab("round_start", [dmg("strongest_enemy", 3), perm("strongest_ally", 2, 2)])], None,
     "a hunter's horn hanging from a thorned branch at dusk",
     "a hunting spear crossed with a silver horn over a stag skull"),
    ("closed_doors", "Oath of Closed Doors", "Reward choices show one option fewer.",
     [], {"reward_options": -1},
     "Open Doors Vow", "Reward choices show one more option. Round Start: Draw 1.",
     [ab("round_start", [op("draw", amount=1)])], {"reward_options": 1},
     "a heavy door barred with chains and an oath seal of wax",
     "a tall doorway thrown open onto a road of morning light"),
    ("blood", "Oath of Blood", "When an ally dies, deal 1 to your Nexus.",
     [ab("ally_dies", [dmg("own_nexus", 1)], [nexus_at_least(3)])], None,
     "Blood Vow", "When an ally dies, deal 2 to the enemy Nexus and grant your strongest ally +1|+1.",
     [ab("ally_dies", [dmg("enemy_nexus", 2), perm("strongest_ally", 1, 1)])], None,
     "a ritual knife resting across an open palm with one drop of blood",
     "a chalice of red light held between two clasped gauntlets"),
    ("dull_blades", "Oath of Dull Blades", "When you summon an ally, it gets -1|-0.",
     [ab("ally_summoned", [perm("event_unit", -1, 0)])], None,
     "Iron Vow", "When you summon an ally, grant it +1|+2 and Tough.",
     [ab("ally_summoned", [perm("event_unit", 1, 2), kw("event_unit", "tough")])], None,
     "a notched and rusted sword wrapped in a frayed oath cloth",
     "an iron gauntlet gripping a freshly forged glowing blade"),
    ("long_night", "Oath of the Long Night", "Round End: Deal 1 to your Nexus.",
     [ab("round_end", [dmg("own_nexus", 1)], [nexus_at_least(3)])], None,
     "Dawn Vow", "Round Start: Refill 2 mana. Round End: Heal your Nexus 2.",
     [ab("round_start", [op("refill_mana", amount=2)]), ab("round_end", [heal("own_nexus", 2)])], None,
     "a guttering candle on a dark windowsill under a moonless sky",
     "a sunrise breaking over a mountain pass, a sword planted in the snow"),
]


def build():
    powers, looks = [], {}
    for (key, oname, otext, oabs, orun, vname, vtext, vabs, vrun, olook, vlook) in OATHS:
        oid, vid = "base:oath_" + key, "base:vow_" + key
        text = "Oath. %s Win %d battles to turn this into %s." % (otext, WINS, vname)
        assert len(text) <= 120, (oid, len(text), text)
        assert len(vtext) <= 120, (vid, len(vtext), vtext)
        o = {"id": oid, "name": oname, "rarity": "epic", "archetype": "oath", "text": text, "abilities": oabs,
             "oath": {"becomes": vid, "wins": WINS}}
        if orun:
            o["run"] = orun
        v = {"id": vid, "name": vname, "rarity": "legendary", "archetype": "oath", "text": vtext, "abilities": vabs,
             "vow_of": oid}
        if vrun:
            v["run"] = vrun
        powers += [o, v]
        looks[oid], looks[vid] = olook, vlook
    return powers, looks


def main():
    powers, looks = build()
    write_json(OUT, {"schema_version": 1, "powers": powers})
    write_json(LOOKS, looks)
    print("%d oaths and %d vows -> %s" % (len(powers) // 2, len(powers) // 2, OUT))


if __name__ == "__main__":
    if "--check" in sys.argv:
        powers, looks = build()
        with open(os.path.join(ROOT, OUT), encoding="utf-8") as f:
            ok = json.load(f)["powers"] == powers
        print("oaths up to date" if ok else "oaths.json is out of date: run python tools/oaths_batch1.py")
        sys.exit(0 if ok else 1)
    main()
