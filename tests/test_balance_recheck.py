"""tools/balance_recheck.py: its scenarios, cases and the change it reports (no simulation is run)."""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import balance_recheck  # noqa: E402


def test_scenarios_cover_both_power_settings():
    rows = balance_recheck.scenarios()
    assert {r["set"] for r in rows} == {"power_fantasy", "balanced"}
    for r in rows:
        assert "dials=%s" % r["set"] in r["args"]
        assert r["target"][0] < r["target"][1]
        assert r["live"], r["id"]
    new = [r for r in rows if r["id"] == "new"][0]
    assert "live" not in new["live"] and "laststand" in new["live"]   # a new player's first road: only what is open by then
    assert all(r["set"] == "balanced" for r in balance_recheck.scenarios("balanced"))


def test_cases():
    assert balance_recheck.parse_cases("before:-live,now:,try:a=1+b=2") == [
        ("before", False, []), ("now", True, []), ("try", True, ["a=1", "b=2"])]


def test_change_is_paired_by_champion():
    mean, err = balance_recheck.change({"a": 1, "b": 1, "c": 0, "x": 1}, {"a": 0, "b": 1, "c": 0})
    assert round(mean, 1) == -33.3 and round(err, 1) == 33.3
    assert balance_recheck.change({"a": 1}, {"a": 1, "b": 0}) == (0.0, 0.0)


def test_every_live_feature_is_a_flag_the_simulator_reads():
    text = open(os.path.join(ROOT, "tools", "simulate_adventure.gd"), encoding="utf-8").read()
    live = re.findall(r'"(\w+)"', re.search(r"const LIVE = \[(.*?)\]", text).group(1))
    assert "heroics" in live
    for flag in live:
        assert 'args.has("%s")' % flag in text or 'a == "%s"' % flag in text, flag
