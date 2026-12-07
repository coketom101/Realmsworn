"""Kits of the 63 new champions (2026-12-07): signature relic, 3-star and 6-star Marks, written with each champion's
whole kit in tools/champions63/b*_*.py."""
import champions63
from .fx import kit, R, M3, M6

KITS = [kit(c.cid, R(c.relic[1], *c.relic[2]), M3(c.mark3[2], *c.mark3[3]), M6(c.mark6[0], c.mark6[1], c.mark6[2], *c.mark6[3]))
        for c in champions63.champions()]
