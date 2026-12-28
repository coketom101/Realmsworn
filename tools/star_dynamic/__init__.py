"""Dynamic stars (Thomas, 2026-12-24: "make the more powerful and unique with dynamic affects and gameplay styles that
fit the theme" and "All star powers and bonues stars get buffs").

tools/star_rewrite.py applies this last over every design:

  1. Each pack module's STARS holds the redesigned stars by hand, {champion id: {star number: S or P}}. S replaces the
     star; P keeps it and adds a clause with a life of its own: a meter that bursts (M), a choice each round (pick), a
     threshold that changes the rules, sides that take turns (alternate), risk for reward.
  2. Every star (a P star's old part too) gets its numbers raised by tools/star_boost.py.
  3. A 2-star tool that got 1 cheaper each round gets 2 cheaper.
  4. A 5-star's signature item gives 1 Power and 1 Health more.
  5. The champions whose own set rated lowest gain more clauses (lifts.py, 2026-12-25).
  6. Every champion whose own set rated below 7 gains more again (raise_a.py, raise_b.py, 2026-12-27), and those
     still not above it once more (raise_c.py).

unchanged() lists stars no step reached: there must be none (tests/test_star_dynamic.py).

Rules on top of star_rewrite's: a star is never weaker than before; meters are counters named <champion>_<word>, shown
under the deck pile while the star is held (src/content/playstyle_counters.gd), and their goal is in the text ("every
5th block").
"""
import importlib

import star_boost

PACKS = ["base", "expansion1", "expansion1_new", "astralab", "beyond", "beyond_new", "own_packs"]


def _goals(cards, card_id):
    """Level-up counters of a champion card -> how many it needs."""
    out = {}

    def look(o):
        if isinstance(o.get("counter"), str) and isinstance(o.get("at_least"), int):
            out[o["counter"]] = o["at_least"]
    card = cards.get(card_id, {})
    star_boost._walk([card.get("level_up", {}), card.get("level_paths", [])], look)
    return out


def stars():
    out = {}
    for m in PACKS:
        try:
            mod = importlib.import_module("star_dynamic." + m)
        except ModuleNotFoundError as e:
            if e.name == "star_dynamic." + m:
                continue
            raise
        for cid, d in mod.STARS.items():
            assert cid not in out, "two dynamic designs for " + cid
            out[cid] = d
    return out


def _cheaper_tool(s):
    """The 2-star tool "or your X in hand costs 1 less" becomes 2 less."""
    if "in hand costs 1 less" not in s.text:
        return None
    hits = []
    star_boost._walk(s.abilities, lambda o: hits.append(o) if o.get("improve_cost") == -1 else None)
    if len(hits) != 1:
        return None
    hits[0]["improve_cost"] = -2
    return s.text.replace("in hand costs 1 less", "in hand costs 2 less")


def apply(designs):
    """Changes the designs in place; returns [(champion id, star)] of the stars nothing reached."""
    import copy

    import star_rewrite
    from star_dynamic.core import P, flat
    champs, cards = star_rewrite._load("champions"), star_rewrite._load("cards")
    hand = stars()
    left = []
    for cid in hand:
        assert cid in designs, "no star design for " + cid
    for cid, c in designs.items():
        mine = hand.get(cid, {})
        goals = _goals(cards, champs.get(cid, {}).get("card", ""))
        was = f"+{c.item['power']}|+{c.item['health']}"
        c.item["power"] += 1
        c.item["health"] += 1
        if (c.item_text or "").startswith(was):  # an item with a text of its own names its stats itself
            c.item_text = f"+{c.item['power']}|+{c.item['health']}" + c.item_text[len(was):]
        for n in range(1, 7):
            old, new = c.stars[n], mine.get(n)
            if new is not None and not isinstance(new, P):
                new.abilities = flat(*new.abilities)
                c.stars[n] = new
                continue
            s = star_rewrite.S(old.name, old.text, *copy.deepcopy(old.abilities))
            changed = n == 5 or new is not None
            if n == 2:
                t = _cheaper_tool(s)
                if t:
                    s.text, changed = t, True
            r = star_boost.boost(s.text, s.abilities, goals)
            if r:
                s.text, s.abilities, changed = r[0], r[1], True
            if new is not None:
                s.text = (s.text + " " + new.text).strip()
                s.abilities = s.abilities + flat(*copy.deepcopy(new.abilities))
            c.stars[n] = s
            if not changed:
                left.append((cid, n))
    lift(designs)
    return left


def added():
    """The clauses added on top, in order: the weakest 30 (lifts.py), then everybody below 7 (raise_a.py, raise_b.py,
    raise_c.py), then everybody at 8 or lower (raise_eight), then the ten weakest with few stars (rework_ten.py)."""
    from star_dynamic import raise_a, raise_b, raise_c, raise_eight, rework_ten  # noqa: F401  (they fill RAISE)
    from star_dynamic.lifts import LIFTS
    from star_dynamic.raise_core import RAISE
    return [LIFTS, RAISE]


def lift(designs):
    """The champions' extra clauses (added()), on top of everything else."""
    import copy

    import star_rewrite
    from star_dynamic.core import flat
    for more in added():
        for cid, mine in more.items():
            assert cid in designs, "no star design for " + cid
            for n, new in mine.items():
                old = designs[cid].stars[n]
                designs[cid].stars[n] = star_rewrite.S(old.name, (old.text + " " + new.text).strip(), *(old.abilities + flat(*copy.deepcopy(new.abilities))))


def unchanged():
    import star_rewrite
    return apply(star_rewrite.designs(dynamic=False))
