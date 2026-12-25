"""Champion ratings (tools/champion_ratings.py): every champion is rated, and the sums say what they should."""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import champion_ratings as R  # noqa: E402
import kit_audit as KA  # noqa: E402

DB = KA.Db()


def made_up(champs, sets=(1,)):
    """Runs of `champs`, the first the weakest: each wins one run more than the one before it."""
    def rows(wins):
        return [[1, 12, 0, 80]] * wins + [[0, 5, 1, 40]] * (12 - wins)

    runs = {}
    for i, c in enumerate(champs):
        for s in sets:
            for test in ("nightmare", "crown"):
                runs.setdefault("%s/%d" % (test, s), {})[c] = rows(min(12, i + 2 + s))
        runs.setdefault("no_stars/1", {})[c] = rows(1)
        runs.setdefault("sloppy/1", {})[c] = rows(2)
    return runs


def test_every_champion_is_rated():
    assert R.check() == []


def test_more_wins_mean_a_better_rating():
    champs = sorted(c for c in DB.champions if DB.champions[c]["difficulty"] == "beginner")[:8]
    got = R.ratings(made_up(champs), DB)
    for kind in ("power", "stars"):
        marks = [got[c][kind]["1"] for c in champs]
        assert marks == sorted(marks) and marks[0] < marks[-1], (kind, marks)
        assert all(0 <= m <= 10 for m in marks)
    assert {got[c]["play"] for c in champs} <= {1, 2, 3}, "a beginner's champion stays easy"


def test_spare_star_sets_are_marked_on_the_same_scale():
    champs = sorted(DB.champions)[:8]
    one = R.ratings(made_up(champs), DB)
    three = R.ratings(made_up(champs, (1, 2, 3)), DB)
    for c in champs:
        assert three[c]["power"]["1"] == one[c]["power"]["1"], "measuring the others doesn't move the first set"
        assert three[c]["power"]["3"] >= three[c]["power"]["2"] >= three[c]["power"]["1"]


def test_a_run_that_came_far_counts_for_more():
    assert R.run_score([0, 9, 1, 50], 12) > R.run_score([0, 2, 1, 50], 12)
    assert R.run_score([1, 12, 0, 1], 12) > R.run_score([0, 11, 1, 90], 12)
    assert R.run_score([1, 12, 0, 95], 12) > R.run_score([1, 12, 0, 40], 12)


def test_luck_is_taken_out():
    # nobody better than anybody else: the differences are luck, and nearly nothing of them is left
    same = {str(i): [[(i + k) % 2, 6 + (i * k) % 5, 1, 50] for k in range(12)] for i in range(30)}
    far, keep = R.averages(same)
    assert keep < 0.6 and max(far.values()) - min(far.values()) < 0.25


def test_a_champion_rated_again_moves_nobody_else():
    champs = sorted(DB.champions)[:8]
    runs = made_up(champs)
    scale = R.scale_of(runs)
    before = R.ratings(runs, DB, scale)
    assert before == R.ratings(runs, DB), "the scale of a full rating is the rating's own"
    for test in ("nightmare/1", "crown/1"):
        runs[test][champs[0]] = [[1, 12, 0, 80]] * 12
    after = R.ratings(runs, DB, scale)
    assert after[champs[0]]["power"]["1"] > before[champs[0]]["power"]["1"], "it got stronger"
    for c in champs[1:]:
        assert after[c]["power"] == before[c]["power"] and after[c]["stars"] == before[c]["stars"], c


def early(runs, champ, wins):
    """`champ`'s newcomer runs: wins[s] of 12 with set s."""
    for s, n in wins.items():
        for test in R.START_TESTS:
            runs.setdefault("%s/%d" % (test, s), {})[champ] = [[1, 9, 0, 80]] * n + [[0, 4, 2, 50]] * (12 - n)


def test_the_set_to_start_with():
    champs = sorted(DB.champions)[:6]
    runs = {}
    for i, c in enumerate(champs):
        for s in (1, 2, 3):
            for test in ("nightmare", "crown"):
                runs.setdefault("%s/%d" % (test, s), {})[c] = [[1, 12, 0, 80]] * (2 * i) + [[0, 5, 1, 40]] * (12 - 2 * i)
    for i, wins in enumerate([{1: 3, 2: 11, 3: 4}, {1: 3, 2: 4, 3: 11}, {1: 11, 2: 3, 3: 3}, {1: 7, 2: 7, 3: 7}, {1: 8, 2: 8, 3: 8}, {1: 5, 2: 5, 3: 5}]):
        early(runs, champs[i], wins)
    got = R.starts(runs)
    assert [got[c]["set"] for c in champs] == [2, 3, 1, 1, 1, 1], "what a newcomer does best with, and the champion's own when it is as good"
    assert got[champs[0]]["won"] == {"1": 25, "2": 92, "3": 33}
    scale = R.scale_of(runs)["tests"]
    early(runs, champs[0], {1: 12, 2: 0, 3: 0})
    again = R.starts(runs, scale)
    assert again[champs[0]]["set"] == 1 and all(again[c] == got[c] for c in champs[1:]), "one champion played again changes no other mark"
    del runs["third_star/3"][champs[1]]
    assert champs[1] not in R.starts(runs) and champs[0] in R.starts(runs), "a set that wasn't played leaves the champion without a mark"
