"""Small helpers for the dynamic star designs (tools/star_dynamic/). See __init__.py."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from star_rewrite import (A, GS, RS, RE, S, dmg, heal, drain, buff, temp, kw, tkw, draw, gem, ctr, reset, summon, create,  # noqa: E402,F401
                          stun, frost, rule, echo, stacks, op, C, N, SUB, cmp, at_least, card_is, card_type, card_sub,
                          has_kw, is_champ, is_other, on_board, not_, any_)

FOE = cmp(N("enemies"), ">=", 1)
ALLY = cmp(N("allies"), ">=", 1)
ATTACKING = cmp(N("attack_token"), ">=", 1)


class P:
    """The star keeps what it does (its numbers still go up where star_boost can raise them) and gains a clause."""

    def __init__(self, text, *abilities):
        self.text, self.abilities = text, list(abilities)


def flat(*abilities):
    out = []
    for a in abilities:
        out += a if isinstance(a, list) else [a]
    return out


def M(trigger, name, goal, *effects, cond=None):
    """A meter: each `trigger` adds 1 to the counter `name` (shown under your deck while the star is held) and every
    `goal`th one runs the effects."""
    return [A(trigger, ctr(name), cond=cond), full(name, goal, *effects)]


def full(name, goal, *effects):
    """The effects run each time the counter passes a multiple of `goal`."""
    return A("counter_added", *effects, cond=cmp({"counter_steps": name, "every": goal}, ">=", 1))


def step(counter, n):
    """Condition of a counter_added ability: a counter of the champion's own (one its cards raise with add_counter; the
    engine's own counts such as blocks fire no trigger, use M for those) passed a multiple of n."""
    return cmp({"counter_steps": counter, "every": n}, ">=", 1)


def when(cond, e):
    """The effect only happens while the condition(s) hold."""
    e = dict(e)
    e["conditions"] = cond if isinstance(cond, list) else [cond]
    return e


def pick(*options):
    """The player picks one of the options: (name, text, *effects)."""
    return {"op": "choose_one", "options": [list(o[2:]) for o in options], "labels": "\n".join("%s: %s" % (o[0], o[1]) for o in options)}


def nexus_low(share=2):
    return cmp({"nexus": "own"}, "<=", {"div": [{"nexus_max": "own"}, share]})


def stat(what, of):
    return {"stat": what, "of": of}


def per(value, n):
    return {"div": [value, n]}


def upto(value, n):
    return {"min": [value, n]}


def alternate(name, a, b):
    """Two lists of effects that take turns (the counter remembers whose turn it is)."""
    odd = cmp({"mod": [C(name), 2]}, "==", 1)
    even = cmp({"mod": [C(name), 2]}, "==", 0)
    return [ctr(name)] + [when(odd, e) for e in a] + [when(even, e) for e in b]
