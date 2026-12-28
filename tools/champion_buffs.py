"""Champion buffs (2026-12-07, Thomas: "have a look at all champions and see where they can be buffed").

Every champion played whole adventures in tools/balance_sweep.py (Nightmare Ashen Road at max stars, Ashen Road at
level 1). The champions far below the roster were buffed here, and so were the ones that rarely reach their second
level-up. Buffs only: nothing gets weaker (Thomas's standing rule). Report: docs/balance/champion_buffs_2026-12-07.md.

Cards (every champion form, champion spells, starting-deck cards), champion entries (level rewards) and decks are
edited in place by id, in whichever content file holds them, keeping each file's layout. Star powers are not changed here: tools/star_rewrite.py owns them, so star buffs are in
its design modules (tools/star_rewrite_<pack>.py, tools/champions63/*.py, tools/worlds2/*.py).

Each patch names a value before and after the buff. A card that still has the old value gets the new one; a card that
has neither means someone changed it since, and the script stops so the buff can be looked at again.

Re-run it after any script that rewrites champion cards (tools/champions63/build.py via run_chain.sh,
tools/worlds2_build.py, beyond_batchN.py, expansion1_batchN.py, roster_batchN.py, level3_forms.py, astralab_court.py,
import_astralab.gd + balance_astralab.py) and after tools/card_wording.py --fix.
    python tools/champion_buffs.py           apply
    python tools/champion_buffs.py --check   exit 1 if any buff is missing (tests run it)
    python tools/champion_buffs.py --list    print every patch
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

from champion_buffs_list import PATCHES as BUFFS  # noqa: E402  (the buffs; this file is the machinery)
from champion_identity_list import PATCHES as IDENTITY_2026_12_11  # noqa: E402  (identity reworks, 2026-12-11)
from champion_swaps_list import PATCHES as SWAPS  # noqa: E402  (playstyle swaps, 2026-12-18)
from champion_rework_list import PATCHES as REWORKS  # noqa: E402  (the ten weakest reworked, 2026-12-28)

IDENTITY = list(IDENTITY_2026_12_11) + list(SWAPS) + list(REWORKS)

# Identity reworks (tools/champion_identity_list.py) replace whole fields (abilities, text, level_up, effects, deck
# cards). Their "before" values are too long to write by hand, so `--stamp` stores each field's current value in
# tools/champion_identity_before.json the first time a rework names it; after that they are checked like any buff.
STAMPED = "<stamped>"
STAMP_FILE = os.path.join(ROOT, "tools", "champion_identity_before.json")


def _stamps():
    return json.load(open(STAMP_FILE, encoding="utf-8")) if os.path.exists(STAMP_FILE) else {}


def _resolve(patches, stamps):
    out, latest = [], {}
    for cid, path, before, after in patches:
        if before == STAMPED:  # a field two lists rework: the later one starts from what the earlier one wrote
            before = latest.get((cid, path), stamps.get(cid, {}).get(path, STAMPED))
        latest[(cid, path)] = after
        out.append((cid, path, before, after))
    return out


PATCHES = list(BUFFS) + _resolve(IDENTITY, _stamps())
# A field that two lists patch (Orla's text: a swap, then a rework): once the later patch is in, the earlier one is over.
LAST = {(cid, path): after for cid, path, _, after in PATCHES if not path.endswith(".+")}


# ------------------------------------------------------------------------------------------------------- machinery
KINDS = ("cards", "champions", "decks")


def content_files():
    out = []
    for kind in KINDS:
        for pat in ("content/**/%s.json" % kind, "content/**/%s/*.json" % kind):
            out += glob.glob(os.path.join(ROOT, pat), recursive=True)
    return sorted(set(out))


def _walk(card, path):
    """Returns (container, key) for a dotted path; numbers index lists."""
    parts = path.split(".")
    cur = card
    for p in parts[:-1]:
        cur = cur[int(p)] if isinstance(cur, list) else cur.setdefault(p, {})
    last = parts[-1]
    return cur, (int(last) if isinstance(cur, list) else last)


LEVEL_RE = re.compile(r"(Level up:[^.]*?)\b(\d+)\b")


def _level_text(t, n):
    m = LEVEL_RE.search(t)
    return int(m.group(2)) == n if m else False


def state(card, path, before, after):
    """'done', 'todo' or 'drift'."""
    if path in ("text", "level_text"):
        # A text the card wording pass shortened by hand (tools/card_wording_rewrites.json) counts as done when one of
        # the texts it replaced had the buff.
        r = _wording_rewrites().get(card.get("id"))
        if r and card.get("text") == r["new"]:
            olds = r["old"] if isinstance(r["old"], list) else [r["old"]]
            if any(_text_state(dict(card, text=o), path, before, after) == "done" for o in olds):
                return "done"
    s = _text_state(card, path, before, after)
    if s == "drift" and path == "text":
        # the wording pass's automatic short forms ("Grant me +1|+1" -> "I get +1|+1") apply to the patch words too
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        import card_wording
        b2, a2 = (card_wording._auto(x, {}, {}, "other") for x in (before, after))
        if (b2, a2) != (before, after):
            s = _text_state(card, path, b2, a2)
    return s


_REWRITES = {}


def _wording_rewrites():
    if "all" not in _REWRITES:
        path = os.path.join(ROOT, "tools", "card_wording_rewrites.json")
        _REWRITES["all"] = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
    return _REWRITES["all"]


def _text_state(card, path, before, after):
    if path == "text":
        t = card.get("text", "")
        if t == after or (after in t and before not in t):
            return "done"
        return "todo" if before in t else "drift"
    if path == "level_text":
        t = card.get("text", "")
        return "done" if _level_text(t, after) else ("todo" if _level_text(t, before) else "drift")
    if path.endswith(".+"):
        try:
            box, key = _walk(card, path[:-2])
        except (IndexError, KeyError, ValueError):
            return "drift"
        return "done" if after in box.get(key, []) else "todo"
    try:
        box, key = _walk(card, path)
        if after == DELETE and key not in box:
            return "done"
        # A stamped key the card never had (a level-1 form with no abilities) counts as None.
        cur = box.get(key) if isinstance(box, dict) else box[key]
    except (IndexError, KeyError, ValueError, TypeError):
        return "drift"
    return "done" if cur == after else ("todo" if cur == before else "drift")


DELETE = "<delete>"   # an identity rework that takes a key away (a spell that no longer needs a target)


def apply_one(card, path, before, after):
    if after == DELETE:
        box, key = _walk(card, path)
        box.pop(key, None)
    elif path == "text":
        card["text"] = card["text"].replace(before, after)
    elif path == "level_text":
        card["text"] = LEVEL_RE.sub(lambda m: m.group(1) + str(after), card["text"], count=1)
    elif path.endswith(".+"):
        box, key = _walk(card, path[:-2])
        box.setdefault(key, []).append(after)
    else:
        box, key = _walk(card, path)
        box[key] = after


def run(write):
    by_id = {}
    for cid, path, before, after in PATCHES:
        by_id.setdefault(cid, []).append((path, before, after))
    found, todo, drift = set(), [], []
    for f in content_files():
        raw = open(f, encoding="utf-8").read()
        data = json.loads(raw)
        style = layout_of(raw, data)
        changed = False
        for card in [e for kind in KINDS for e in data.get(kind, [])]:
            for path, before, after in by_id.get(card.get("id"), []):
                found.add(card["id"])
                last = LAST.get((card["id"], path), after)
                if last != after and state(card, path, before, last) == "done":
                    continue
                s = state(card, path, before, after)
                if s == "drift":
                    drift.append("%s %s: expected %r or %r" % (card["id"], path, before, after))
                elif s == "todo":
                    todo.append("%s %s" % (card["id"], path))
                    if write:
                        apply_one(card, path, before, after)
                        changed = True
        if changed:
            with open(f, "w", encoding="utf-8", newline="\n") as out:
                out.write(json.dumps(data, **style) + ("\n" if raw.endswith("\n") else ""))
    missing = sorted(set(by_id) - found)
    return todo, drift, missing


def layout_of(raw, data):
    """The json.dumps settings that give back this file's own text, so a patched file only shows its real changes."""
    text = raw.rstrip("\n")
    for indent in (1, 2, "\t", 4, None):
        for ascii_only in (False, True):
            style = {"indent": indent, "ensure_ascii": ascii_only}
            if json.dumps(data, **style) == text:
                return style
    return {"indent": 1 if "\n \"" in raw else 2, "ensure_ascii": False}


def stamp():
    """Stores the current value of every field an identity rework names and that has no stamp yet."""
    stamps = _stamps()
    want = {}
    for cid, path, before, after in IDENTITY:
        if before == STAMPED and path not in stamps.get(cid, {}):
            want.setdefault(cid, []).append((path, after))
    n = 0
    for f in content_files():
        data = json.load(open(f, encoding="utf-8"))
        for card in [e for kind in KINDS for e in data.get(kind, [])]:
            for path, after in want.get(card.get("id"), []):
                try:
                    box, key = _walk(card, path)
                    cur = box[key]
                except (IndexError, KeyError, ValueError, TypeError):
                    cur = None
                if cur == after:
                    continue
                stamps.setdefault(card["id"], {})[path] = cur
                n += 1
    with open(STAMP_FILE, "w", encoding="utf-8", newline="\n") as out:
        out.write(json.dumps(stamps, indent=1, ensure_ascii=False, sort_keys=True) + "\n")
    print("%d fields stamped" % n)
    return 0


def main():
    if "--stamp" in sys.argv:
        return stamp()
    if "--list" in sys.argv:
        for p in PATCHES:
            print("%-40s %-28s %r -> %r" % p)
        return 0
    check = "--check" in sys.argv
    todo, drift, missing = run(not check)
    for m in missing:
        print("unknown card: " + m)
    for d in drift:
        print("changed since the buff: " + d)
    if check:
        for t in todo:
            print("not buffed yet: " + t)
        return 1 if todo or drift or missing else 0
    print("%d patches, %d applied now, %d drifted, %d unknown cards" % (len(PATCHES), len(todo), len(drift), len(missing)))
    return 1 if drift or missing else 0


if __name__ == "__main__":
    sys.exit(main())
