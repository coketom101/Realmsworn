"""Items batch 2: the item fragment files match the designs in tools/items_batch2 (run tools/make_items_batch2.py)."""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def test_items_batch2_files_match_the_designs():
    out = subprocess.run([sys.executable, str(ROOT / "tools/make_items_batch2.py"), "--check"], capture_output=True, text=True)
    assert out.returncode == 0, out.stdout + out.stderr


def test_items_batch2_draws_on_repeating_triggers_are_capped():
    sys.path.insert(0, str(ROOT / "tools"))
    import make_items_batch2
    by_folder, _ = make_items_batch2.build()
    once = {"on_summon", "on_play", "on_equip", "on_death", "game_start", "round_start"}
    bad = []
    for its in by_folder.values():
        for it in its:
            for a in it.get("abilities", []):
                draws = any(e.get("op") == "draw" for e in a["effects"])
                if draws and a["trigger"] not in once and not a.get("restriction", {}).get("per_round"):
                    bad.append(it["id"])
    assert not bad, bad
