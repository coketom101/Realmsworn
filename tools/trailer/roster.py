"""Writes the champion list the trailer uses (card id, name, region of every champion in every bundled pack).
  python tools/trailer/roster.py > /tmp/champions.json"""
import glob
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
out = []
files = sorted(glob.glob(str(ROOT / "content/**/champions.json"), recursive=True) + glob.glob(str(ROOT / "content/**/champions/*.json"), recursive=True))
for f in files:
	for c in json.load(open(f)).get("champions", []):
		out.append({"card": c.get("card", ""), "name": c.get("name", ""), "region": c.get("region", "")})
json.dump(out, sys.stdout, indent=0)
