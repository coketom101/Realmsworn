#!/usr/bin/env python3
"""Builds tools/echo_decks.json, the won decks the adventure bots meet as Echoes (tools/simulate_adventure.gd `echo`).

    python tools/echo_decks.py <file from echo_out=> [<file> ...]

Each file holds the Echoes of the runs one simulate_adventure.gd call won (`echo_out=<file>`, one JSON object a line). Up to
PER_ROAD of each road go in, spread over its champions, so a sweep always meets the same decks. Rebuild it after big card
changes, not after every one: bots only need decks of the right strength, and a card that is gone is simply left out.
"""
import json
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parent / "echo_decks.json"
PER_ROAD = 14


def main(files):
    roads = {}
    for name in files:
        for line in Path(name).read_text(encoding="utf-8").splitlines():
            if line.strip():
                echo = json.loads(line)
                roads.setdefault(echo["adventure"], {})[echo["champion"]] = echo
    decks = []
    for road in sorted(roads):
        won = [roads[road][c] for c in sorted(roads[road])]
        step = max(1.0, len(won) / PER_ROAD)
        decks += [won[int(i * step)] for i in range(min(PER_ROAD, len(won)))]
    for echo in decks:
        for key in ("tier", "at", "wins"):
            echo[key] = int(echo[key])
        echo["cards"] = {c: int(n) for c, n in sorted(echo["cards"].items())}
    body = ",\n".join(json.dumps(e, ensure_ascii=False, separators=(",", ":")) for e in decks)
    OUT.write_text("[\n" + body + "\n]\n", encoding="utf-8")
    print("%d decks from %d roads, %d kB" % (len(decks), len(roads), OUT.stat().st_size // 1024))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
