"""Every picture the game looks for exists (art audit, 2026-12-07): each card, champion form, relic, power (star
powers, Champion Marks, enemy effects, boss powers, curses, duo and relic set bonuses), card item and adventure
that tools/art/make_art_list.py lists has its file in art/<kind>/. A new entry needs its picture in the same PR:
add a look (themed_looks, *_looks.json, tools/art/missing_icon_looks.py), rebuild the list, generate, shrink."""
import csv
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXTS = ("png", "jpg", "jpeg", "webp")


def test_every_listed_picture_exists():
    out = tempfile.mkdtemp()
    subprocess.run([sys.executable, os.path.join(ROOT, "tools", "art", "make_art_list.py"), out], check=True, capture_output=True)
    rows = list(csv.DictReader(open(os.path.join(out, "art_list.csv"), encoding="utf-8")))
    assert len(rows) > 8000
    missing = []
    for r in rows:
        stem = os.path.splitext(r["file"])[0]
        if not any(os.path.exists(os.path.join(ROOT, "art", "%s.%s" % (stem, e))) for e in EXTS):
            missing.append("%s (%s)" % (r["id"], r["what"]))
    assert not missing, "%d pictures missing, e.g. %s" % (len(missing), missing[:10])


def test_every_mark_has_an_emblem_prompt():
    sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
    try:
        import make_art_list as M
    finally:
        sys.path.pop(0)
    rows = []
    for d in ["content/base"] + ["content/packs/" + p for p in sorted(os.listdir(os.path.join(ROOT, "content", "packs")))]:
        rows += [p for p in M.load(os.path.join(ROOT, d), "powers") if ":power_mark_" in p["id"]]
    assert rows
    no_prompt = [p["id"] for p in rows if not M.mark_prompt(p)]
    assert not no_prompt, "Marks without an emblem motif (add the champion to a star motif table or MARK_KEYS): %s" % no_prompt[:10]
