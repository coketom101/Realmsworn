"""Synergy buckets (tools/synergy_buckets.py): every bundled champion names 1-3 known buckets, the bucket rules are
well formed, and every base bucket fits enough cards of the offer pool to matter."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import synergy_buckets as sb  # noqa: E402


def test_no_problems():
    assert sb.check() == []


def test_table_matches_the_json():
    assert sb.apply(write=False) == []


def test_every_champion_is_in_the_table():
    champions = sb.load_all("champions")
    missing = sorted(set(champions) - set(sb.TABLE))
    assert missing == [], "add new champions to TABLE in tools/synergy_buckets.py: %s" % missing


def test_matcher_reads_rules():
    syn = {"base:syn_x": {"rules": [{"ops": ["damage"], "targets": ["chosen"]}, {"types": ["unit"], "max_cost": 1}]}}
    bolt = {"type": "spell", "cost": 1, "effects": [{"op": "damage", "amount": 2, "target": "chosen"}]}
    self_hit = {"type": "spell", "cost": 1, "effects": [{"op": "damage", "amount": 2, "target": "self"}]}
    big = {"type": "unit", "cost": 5}
    small = {"type": "unit", "cost": 1}
    assert sb.card_buckets(bolt, syn) == ["base:syn_x"]
    assert sb.card_buckets(self_hit, syn) == []
    assert sb.card_buckets(big, syn) == []
    assert sb.card_buckets(small, syn) == ["base:syn_x"]
    granted = {"type": "spell", "cost": 2, "effects": [{"op": "grant_keyword", "keyword": "elusive", "target": "chosen"}]}
    assert sb.card_buckets(granted, {"base:syn_e": {"rules": [{"keywords": ["elusive"]}]}}) == ["base:syn_e"]


def test_every_bucket_has_main_champions():
    champions = sb.load_all("champions")
    mains = {c["synergies"][0] for c in champions.values()}
    unused = sorted(set(sb.load_all("synergies")) - mains)
    assert unused == [], "buckets no champion leads with: %s" % unused
