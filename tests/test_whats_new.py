"""The What's new tour (assets/whats_new, tools/whats_new.py)."""
import json
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import whats_new  # noqa: E402


def test_pages_are_fine():
    assert whats_new.check() == []


def _copy(tmp_path, monkeypatch):
    d = tmp_path / "whats_new"
    shutil.copytree(whats_new.DIR, d)
    monkeypatch.setattr(whats_new, "DIR", str(d))
    monkeypatch.setattr(whats_new, "SHOTS", str(d / "shots"))
    page = {"title": "A new thing", "text": "It does this.", "shot": "new_thing", "go": "quests"}
    (d / "next").mkdir(exist_ok=True)
    (d / "next" / "a_thing.json").write_text(json.dumps(page), encoding="utf-8")
    (d / "shots" / "new_thing.webp").write_bytes(b"x")
    return d


def test_a_release_takes_the_pages(tmp_path, monkeypatch):
    d = _copy(tmp_path, monkeypatch)
    for f in (d / "next").iterdir():   # however many pages the real one has collected by now
        if f.name != "a_thing.json":
            f.unlink()
    topics = [t for t, _ in whats_new.pages("next")]
    assert topics == ["a_thing"]
    whats_new.release("90.0", "Big one")
    assert [t for t, _ in whats_new.pages("90.0")] == topics
    assert whats_new.pages("next") == []
    assert whats_new.versions()[0] == "90.0"
    assert whats_new.check() == []
    # tours older than the last three go, and so do pictures nothing names
    for v in ["91.0", "92.0"]:
        (d / "next" / "b.json").parent.mkdir(exist_ok=True)
        (d / "next" / "b.json").write_text(json.dumps({"title": "B", "text": "C.", "pic": "scenes:defeat"}), encoding="utf-8")
        whats_new.release(v, "More")
    assert whats_new.versions() == ["92.0", "91.0", "90.0"]
    assert (d / "shots" / "new_thing.webp").exists()
    assert not (d / "shots" / "banter.webp").exists()


def test_a_release_without_a_tour_is_noticed(tmp_path, monkeypatch):
    _copy(tmp_path, monkeypatch)
    monkeypatch.setattr(whats_new, "game_version", lambda: "90.0")
    assert any("90.0 has no tour" in b for b in whats_new.check())
    monkeypatch.setattr(whats_new, "game_version", lambda: "90.0.1")   # a small fix needs none
    assert whats_new.check() == []


def test_bad_pages_are_noticed(tmp_path, monkeypatch):
    d = _copy(tmp_path, monkeypatch)
    (d / "next" / "bad.json").write_text(json.dumps({"title": "x" * 60, "text": "", "go": "nowhere", "feature": "none"}), encoding="utf-8")
    bad = "\n".join(b for b in whats_new.check() if "bad.json" in b)
    for words in ["title has", "no text", "no picture", "doesn't know", "no feature"]:
        assert words in bad
