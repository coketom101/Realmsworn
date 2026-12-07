"""Star powers of the 63 new champions (2026-12-07): the designs live with each champion's whole kit in
tools/champions63/b*_*.py; this module hands them to tools/star_rewrite.py."""
import champions63
from star_rewrite import Champ

CHAMPIONS = [Champ(c.cid, c.sig, c.stars, short=c.short, sub=c.subtype, item_text=c.sig_text,
                   item_abilities=c.sig_abilities) for c in champions63.champions()]
