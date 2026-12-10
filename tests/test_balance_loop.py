"""The balance loop's targets file is valid and its numbers add up (tools/balance_loop.py; power dials phase 5)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import balance_loop  # noqa: E402
import balance_sweep  # noqa: E402

SAMPLE = """base:champ_a Name: won 3/4
base:champ_b Name: won 1/4
battles lost 5, by running out of cards 1
rounds battle  won 20 battles: average round 7.5 (longest 11), enemy Nexus at start 30.0, by round 3 1, round 8+ 9, Nexus lost 4
rounds boss    won 2 battles: average round 9.0 (longest 10), enemy Nexus at start 50.0, by round 3 0, round 8+ 2, Nexus lost 7
"""


def test_targets_file_is_valid():
    assert balance_loop.check_targets(balance_loop.load_targets()) == []


def test_bad_targets_are_reported():
    bad = {"scenarios": [{"id": "x", "adventure": "nope", "runs": 0, "targets": {"win_rate": [9, 1], "speed": [0, 1]}}]}
    problems = balance_loop.check_targets(bad)
    assert len(problems) == 4


def test_numbers_from_sweep_output():
    res = balance_sweep.add_up([SAMPLE])
    n = balance_loop.metrics(res)
    assert n["runs"] == 8 and n["battles"] == 27
    assert abs(n["win_rate"] - 50.0) < 1e-9
    assert abs(n["avg_round"] - (20 * 7.5 + 2 * 9.0) / 22) < 1e-9
    assert abs(n["by_round_3"] - 100.0 / 22) < 1e-9
    assert abs(n["deck_outs"] - 100.0 / 27) < 1e-9
    verdicts = balance_loop.judge(n, {"win_rate": [40, 60], "avg_round": [8, 9]})
    assert [v[3] for v in verdicts] == [True, False]
