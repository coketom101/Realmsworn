"""Shared helpers for the big unit design modules."""
from overhaul_cards import ab, op, cmp, cond, perm, temp, grant, dmg, heal, drain, draw, summon, create, count_sub  # noqa: F401
from big_units_signature import Sig  # noqa: F401

S = "on_summon"


def ctr(name, n):
    """Add n to one of your counters (a champion's level-up counter)."""
    return op("add_counter", counter=name, amount=n)


def has(name, n):
    """Counter `name` is at least n."""
    return cond("counter_at_least", counter=name, value=n)


def count(what):
    return {"count": what}


def counter(name):
    return {"counter": name}


def alone():
    return cmp(count("allies"), "==", 1)


def subtype(s):
    return cond("event_card_subtype", subtype=s)
