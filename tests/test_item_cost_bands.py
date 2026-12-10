"""Big-card items and the item cost-band check (tools/item_cost_bands.py, tools/items_big_cards.py)."""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _run(*args):
    return subprocess.run([sys.executable, *args], cwd=ROOT, capture_output=True, text=True)


def test_every_cost_band_has_items():
    r = _run("tools/item_cost_bands.py", "--check")
    assert r.returncode == 0, r.stdout


def test_big_card_items_up_to_date():
    r = _run("tools/items_big_cards.py", "--check")
    assert r.returncode == 0, r.stdout
