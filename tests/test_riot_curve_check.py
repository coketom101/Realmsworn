"""Riot curve check (tools/riot_curve_check.py): reads Data Dragon-shaped files and keeps only aggregates.
Synthetic fixtures only: no Riot data is stored in the repo."""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))

import riot_curve_check as rcc  # noqa: E402


def _card(cost, attack, health, kws=(), text="", collectible=True, ctype="Unit", supertype=""):
    return {"cost": cost, "attack": attack, "health": health, "keywordRefs": list(kws), "descriptionRaw": text,
            "collectible": collectible, "type": ctype, "supertype": supertype, "name": "Made Up Name"}


def _write(tmp_path):
    cards = [_card(1, 1, 2), _card(1, 2, 1, ["Elusive"]), _card(2, 2, 2, text="When summoned: something."),
             _card(9, 8, 8, ["Overwhelm"]), _card(3, 3, 3, supertype="Champion"), _card(2, 0, 0, ctype="Spell"),
             _card(4, 4, 4, collectible=False), _card(3, 2, 3, ["AuraVisualFakeKeyword"])]
    (tmp_path / "set1.json").write_text(json.dumps(cards), encoding="utf-8")
    return str(tmp_path)


def test_riot_units_keeps_collectible_followers_only(tmp_path):
    units = rcc.riot_units(_write(tmp_path))
    assert len(units) == 5
    assert all(set(u) == {"cost", "power", "health", "keywords", "text"} for u in units)
    assert [] in [u["keywords"] for u in units if u["cost"] == 3]   # fake keyword dropped


def test_plain_score_only_reads_textless_known_keywords():
    curve = lambda c: 2.0 * max(1, c["cost"])
    kw = {"elusive": 1.0, "overwhelm": 1.0}
    assert rcc.plain_score({"cost": 1, "power": 1, "health": 2, "keywords": [], "text": ""}, curve, kw) == 1.5
    assert rcc.plain_score({"cost": 1, "power": 2, "health": 1, "keywords": ["Elusive"], "text": ""}, curve, kw) == 2.0
    assert rcc.plain_score({"cost": 2, "power": 2, "health": 2, "keywords": [], "text": "x"}, curve, kw) is None
    assert rcc.plain_score({"cost": 2, "power": 2, "health": 2, "keywords": ["Unknown"], "text": ""}, curve, kw) is None


def test_report_has_aggregates_only(tmp_path):
    units = rcc.riot_units(_write(tmp_path))
    curve = lambda c: 2.0 * max(1, c["cost"])
    riot = rcc.riot_rows(units, curve, {"elusive": 1.0, "overwhelm": 1.0})
    assert riot[8]["n"] == 1   # cost 9 lands in the 8+ row
    ours = {1: {"n": 3, "stats": 4, "keyword_share": 0.5, "ratio": 1.2},
            8: {"n": 1, "stats": 18, "keyword_share": 1.0, "ratio": 1.3}}
    text = rcc.report(riot, ours, len(units), 4)
    assert "| 8+ |" in text
    assert "Made Up Name" not in text and "When summoned" not in text


def test_committed_report_exists():
    docs = os.path.join(ROOT, "docs", "balance")
    assert any(f.startswith("riot_curve_check_") for f in os.listdir(docs))
