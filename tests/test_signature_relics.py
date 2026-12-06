"""Every champion's signature relic matches its kit in tools/kits/ (tools/signature_relics.py, overhaul Phase 2)."""
import json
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


def _star_abilities():
    import glob
    import json
    out = {}
    for d in champion_marks.pack_dirs():
        for f in [d / "powers.json", *sorted((d / "powers").glob("*.json"))]:
            if not f.exists():
                continue
            for p in json.load(open(f)).get("powers", []):
                if p.get("kind") == "star_power" and p.get("champion"):
                    for a in p.get("abilities", []):
                        out.setdefault(p["champion"], set()).add(json.dumps(a, sort_keys=True))
    return out


def test_relics_and_marks_never_copy_a_star_power():
    # a relic or Mark that repeats one of the champion's own star powers adds nothing new to the kit
    stars = _star_abilities()
    clashes = []
    for k in kits.all_kits():
        own = stars.get(k["champion"], set())
        for part, abilities in (("relic", k["relic"][1]), ("mark3", k["mark3"][1]), ("mark6", k["mark6"][3])):
            if any(json.dumps(a, sort_keys=True) in own for a in abilities):
                clashes.append(f"{k['champion']} {part}")
    assert not clashes, clashes
