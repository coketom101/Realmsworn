"""Champion kit audit (tools/kit_audit.py): every piece of a champion's kit fits its plan."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools"))
import kit_audit  # noqa: E402

DB = kit_audit.Db()


def test_every_kit_fits_its_champion():
    problems = []
    for champ in DB.champions.values():
        for key, msg in kit_audit.audit(DB, champ)["errors"]:
            problems.append("%s %s" % (champ["id"], msg))
    assert not problems, "\n".join(problems)


def test_allow_list_names_real_pieces():
    keys = {}
    for champ in DB.champions.values():
        a = kit_audit.audit(DB, champ)
        keys[champ["id"]] = {r[0] for r in a["rows"]} | {"bucket:" + b for b in champ.get("synergies", [])} | \
            {"support:" + r[1] for r in a["rows"] if r[0] == "support"} | {"deck"}
    stale = [k for k in kit_audit.ALLOW if k[0] not in keys or k[1] not in keys[k[0]]]
    assert not stale, stale


def test_plan_reads_the_champion():
    tamsin = kit_audit.Plan(DB, DB.champions["base:champ_tamsin"])
    assert "base:ticking_shard" in tamsin.tokens
    assert "spells_cast" in tamsin.hooks.counters
    assert "base:syn_spells" in tamsin.buckets
    # A Frostbite star on a swarm champion would share nothing with this plan.
    frost = kit_audit.Hooks()
    frost.ops.add("frostbite")
    frost.buckets.add("base:syn_lockdown")
    assert tamsin.fit(frost)[0] == "MISFIT"
    spell = kit_audit.Hooks()
    spell.triggers.add("spell_cast")
    assert tamsin.fit(spell)[0] == "tied"
