"""Star powers of the second-wave Worlds Beyond sets (Neon Verge, The Worldspine). The designs live with the rest of each
champion's kit in tools/worlds2/<set>.py; tools/star_rewrite.py applies them like the other packs' modules."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from worlds2 import build  # noqa: E402

CHAMPIONS = build.star_designs()
