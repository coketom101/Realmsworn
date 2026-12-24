"""Star power rewrite (gameplay overhaul Phase 2, Thomas approved 2026-12-06 08:29): new main star powers for every
champion, in one shape (the spec doc "Realmsworn gameplay overhaul: spec and costs", section "Star powers rebuilt"):

  1-star  a head start on the level-up and an engine that runs every round for the champion's plan
  2-star  Game Start: gain 1 mana gem, plus a small themed perk
  3-star  replaces the 1-star with a bigger version (the constellation node "replaces" s1); for the champions listed in
          tools/star_unique_<pack>.py (Thomas, 2026-12-07: "each of the star powers unique to the champion and very
          powerful", the 3-star "not tied in to the first one") the 1-star takes the bigger numbers and the 3-star is
          a power of its own that stands beside it (the node loses "replaces"); the signature item gains a rule there
  4-star  changes how the champion's mechanic works, or spreads it to the whole team
  5-star  a signature card item on the champion card in the starting deck (the champion's keyword plus stats, put
          there by the star node's "items") and an ongoing team effect, often for the champion's subtype
  6-star  a capstone that breaks a rule or adds a win route

Openers (uniqueness step 2, 2026-12-08): tools/star_openers.py runs last over every design. It names the 1-star head
start after the champion's own level-up count ("Add 2 Spare Parts toward my level-up") and gives the 1-/3-stars that
read like another champion's star an engine tied to that champion's mechanic (ENGINES there).

Rules: no once/twice-a-round caps (the engine's loop guard stops real loops) except on triggered draws, which keep
"once a round" (Thomas, 2026-12-06 11:44; tools/uncap_pass.py --check holds star powers to it); stars never let
spells aim at the enemy Nexus; no two stars hand you the same card (tools/star_audit.py); texts follow
tools/card_wording.py (--star). Original names and words only.

The designs live in tools/star_rewrite_<pack>.py (CHAMPIONS: champion id -> Champ). This script edits the star power
entries in place by id (whichever content file holds them), renames the star nodes, puts the signature item on the
5-star node (and drops the old 5-star's extra deck card) and writes the signature items to
content/<pack>/items/star_items.json (ids <pack>:sig_<champion>, archetype "star_signature": never a random reward).

Run it LAST, after any script that rewrites star powers or constellations (tools/star_powers_rework.py,
tools/star_uniqueness_pass.py, tools/beyond_batchN.py, tools/expansion1_batchN.py, tools/balance_astralab.py,
tools/beyond_keywords_retrofit.py, tools/bonus_stars_pass.py): those still hold the old stars of champions that are
not rewritten yet, and this script puts the new ones back.

    python tools/star_rewrite.py            # apply
    python tools/star_rewrite.py --check    # exit 1 if the content differs from the designs here
    python tools/star_rewrite.py --list     # print every rewritten champion's six stars
"""
import copy
import glob
import importlib
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import everywhere_pass  # noqa: E402  (Everywhere buffs: star texts and effects stay converted)

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
CONTENT = os.path.join(ROOT, "content")
MODULES = ["star_rewrite_base", "star_rewrite_exp1", "star_rewrite_beyond", "star_rewrite_astra", "star_rewrite_new63", "star_rewrite_worlds2"]
# Step 4 of the uniqueness work: standalone 3-stars, signature item rules and star fixes per pack (see unique()).
UNIQUE_MODULES = ["star_unique_base", "star_unique_exp1", "star_unique_beyond", "star_unique_astra", "star_unique_new63",
                  "star_unique_worlds2", "star_unique_hellbreak"]
ITEM_FILE = "items/star_items.json"
ARCHETYPE = "star_signature"


# ------------------------------------------------------------------------------------------- effect helpers
def A(trigger, *effects, cond=None, once_round=False, once_game=False, per_round=None):
    """One ability. cond: a condition dict or a list of them. once_round only for triggered draws; per_round only where
    the ability would fire itself again (tools/uncap_pass.py LOOP: a spell copy, a Rally...)."""
    a = {"trigger": trigger, "effects": list(effects)}
    if cond:
        a["conditions"] = cond if isinstance(cond, list) else [cond]
    if once_round or per_round:
        a["restriction"] = {"per_round": per_round or 1}
    elif once_game:
        a["restriction"] = {"per_game": 1}
    return a


def GS(*effects, **kw):
    return A("game_start", *effects, **kw)


def RS(*effects, **kw):
    return A("round_start", *effects, **kw)


def RE(*effects, **kw):
    return A("round_end", *effects, **kw)


def _f(e, f):
    for k, v in f.items():
        if v is not None:
            e[k] = v
    return e


def dmg(t, n, **f):
    return _f({"op": "damage", "target": t, "amount": n}, f)


def heal(t, n, **f):
    return _f({"op": "heal", "target": t, "amount": n}, f)


def drain(t, n):
    return {"op": "drain", "target": t, "amount": n}


def buff(t, p, h, dur="permanent", **f):
    return _f({"op": "buff", "target": t, "power": p, "health": h, "duration": dur}, f)


def temp(t, p, h, **f):
    return buff(t, p, h, "round", **f)


def kw(t, k, dur="permanent", **f):
    return _f({"op": "grant_keyword", "target": t, "keyword": k, "duration": dur}, f)


def tkw(t, k, **f):
    return kw(t, k, "round", **f)


def draw(n=1, **f):
    return _f({"op": "draw", "amount": n}, f)


def gem(n=1):
    return {"op": "gain_gem", "amount": n}


def ctr(name, n=1, **f):
    return _f({"op": "add_counter", "counter": name, "amount": n}, f)


def reset(name):
    """Sets a counter back to 0 (adds minus its value)."""
    return {"op": "add_counter", "counter": name, "amount": {"mul": [{"counter": name}, -1]}}


def summon(card, n=None, **f):
    e = {"op": "summon", "card": card}
    if n is not None:
        e["count"] = n
    return _f(e, f)


def create(card, n=None, **f):
    e = {"op": "create", "card": card}
    if n is not None:
        e["count"] = n
    return _f(e, f)


def stun(t, **f):
    return _f({"op": "stun", "target": t}, f)


def frost(t, **f):
    return _f({"op": "frostbite", "target": t}, f)


def rule(keyword, name, n=1, on="allies"):
    e = {"op": "keyword_rule", "keyword": keyword, "rule": name, "amount": n}
    if on != "allies":
        e["on"] = on
    return e


def echo(trigger, n=1):
    return {"op": "echo", "trigger": trigger, "amount": n}


def stacks(t, k, n):
    return {"op": "add_stacks", "target": t, "keyword": k, "amount": n}


def op(name, **params):
    e = {"op": name}
    e.update(params)
    return e


# values
def C(name):
    return {"counter": name}


def N(what):
    return {"count": what}


def SUB(sub, where="board"):
    return {"subtype_count": sub, "in": where}


# conditions
def cmp(left, o, right):
    return {"type": "compare", "left": left, "op": o, "right": right}


def at_least(name, n):
    return {"type": "counter_at_least", "counter": name, "value": n}


def card_is(card):
    return {"type": "event_card_is", "card": card}


def card_type(t):
    return {"type": "event_card_type", "card_type": t}


def card_sub(s):
    return {"type": "event_card_subtype", "subtype": s}


def has_kw(k):
    return {"type": "event_unit_has_keyword", "keyword": k}


def is_champ():
    return {"type": "event_unit_is_champion"}


def is_other():
    return {"type": "event_is_other"}


def on_board(card=None):
    c = {"type": "champion_on_board"}
    if card:
        c["card"] = card
    return c


def not_(c):
    return {"type": "not", "condition": c}


def any_(*cs):
    return {"type": "any", "conditions": list(cs)}


_CARDS = {}


def here(card):
    """Condition: the champion (any of its forms) is on your board."""
    if not _CARDS:
        _CARDS.update(_load("cards"))
    forms = [c for c in sorted(_CARDS) if c == card or c.startswith(card + "_")]
    if len(forms) == 1:
        return on_board(card)
    return any_(*[on_board(f) for f in forms])


# ------------------------------------------------------------------------------------------- design records
class S:
    def __init__(self, name, text, *abilities):
        self.name, self.text, self.abilities = name, text, list(abilities)


class Champ:
    """item: (name, power, health, [keywords]) plus optional abilities/text: the signature card item.
    stars: {1..6: S}. short: the name the texts use ("Veyra"). sub: the subtype the stars build on."""

    def __init__(self, cid, item, stars, short=None, sub=None, item_text=None, item_abilities=None):
        self.cid, self.stars, self.sub = cid, stars, sub
        self.item = {"name": item[0], "power": item[1], "health": item[2], "keywords": list(item[3])}
        self.item_text = item_text
        self.item_abilities = item_abilities or []
        self.item_rule = None     # text of the item's own rule (star_unique_<pack>.py), after its stats and keywords
        self.alone3 = False       # the 3-star stands beside the 1-star (its node does not replace s1)
        self.short = short


class U:
    """A standalone 3-star plus the signature item's rule (tools/star_unique_<pack>.py). fix: {star: S} for other stars
    that read like another champion's."""

    def __init__(self, star3, rule, *abilities, fix=None):
        self.star3, self.rule, self.abilities, self.fix = star3, rule, list(abilities), fix or {}


def unique(c, u):
    """The 1-star takes the old 3-star's bigger numbers under its own name (never weaker than before at any star
    count), the new 3-star stands beside it, and the signature item gains its rule."""
    old3 = c.stars[3]
    c.stars[1] = S(c.stars[1].name, old3.text, *old3.abilities)
    c.stars[3] = u.star3
    for n, s in u.fix.items():
        c.stars[n] = s
    c.item_rule = u.rule
    c.item_abilities = list(u.abilities)
    c.alone3 = True


# ------------------------------------------------------------------------------------------- content access
def _files(kind):
    out = []
    for pack in [os.path.join(CONTENT, "base")] + sorted(glob.glob(os.path.join(CONTENT, "packs", "*"))):
        if os.path.exists(os.path.join(pack, kind + ".json")):
            out.append(os.path.join(pack, kind + ".json"))
        out += sorted(glob.glob(os.path.join(pack, kind, "*.json")))
    return out


def _load(kind):
    out = {}
    for f in _files(kind):
        with open(f, encoding="utf-8") as fh:
            for e in json.load(fh).get(kind, []):
                out[e["id"]] = e
    return out


def _indent(raw):
    m = re.search(r"\n( +)\"", raw)
    return len(m.group(1)) if m else None


def _write(path, data, raw=None):
    ind = _indent(raw) if raw is not None else 2
    text = json.dumps(data, indent=ind, ensure_ascii=False)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text + "\n")


def keyword_names():
    names = {}
    for f in [os.path.join(CONTENT, "base", "keywords.json")] + glob.glob(os.path.join(CONTENT, "packs", "*", "keywords.json")) \
            + glob.glob(os.path.join(CONTENT, "packs", "*", "keywords", "*.json")):
        for k in json.load(open(f, encoding="utf-8")).get("keywords", []):
            names[k["id"]] = k["name"]
            if ":" not in k["id"]:
                names["base:" + k["id"]] = k["name"]
    return names


DONE_FILE = os.path.join(ROOT, "tests", "star_unique_done.json")


def designs(dynamic=True):
    out = {}
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    for m in MODULES:
        try:
            mod = importlib.import_module(m)
        except ModuleNotFoundError as e:
            if e.name == m:
                continue
            raise
        for c in mod.CHAMPIONS:
            assert c.cid not in out, "two designs for " + c.cid
            out[c.cid] = copy.deepcopy(c)   # the passes below change the designs, and designs() is called more than once
    for m in UNIQUE_MODULES:
        try:
            mod = importlib.import_module(m)
        except ModuleNotFoundError as e:
            if e.name == m:
                continue
            raise
        for cid, u in mod.UNIQUE.items():
            assert cid in out, "%s: no star design for %s" % (m, cid)
            unique(out[cid], u)
    import star_openers  # step 2 of the uniqueness work: 1-/3-star openers with an engine of their own
    star_openers.apply(out)
    import star_tools  # direction 4 of the uniqueness report: 2-stars that come back and improve instead of stacking
    star_tools.apply(out)
    if dynamic:
        import star_dynamic  # every star stronger, and the plain ones redesigned (2026-12-24)
        star_dynamic.apply(out)
    return out


def pack_of(cid):
    return cid.split(":", 1)[0]


def item_id(c):
    return "%s:sig_%s" % (pack_of(c.cid), c.cid.split(":", 1)[1].replace("champ_", ""))


def stat_text(p, h):
    return "+%d|+%d" % (p, h) if (p or h) else ""


def item_entry(c, champs, names):
    it = c.item
    parts = [stat_text(it["power"], it["health"])] if (it["power"] or it["health"]) else []
    kws = [names.get(k, k) for k in it["keywords"]]
    text = c.item_text or (" and ".join([", ".join(parts + kws[:-1]), kws[-1]] if kws and parts + kws[:-1] else parts + kws) + ".")
    if c.item_rule:
        text = (text + " " if parts or kws else "") + c.item_rule
    e = {"id": item_id(c), "name": it["name"], "rarity": "legendary", "applies_to": ["champion"], "champion": c.cid,
         "archetype": ARCHETYPE, "text": text}
    if it["power"]:
        e["power"] = it["power"]
    if it["health"]:
        e["health"] = it["health"]
    if it["keywords"]:
        e["keywords"] = list(it["keywords"])
    if c.item_abilities:
        e["abilities"] = c.item_abilities
    return e


def short_name(c, champs):
    if c.short:
        return c.short
    return champs[c.cid]["name"].split(",")[0].split(" ")[0]


def item_phrase(c, champs, names):
    it = c.item
    bits = ([stat_text(it["power"], it["health"])] if (it["power"] or it["health"]) else []) + [names.get(k, k) for k in it["keywords"]]
    return "%s carries %s (%s)." % (short_name(c, champs), it["name"], ", ".join(bits))


def node_name(n, name):
    return "%d Star%s: %s" % (n, "" if n == 1 else "s", name)


def star_powers(c, consts):
    """{star number: power id} from the champion's default constellation."""
    out = {}
    for const in consts.values():
        if const.get("champion") != c.cid or const.get("default") is False:
            continue
        for n in const.get("nodes", []):
            if n.get("kind") == "star" and n.get("effect", {}).get("powers"):
                out.setdefault(int(n.get("star", 0)), n["effect"]["powers"][0])
        if const.get("default"):
            break
    return out


def power_entry(c, n, pid, champs, names):
    s = c.stars[n]
    text = s.text
    if n == 5:
        text = item_phrase(c, champs, names) + (" " + text if text else "")
    return {"id": pid, "name": s.name, "rarity": "legendary", "kind": "star_power", "champion": c.cid, "text": text,
            "abilities": s.abilities}


def apply(check=False):
    champs, consts = _load("champions"), _load("constellations")
    names = keyword_names()
    todo = designs()
    differ, problems = [], []
    want_powers, want_nodes, want_items = {}, {}, {}
    for cid, c in todo.items():
        if cid not in champs:
            problems.append("unknown champion " + cid)
            continue
        ids = star_powers(c, consts)
        for n in range(1, 7):
            if n not in c.stars:
                problems.append("%s has no %d-star design" % (cid, n))
            elif n not in ids:
                problems.append("%s has no %d-star node" % (cid, n))
            else:
                want_powers[ids[n]] = everywhere_pass.convert(power_entry(c, n, ids[n], champs, names), "powers")
                want_nodes[ids[n]] = (n, c.stars[n].name, c if n == 5 else None, c.alone3)
        for k in c.item["keywords"]:
            if ":" in k:
                problems.append("%s: signature item keyword %s must be a base keyword (packs refuse pack keywords on items)" % (cid, k))
        want_items.setdefault(pack_of(cid), []).append(everywhere_pass.convert(item_entry(c, champs, names), "items"))
    # star powers, in place
    for path in _files("powers"):
        raw = open(path, encoding="utf-8").read()
        data = json.loads(raw)
        changed = False
        for i, p in enumerate(data.get("powers", [])):
            w = want_powers.get(p.get("id"))
            if w is not None and p != w:
                differ.append(p["id"])
                data["powers"][i] = w
                changed = True
        if changed and not check:
            _write(path, data, raw)
    # star nodes: names, and the 5-star's item
    for path in _files("constellations"):
        raw = open(path, encoding="utf-8").read()
        data = json.loads(raw)
        changed = False
        for const in data.get("constellations", []):
            for node in const.get("nodes", []):
                pw = node.get("effect", {}).get("powers", [])
                if node.get("kind") != "star" or len(pw) != 1 or pw[0] not in want_nodes:
                    continue
                n, name, c5, alone3 = want_nodes[pw[0]]
                touched = False
                if n == 3 and alone3 and "replaces" in node:
                    node.pop("replaces")
                    touched = True
                if node.get("name") != node_name(n, name):
                    node["name"] = node_name(n, name)
                    touched = True
                if c5 is not None:
                    eff = node["effect"]
                    want = [{"card": champs[c5.cid]["card"], "item": item_id(c5)}]
                    if eff.get("items") != want or "cards" in eff:
                        eff["items"] = want
                        eff.pop("cards", None)
                        touched = True
                if touched:
                    changed = True
                    differ.append(const["id"] + "/" + node["id"])
        if changed and not check:
            _write(path, data, raw)
    # signature items, one generated file per pack
    for pack, items in want_items.items():
        path = os.path.join(CONTENT, "base" if pack == "base" else os.path.join("packs", pack), ITEM_FILE)
        data = {"schema_version": 1, "items": sorted(items, key=lambda e: e["id"])}
        old = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else None
        if old != data:
            differ.append(os.path.relpath(path, ROOT))
            if not check:
                os.makedirs(os.path.dirname(path), exist_ok=True)
                _write(path, data)
    # the champions with a standalone 3-star, for tests/suites/star_unique.gd
    done = {"schema_version": 1, "champions": sorted(cid for cid, c in todo.items() if c.alone3)}
    old = json.load(open(DONE_FILE, encoding="utf-8")) if os.path.exists(DONE_FILE) else None
    if old != done:
        differ.append(os.path.relpath(DONE_FILE, ROOT))
        if not check:
            _write(DONE_FILE, done)
    for p in problems:
        print("PROBLEM:", p)
    if check:
        if differ:
            print("Differs from tools/star_rewrite.py (run it):", ", ".join(sorted(set(differ))[:20]))
        else:
            print("All %d rewritten champions match." % len(todo))
        return 1 if (differ or problems) else 0
    print("%d champions, %d entries rewritten." % (len(todo), len(set(differ))))
    return 1 if problems else 0


def listing():
    champs = _load("champions")
    names = keyword_names()
    for cid, c in designs().items():
        print("=== %s (%s)" % (champs.get(cid, {}).get("name", cid), cid))
        for n in range(1, 7):
            s = c.stars.get(n)
            if s:
                t = item_phrase(c, champs, names) + " " + s.text if n == 5 else s.text
                print("  %d* %s: %s [%d]" % (n, s.name, t, len(t)))


if __name__ == "__main__":
    if "--list" in sys.argv:
        listing()
        sys.exit(0)
    sys.exit(apply("--check" in sys.argv))
