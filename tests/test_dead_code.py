"""No dead code in src/ (refactor pass, 2026-12-11).

A function, inner class or constant in a game script whose name appears nowhere else (no other script, test, tool,
scene or content file mentions it, not even as a string for call() or a signal) is dead: nothing can reach it. The
check is by whole words, so it only flags names that are certainly unused. Engine callbacks (_ready, _draw ...) are
called by Godot by name and are never flagged.

Data vocabularies kept for reference (lists of the words a content field may hold) go in KEEP with a reason.
"""
import collections
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SEARCH = ["src", "tests", "tools", "content", "assets"]
EXTENSIONS = (".gd", ".tscn", ".json", ".cfg", ".py", ".gdshader", ".gdshaderinc")
ENGINE_CALLBACKS = {
    "_ready", "_process", "_physics_process", "_draw", "_input", "_gui_input", "_unhandled_input",
    "_unhandled_key_input", "_shortcut_input", "_init", "_notification", "_enter_tree", "_exit_tree",
    "_get_minimum_size", "_can_drop_data", "_drop_data", "_get_drag_data", "_to_string", "_make_custom_tooltip", "_get_draw_rect",
    "_has_point", "_get_tooltip", "_structured_text_parser", "_get", "_set", "_get_property_list", "_clips_input",
}
# name -> why it stays although nothing reads it
KEEP = {
    "QUEST_GOALS": "lists the goals a quest relic may name (content vocabulary)",
    "START_KEYS": "lists the start fields a curse may change (content vocabulary)",
    "MUTATOR_KEYS": "lists the mutator fields a curse may hold (content vocabulary)",
    "EFFECT_MUTATORS": "documents the <stop type>_effects mutators (content vocabulary)",
    "TIER_RANK": "documents the order of stop tiers",
    "NONE": "prestige tier 0, named beside its siblings",
    "QUALITIES": "lists the painted_fx setting values",
    "check_tour": "used by tests/suites/tutorial_redo.gd",
}
PATTERNS = [
    ("function", re.compile(r"^\s*(?:static\s+)?func\s+(\w+)", re.M)),
    ("class", re.compile(r"^\s*class\s+(\w+)", re.M)),
    ("constant", re.compile(r"^\s*const\s+(\w+)", re.M)),
]


def _texts():
    out = {}
    for top in SEARCH:
        for dirpath, _dirs, files in os.walk(os.path.join(ROOT, top)):
            for f in files:
                if f.endswith(EXTENSIONS):
                    p = os.path.join(dirpath, f)
                    try:
                        with open(p, encoding="utf-8") as fh:
                            out[os.path.relpath(p, ROOT)] = fh.read()
                    except (UnicodeDecodeError, OSError):
                        pass
    return out


def unused():
    texts = _texts()
    words = collections.Counter(re.findall(r"\b\w+\b", "\n".join(texts.values())))
    defined = collections.Counter()
    found = []
    for path, text in texts.items():
        if not (path.startswith("src" + os.sep) and path.endswith(".gd")):
            continue
        for kind, rx in PATTERNS:
            for m in rx.finditer(text):
                defined[m.group(1)] += 1
                found.append((path, kind, m.group(1)))
    out = []
    for path, kind, name in found:
        if name in ENGINE_CALLBACKS or name in KEEP:
            continue
        if words[name] <= defined[name]:
            out.append("%s: %s %s" % (path, kind, name))
    return sorted(out)


def test_no_unreachable_code():
    left = unused()
    assert left == [], "nothing uses these (delete them, or add to KEEP with a reason): %s" % left


def test_keep_list_is_current():
    texts = _texts()
    src = "\n".join(t for p, t in texts.items() if p.startswith("src" + os.sep))
    gone = [n for n in KEEP if not re.search(r"\b(?:func|const|class)\s+%s\b" % n, src)]
    assert gone == [], "KEEP names that no longer exist in src/: %s" % gone
