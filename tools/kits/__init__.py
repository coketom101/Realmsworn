"""Champion kit rework (overhaul Phase 2, Thomas 2026-12-06): for every champion, its signature relic, its 3-star Mark
and its 6-star Mark, written together so the pieces of one champion fit each other and the star powers.

Style (spec "Signature relics, Marks and the new champions"): each piece pushes the champion's plan with a repeating
effect, a keyword giver or a keyword twist; no per-round caps except on triggered draws; no round gates.
  relic   = a steady engine round the champion card (epic, the champion's signature slot)
  mark3   = a team keyword giver or twist (3-star slot, 200 stardust + 50 gemstones)
  mark6   = a big build-around, stronger, close to a capstone (6-star slot, legendary, 500 stardust + 150 gemstones)
The star powers (tools/star_rewrite.py, the star rewrite thread) own the 4-star twist of the champion's main keyword,
the 5-star signature item and the 6-star capstone: these pieces never copy them.

One module per pack (base.py, expansion1.py, beyond.py, astra.py), each a list KITS of kit(...) rows.
tools/signature_relics.py writes the relics; tools/champion_marks.py takes the marks from here. tools/kits/twins.py
rewrites the pieces that read like another relic, Mark, power or star (applied last by all_kits()).
"""
from .fx import kit  # noqa: F401


def all_kits():
    from . import base
    out = list(base.KITS)
    for name in ("expansion1", "beyond", "astra", "new63", "worlds2"):
        try:
            mod = __import__(f"kits.{name}", fromlist=["KITS"])
        except ImportError:
            continue
        out += mod.KITS
    from . import twins  # uniqueness step 3: pieces that read like another's get a twist of their own
    return twins.apply(out)


def by_champion():
    return {k["champion"]: k for k in all_kits()}
