"""Small builders for card items (items batch 2). Every item is a plain dict in the items.json format."""

U = ["unit"]
C = ["champion"]
UC = ["unit", "champion"]
S = ["spell"]
E = ["equipment"]
L = ["landmark"]
UCE = ["unit", "champion", "equipment"]


def item(pack, slug, name, rarity, slots, text, look, arch, **kw):
    """One item. kw: power, health, cost, countdown, keywords, abilities (list), effects (spell items), cast_again,
    subtypes, fits, champions, requires, synergy, weight, champion."""
    it = {"id": "%s:item_%s" % (pack, slug), "name": name, "rarity": rarity, "applies_to": list(slots),
          "archetype": arch, "text": text}
    for k in ("champion", "power", "health", "cost", "countdown", "keywords", "abilities", "effects", "cast_again",
              "subtypes", "fits", "champions", "requires", "synergy", "weight"):
        if k in kw and kw[k] not in (None, [], {}):
            it[k] = kw[k]
    it["_look"] = look
    return it


def ab(trigger, *effects, cond=None, per_round=None):
    a = {"trigger": trigger, "effects": list(effects)}
    if cond:
        a["conditions"] = cond if isinstance(cond, list) else [cond]
    if per_round:
        a["restriction"] = {"per_round": per_round}
    return a


def dmg(target, n):
    return {"op": "damage", "target": target, "amount": n}


def heal(target, n):
    return {"op": "heal", "target": target, "amount": n}


def drain(target, n):
    return {"op": "drain", "target": target, "amount": n}


def buff(target, p, h, dur="permanent", **kw):
    e = {"op": "buff", "target": target, "power": p, "health": h, "duration": dur}
    e.update(kw)
    return e


def kw(target, keyword, dur="permanent", **more):
    e = {"op": "grant_keyword", "target": target, "keyword": keyword, "duration": dur}
    e.update(more)
    return e


def stacks(target, keyword, n):
    return {"op": "add_stacks", "target": target, "keyword": keyword, "amount": n}


def op(name, **params):
    e = {"op": name}
    e.update(params)
    return e


def draw(n=1, **more):
    e = {"op": "draw", "amount": n}
    e.update(more)
    return e


def counter(name, n=1):
    return {"op": "add_counter", "counter": name, "amount": n}


def rule(keyword, r, n, on="allies"):
    return {"op": "keyword_rule", "keyword": keyword, "rule": r, "amount": n, "on": on}


def cond(t, **params):
    c = {"type": t}
    c.update(params)
    return c


def cmp(left, o, right):
    return {"type": "compare", "left": left, "op": o, "right": right}


def needs(tag, n=2):
    return [{"deck": tag, "at_least": n}]


def syn(tag, n=3, times=2):
    return {"deck": tag, "at_least": n, "times": times}
