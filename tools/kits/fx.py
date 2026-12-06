"""Tiny effect helpers for the kit designs (the same JSON the effect engine reads)."""


def ab(trigger, *effects, cond=None, per_round=None, per_game=None):
    a = {"trigger": trigger, "effects": list(effects)}
    if cond:
        a["conditions"] = cond if isinstance(cond, list) else [cond]
    if per_round or per_game:
        a["restriction"] = {"per_round": per_round} if per_round else {"per_game": per_game}
    return a


def buff(t, p, h, dur="permanent", **kw):
    return dict({"op": "buff", "target": t, "power": p, "health": h, "duration": dur}, **kw)


def kw(t, k, dur="permanent", **extra):
    return dict({"op": "grant_keyword", "target": t, "keyword": k, "duration": dur}, **extra)


def stacks(t, k, n):
    return {"op": "add_stacks", "target": t, "keyword": k, "amount": n}


def dmg(t, n, **extra):
    return dict({"op": "damage", "target": t, "amount": n}, **extra)


def heal(t, n):
    return {"op": "heal", "target": t, "amount": n}


def draw(n=1):
    return {"op": "draw", "amount": n}


def create(card, n=1, fleeting=False):
    e = {"op": "create", "card": card, "count": n}
    if fleeting:
        e["fleeting"] = True
    return e


def summon(card, n=1, side=None):
    e = {"op": "summon", "card": card, "count": n}
    if side:
        e["side"] = side
    return e


def counter(name, n=1):
    return {"op": "add_counter", "counter": name, "amount": n}


def rule(keyword, r, n, on="allies"):
    """A keyword twist for the rest of the battle (Combat.kw_bonus)."""
    return {"op": "keyword_rule", "keyword": keyword, "rule": r, "amount": n, "on": on}


def op(name, **params):
    return dict({"op": name}, **params)


def cmp(left, o, right):
    return {"type": "compare", "left": left, "op": o, "right": right}


def has(k):
    return {"type": "event_unit_has_keyword", "keyword": k}


def card_is(card):
    return {"type": "event_card_is", "card": card}


def card_type(t):
    return {"type": "event_card_type", "card_type": t}


def subtype(s):
    return {"type": "event_card_subtype", "subtype": s}


def ctr_at_least(name, n):
    return {"type": "counter_at_least", "counter": name, "value": n}


COUNT = lambda what: {"count": what}
CTR = lambda name: {"counter": name}
FIRST_CARD = cmp({"counter": "cards_played_round"}, "==", 1)
EVENT_POWER = {"stat": "power", "of": "event_unit"}
EVENT_COST = {"stat": "cost", "of": "event_unit"}
HAS_ALLY = cmp({"count": "allies"}, ">=", 1)
HAS_ENEMY = cmp({"count": "enemies"}, ">=", 1)


def kit(champion, relic, mark3, mark6):
    """relic = (text, [abilities], new_name or None); mark3 = (text, [abilities]) (name and flavour stay);
    mark6 = (name, flavour, text, [abilities]). Texts leave out the relic's "<Name> only." prefix."""
    return {"champion": champion, "relic": relic, "mark3": mark3, "mark6": mark6}


def R(text, *abilities, name=None):
    return (text, list(abilities), name)


def M3(text, *abilities):
    return (text, list(abilities))


def M6(name, flavour, text, *abilities):
    return (name, flavour, text, list(abilities))
