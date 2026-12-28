"""Every champion above 8 (Thomas, 27 December 2026), all three star sets: 1.txt, 2.txt and 3.txt hold a line for each set
that rated 8 or lower.

    base:gorm 6 s1 5x3 there is always room for more

is the champion, the star that gains the clause, what sets it off (WHEN) with how strong it is (LEVELS), the star that
thickens the walls of the Nexus (- for none; x3: by 3 instead of WALLS) and the clause's own words. An 8 takes every
Nightmare battle won with the Nexus nearly whole, so what these clauses do is keep it whole: healing in the fight and
smaller hits, with a body that grows on top. Loaded by star_dynamic.added() (set 1) and star_sets.raised_clauses()
(sets 2 and 3). last.py: what the last few sets needed besides."""
import os

from star_dynamic.raise_core import GS, P, best, champion, it, mend, on, rule, spare

WHEN = {"a": ("ally_attacks", it), "s": ("ally_summoned", it), "c": ("spell_cast", best), "p": ("card_played", best)}
LEVELS = {0: (0, 6), 1: (1, 4), 2: (2, 6), 3: (3, 8), 4: (4, 10)}     # the unit's +n|+n, the healing
WALLS = 2


def walls(n):
    return lambda pack: P("Your Nexus takes %d less damage from each hit." % n, GS(rule("nexus", "tough", n)))


def clause(code, says):
    trigger, grows = WHEN[code[0]]
    stats, healing = LEVELS[int(code[1])]
    # a card played sets it off more often than an attack
    healing -= 1 if code[0] == "p" else 0
    return on(trigger, says, *([grows(stats, stats)] if stats else []), mend(healing))


def lines(number):
    with open(os.path.join(os.path.dirname(__file__), "%d.txt" % number), encoding="utf-8") as f:
        for line in f:
            if line.strip():
                who, star, code, wall, says = line.strip().split(" ", 4)
                at, _, thick = wall.partition("x")
                yield who, int(star), code, None if at == "-" else (int(at), int(thick or WALLS)), says


def load(number):
    for who, star, code, wall, says in lines(number):
        stars = {"s%d" % star: [clause(code, says)]}
        if wall:
            stars.setdefault("s%d" % wall[0], []).append(walls(wall[1]))
        champion(who, **stars) if number == 1 else spare(who, number, **stars)


for _n in (1, 2, 3):
    load(_n)

from star_dynamic.raise_eight import last  # noqa: E402,F401  (after the lines: it adds to them)
