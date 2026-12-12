"""Long-term progression pacing (tools/progression_pace.py, engagement round 10, 2026-12-12): every champion level
gives something, and a player never goes long without anything new (levels, stars, Journey legs, Ascent levels,
prestige tiers, Mastery ranks)."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import progression_pace as pace  # noqa: E402


def test_every_level_rewards_something():
    c = pace.Content()
    assert [lv for lv in range(2, int(c.track.get("max_level", 50)) + 1) if lv not in c.rewards] == []


def test_no_long_dry_spells():
    for focus in (1, 3):
        c, games = pace.simulate(runs=150, players=60, focus=focus)
        _, data = pace.report(c, games, focus)
        assert data["dry_median"] <= 3, (focus, data["dry_median"])
        assert data["dry_worst"] <= 6, (focus, data["dry_worst"])


def test_old_track_was_worse():
    c, games = pace.simulate(runs=150, players=60, focus=3, old=True)
    _, data = pace.report(c, games, 3)
    assert data["dry_median"] >= 5
