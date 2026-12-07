"""Shared helpers for the overhaul's new cards (Phase 2: general reward cards and champion support cards).

A batch script builds its cards with the helpers below and calls write(). Every card is designed by hand for this
game (original names, numbers, text and looks). write():
  * puts the cards in their own fragment file content/<pack>/cards/<file>.json (rewritten whole each run),
  * marks general cards "reward_pool": true (they join every adventure's card pool) and champion cards
    "support_of": <champion id> (offered in that champion's runs, see AdventureRun._pool),
  * writes each card's picture subject: Worlds Beyond and Astralab cards into their set's
    tools/art/themed_looks/<set>.json "cards", base and Expansion 1 cards into tools/art/overhaul_card_looks.json
    (make_art_list.py reads both),
  * refuses duplicate ids or names and prints every card's power-curve ratio (tools/card_curve.py) so the batch
    can be tuned before it is committed (aim 1.0-1.35; the CI floor is 0.8).
"""
import glob
import json
import os
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CONTENT = os.path.join(ROOT, "content")
ART_TOOLS = os.path.join(ROOT, "tools", "art")
LOOKS_FILE = os.path.join(ART_TOOLS, "overhaul_card_looks.json")

# Worlds Beyond and Astralab regions -> their themed looks file (tools/art/themed_looks/<name>.json)
THEMED_FILE = {
    "The Starfall": "starfall", "The Moonward Isles": "moonward", "Hikari Academy": "hikari",
    "The Ashfall Frontier": "ashfall", "The Gaslit Veil": "gaslit", "The Gilded Necropolis": "necropolis",
    "Reign of Torment": "astra_torment", "Order of the Eternal Light": "astra_elight", "The Final Revelation": "astra_rev",
    "Neon Verge": "neon", "The Worldspine": "spine",
}
HUES = {
    "Crimson Reach": 355, "Iron Dominion": 30, "Frostmere": 200, "Gearhaven": 45, "Cinderholt": 18, "Hollowfen": 275,
    "Saltspire": 190, "Starweald": 245, "Thornwild": 105, "The Starfall": 170, "The Moonward Isles": 330,
    "Hikari Academy": 300, "The Ashfall Frontier": 25, "The Gaslit Veil": 260, "The Gilded Necropolis": 42,
    "Reign of Torment": 340, "Order of the Eternal Light": 48, "The Final Revelation": 230, "Neon Verge": 290,
    "The Worldspine": 95, None: 40,
}


# ------------------------------------------------------------------------------------------- effect helpers
def ab(trigger, effects, conditions=None, per_round=None, per_game=None):
    a = {"trigger": trigger, "effects": effects if isinstance(effects, list) else [effects]}
    if conditions:
        a["conditions"] = conditions if isinstance(conditions, list) else [conditions]
    if per_round:
        a["restriction"] = {"per_round": per_round}
    elif per_game:
        a["restriction"] = {"per_game": per_game}
    return a


def op(name, **kw):
    e = {"op": name}
    e.update(kw)
    return e


def when(effect, *conditions):
    e = dict(effect)
    e["conditions"] = list(conditions)
    return e


def cmp(left, o, right):
    return {"type": "compare", "left": left, "op": o, "right": right}


def cond(kind, **kw):
    c = {"type": kind}
    c.update(kw)
    return c


def perm(t, p, h, **kw):
    return op("buff", target=t, power=p, health=h, duration="permanent", **kw)


def temp(t, p, h, **kw):
    return op("buff", target=t, power=p, health=h, duration="round", **kw)


def grant(t, kw, duration="permanent", **extra):
    return op("grant_keyword", target=t, keyword=kw, duration=duration, **extra)


def stacks(t, kw, n):
    return op("add_stacks", target=t, keyword=kw, amount=n)


def dmg(t, n, **kw):
    return op("damage", target=t, amount=n, **kw)


def heal(t, n):
    return op("heal", target=t, amount=n)


def drain(t, n):
    return op("drain", target=t, amount=n)


def draw(n=1, **kw):
    return op("draw", amount=n, **kw)


def summon(card, n=1, **kw):
    e = op("summon", card=card, **kw)
    if n != 1:
        e["count"] = n
    return e


def create(card, n=1, **kw):
    e = op("create", card=card, **kw)
    if n != 1:
        e["count"] = n
    return e


def count_sub(sub, where="board"):
    return {"subtype_count": sub, "in": where}


# ------------------------------------------------------------------------------------------- batch
class Batch:
    """Cards of one fragment file. `pack` is base, expansion1, beyond, astra_torment, ..."""

    def __init__(self, pack, file_name, region=None, support_of=None, general=True):
        self.pack = pack
        self.file_name = file_name
        self.region = region
        self.support_of = support_of
        self.general = general
        self.cards = []
        self.looks = {}

    # region / champion for the cards that follow
    def at(self, region=None, support_of=None, motif=None):
        self.region = region
        self.support_of = support_of
        self.motif = motif
        return self

    def _id(self, key):
        return key if ":" in key else self.pack + ":" + key

    def _add(self, c, rarity, look, subtypes=None, motif=None):
        c["rarity"] = rarity
        if self.region:
            c["region"] = self.region
        if subtypes:
            c["subtypes"] = list(subtypes)
        if self.support_of:
            c["support_of"] = self.support_of
        elif self.general:
            c["reward_pool"] = True
        c["art"] = {"motif": motif or getattr(self, "motif", None) or "eye", "hue": HUES.get(self.region, 0)}
        assert look, "every card needs a picture subject: " + c["id"]
        self.looks[c["id"]] = look
        self.cards.append(c)
        return c

    def unit(self, key, name, cost, p, h, kw, text, abilities, rarity, subtypes, look, motif=None, stacks_=None):
        c = {"id": self._id(key), "name": name, "type": "unit", "cost": cost, "power": p, "health": h}
        if kw:
            c["keywords"] = list(kw)
        if stacks_:
            c["stacks"] = stacks_
        if abilities:
            c["abilities"] = abilities
        if text:
            c["text"] = text
        return self._add(c, rarity, look, subtypes, motif)

    def spell(self, key, name, cost, speed, text, effects, rarity, look, target=None, kw=None, motif=None, targets=None,
              target_subtype=None):
        c = {"id": self._id(key), "name": name, "type": "spell", "cost": cost, "speed": speed}
        if target:
            c["target"] = target
        if target_subtype:
            c["target_subtype"] = target_subtype
        if targets:
            c["targets"] = targets
        if kw:
            c["keywords"] = list(kw)
        c["effects"] = effects if isinstance(effects, list) else [effects]
        c["text"] = text
        return self._add(c, rarity, look, None, motif)

    def landmark(self, key, name, cost, text, abilities, rarity, look, countdown=None, kw=None, motif=None):
        c = {"id": self._id(key), "name": name, "type": "landmark", "cost": cost}
        if kw:
            c["keywords"] = list(kw)
        if countdown:
            c["countdown"] = countdown
        c["abilities"] = abilities
        c["text"] = text
        return self._add(c, rarity, look, None, motif)

    def equipment(self, key, name, cost, p, h, kw, text, abilities, rarity, look, motif=None):
        c = {"id": self._id(key), "name": name, "type": "equipment", "cost": cost, "power": p, "health": h}
        if kw:
            c["keywords"] = list(kw)
        if abilities:
            c["abilities"] = abilities
        c["text"] = text
        return self._add(c, rarity, look, None, motif)

    # --------------------------------------------------------------------------------------- output
    def path(self):
        return os.path.join(CONTENT, "base" if self.pack == "base" else os.path.join("packs", self.pack), "cards",
                            self.file_name + ".json")

    def write(self):
        mine = {c["id"] for c in self.cards}
        assert len(mine) == len(self.cards), "duplicate id inside the batch"
        others, names = set(), {}
        for f in sorted(glob.glob(os.path.join(CONTENT, "base", "cards.json")) + glob.glob(os.path.join(CONTENT, "base", "cards", "*.json"))
                        + glob.glob(os.path.join(CONTENT, "packs", "*", "cards.json")) + glob.glob(os.path.join(CONTENT, "packs", "*", "cards", "*.json"))):
            if os.path.abspath(f) == os.path.abspath(self.path()):
                continue
            for c in json.load(open(f, encoding="utf-8"))["cards"]:
                others.add(c["id"])
                if not c.get("token"):
                    names[c["name"].lower()] = c["id"]
        clash = sorted(mine & others)
        assert not clash, "ids already used: %s" % clash
        seen, bad = {}, []
        for c in self.cards:
            n = c["name"].lower()
            if n in names or n in seen:
                bad.append("%s (%s)" % (c["name"], names.get(n) or seen.get(n)))
            seen[n] = c["id"]
        assert not bad, "names already used: %s" % bad
        os.makedirs(os.path.dirname(self.path()), exist_ok=True)
        with open(self.path(), "w", encoding="utf-8") as fh:
            json.dump({"schema_version": 1, "cards": self.cards}, fh, indent=1, ensure_ascii=False)
            fh.write("\n")
        self._write_looks()
        return self.path()

    def _write_looks(self):
        themed, plain = {}, {}
        for c in self.cards:
            key = THEMED_FILE.get(c.get("region", ""))
            if self.pack in ("beyond",) or self.pack.startswith("astra_"):
                assert key, "%s: a pack card needs its set's region for its themed look" % c["id"]
                themed.setdefault(key, {})[c["id"]] = self.looks[c["id"]]
            else:
                plain[c["id"]] = self.looks[c["id"]]
        for key, rows in themed.items():
            path = os.path.join(ART_TOOLS, "themed_looks", key + ".json")
            raw = open(path, encoding="utf-8").read()
            d = json.loads(raw)
            prefix = d.get("prefix", "beyond:")
            for cid, look in rows.items():
                assert cid.startswith(prefix), cid
                d.setdefault("cards", {})[cid[len(prefix):]] = look
            second = raw.split("\n")[1]
            with open(path, "w", encoding="utf-8") as fh:
                json.dump(d, fh, indent=len(second) - len(second.lstrip(" ")) or 1, ensure_ascii=False)
                fh.write("\n")
        if plain:
            d = json.load(open(LOOKS_FILE, encoding="utf-8")) if os.path.exists(LOOKS_FILE) else {
                "_note": "Picture subjects for the overhaul's new base and Expansion 1 cards (tools/overhaul_cards.py; "
                         "make_art_list.py adds them to CARD_LOOKS). Original scenes only."}
            d.update(plain)
            with open(LOOKS_FILE, "w", encoding="utf-8") as fh:
                json.dump(d, fh, indent=1, ensure_ascii=False)
                fh.write("\n")

    def report(self, low=0.95, high=1.45):
        """Prints each card's curve ratio; returns the ids outside [low, high]."""
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        import card_curve
        db = card_curve.Db()
        sc = card_curve.Scorer(db)
        out = []
        for c in self.cards:
            s, notes = sc.score(db.cards[c["id"]])
            r = s / card_curve.curve(c)
            mark = "" if low <= r <= high else ("  <-- LOW" if r < low else "  <-- HIGH")
            unrated = any(n.startswith(("unrated", "unknown")) for n in notes)
            if mark or unrated or "-v" in sys.argv:
                print("%-40s %-9s %d  %.2f%s%s" % (c["id"], c["type"], c["cost"], r, mark, "  (unrated: %s)" % "; ".join(sorted(notes)) if unrated else ""))
            if mark:
                out.append(c["id"])
        units = [c for c in self.cards if c["type"] == "unit"]
        with_fx = [c for c in units if any(a["trigger"] in ("on_summon", "on_play") for a in c.get("abilities", []))]
        print("%d cards (%d units, %d with a summon effect), %d outside %.2f-%.2f" % (
            len(self.cards), len(units), len(with_fx), len(out), low, high))
        return out


def wording_problems(ids):
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import card_wording
    p = card_wording.problems()
    out = []
    for rule in ("R1", "R2", "R4"):
        out += ["%s %s" % (rule, i) for i in p[rule] if i in ids]
    out += ["R3 %s (%d chars)" % (r[1], r[0]) for r in p["R3"] if r[1] in ids]
    return out
