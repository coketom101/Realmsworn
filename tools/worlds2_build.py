"""Writes the content of the second-wave Worlds Beyond sets (Neon Verge, The Worldspine): see tools/worlds2/build.py.

    python tools/worlds2_build.py            # every set
    python tools/worlds2_build.py neon       # one set
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from worlds2 import build  # noqa: E402

if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if not a.startswith("-")]
    for s in build.all_sets():
        if not want or s.key in want:
            s.write()
            s.cards.report()
            s.support.report()
            if s.general.cards:
                s.general.report()
            print(s.region, len(s.champs), "champions,", len(s.cards.cards), "set cards,", len(s.support.cards), "support cards")
