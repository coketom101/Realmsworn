"""The bosses you can play as (tools/lair_bosses.py, assets/lairs/lairs.json)."""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = json.loads((ROOT / "assets/lairs/lairs.json").read_text(encoding="utf-8"))


def test_the_file_is_up_to_date():
    r = subprocess.run([sys.executable, "tools/lair_bosses.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_boss_is_whole_and_a_kind_of_its_own():
    powers = {p["id"]: p for p in DATA["powers"]}
    texts = {}
    for b in DATA["bosses"]:
        assert len(b["sets"]) == 3 and [len(s["stars"]) for s in b["sets"]] == [6, 6, 6], b["id"]
        assert len(b["schemes"]) == 4 and len({s["id"] for s in b["schemes"]}) == 4, b["id"]
        assert b["unlock"], b["id"]
        for pid in [b["signature"], b["phase"]]:
            text = powers[pid]["text"]
            assert text not in texts, f"{b['id']} and {texts.get(text)} have the same signature power"
            texts[text] = b["id"]
        decks = [json.dumps(s["deck"], sort_keys=True) for s in b["sets"]]
        assert len(set(decks)) == 3, b["id"]


def test_nothing_of_a_lair_is_ever_offered():
    for p in DATA["powers"]:
        assert p["id"].startswith("lair:") and p["weight"] == 0, p["id"]


def test_the_shared_rows_are_complete():
    assert set(DATA["answers"]) == {"big", "swarm", "spells", "fast", "slow", "schemes", "ruthless", "plain"}
    kinds = [u["kind"] for u in DATA["upgrades"]]
    assert all(kinds.count(k) >= 5 for k in ("trap", "guard", "power")), "a run takes one of three, five times"
