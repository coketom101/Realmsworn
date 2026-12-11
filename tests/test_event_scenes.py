"""Every story event has its own painted scene (tools/art/event_scenes.py) and points at it."""
import json
import os
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
import event_scenes  # noqa: E402


def test_every_story_event_has_its_picture():
    assert event_scenes.problems() == []


def test_story_events_use_their_own_scene():
    events = event_scenes.story_events()
    assert len(events) >= 90
    for eid, e in events.items():
        assert e["event"]["art"] == eid, eid


def test_prompts_name_no_franchise_or_artist():
    banned = ["riot", "runeterra", "legends of", "studio ghibli", "zoltar", "cyberpunk 2077", "ripperdoc", "in the style of"]
    for row in event_scenes.rows():
        p = row["prompt"].lower()
        assert not any(b in p for b in banned), row["id"]


def test_prompt_list_is_up_to_date():
    import csv
    with open(event_scenes.OUT, encoding="utf-8") as f:
        on_disk = list(csv.DictReader(f))
    assert on_disk == [{k: str(v) for k, v in r.items()} for r in event_scenes.rows()]
