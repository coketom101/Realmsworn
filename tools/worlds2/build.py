"""Builder for the second wave of Worlds Beyond sets (Thomas, 2026-12-07: "Cyberpunk High-Tech" and "Titans", ten
champions each, wholly original characters). Each set lives in one design module (tools/worlds2/neon.py,
tools/worlds2/spine.py) that holds EVERYTHING about its champions in one place: cards, keywords, champion forms,
starting deck, star powers (the overhaul's new style), signature relic, both Marks, support cards, the champion item,
Journey stories, synergy buckets, subtypes, profile, and every picture subject.

    python tools/worlds2_build.py [neon|spine ...]   writes the content fragments of the sets (all by default)

The other tools read the same designs through thin adapters, so the re-run order in CLAUDE.md still works:
  tools/star_rewrite_worlds2.py (star powers + 5-star signature item), tools/kits/worlds2.py (relic, 3- and 6-star
  Marks), tools/support_cards_worlds2.py (four support cards each), and one-line hooks in synergy_buckets.py,
  subtype_tagging.py, champion_profiles.py, journey_stories_packs.py, items_batch2/beyond.py, champion_marks.py.

Fragments (rewritten whole each run): content/packs/beyond/<kind>/worlds_<set>.json for cards, keywords, champions,
constellations, decks, relics, powers and items. Picture subjects go to tools/art/themed_looks/<set>.json.
The JSON is NOT the source of truth for these sets: change the design module and re-run, then the follow-up scripts.
"""
import glob
import json
import os
import sys

TOOLS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(TOOLS)
if TOOLS not in sys.path:
    sys.path.insert(0, TOOLS)

from overhaul_cards import Batch  # noqa: E402
import star_rewrite as sr  # noqa: E402
from kits.fx import kit as _kit  # noqa: E402

PACK = "beyond"
P = PACK + ":"
OUT = os.path.join(ROOT, "content", "packs", PACK)
LOOKS = os.path.join(TOOLS, "art", "themed_looks")


def k(key):
    return P + key


def ab(trigger, effects, cond=None, per_round=None, per_game=None):
    a = {"trigger": trigger, "effects": effects if isinstance(effects, list) else [effects]}
    if cond:
        a["conditions"] = cond if isinstance(cond, list) else [cond]
    if per_round:
        a["restriction"] = {"per_round": per_round}
    elif per_game:
        a["restriction"] = {"per_game": per_game}
    return a


class WorldSet:
    """One themed set: region, looks file, its keywords, cards, champions and set-wide extras."""

    def __init__(self, key, region, hue, style, theme, object_theme, motif):
        self.key, self.region, self.hue = key, region, hue
        self.style, self.theme, self.object_theme, self.motif = style, theme, object_theme, motif
        self.cards = Batch(PACK, "worlds_" + key, general=False)
        self.cards.at(region, motif=motif)
        self.support = Batch(PACK, "support_" + key, general=False)
        self.general = Batch(PACK, "general_" + key, general=True)      # reward_pool cards in every adventure
        self.general.at(region, motif=motif)
        self.set_relics = []          # universal relics in the set's style
        self.foes = None              # tools/foes_packs.py group
        self.adventure = None         # tools/pack_adventures.py spec
        self.region_art = None        # tools/art/region_art.py REGIONS row
        self.music = []               # tools/music/region_music.py TRACKS rows
        self.lore = None              # content/base/codex/lore.json region entry
        self.enemy_skip = set()       # cards the set's adventure never puts in enemy lists (tools/pack_adventures.py)
        self.keywords, self.champs, self.items, self.extra_powers = [], [], [], []
        self.champ_looks, self.relic_looks, self.power_looks, self.item_looks = {}, {}, {}, {}
        self.glyphs = {}

    # ------------------------------------------------------------------ content
    def keyword(self, key, name, text, abilities, glyph=None, **extra):
        e = {"id": k(key), "name": name, "text": text, "abilities": abilities}
        if glyph:                       # keyword icon symbol (tools/art/pack_keyword_icons.py)
            self.glyphs[k(key)] = glyph
        e.update(extra)
        self.keywords.append(e)
        return k(key)

    def unit(self, key, name, cost, p, h, kws, text, abilities, rarity, subs, look, token=False, **extra):
        c = self.cards.unit(key, name, cost, p, h, kws, text, abilities, rarity, subs, look)
        if token:
            c["token"] = True
        c.update(extra)
        return c

    def spell(self, key, name, cost, speed, text, effects, rarity, look, target=None, token=False, **extra):
        c = self.cards.spell(key, name, cost, speed, text, effects, rarity, look, target=target)
        if token:
            c["token"] = True
        c.update(extra)
        return c

    def landmark(self, key, name, cost, text, abilities, rarity, look, countdown=None, token=False, **extra):
        c = self.cards.landmark(key, name, cost, text, abilities, rarity, look, countdown=countdown)
        if token:
            c["token"] = True
        c.update(extra)
        return c

    def item(self, key, name, rarity, slots, text, look, arch, **kw):
        it = {"id": k("item_" + key), "name": name, "rarity": rarity, "applies_to": list(slots), "archetype": arch,
              "text": text}
        for f in ("power", "health", "cost", "keywords", "abilities", "subtypes", "fits", "champions", "synergy", "weight",
                  "requires"):
            if kw.get(f) not in (None, [], {}):
                it[f] = kw[f]
        it["_look"] = look
        self.items.append(it)
        return it["id"]

    def g_unit(self, key, name, cost, p, h, kws, text, abilities, rarity, subs, look, **extra):
        c = self.general.unit(key, name, cost, p, h, kws, text, abilities, rarity, subs, look)
        c.update(extra)
        return c

    def g_spell(self, key, name, cost, speed, text, effects, rarity, look, target=None, **extra):
        c = self.general.spell(key, name, cost, speed, text, effects, rarity, look, target=target)
        c.update(extra)
        return c

    def g_landmark(self, key, name, cost, text, abilities, rarity, look, **extra):
        c = self.general.landmark(key, name, cost, text, abilities, rarity, look)
        c.update(extra)
        return c

    def power(self, key, name, rarity, archetype, synergies, text, abilities, look, **rules):
        """A universal adventure power in the set's style (the rules of tools/powers3_lib.py Batch.add)."""
        pid = k("power_" + key)
        p = {"id": pid, "name": name, "rarity": rarity, "archetype": archetype, "universal": True,
             "synergies": ["base:syn_" + x if ":" not in x else x for x in synergies], "text": text,
             "abilities": abilities}
        if rarity == "legendary" and rules.pop("boss", True):
            p["boss_offer"] = True
        p.update(rules)
        assert len(text) <= 120, (pid, len(text), text)
        self.extra_powers.append(p)
        self.power_looks[pid[len(P):]] = look
        return pid

    def relic(self, key, name, rarity, text, abilities, look, arch="universal", syn=None, req=None):
        """A universal relic in the set's style (the rules of tools/relic_designs/dsl.py R)."""
        r = {"id": k("relic_" + key), "name": name, "rarity": rarity, "archetype": arch, "universal": True,
             "text": text, "abilities": abilities}
        if syn:
            r["synergy"] = {"deck": syn[0], "at_least": syn[1], "times": syn[2] if len(syn) > 2 else 3}
        if req:
            r["requires"] = [{"deck": req[0], "at_least": req[1]}]
        self.set_relics.append(r)
        self.relic_looks[r["id"][len(P):]] = look
        return r["id"]

    def champion(self, **c):
        c["set"] = self
        c["cid"] = k("champ_" + c["key"])
        for f in c["forms"]:            # forms carry the champion's subtype (tools/subtype_tagging.py agrees)
            if c.get("subtypes") and not f.get("subtypes"):
                f["subtypes"] = list(c["subtypes"])
        self.champs.append(c)
        return c

    # ------------------------------------------------------------------ output
    def _forms(self):
        out = set()
        for c in self.champs:
            out |= {f["id"] for f in c["forms"]}
        return out

    def write(self):
        forms = self._forms()
        form_looks = {fid: self.cards.looks[fid] for fid in forms}
        path = os.path.join(LOOKS, self.key + ".json")
        if not os.path.exists(path):
            with open(path, "w", encoding="utf-8") as fh:
                json.dump({"region": self.region}, fh, indent=1)
        self.cards.write()
        if self.support.cards:
            self.support.write()
        if self.general.cards:
            self.general.write()
        champs, consts, decks, relics, powers = [], [], [], [], []
        for c in self.champs:
            ch, const, deck, relic, stars = champion_entries(c)
            champs.append(ch)
            consts.append(const)
            decks.append(deck)
            relics.append(relic)
            powers += stars
            key = c["key"]
            self.champ_looks[key] = {"look": c["look"], "forms": {f["id"][len(P):]: form_looks[f["id"]] for f in c["forms"]}}
            self.relic_looks[relic["id"][len(P):]] = c["relic_look"]
        for kind, entries in [("keywords", self.keywords), ("champions", champs), ("constellations", consts),
                              ("decks", decks), ("relics", relics + self.set_relics),
                              ("powers", powers + self.extra_powers)]:
            write_fragment(kind, "worlds_" + self.key, entries)
        self._write_looks()
        self._write_lore()

    def _write_lore(self):
        """The set's codex entry in content/base/codex/lore.json (src/content/codex.gd; every region needs one)."""
        if not self.lore:
            return
        path = os.path.join(ROOT, "content", "base", "codex", "lore.json")
        d = json.load(open(path, encoding="utf-8"))
        if d["regions"].get(self.region) == self.lore:
            return
        d["regions"][self.region] = self.lore
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(d, fh, indent=1, ensure_ascii=False)
            fh.write("\n")

    def _write_looks(self):
        path = os.path.join(LOOKS, self.key + ".json")
        d = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
        d.update({"region": self.region, "style": self.style, "theme": self.theme, "object_theme": self.object_theme})
        d["champions"] = self.champ_looks
        # Rows other scripts added for real cards of other files stay; this set's own rows are written fresh, so a
        # renamed or removed card leaves no stale look behind. Item looks live in tools/art/item_looks.json.
        mine = {"worlds_" + self.key + ".json", "support_" + self.key + ".json", "general_" + self.key + ".json"}
        others = set()
        for f in glob.glob(os.path.join(ROOT, "content", "packs", "beyond", "cards", "*.json")):
            if os.path.basename(f) not in mine:
                others |= {c["id"][len(P):] for c in json.load(open(f, encoding="utf-8")).get("cards", [])}
        cards = {cid: look for cid, look in d.get("cards", {}).items() if cid in others}
        cards.update({cid[len(P):]: look for cid, look in self.cards.looks.items()
                      if cid not in self._forms() and not cid.startswith(P + "item_")})
        cards.update({cid[len(P):]: look for cid, look in self.support.looks.items()})
        cards.update({cid[len(P):]: look for cid, look in self.general.looks.items()})
        d["cards"] = cards
        rel = dict(d.get("relics", {}))
        rel.update(self.relic_looks)
        d["relics"] = rel
        pw = dict(d.get("powers", {}))
        pw.update(self.power_looks)
        d["powers"] = pw
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(d, fh, indent=1, ensure_ascii=False)
            fh.write("\n")


def write_fragment(kind, name, entries):
    path = os.path.join(OUT, kind, name + ".json")
    if not entries:
        if os.path.exists(path):
            os.remove(path)
        return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump({"schema_version": 1, kind: entries}, fh, indent=1, ensure_ascii=False)
        fh.write("\n")


ITEM_LADDER = [("base:item_padded_vest", "Padded Vest (+0|+3)"), ("base:item_thrift_rune", "Thrift Rune (cost 1 less)"),
               ("base:item_ward_charm", "Ward Charm (Barrier)"), ("base:item_giants_pulse", "Giant's Pulse (+3|+3 and Regeneration)")]


def _name_of(c, cid):
    for card in c["set"].cards.cards:
        if card["id"] == cid:
            return card["name"]
    raise KeyError(cid)


def _plural(n):
    return n + ("es" if n.endswith(("s", "x", "ch", "sh")) else "s")


def champion_entries(c):
    key, cid, card1 = c["key"], c["cid"], c["forms"][0]["id"]
    ladder = c["ladder"]          # four card ids: levels 3, 7, 11, 24 get the item ladder
    units = {x["id"] for x in c["set"].cards.cards if x["type"] == "unit"}
    assert all(ladder[i] in units for i in (0, 2, 3)), "%s: unit-only ladder items need units: %s" % (key, ladder)
    rewards = []
    for lvl, card, (item, what) in zip((3, 7, 11, 24), ladder, ITEM_LADDER):
        rewards.append({"level": lvl, "reward": {"items": [{"card": card, "item": item}]},
                        "text": "Your %s start with %s" % (_plural(_name_of(c, card)), what)})
    rewards.insert(1, {"level": 5, "reward": {"cards": [c["level5"]]},
                       "text": "Add a %s to the starting deck" % _name_of(c, c["level5"])})
    relic_id = k("relic_" + c["relic"][0])
    rewards.insert(3, {"level": 9, "reward": {"relics": [relic_id]}, "text": "Unlock the %s relic" % c["relic"][1]})
    rewards.insert(5, {"level": 13, "reward": {"items": [{"card": card1, "item": "base:item_champions_crest"}]},
                       "text": "Your champion cards start with Champion's Crest (+1|+1 and Tough)"})
    rewards.insert(6, {"level": 20, "reward": {"items": [{"card": c["spell"], "item": "base:item_thrift_rune"}]},
                       "text": "Your %s start with Thrift Rune (cost 1 less)" % _plural(_name_of(c, c["spell"]))})
    style, themes, diff = c["profile"]
    ch = {"id": cid, "name": c["name"], "card": card1, "region": c["set"].region, "homeland": c["homeland"],
          "description": c["desc"], "playstyle": style, "themes": list(themes), "difficulty": diff,
          "starter_deck": k("starter_" + key), "progression": "base:default_levels", "signature_relic": relic_id,
          "unlock": {"adventures_won": 2}, "support_cards": [], "level_rewards": rewards,
          "synergies": ["base:syn_" + s for s in c["synergies"]]}
    deck = {"id": k("starter_" + key), "name": "%s (starter)" % c["title"], "champion": card1, "format": "starter",
            "cards": dict(c["deck"])}
    assert sum(deck["cards"].values()) >= 20, (key, sum(deck["cards"].values()))
    rtext, rabs, _ = c["kit"]["relic"]
    relic = {"id": relic_id, "name": c["relic"][1], "rarity": "epic", "champion": cid,
             "text": "%s only. %s" % (c["name"].split(",")[0].split(" ")[0], rtext), "abilities": rabs}
    stars, ids = [], {}
    for n in range(1, 7):
        s = c["stars"].stars[n]
        pid = k("star_%s_%d" % (key, n))
        ids[n] = pid
        stars.append({"id": pid, "name": s.name, "rarity": "legendary", "kind": "star_power", "champion": cid,
                      "text": s.text, "abilities": s.abilities})
    node = lambda nid, n, x, req, cost, effect, **e: dict(
        {"id": nid, "name": sr.node_name(n, c["stars"].stars[n].name), "kind": "star", "star": n, "x": x, "y": 1,
         "requires": req, "cost": cost, "effect": effect}, **e)
    nodes = [
        node("s1", 1, 0, [], {"fragments": 10}, {"powers": [ids[1]]}),
        node("s2", 2, 1, ["s1"], {"fragments": 25}, {"max_nexus": 2, "powers": [ids[2]]}),
        node("s3", 3, 2, ["s2"], {"fragments": 50, "star_crystals": 1}, {"powers": [ids[3]]}, replaces="s1"),
        node("s4", 4, 3, ["s3"], {"fragments": 80, "star_crystals": 2},
             {"items": [{"card": card1, "item": "base:item_padded_vest"}], "powers": [ids[4]]}),
        node("s5", 5, 4, ["s4"], {"fragments": 120, "star_crystals": 3},
             {"powers": [ids[5]], "items": [{"card": card1, "item": "%s:sig_%s" % (PACK, key)}]}),
        node("s6", 6, 5, ["s5"], {"fragments": 200, "nova_crystals": 1}, {"powers": [ids[6]]}),
        {"id": "b_blessing", "name": "Blessing Star", "kind": "bonus", "x": 1, "y": 0, "requires": ["s2"], "cost": {"gemstones": 40}, "effect": {"max_nexus": 2}},
        {"id": "b_bounty", "name": "Bounty Star", "kind": "bonus", "x": 2, "y": 2, "requires": ["s3"], "cost": {"gemstones": 60}, "effect": {"start_gold": 15}},
        {"id": "b_discovery", "name": "Discovery Star", "kind": "bonus", "x": 3, "y": 0, "requires": ["s4"], "cost": {"gemstones": 80}, "effect": {"heal_bonus": 2}},
        {"id": "b_wonder", "name": "Wonder Star", "kind": "bonus", "x": 4, "y": 2, "requires": ["s5"], "cost": {"gemstones": 100}, "effect": {"powers": ["base:power_war_banner"]}},
        {"id": "b_legends", "name": "Legend Star", "kind": "bonus", "x": 5, "y": 0, "requires": ["s6"], "cost": {"gemstones": 150}, "effect": {"max_nexus": 3}},
    ]
    const = {"id": k("const_" + key), "name": c["title"] + " Path", "champion": cid, "default": True, "nodes": nodes}
    return ch, const, deck, relic, stars


# ---------------------------------------------------------------------------------------------- adapters
def all_sets():
    from worlds2 import neon, neon_extras, neon_support2  # noqa: F401  (they add the set extras to neon.SET)
    from worlds2 import spine, spine_support, spine_extras  # noqa: F401
    return [neon.SET, spine.SET]


def all_champs():
    return [c for s in all_sets() for c in s.champs]


def star_designs():
    return [c["stars"] for c in all_champs()]


def kits():
    out = []
    for c in all_champs():
        kd = c["kit"]
        e = _kit(c["cid"], kd["relic"], kd["mark3"], kd["mark6"])
        e["mark3_meta"] = kd["mark3_meta"]
        out.append(e)
    return out


def batch2_items():
    """Set items and one item per champion, for tools/items_batch2/beyond.py (written by tools/make_items_batch2.py)."""
    out = []
    for s in all_sets():
        out += [dict(it) for it in s.items]
        for c in s.champs:
            d = dict(c["item"])
            it = {"id": k("item_" + d.pop("key")), "name": d.pop("name"), "rarity": d.pop("rarity"),
                  "applies_to": list(d.pop("slots", ["unit"])), "archetype": d.pop("arch"), "text": d.pop("text")}
            look = d.pop("look")
            it.update({f: v for f, v in d.items() if v not in (None, [], {})})
            it["champions"] = [c["cid"]]
            it["_look"] = look
            out.append(it)
    return out


def set_field(field):
    """[value] of every set that has one (foes, adventure, music rows...)."""
    return [getattr(s, field) for s in all_sets() if getattr(s, field)]


def glyphs():
    """Keyword icon symbols of every second-wave set (tools/art/pack_keyword_icons.py PACK_GLYPHS)."""
    out = {}
    for s in all_sets():
        out.update(s.glyphs)
    return out


def table(field):
    return {c["cid"]: c[field] for c in all_champs()}
