"""Builds assets/dialogue/champion_lines.json: what each player champion says in its speech bubble when its card is
played and when it levels up (2026-12-08, Thomas: written lines, no audio, fitting each champion's personality).

Lines live in tools/champion_lines_data.py (LINES by champion id). This script keys them by the champion's base card
(what the battle sees) and writes them with the champion's name. src/content/champion_lines.gd reads the file.

    python tools/champion_lines.py           # write the file
    python tools/champion_lines.py --check   # fail if the file is stale, a champion has no lines or a line is long
"""
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import champion_lines_data as data  # noqa: E402

OUT = os.path.join(ROOT, "assets", "dialogue", "champion_lines.json")
MAX = 90


def champions():
    out = []
    roots = [os.path.join(ROOT, "content", "base")] + sorted(glob.glob(os.path.join(ROOT, "content", "packs", "*")))
    for root in roots:
        files = ([os.path.join(root, "champions.json")] if os.path.exists(os.path.join(root, "champions.json")) else [])
        files += sorted(glob.glob(os.path.join(root, "champions", "*.json")))
        for f in files:
            with open(f, encoding="utf-8") as fh:
                out += json.load(fh).get("champions", [])
    return out


def build():
    cards = {}
    problems = []
    for c in champions():
        lines = data.LINES.get(c["id"])
        if lines is None:
            problems.append("no lines for %s" % c["id"])
            continue
        play, level = lines
        entry = {"champion": c["id"], "name": c["name"].split(",")[0].strip(), "play": [play], "level": [level]}
        if c["id"] in data.FINAL:
            entry["final"] = [data.FINAL[c["id"]]]
        for line in entry["play"] + entry["level"] + entry.get("final", []):
            if len(line) > MAX or not line.strip():
                problems.append("%s: line empty or over %d characters: %s" % (c["id"], MAX, line))
        cards[c["card"]] = entry
    for key in data.LINES:
        if key not in {e["champion"] for e in cards.values()}:
            problems.append("LINES names no bundled champion: %s" % key)
    return {"schema_version": 1, "cards": dict(sorted(cards.items()))}, problems


def text(out):
    return json.dumps(out, indent=1, ensure_ascii=False) + "\n"


def main():
    out, problems = build()
    if "--check" in sys.argv:
        old = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if old != text(out):
            problems.append("assets/dialogue/champion_lines.json is stale: run python tools/champion_lines.py")
        for p in problems:
            print(p)
        sys.exit(1 if problems else 0)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as fh:
        fh.write(text(out))
    print("%d champions with lines" % len(out["cards"]))
    for p in problems:
        print("PROBLEM", p)


if __name__ == "__main__":
    main()
