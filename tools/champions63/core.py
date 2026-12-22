"""Framework for the 63 new champions (Thomas approved 2026-12-07; designs in docs/designs/champions63.md).

One champion = one block in a batch module (tools/champions63/b<N>_*.py) that holds EVERY piece of its kit: the three
forms, its own cards and champion spell, four support cards, the 20-card starting deck, the six new-style stars and
the 5-star signature item, the signature relic and both Marks, the synergy buckets, subtype, profile, Journey story,
champion item and every picture subject. `python tools/champions63/build.py` writes the content fragments
(content/<pack>/<kind>/champions63_<batch>.json); the shared tools read the rest through thin adapters:

  tools/star_rewrite.py      MODULES "champions63.stars"            (the six stars + signature item)
  tools/kits/__init__.py     module "new63"                         (signature relic, 3-star and 6-star Marks)
  tools/champion_marks.py    MARKS += champions63.marks()           (3-star Mark name and flavour)
  tools/synergy_buckets.py   TABLE.update(champions63.synergy_rows())
  tools/subtype_tagging.py   CHAMPION_SUBTYPE.update(...)
  tools/journey_stories_packs.py, tools/items_batch2/new63.py, tools/art/* (looks, motifs, glyphs)

Then the usual order: build.py -> support_cards_pick -> bonus_stars_pass -> signature_relics -> champion_marks ->
card_wording --fix -> star_rewrite (last). tools/champions63/run_chain.sh runs it.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
CONTENT = os.path.join(ROOT, "content")
sys.path.insert(0, os.path.join(ROOT, "tools"))

HUES = {
    "Crimson Reach": 355, "Iron Dominion": 30, "Frostmere": 200, "Gearhaven": 45, "Cinderholt": 18, "Hollowfen": 275,
    "Saltspire": 190, "Starweald": 245, "Thornwild": 105, "Reign of Torment": 340, "Order of the Eternal Light": 48,
    "The Final Revelation": 230, "The Drake Clans": 12, "The Hollow Carnival": 300,
    "The Hellbreak": 285, "The Forgotten One": 35, "The Void War": 220,
    # the eight small lands of Expansion 1 (ten champions, 2026-12-22)
    "Gallowmere": 320, "Veilspire": 205, "Cinderforge": 15, "Thornhollow": 95, "Varrow Marches": 60,
    "Mirelight Fens": 150, "Oakhallow": 80, "Greywall": 215,
}
# Worlds Beyond / Astralab regions -> themed looks file (tools/art/themed_looks/<name>.json)
THEMED_FILE = {"Reign of Torment": "astra_torment", "Order of the Eternal Light": "astra_elight",
               "The Final Revelation": "astra_rev", "The Drake Clans": "drakes", "The Hollow Carnival": "carnival",
               "The Hellbreak": "hellbreak", "The Forgotten One": "forgotten",
               "The Void War": "voidwar"}


# ------------------------------------------------------------------------------------------- effect helpers
def ab(trigger, *effects, cond=None, per_round=None, per_game=None):
    flat = []
    for e in effects:
        flat += e if isinstance(e, list) else [e]
    a = {"trigger": trigger, "effects": flat}
    if cond:
        a["conditions"] = cond if isinstance(cond, list) else [cond]
    if per_round:
        a["restriction"] = {"per_round": per_round}
    elif per_game:
        a["restriction"] = {"per_game": per_game}
    return a


def op(name, **kw):
    e = {"op": name}
    for k, v in kw.items():
        e[k.rstrip("_")] = v
    return e


def when(effect, *conds):
    e = dict(effect)
    e["conditions"] = list(conds)
    return e


def cond(kind, **kw):
    c = {"type": kind}
    c.update(kw)
    return c


def cmp(left, o, right):
    return {"type": "compare", "left": left, "op": o, "right": right}


def NOT(c):
    return {"type": "not", "condition": c}


def C(name, scope=None):
    v = {"counter": name}
    if scope:
        v["scope"] = scope
    return v


def N(what):
    return {"count": what}


def at_least(name, n, scope=None):
    c = {"type": "counter_at_least", "counter": name, "value": n}
    if scope:
        c["scope"] = scope
    return c


def perm(t, p, h, **kw):
    return op("buff", target=t, power=p, health=h, duration="permanent", **kw)


def temp(t, p, h, **kw):
    return op("buff", target=t, power=p, health=h, duration="round", **kw)


def grant(t, k, duration="permanent", **kw):
    return op("grant_keyword", target=t, keyword=k, duration=duration, **kw)


def dmg(t, n, **kw):
    return op("damage", target=t, amount=n, **kw)


def heal(t, n):
    return op("heal", target=t, amount=n)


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


def ctr(name, n=1, **kw):
    return op("add_counter", counter=name, amount=n, **kw)


def reset(name):
    return op("add_counter", counter=name, amount={"mul": [C(name), -1]})


def rally():
    return {"op": "rally"}


def stun(t, **kw):
    return op("stun", target=t, **kw)


def frost(t, **kw):
    return op("frostbite", target=t, **kw)


HAS_ENEMY = cmp(N("enemies"), ">=", 1)
OTHER = cond("event_is_other")


# Titles that come before a champion's name ("Domina Vexa Pitcaller" -> "Vexa" in texts).
TITLES = {"Domina", "Marshal", "Ensign", "Treasurer", "Sergeant", "Warlord", "Queen", "Skald", "Mother", "Smelter",
          "Curator", "Brother", "Captain", "Warden", "Saint", "Lady", "Sir", "Kilnmother", "Ringmaster", "Madame",
          "Iron", "Broodmother"}


# ------------------------------------------------------------------------------------------- design records
class S:
    """One star power: name, text, abilities (the same shape tools/star_rewrite.py reads)."""

    def __init__(self, name, text, *abilities):
        self.name, self.text, self.abilities = name, text, list(abilities)


class Champion:
    def __init__(self, batch, key, name, title, region, homeland, desc, playstyle, themes, difficulty, synergies, subtype,
                 motif):
        self.batch, self.key = batch, key
        self.pack = batch.pack
        self.cid = "%s:champ_%s" % (self.pack, key)
        self.name, self.title, self.region, self.homeland, self.desc = name, title, region, homeland, desc
        self.playstyle, self.themes, self.difficulty = playstyle, list(themes), difficulty
        self.synergies, self.subtype, self.motif = list(synergies), subtype, motif
        self.card_ids = []      # own cards (not support) in design order
        self.support_ids = []
        self.forms = []
        self.spell_id = None
        self.deck = {}
        self.reward_cards = []
        self.stars = {}
        self.sig = None         # (name, power, health, [base keywords]) + optional text/abilities
        self.sig_text = None
        self.sig_abilities = None
        self.relic = None       # (name, text, [abilities])
        self.mark3 = None       # (name, flavour, text, [abilities])
        self.mark6 = None       # (name, flavour, text, [abilities])
        self.item = None        # champion item for items batch 2: dict
        self.story = []         # three (title, intro, outro)
        self.look = None        # (portrait, background)
        self.final_look = None  # scene for the final form
        self.relic_look = None  # the signature relic's picture subject
        self.star_motif = None
        words = name.split(" ")
        self.short = words[1] if words[0] in TITLES and len(words) > 1 else words[0]
        self.level_items = []   # (card, item, text) for level rewards 3/7/11/20/24
        self.innate = []        # power entries the champion has from level 1 (its core engine, e.g. Celandine's Chimes)

    # ids
    def id(self, key):
        return key if ":" in key else "%s:%s" % (self.pack, key)


class Batch:
    def __init__(self, pack, tag):
        self.pack, self.tag = pack, tag
        self.cards, self.looks = [], {}
        self.keywords = []
        self.glyphs = {}
        self.champions = []
        self.current = None
        self.items = []         # extra card items the batch's own cards hand out (never offered: weight 0)

    def id(self, key):
        return key if ":" in key else "%s:%s" % (self.pack, key)

    # ---------------------------------------------------------------------------- champion
    def champion(self, key, name, title, region, homeland, desc, playstyle, themes, difficulty, synergies, subtype, motif):
        c = Champion(self, key, name, title, region, homeland, desc, playstyle, themes, difficulty, synergies, subtype, motif)
        self.champions.append(c)
        self.current = c
        return c

    def keyword(self, key, name, text, abilities=None, glyph=None, look="runes", stacking=False, ai_value=None,
                harmful=False):
        k = {"id": self.id(key), "name": name, "text": text}
        if abilities:
            k["abilities"] = abilities
        if stacking:
            k["stacking"] = True
        if harmful:
            k["harmful"] = True
        if ai_value is not None:
            k["ai_value"] = ai_value
        k["board_fx"] = look
        self.keywords.append(k)
        if glyph:
            self.glyphs[k["id"]] = glyph
        return k["id"]

    # ---------------------------------------------------------------------------- cards
    def _add(self, c, rarity, look, subtypes=None, support=False, token=False, collectible=True, general=False):
        ch = self.current
        if general:
            c["reward_pool"] = True
        if rarity:
            c["rarity"] = rarity
        if ch and not self.pack == "beyond" and not self.pack.startswith("astra_"):
            c.setdefault("region", ch.region)
        if subtypes:
            c["subtypes"] = list(subtypes)
        if support:
            c["support_of"] = ch.cid
        if token:
            c["token"] = True
        c["art"] = {"motif": ch.motif if ch else "eye", "hue": HUES.get(ch.region if ch else None, 40)}
        assert look, "every card needs a picture subject: " + c["id"]
        assert c["id"] not in self.looks, "duplicate id " + c["id"]
        self.looks[c["id"]] = look
        self.cards.append(c)
        if ch is not None and not general:
            if support:
                ch.support_ids.append(c["id"])
            elif not token and collectible:
                ch.card_ids.append(c["id"])
        return c["id"]

    def unit(self, key, name, cost, p, h, kw, text, abilities, rarity, look, subtypes=None, support=False, token=False,
             stacks=None, general=False, **extra):
        c = {"id": self.id(key), "name": name, "type": "unit", "cost": cost, "power": p, "health": h}
        if kw:
            c["keywords"] = list(kw)
        if stacks:
            c["stacks"] = stacks
        if abilities:
            c["abilities"] = abilities
        if text:
            c["text"] = text
        c.update(extra)
        if subtypes is None and self.current is not None and self.current.subtype:
            subtypes = [self.current.subtype]
        return self._add(c, rarity, look, subtypes, support, token, general=general)

    def spell(self, key, name, cost, speed, text, effects, rarity, look, target=None, kw=None, targets=None, support=False,
              token=False, general=False, **extra):
        c = {"id": self.id(key), "name": name, "type": "spell", "cost": cost, "speed": speed}
        if target:
            c["target"] = target
        if targets:
            c["targets"] = targets
        if kw:
            c["keywords"] = list(kw)
        c["effects"] = effects if isinstance(effects, list) else [effects]
        c["text"] = text
        c.update(extra)
        return self._add(c, rarity, look, None, support, token, general=general)

    def landmark(self, key, name, cost, text, abilities, rarity, look, countdown=None, kw=None, support=False, token=False,
                 **extra):
        c = {"id": self.id(key), "name": name, "type": "landmark", "cost": cost}
        if kw:
            c["keywords"] = list(kw)
        if countdown:
            c["countdown"] = countdown
        c["abilities"] = abilities
        c["text"] = text
        c.update(extra)
        return self._add(c, rarity, look, None, support, token)

    def equipment(self, key, name, cost, p, h, kw, text, abilities, rarity, look, support=False, token=False, **extra):
        c = {"id": self.id(key), "name": name, "type": "equipment", "cost": cost, "power": p, "health": h}
        if kw:
            c["keywords"] = list(kw)
        if abilities:
            c["abilities"] = abilities
        c["text"] = text
        c.update(extra)
        return self._add(c, rarity, look, None, support, token)

    def form(self, key, name, cost, p, h, kw, text, abilities, look, level_up=None, level_paths=None):
        """A champion form; the first one is the collectible champion card."""
        ch = self.current
        first = not ch.forms
        c = {"id": self.id(key), "name": name, "type": "unit", "cost": cost, "power": p, "health": h, "champion": True}
        if not first:
            c["token"] = True
        if kw:
            c["keywords"] = list(kw)
        if abilities:
            c["abilities"] = abilities
        if text:
            c["text"] = text
        if level_up:
            c["level_up"] = level_up
        if level_paths:
            c["level_paths"] = level_paths
        if ch.subtype:
            c["subtypes"] = [ch.subtype]
        if self.pack != "beyond" and not self.pack.startswith("astra_"):
            c["region"] = ch.region
        c["art"] = {"motif": ch.motif, "hue": HUES.get(ch.region, 40)}
        self.looks[c["id"]] = look
        self.cards.append(c)
        ch.forms.append(c["id"])
        return c["id"]

    def champion_spell(self, key, name, cost, speed, text, effects, look, target=None, targets=None, **extra):
        ch = self.current
        sid = self.spell(key, name, cost, speed, text, effects, "epic", look, target=target, targets=targets,
                         champion_spell_of=ch.forms[0], **extra)
        ch.card_ids.remove(sid)
        ch.spell_id = sid
        return sid

    def use(self, key):
        """Make an earlier champion current again (to add its general cards)."""
        self.current = next(c for c in self.champions if c.key == key)
        return self.current

    # ---------------------------------------------------------------------------- output
    def rows(self):
        """{kind: [entries]} for this batch."""
        out = {"cards": list(self.cards), "champions": [], "decks": [], "constellations": [], "relics": [],
               "powers": [], "keywords": list(self.keywords)}
        for ch in self.champions:
            out["champions"].append(champion_entry(ch))
            out["decks"].append(deck_entry(ch))
            out["constellations"].append(constellation_entry(ch))
            out["relics"].append(relic_entry(ch))
            out["powers"] += star_stub_entries(ch) + list(ch.innate)
        if self.items:
            out["items"] = list(self.items)
        return out


# ------------------------------------------------------------------------------------------- entries
def level_rewards(ch):
    rel = relic_entry(ch)
    items = ch.level_items
    assert len(items) >= 5, ch.cid + " needs five level-reward items (3, 7, 11, 20, 24)"
    first = ch.forms[0]
    rows = [
        (3, {"items": [{"card": items[0][0], "item": items[0][1]}]}, items[0][2]),
        (5, {"cards": [ch.reward_cards[0]]}, "Add a %s to the starting deck" % card_name(ch, ch.reward_cards[0])),
        (7, {"items": [{"card": items[1][0], "item": items[1][1]}]}, items[1][2]),
        (9, {"relics": [rel["id"]]}, "Unlock the %s relic" % rel["name"]),
        (11, {"items": [{"card": items[2][0], "item": items[2][1]}]}, items[2][2]),
        (13, {"items": [{"card": first, "item": "base:item_champions_crest"}]}, "Your champion cards start with Champion's Crest (+1|+1 and Tough)"),
        (20, {"items": [{"card": items[3][0], "item": items[3][1]}]}, items[3][2]),
        (24, {"items": [{"card": items[4][0], "item": items[4][1]}]}, items[4][2]),
    ]
    if ch.innate:
        rows.insert(0, (1, {"powers": [p["id"] for p in ch.innate]}, " ".join(p["text"] for p in ch.innate)))
    return [{"level": lv, "reward": r, "text": t} for lv, r, t in rows]


def card_name(ch, cid):
    for c in ch.batch.cards:
        if c["id"] == cid:
            return c["name"]
    return cid


def champion_entry(ch):
    e = {"id": ch.cid, "name": "%s" % ch.name, "card": ch.forms[0], "region": ch.region, "homeland": ch.homeland,
         "description": ch.desc, "playstyle": ch.playstyle, "themes": ch.themes, "difficulty": ch.difficulty,
         "starter_deck": "%s:starter_%s" % (ch.pack, ch.key), "progression": "base:default_levels",
         "signature_relic": relic_entry(ch)["id"], "unlock": {"adventures_won": 2},
         "support_cards": ch.support_ids[:2], "level_rewards": level_rewards(ch),
         "synergies": ["base:syn_" + s for s in ch.synergies], "reward_cards": list(ch.reward_cards)}
    if getattr(ch, "unit_items", None):
        e["unit_items"] = list(ch.unit_items)   # items every unit picked up in this champion's runs comes with
    return e


def deck_entry(ch):
    n = sum(ch.deck.values())
    assert n == 20, "%s: starting deck has %d cards" % (ch.cid, n)
    assert ch.deck.get(ch.forms[0]) == 2 and ch.deck.get(ch.spell_id) == 2, ch.cid + ": 2 champions + 2 spells"
    return {"id": "%s:starter_%s" % (ch.pack, ch.key), "name": "%s (starter)" % ch.title, "champion": ch.forms[0],
            "format": "starter", "cards": dict(ch.deck)}


def relic_entry(ch):
    name, text, abilities = ch.relic
    rid = "%s:relic_%s" % (ch.pack, name.lower().replace("'", "").replace(" ", "_").replace("-", "_"))
    return {"id": rid, "name": name, "rarity": "epic", "text": "%s only. %s" % (ch.short, text), "abilities": abilities,
            "champion": ch.cid}


def star_ids(ch):
    return ["%s:star_%s_%d" % (ch.pack, ch.key, n) for n in range(1, 7)]


def star_stub_entries(ch):
    out = []
    for n, pid in enumerate(star_ids(ch), 1):
        s = ch.stars[n]
        out.append({"id": pid, "name": s.name, "rarity": "legendary", "kind": "star_power", "champion": ch.cid,
                    "text": s.text, "abilities": s.abilities})
    return out


def constellation_entry(ch):
    ids = star_ids(ch)
    st = ch.stars
    first = ch.forms[0]
    nodes = [
        {"id": "s1", "name": "1 Star: " + st[1].name, "kind": "star", "star": 1, "x": 0, "y": 1, "requires": [], "cost": {"fragments": 10},
         "effect": {"powers": [ids[0]]}},
        {"id": "s2", "name": "2 Stars: " + st[2].name, "kind": "star", "star": 2, "x": 1, "y": 1, "requires": ["s1"], "cost": {"fragments": 25},
         "effect": {"max_nexus": 2, "powers": [ids[1]]}},
        {"id": "s3", "name": "3 Stars: " + st[3].name, "kind": "star", "star": 3, "x": 2, "y": 1, "requires": ["s2"],
         "cost": {"fragments": 50, "star_crystals": 1}, "effect": {"powers": [ids[2]]}, "replaces": "s1"},
        {"id": "s4", "name": "4 Stars: " + st[4].name, "kind": "star", "star": 4, "x": 3, "y": 1, "requires": ["s3"],
         "cost": {"fragments": 80, "star_crystals": 2}, "effect": {"items": [{"card": first, "item": "base:item_padded_vest"}], "powers": [ids[3]]}},
        {"id": "s5", "name": "5 Stars: " + st[5].name, "kind": "star", "star": 5, "x": 4, "y": 1, "requires": ["s4"],
         "cost": {"fragments": 120, "star_crystals": 3},
         "effect": {"powers": [ids[4]], "items": [{"card": first, "item": "%s:sig_%s" % (ch.pack, ch.key)}]}},
        {"id": "s6", "name": "6 Stars: " + st[6].name, "kind": "star", "star": 6, "x": 5, "y": 1, "requires": ["s5"],
         "cost": {"fragments": 200, "nova_crystals": 1}, "effect": {"powers": [ids[5]]}},
        {"id": "b_blessing", "name": "Blessing Star", "kind": "bonus", "x": 1, "y": 0, "requires": ["s2"], "cost": {"gemstones": 40}, "effect": {"max_nexus": 2}},
        {"id": "b_bounty", "name": "Bounty Star", "kind": "bonus", "x": 2, "y": 2, "requires": ["s3"], "cost": {"gemstones": 60}, "effect": {"start_gold": 15}},
        {"id": "b_discovery", "name": "Discovery Star", "kind": "bonus", "x": 3, "y": 0, "requires": ["s4"], "cost": {"gemstones": 80}, "effect": {"heal_bonus": 2}},
        {"id": "b_wonder", "name": "Wonder Star", "kind": "bonus", "x": 4, "y": 2, "requires": ["s5"], "cost": {"gemstones": 100}, "effect": {"max_nexus": 2}},
        {"id": "b_legends", "name": "Legend Star", "kind": "bonus", "x": 5, "y": 0, "requires": ["s6"], "cost": {"gemstones": 150}, "effect": {"max_nexus": 3}},
    ]
    if getattr(ch, "alone3", False):   # a standalone 3-star stands beside the 1-star (Ottoline; star_rewrite alone3)
        nodes[2].pop("replaces")
    return {"id": "%s:const_%s" % (ch.pack, ch.key), "name": ch.title + " Path", "champion": ch.cid, "default": True,
            "nodes": nodes}
