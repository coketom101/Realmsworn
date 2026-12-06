"""Every champion's signature relic matches its kit in tools/kits/ (tools/signature_relics.py, overhaul Phase 2)."""
import os
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import champion_marks  # noqa: E402
import kits  # noqa: E402


def test_signature_relics_check_passes():
    r = subprocess.run([sys.executable, "tools/signature_relics.py", "--check"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stdout + r.stderr


def test_every_champion_has_a_kit():
    assert set(kits.by_champion()) == set(champion_marks.all_champions())


def test_kits_are_unique():
    seen = {}
    for k in kits.all_kits():
        for part in ("relic", "mark3", "mark6"):
            text = k[part][2] if part == "mark6" else k[part][0]
            assert (part, text) not in seen, f"{k['champion']} {part} repeats {seen.get((part, text))}"
            seen[(part, text)] = k["champion"]
