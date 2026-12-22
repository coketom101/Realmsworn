"""Every region, set and rarity has a card frame of its own (tools/art/card_frames.py)."""
import hashlib
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/art"))
import card_frames  # noqa: E402


def test_every_region_has_a_frame():
    assert card_frames.check() == []


def test_no_two_frames_are_the_same_picture():
    seen = {}
    for name in card_frames.frame_names():
        digest = hashlib.md5((card_frames.OUT / (name + ".png")).read_bytes()).hexdigest()
        assert digest not in seen, "%s is the same picture as %s" % (name, seen.get(digest))
        seen[digest] = name


def test_no_stray_pictures():
    names = set(card_frames.frame_names())
    assert {f.stem for f in card_frames.OUT.glob("*.png")} == names
