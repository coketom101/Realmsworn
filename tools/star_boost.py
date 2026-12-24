"""Every star power gets stronger (Thomas, 2026-12-24: "All star powers and bonues stars get buffs").

boost(star, n, goals) raises the numbers of one star design in its abilities and its text together:

  * stats: every "+a|+b" gains 1 on each side it already has ("+1|+0" becomes "+2|+0")
  * damage, healing and drain: 1 more (2 more from 4 on)
  * a level-up head start ("Add 2 Spare Parts toward my level-up"): 1 more, but never the whole level-up
  * stacks handed out ("give it 1 Venom"): 1 more
  * a goal ("After 8 kills", "every 3 spells"): about a fifth sooner

A number moves only when the text and the abilities agree on it, so a text can never promise something else than the
star does; a star none of these reach returns None and needs a design of its own (tools/star_dynamic/). Draws, mana,
costs and card counts stay: more of those decks a champion out or fills its hand.
"""
import copy
import json
import re

STAT = re.compile(r"\+(\d+)\|\+(\d+)")
OWN = ("self", "own_nexus")


def _walk(o, fn):
    if isinstance(o, dict):
        fn(o)
        for v in o.values():
            _walk(v, fn)
    elif isinstance(o, list):
        for v in o:
            _walk(v, fn)


def _own_side(o):
    t = str(o.get("target", ""))
    return "ally" in t or "allies" in t or t in OWN


def _up(n):
    return n + (2 if n >= 4 else 1)


def _stats(text, ab):
    """Raises the "+a|+b" pairs that the text and the abilities share."""
    pairs = {(int(a), int(b)) for a, b in STAT.findall(text)} - {(0, 0)}
    found = []

    def look(o):
        for p, h in (("power", "health"), ("improve_power", "improve_health")):
            if o.get("op") in ("buff", "buff_hand", "summon", "create", "iterate") and (p in o or h in o):
                a, b = o.get(p, 0), o.get(h, 0)
                if isinstance(a, int) and isinstance(b, int) and (a, b) in pairs:
                    found.append((o, p, h, a, b))
    _walk(ab, look)
    if not found or {(a, b) for *_, a, b in found} != pairs:
        return text, False
    for o, p, h, a, b in found:
        if a:
            o[p] = a + 1
        if b:
            o[h] = b + 1
    return STAT.sub(lambda m: "+%d|+%d" % (int(m[1]) + (int(m[1]) > 0), int(m[2]) + (int(m[2]) > 0)), text), True


def _amounts(text, ab, ops, pattern, up=_up):
    """Raises fixed amounts of `ops` when the numbers `pattern` finds in the text are exactly theirs."""
    found = []

    def look(o):
        if o.get("op") in ops and isinstance(o.get("amount"), int) and o["amount"] > 0:
            found.append(o)
    _walk(ab, look)
    if "damage" in ops and any(_own_side(o) for o in found):
        return text, False      # a star that hurts your own side keeps its price: only what you get for it grows
    rx = re.compile(pattern)
    said = [int(m[1]) for m in rx.finditer(text)]
    if not found or not said or set(said) != {o["amount"] for o in found}:
        return text, False
    for o in found:
        o["amount"] = up(o["amount"])

    def sub(m):
        s, e = m.start(1) - m.start(), m.end(1) - m.start()
        return m[0][:s] + str(up(int(m[1]))) + m[0][e:]
    return rx.sub(sub, text), True


def _head_start(text, ab, goals):
    m = re.search(r"\bAdd (\d+) ([^.]*?) toward my level-up", text)
    if not m:
        return text, False
    n = int(m[1])
    hits = []

    def look(o):
        if o.get("op") == "add_counter" and o.get("amount") == n and o.get("counter") in goals:
            hits.append(o)
    for a in ab:
        if a["trigger"] == "game_start":
            _walk(a, look)
    if len(hits) != 1 or n + 1 >= goals[hits[0]["counter"]]:
        return text, False
    hits[0]["amount"] = n + 1
    more = "s" if n == 1 and not m[2].endswith("s") else ""   # "Add 1 climb" becomes "Add 2 climbs"
    return text[:m.start(1)] + str(n + 1) + " " + m[2] + more + text[m.end(2):], True


def _sooner(text, ab):
    """Goals the text prints as a number and the abilities compare a counter with: a fifth sooner."""
    vals = {}

    def look(o):
        if o.get("type") == "compare" and isinstance(o.get("right"), int) and o.get("op") == ">=" and isinstance(o.get("left"), dict) \
                and ("counter" in o["left"] or "count" in o["left"]):
            vals.setdefault(o["right"], []).append((o, "right"))
        if o.get("type") == "counter_at_least" and isinstance(o.get("value"), int):
            vals.setdefault(o["value"], []).append((o, "value"))
    _walk(ab, look)
    vals = {v: os for v, os in vals.items() if v >= 4 and len(re.findall(r"(?<![\d|+-])%d(?![\d|])" % v, text)) == 1}
    if len(vals) != 1:
        return text, False
    (v, os), = vals.items()
    # another use of the same number in the abilities (a reset, a repeat) would fall out of step
    if json.dumps(ab).count(": %d," % v) + json.dumps(ab).count(": %d}" % v) != len(os):
        return text, False
    new = max(3, v - max(1, round(v / 5)))
    for o, k in os:
        o[k] = new
    return re.sub(r"(?<![\d|+-])%d(?![\d|])" % v, str(new), text), True


def boost(text, abilities, goals):
    ab = copy.deepcopy(abilities)
    done = []
    text, ok = _head_start(text, ab, goals)
    done += ["head start"] * ok
    text, ok = _stats(text, ab)
    done += ["stats"] * ok
    text, ok = _amounts(text, ab, ("damage", "drain"), r"\b(?:[Dd]eal|[Dd]rain|deals|takes) (\d+)\b")
    done += ["damage"] * ok
    text, ok = _amounts(text, ab, ("heal",), r"\b[Hh]eal (?:your Nexus|it|all allies|them|me|your allies|your champions|your strongest ally|your weakest ally|all allies and your Nexus|your Nexus and all allies) (?:for )?(\d+)\b")
    done += ["healing"] * ok
    if not done or done == ["head start"]:
        text, ok = _sooner(text, ab)
        done += ["sooner"] * ok
    return (text, ab, done) if done else None
