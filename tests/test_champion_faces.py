"""Every look of every champion has its three painted faces (tools/art/champion_faces.py, src/ui/drama/faces.gd).
A new champion: `python tools/art/champion_faces.py --make --cap <dollars> --only <card ids>`, then `--cut --only ...`."""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
import champion_faces as F  # noqa: E402


def test_every_look_has_three_faces():
    cards = F.cards()
    assert len(cards) > 900
    want = {"%s_%s.webp" % (F.name_of(c), m) for c in cards for m in F.MOODS}
    have = {f for f in os.listdir(F.OUT) if f.endswith(".webp")}
    assert not want - have, "%d faces missing, e.g. %s" % (len(want - have), sorted(want - have)[:6])
    assert not have - want, "faces of nobody: %s" % sorted(have - want)[:6]


def test_faces_are_small():
    size = [os.path.getsize(os.path.join(F.OUT, f)) for f in os.listdir(F.OUT)]
    assert max(size) < 80000 and sum(size) / len(size) < 40000
