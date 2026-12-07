"""Kits (signature relic, 3-star Mark, 6-star Mark) of the second-wave Worlds Beyond sets: the designs live in
tools/worlds2/<set>.py with the rest of each champion. "mark3_meta" (name, flavour) names the 3-star Mark."""
import os
import sys

_TOOLS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if _TOOLS not in sys.path:
    sys.path.insert(0, _TOOLS)
from worlds2 import build  # noqa: E402

KITS = build.kits()
