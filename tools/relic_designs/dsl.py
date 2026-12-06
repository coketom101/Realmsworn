"""Small helpers that build relic JSON for tools/relics_batch2.py (overhaul Phase 2 relics).

A relic is written as R(id, name, rarity, text, [abilities], arch=..., syn=..., req=..., look=...). Ability and
effect helpers below spell the engine's JSON (see EFFECT_ENGINE.md); text is written by hand next to each relic.
"""


def A(trigger, *effects, c=None, once=None, game=None):
    """An ability: trigger, effects, optional conditions (c), a per-round cap (once, only for triggered draws and
    abilities that could fire themselves again) or a per-battle cap (game)."""
    a = {"trigger": trigger, "effects": list(effects)}
    if c:
        a["conditions"] = c if isinstance(c, list) else [c]
    if once:
        a["restriction"] = {"per_round": once}
    if game:
        a["restriction"] = {"per_game": game}
    return a


def GS(*effects, c=None):
    return A("game_start", *effects, c=c)


def RS(*effects, c=None):
    return A("round_start", *effects, c=c)


def RE(*effects, c=None):
    return A("round_end", *effects, c=c)


# ---------- effects ----------
def dmg(target, amount, **kw):
    return dict({"op": "damage", "target": target, "amount": amount}, **kw)


def heal(target, amount, **kw):
    return dict({"op": "heal", "target": target, "amount": amount}, **kw)


def drain(target, amount):
    return {"op": "drain", "target": target, "amount": amount}


def buff(target, power, health, duration="permanent", **kw):
    return dict({"op": "buff", "target": target, "power": power, "health": health, "duration": duration}, **kw)


def rbuff(target, power, health, **kw):
    return buff(target, power, health, "round", **kw)


def kw(target, keyword, duration="permanent", **extra):
    return dict({"op": "grant_keyword", "target": target, "keyword": keyword, "duration": duration}, **extra)


def rkw(target, keyword, **extra):
    return kw(target, keyword, "round", **extra)


def rule(keyword, rule_name, amount, on="allies"):
    e = {"op": "keyword_rule", "keyword": keyword, "rule": rule_name, "amount": amount}
    if on != "allies":
        e["on"] = on
    return e


def stacks(target, keyword, amount):
    return {"op": "add_stacks", "target": target, "keyword": keyword, "amount": amount}


def draw(amount=1, **extra):
    return dict({"op": "draw", "amount": amount}, **extra)


def create(card, count=1, fleeting=False):
    e = {"op": "create", "card": card}
    if count != 1:
        e["count"] = count
    if fleeting:
        e["fleeting"] = True
    return e


def summon(card, count=1):
    e = {"op": "summon", "card": card}
    if count != 1:
        e["count"] = count
    return e


def gem(n=1):
    return {"op": "gain_gem", "amount": n}


def refill(n):
    return {"op": "refill_mana", "amount": n}


def smana(n):
    return {"op": "gain_spell_mana", "amount": n}


def frost(target):
    return {"op": "frostbite", "target": target}


def stun(target):
    return {"op": "stun", "target": target}


def silence(target):
    return {"op": "silence", "target": target}


def advance(n, target="all_ally_landmarks"):
    return {"op": "advance_countdown", "target": target, "amount": n}


def mill(n, side="enemy"):
    return {"op": "mill", "amount": n, "side": side}


def forge(target, n):
    return {"op": "forge", "target": target, "amount": n}


def foresee(n):
    return {"op": "foresee", "amount": n}


def revive(count=1, ephemeral=False):
    e = {"op": "revive", "count": count}
    if ephemeral:
        e["ephemeral"] = True
    return e


def cost(cards, n, **extra):
    return dict({"op": "reduce_cost", "cards": cards, "amount": n}, **extra)


def hand_buff(cards, power, health):
    return {"op": "buff_hand", "cards": cards, "power": power, "health": health}


def counter(name, amount=1, scope=None):
    e = {"op": "add_counter", "counter": name, "amount": amount}
    if scope:
        e["scope"] = scope
    return e


def tax(n, cards="random_hand_card"):
    return {"op": "tax", "cards": cards, "amount": n}


def gold(n):
    return {"op": "gain_gold", "amount": n}


def recruit(count=1, max_cost=2, subtype=None):
    e = {"op": "recruit", "count": count, "max_cost": max_cost}
    if subtype:
        e["subtype"] = subtype
    return e


def conjure(card_type="unit", max_cost=None, subtype=None):
    e = {"op": "conjure", "card_type": card_type}
    if max_cost is not None:
        e["max_cost"] = max_cost
    if subtype:
        e["subtype"] = subtype
    return e


def copy_spell():
    return {"op": "copy_spell"}


def rally():
    return {"op": "rally"}


def toss(n):
    return {"op": "toss", "amount": n}


def cleanse(target):
    return {"op": "cleanse", "target": target}


def summon_copy(ephemeral=True, without=None):
    e = {"op": "summon_copy", "ephemeral": ephemeral}
    if without:
        e["without"] = without
    return e


def create_copy(target):
    return {"op": "create_copy", "target": target}


def volley(n, power=0):
    e = {"op": "volley", "count": n}
    if power:
        e["power"] = power
    return e


def steal(amount=1, frm="deck"):
    return {"op": "steal_card", "from": frm, "amount": amount}


def discard(amount=1, side="enemy", pick="random"):
    return {"op": "discard", "amount": amount, "side": side, "pick": pick}


def recall(target):
    return {"op": "recall", "target": target}


def kill(target):
    return {"op": "kill", "target": target}


def obliterate(target):
    return {"op": "obliterate", "target": target}


def execute(amount, *per_kill):
    e = {"op": "execute", "amount": amount}
    if per_kill:
        e["per_kill"] = list(per_kill)
    return e


def repeat(times, *effects):
    return {"op": "repeat", "times": times, "effects": list(effects)}


def give_item(cards, item):
    return {"op": "give_item", "cards": cards, "item": item}


# ---------- values ----------
def count(name):
    return {"count": name}


def stat(which, of="event_unit"):
    return {"stat": which, "of": of}


def cnt(name, scope=None):
    v = {"counter": name}
    if scope:
        v["scope"] = scope
    return v


def add(*xs):
    return {"add": list(xs)}


def mul(*xs):
    return {"mul": list(xs)}


def vmin(*xs):
    return {"min": list(xs)}


def div(a, b):
    return {"div": [a, b]}


# ---------- conditions ----------
def has_kw(keyword):
    return {"type": "event_unit_has_keyword", "keyword": keyword}


def card_type(t):
    return {"type": "event_card_type", "card_type": t}


def card_sub(s):
    return {"type": "event_card_subtype", "subtype": s}


def is_champ():
    return {"type": "event_unit_is_champion"}


def card_champ():
    return {"type": "event_card_is_champion"}


def champ_on_board():
    return {"type": "champion_on_board"}


def other():
    return {"type": "event_is_other"}


def survives():
    return {"type": "event_unit_survives"}


def ge(left, right):
    return {"type": "compare", "left": left, "op": ">=", "right": right}


def le(left, right):
    return {"type": "compare", "left": left, "op": "<=", "right": right}


def not_(cond):
    return {"type": "not", "condition": cond}


def chance(pct):
    return {"type": "chance", "percent": pct}


def counter_at(name, value, scope=None):
    c = {"type": "counter_at_least", "counter": name, "value": value}
    if scope:
        c["scope"] = scope
    return c


def noncombat():
    return {"type": "damage_is_noncombat"}


def stacks_at(keyword, value):
    return {"type": "event_unit_has_stacks", "keyword": keyword, "value": value}


# ---------- the relic ----------
def R(rid, name, rarity, text, abilities, arch="universal", syn=None, req=None, look="", champs=None, weight=None):
    """syn = (deck tag, at_least[, times]) makes the relic show up more often when the deck fits;
    req = (deck tag, at_least) keeps it out of offers until the deck has enough cards with the tag."""
    r = {"id": rid, "name": name, "rarity": rarity, "archetype": arch, "universal": True, "text": text,
         "abilities": abilities}
    if syn:
        r["synergy"] = {"deck": syn[0], "at_least": syn[1], "times": syn[2] if len(syn) > 2 else 3}
    if req:
        r["requires"] = [{"deck": req[0], "at_least": req[1]}]
    if champs:
        r["champions"] = champs
    if weight is not None:
        r["weight"] = weight
    r["_look"] = look
    return r
