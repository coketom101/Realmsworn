"""Everywhere pass (2026-12-07, Thomas: "can we have everwhere buff keyword in the game and change many locations
that would fit this keyword").

The engine's Everywhere buffs (EFFECT_ENGINE.md "Everywhere"): buff / grant_keyword / add_stacks with
"everywhere": true reach the matching units on your board now and every matching unit card of yours wherever it is
(hand, deck, created or summoned later). This pass turns player effects that fit the idea into Everywhere effects:

  * a permanent buff, keyword or stacks for a group of your units: your champions, or your units of a subtype or with
    a keyword ("your Drakes", "your allies with Legacy"; plain "all allies" stays on the board, it would be too much
    on a whole deck);
  * fired by a moment that comes once or once a round: a spell, When played / summoned, Game Start, Round Start,
    Round End, a level-up, a Countdown, Last Breath (not by every death, summon, card or spell, which would pile up
    on the whole deck many times a round);
  * on player content: cards, star powers, champion Marks, relics, card items, adventure powers, treasures. Enemy
    powers (foes, bosses, elites, map effects, curses) are left alone, so enemies do not get stronger.

Buffs only: an Everywhere effect does everything the board-only effect did, and more (Thomas's standing rule).

The card text gains the keyword after the group it reaches ("Grant your Drakes Everywhere +1|+1", "Your allies with
Doom get +1|+0 Everywhere"). An entry whose text cannot be matched safely is left as it was and listed by --report.

Other tools own some of these files and re-write them (star_rewrite.py, champion_marks.py, signature_relics.py,
relics_batch2.py, make_items_batch2.py, batch scripts). Re-run this pass after them (run_chain.sh runs it after
star_rewrite.py); `--check` (tests/test_everywhere_pass.py) fails while an entry that fits is not converted yet.
    python tools/everywhere_pass.py            apply (edits the JSON in place, keeping each file's layout)
    python tools/everywhere_pass.py --check    exit 1 if anything is left to convert
    python tools/everywhere_pass.py --report   list every converted entry and every skipped one with the reason
    python tools/everywhere_pass.py --markdown docs/balance/everywhere_2026-12-07.md   the change list for people
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

KINDS = ("cards", "powers", "relics", "items")
OPS = ("buff", "grant_keyword", "add_stacks")
GROUPS = ("all_allies", "other_allies", "ally_champions")
# Moments that fire at most about once a round (None: a spell's own effects).
TRIGGERS = (None, "on_play", "on_summon", "game_start", "round_start", "round_end", "champion_levels_up",
            "on_countdown", "ally_countdown_completes", "on_death", "season_turns", "on_level_up")
# Text of the effects of these ids is left alone (reason).
SKIP = {
    "base:loot_drowned_lantern": "the buff is for the revived allies ('grant them'), not a group",
    "base:star_gorm_6": "devours an enemy: the gain is that unit's stats, a board moment",
}
# Words for keywords and subtypes in card text (plural forms are matched loosely).
ENEMY_HINTS = ("foe_", "boss", "elite", "miniboss", "node_", "curse", "encounter", "enemy_", "phase")


def content_files():
    out = []
    for kind in KINDS:
        for pat in ("content/**/%s.json" % kind, "content/**/%s/*.json" % kind):
            out += glob.glob(os.path.join(ROOT, pat), recursive=True)
    return sorted(set(out))


def enemy_power_ids():
    """Power ids an enemy uses: enemy blocks, foes, boss phases and map effects anywhere in content."""
    found = set()

    def walk(o, enemy):
        if isinstance(o, dict):
            for k, v in o.items():
                e = enemy or k in ("enemy", "foes", "phases", "enemy_powers", "node_effects", "effects_enemy")
                if k in ("powers", "enemy_powers", "boss_powers", "phase_powers", "power") and e:
                    for x in (v if isinstance(v, list) else [v]):
                        if isinstance(x, str):
                            found.add(x)
                walk(v, e)
        elif isinstance(o, list):
            for v in o:
                walk(v, enemy)

    for f in glob.glob(os.path.join(ROOT, "content/**/*.json"), recursive=True):
        if os.sep + "schemas" + os.sep in f:
            continue
        try:
            data = json.load(open(f, encoding="utf-8"))
        except ValueError:
            continue
        name = os.path.basename(f)
        walk(data, name.startswith(("foes", "adventures", "encounters", "node_effects", "pack_adventures", "set_adventures", "portents", "giants", "bounties")))
    return found


def enemy_card_ids():
    """Cards only enemies play (tools/card_curve.py's sides: in no player deck, reward pool or offer)."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import card_curve
    db = card_curve.Db()
    return {cid for cid in db.cards if db.side(cid) == "enemy"}


def is_enemy(entry, kind, enemy_ids):
    eid = str(entry.get("id", ""))
    if kind in ("powers", "cards") and eid in enemy_ids:
        return True
    local = eid.split(":", 1)[-1]
    if any(h in local for h in ENEMY_HINTS):
        return True
    if entry.get("format") == "enemy" or entry.get("enemy_only"):
        return True
    text = str(entry.get("text", ""))
    return text.startswith(("Boss power.", "Miniboss power.", "Elite power.", "Enemy power."))


def _abilities(entry, kind):
    """(trigger, effect list owner) pairs: a spell's own effects (trigger None) and every ability's effects."""
    out = []
    if kind == "cards" and entry.get("type") == "spell":
        out.append((None, entry.get("effects", [])))
    for a in entry.get("abilities", []) or []:
        if isinstance(a, dict):
            out.append((a.get("trigger"), a.get("effects", [])))
    return out


def _walk_effects(effects, out):
    for e in effects or []:
        if not isinstance(e, dict):
            continue
        out.append(e)
        for k in ("effects", "then", "else", "otherwise", "per_kill", "on_win", "pay"):
            if isinstance(e.get(k), list):
                _walk_effects(e[k], out)
        if isinstance(e.get("options"), list):
            for o in e["options"]:
                _walk_effects(o, out)
    return out


# Keywords whose own rules already keep a buff (Feed Bramble: Companions keep it for the adventure).
OWN_RULES = ("expansion1:companion",)


# Treasures (boss loot, one carried per adventure) are the big moments: their plain "all allies" buffs go Everywhere
# too, when fired once (not every round).
WIDE_TRIGGERS = (None, "on_play", "on_summon", "game_start", "on_countdown", "ally_countdown_completes", "on_death",
                 "champion_levels_up", "on_level_up")


def fits(e, wide=False):
    if e.get("op") not in OPS or e.get("target") not in GROUPS:
        return False
    if e.get("with_keyword") in OWN_RULES:
        return False
    if e["op"] == "buff":
        if e.get("duration", "round") != "permanent":
            return False
        if not (_num(e.get("power", 0)) or _num(e.get("health", 0))):
            return False
        if _negative(e.get("power", 0)) or _negative(e.get("health", 0)):
            return False
    if e["op"] == "grant_keyword" and e.get("duration", "permanent") != "permanent":
        return False
    if e["op"] == "add_stacks" and _negative(e.get("amount", 1)):
        return False
    filtered = any(k in e for k in ("with_subtype", "with_keyword"))
    return filtered or e["target"] == "ally_champions" or wide


def _num(v):
    return v if isinstance(v, int) else (1 if isinstance(v, dict) else 0)


def _negative(v):
    return isinstance(v, int) and v < 0


# ------------------------------------------------------------------------------------------------------------ text
STAT = r"[+-]\d+\|[+-]\d+"
VERB = r"(?:[Gg]rant|[Gg]ive|[Gg]ain)"


def _stat(e):
    p, h = e.get("power", 0), e.get("health", 0)
    if isinstance(p, int) and isinstance(h, int):
        return "+%d|+%d" % (p, h)
    return None


def rewrite_text(text, effects, names):
    """Adds "Everywhere" after the group each converted effect reaches. Returns the new text or None if no safe place
    was found for every effect. names: keyword id -> display name."""
    if "Everywhere" in text:
        return text
    places = []
    for e in effects:
        spot = _find_spot(text, e, names)
        if spot is None:
            return None
        places.append(spot)
    # one mark per sentence: effects on the same group ("Grant your champions Challenger and +1|+1") share it
    keep = {}
    for pos in places:
        sentence = len(re.findall(r"[.:] ", text[:pos]))
        keep[sentence] = min(pos, keep.get(sentence, pos))
    out = text
    for pos in sorted(set(keep.values()), reverse=True):
        out = out[:pos] + " Everywhere" + out[pos:]
    return out


def _find_spot(text, e, names):
    stat = _stat(e) if e["op"] == "buff" else None
    kw = names.get(e.get("keyword", ""), "") if e["op"] != "buff" else ""
    if e["op"] == "buff" and stat is None:
        tail = r"\+\d+\|\+\d+|\+[A-Za-z]"
    elif e["op"] == "buff":
        tail = re.escape(stat)
    elif e["op"] == "grant_keyword":
        tail = r"(?:%s and )?(?i:%s)" % (STAT, re.escape(kw)) if kw else None
    else:
        if not kw:
            return None
        # "Give your allies with Hype 1 Hype" (number first) before "Give my other allies Ember 1"
        return _spot(text, e, r"\d+ (?:more )?%s" % re.escape(kw)) or _spot(text, e, r"%s \d+" % re.escape(kw))
    if tail is None:
        return None
    return _spot(text, e, tail)


def _spot(text, e, tail):
    # "Grant your Drakes +1|+1" / "grant them +2|+2 and Overwhelm" -> after the group words
    pat = re.compile(r"\b%s (?P<group>(?:(?!\b%s\b)[^.:;])*?) (?P<tail>%s)" % (VERB, VERB, tail))
    hits = [m for m in pat.finditer(text) if _group_ok(m.group("group"), e)]
    if len(hits) == 1:
        return hits[0].end("group")
    # "Your Drakes get +1|+1" / "your allies with Doom get +1|+0" -> after the stats
    pat2 = re.compile(r"\b[Yy]our (?P<group>[^.:;]*?) (?:get|gain|have) (?P<tail>%s)" % tail)
    hits = [m for m in pat2.finditer(text) if _group_ok(m.group("group"), e)]
    if len(hits) == 1:
        return hits[0].end("tail")
    return None


def _group_ok(group, e):
    g = group.lower()
    if len(g) > 60 or "enemy" in g or "enemies" in g:
        return False
    if e["target"] == "ally_champions":
        return "champion" in g or g in ("them", "him", "her")
    return True


# ------------------------------------------------------------------------------------------------------------ pass
def convert_entry(entry, kind, names, enemy_ids=frozenset()):
    """Turns an entry's fitting effects into Everywhere effects and its text with them. Returns "done", "already",
    "skipped: <why>" or "" (nothing fits)."""
    eid = str(entry.get("id", ""))
    if is_enemy(entry, kind, enemy_ids):
        return ""
    found = []
    treasure = kind == "cards" and bool(entry.get("loot"))
    for trig, effects in _abilities(entry, kind):
        if trig not in TRIGGERS:
            continue
        for e in _walk_effects(effects, []):
            if fits(e, treasure and trig in WIDE_TRIGGERS):
                found.append(e)
    if not found:
        return ""
    todo = [e for e in found if not e.get("everywhere")]
    if not todo:
        return "already"
    if eid in SKIP:
        return "skipped: " + SKIP[eid]
    text = str(entry.get("text", ""))
    if not text:
        return "skipped: no text"
    new = rewrite_text(text, todo, names)
    if new is None:
        return "skipped: text did not match"
    if _too_long(entry, new, text):
        return "skipped: text would be too long"
    for e in todo:
        e["everywhere"] = True
    entry["text"] = new
    return "done"


# The length guard decides whether an effect is converted at all, so it keeps the card wording limits of the day this
# pass was made (120 characters, 170 for champions, and the long texts allowed then). The 2026-12-10 text pass lowered
# card_wording.py's limits for the words only; tying this guard to them would have changed which effects are Everywhere.
GUARD_LEN, GUARD_LEN_CHAMPION = 120, 170
GUARD_LONG_OK = frozenset((
    "forgotten:emberlyn", "forgotten:emberlyn_2", "forgotten:emberlyn_3", "forgotten:jarek", "forgotten:jarek_2",
    "forgotten:juleth", "forgotten:juleth_2", "forgotten:juleth_3", "forgotten:professor", "forgotten:drystan_2",
    "forgotten:jalena", "forgotten:jalena_2", "forgotten:jalena_3", "forgotten:professor_2", "forgotten:professor_3",
    "forgotten:drystan_3", "expansion1:hrimgard", "expansion1:hrimgard_awake", "expansion1:chime", "base:garrow",
    "base:garrow_2", "base:garrow_3", "expansion1:almer", "expansion1:almer_3", "expansion1:talisman",
    "expansion1:power_the_table", "expansion1:power_the_door", "beyond:boss_voice_of_the_moot",
    "beyond:boss_endless_lullaby", "beyond:boss_every_copy_at_once", "beyond:boss_spine_awakens"))


def _too_long(entry, new, old):
    """The length guard (star powers are not held to it): see GUARD_LEN."""
    if entry.get("kind") == "star_power":
        return False
    champ = entry.get("champion") or entry.get("supertype") == "champion"
    limit = GUARD_LEN_CHAMPION if champ else GUARD_LEN
    if entry.get("id") in GUARD_LONG_OK or len(old) > limit:
        return False
    return len(new) > limit


def keyword_names():
    names = {}
    for f in glob.glob(os.path.join(ROOT, "content/**/keywords.json"), recursive=True) + \
            glob.glob(os.path.join(ROOT, "content/**/keywords/*.json"), recursive=True):
        try:
            for k in json.load(open(f, encoding="utf-8")).get("keywords", []):
                names[k["id"]] = k.get("name", k["id"])
        except (ValueError, KeyError):
            continue
    return names


def _one_per_line(data, kind):
    """The layout some generators use (treasures_batch2.py): one entry per line."""
    if set(data) != {"schema_version", kind}:
        return None
    lines = ",\n  ".join(json.dumps(c, ensure_ascii=False) for c in data[kind])
    return '{\n "schema_version": %s,\n "%s": [\n  %s\n ]\n}\n' % (json.dumps(data["schema_version"]), kind, lines)


def dumps(data, kind, raw, style):
    if style is None:
        return _one_per_line(data, kind)
    return json.dumps(data, **style) + ("\n" if raw.endswith("\n") else "")


def layout_of(raw, data):
    kind = next((k for k in KINDS if isinstance(data.get(k), list)), None)
    if kind and _one_per_line(data, kind) == raw:
        return None
    text = raw[:-1] if raw.endswith("\n") else raw
    for ascii_only in (False, True):
        for indent in (1, 2, "\t", 4, None):
            style = {"indent": indent, "ensure_ascii": ascii_only}
            if json.dumps(data, **style) == text:
                return style
    return {"indent": 1 if "\n \"" in raw else 2, "ensure_ascii": False}


_SHARED = {}


def convert(entry, kind):
    """For the tools that write these entries themselves (star_rewrite.py, champion_marks.py, signature_relics.py,
    make_items_batch2.py): converts one entry the same way this pass does, so their --check stays in step."""
    if "names" not in _SHARED:
        _SHARED["names"] = keyword_names()
        _SHARED["enemy"] = enemy_power_ids() | enemy_card_ids()
    convert_entry(entry, kind, _SHARED["names"], _SHARED["enemy"])
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import card_wording
    return card_wording.reword(entry, kind)


def run(write):
    names = keyword_names()
    enemy = enemy_power_ids() | enemy_card_ids()
    results = []
    for path in content_files():
        raw = open(path, encoding="utf-8").read()
        data = json.loads(raw)
        style = layout_of(raw, data)
        kind = next((k for k in KINDS if isinstance(data.get(k), list)), None)
        if kind is None:
            continue
        changed = False
        for entry in data[kind]:
            if not isinstance(entry, dict):
                continue
            r = convert_entry(entry, kind, names, enemy)
            if r:
                results.append((r, kind, entry.get("id", ""), entry.get("text", ""), os.path.relpath(path, ROOT)))
            changed = changed or r == "done"
        if changed and write:
            with open(path, "w", encoding="utf-8", newline="\n") as out:
                out.write(dumps(data, kind, raw, style))
    return results


ORDER = ["cards", "treasures", "star powers", "Champion Marks", "relics", "items", "adventure powers"]


def _group(kind, e):
    if kind == "powers":
        local = e["id"].split(":", 1)[-1]
        return "star powers" if local.startswith("star_") else "Champion Marks" if "mark_" in local else "adventure powers"
    if kind == "cards" and e.get("loot"):
        return "treasures"
    return kind


def markdown(path):
    import collections
    names, enemy = keyword_names(), enemy_power_ids() | enemy_card_ids()
    rows = []
    for f in content_files():
        data = json.load(open(f, encoding="utf-8"))
        kind = next((k for k in KINDS if isinstance(data.get(k), list)), None)
        for e in (data[kind] if kind else []):
            if isinstance(e, dict):
                r = convert_entry(json.loads(json.dumps(e)), kind, names, enemy)
                if r:
                    rows.append((r, _group(kind, e), e["id"].split(":")[0], e["id"], e.get("name", ""), e.get("text", "")))
    done = [r for r in rows if r[0] in ("already", "done")]
    skip = [r for r in rows if r[0].startswith("skipped")]
    by_kind = collections.Counter(r[1] for r in done)
    by_pack = collections.Counter(r[2] for r in done)
    out = ["# Everywhere buffs: what changed (2026-12-07)", "",
           "Thomas asked for an Everywhere buff keyword and for the effects that fit it to use it. Each entry below still does",
           "everything it did on the board and now also reaches the matching cards in hand, in the deck and summoned or created",
           "later (buffs only). Made by `python tools/everywhere_pass.py`; the rules are in its docstring.", "",
           "Totals: %d entries. By kind: %s. By pack: %s." % (
               len(done), ", ".join("%s %d" % (k, by_kind[k]) for k in ORDER if by_kind[k]),
               ", ".join("%s %d" % kv for kv in sorted(by_pack.items()))), ""]
    for k in ORDER:
        rs = sorted([r for r in done if r[1] == k], key=lambda r: r[3])
        if rs:
            out += ["## %s (%d)" % (k[0].upper() + k[1:], len(rs)), "", "| Id | Name | New text |", "|---|---|---|"]
            out += ["| %s | %s | %s |" % (r[3], r[4].replace("|", "/"), r[5].replace("|", "\\|")) for r in rs]
            out.append("")
    out += ["## Left as they were (%d)" % len(skip), ""]
    out += ["- %s (%s): %s" % (r[3], r[0].replace("skipped: ", ""), r[5]) for r in skip]
    with open(os.path.join(ROOT, path), "w", encoding="utf-8") as fh:
        fh.write("\n".join(out) + "\n")
    return len(done)


def main():
    args = sys.argv[1:]
    if "--markdown" in args:
        print("%d entries -> %s" % (markdown(args[args.index("--markdown") + 1]), args[args.index("--markdown") + 1]))
        return 0
    check = "--check" in args
    results = run(write=not check)
    done = [r for r in results if r[0] == "done"]
    already = [r for r in results if r[0] == "already"]
    skipped = [r for r in results if r[0].startswith("skipped")]
    if "--report" in args:
        for r in sorted(results, key=lambda r: (r[0] != "already" and r[0] != "done", r[1], r[2])):
            print("%-34s %-7s %-48s %s" % (r[0][:34], r[1], r[2], r[3][:120]))
    print("Everywhere: %d converted now, %d already, %d skipped" % (len(done), len(already), len(skipped)))
    if check and done:
        print("Not converted yet (run python tools/everywhere_pass.py):")
        for r in done[:20]:
            print("  ", r[2], r[4])
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
