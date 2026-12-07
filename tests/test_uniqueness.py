"""Repeats between star powers, relics, card items and Champion Marks (Thomas 2026-12-07: "reduce the amount of repeats
as possible"). tools/uniqueness_check.py finds them; tools/uniqueness_pass.py rewrites the near-copy relics and items."""
import os
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import uniqueness_check  # noqa: E402
import uniqueness_pass  # noqa: E402


def test_no_new_repeats():
    """No repeat outside the baseline (pairs still waiting for their rewrite), and the baseline only shrinks."""
    r = subprocess.run([sys.executable, "tools/uniqueness_check.py"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout[-4000:] + r.stderr


def test_rewrites_are_applied():
    r = subprocess.run([sys.executable, "tools/uniqueness_pass.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_rewrites_are_not_repeats_of_each_other():
    texts = [w["text"] for w in uniqueness_pass.REWRITES.values()]
    assert len(texts) == len(set(texts))


def test_checker_scores():
    norm = uniqueness_check.normalise
    g = uniqueness_check.grams
    same = uniqueness_check.jaccard(g(norm("Round Start: Grant your strongest ally +1|+1.")),
                                    g(norm("Round Start: Grant your strongest ally +2|+0.")))
    other = uniqueness_check.jaccard(g(norm("Round Start: Grant your strongest ally +1|+1.")),
                                     g(norm("When you cast a spell, deal 1 to all enemies.")))
    assert same == 1.0 and other < 0.2
    # the "<Name> only." prefix of signature relics does not hide a repeat
    assert norm("Lio only. Round Start: Draw 1.") == norm("Round Start: Draw 1.")


def test_stat_only_items_compare_their_stats():
    a = {"id": "x:a", "name": "A", "text": "+0|+2 and Tough.", "health": 2, "keywords": ["tough"]}
    b = dict(a, id="x:b", name="B", text="Tough. +0|+2.")
    c = dict(a, id="x:c", health=3)
    key = lambda it: uniqueness_check.json.dumps({k: v for k, v in it.items() if k not in uniqueness_check.ITEM_LABEL_FIELDS}, sort_keys=True)
    assert key(a) == key(b) and key(a) != key(c)
