#!/usr/bin/env python3
"""Where each region's recorded accent (assets/sfx/ai/theme_*.ogg) is loudest, in seconds from its start.

The game starts the accent so that this moment falls on the card's landing (src/ui/land_sounds.gd).
Writes assets/sfx/land_peaks.json; re-run after new "theme:" recordings (needs ffmpeg).
`--check` only makes sure every recording is listed (tests/test_land_peaks.py; no ffmpeg)."""
import array
import json
import math
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOUNDS = ROOT / "assets/sfx/ai/ai_sfx.json"
OUT = ROOT / "assets/sfx/land_peaks.json"
RATE = 22050
WINDOW = 0.03   # seconds the loudness is measured over


def recordings():
    sounds = json.loads(SOUNDS.read_text(encoding="utf-8"))["sounds"]
    return {name.lower(): files for name, files in sounds.items() if name.startswith("theme:")}


def loudest(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "s16le", "-"],
                         check=True, capture_output=True).stdout
    data = array.array("h", raw)
    step = int(RATE * WINDOW)
    loud = [math.sqrt(sum(v * v for v in data[i:i + step]) / step) for i in range(0, len(data), step)]
    top = max(loud)
    # the first moment nearly as loud as the loudest: what the ear takes for the hit
    return round(next(i for i, v in enumerate(loud) if v >= top * 0.85) * WINDOW, 2)


def main():
    want = recordings()
    if "--check" in sys.argv:
        have = json.loads(OUT.read_text(encoding="utf-8"))
        missing = sorted(set(want) - set(have))
        print("land peaks: %d recordings, %d missing" % (len(want), len(missing)), *missing)
        return 1 if missing else 0
    peaks = {name: loudest(ROOT / "assets/sfx" / files[0]) for name, files in sorted(want.items())}
    OUT.write_text(json.dumps(peaks, indent="\t") + "\n", encoding="utf-8")
    print(peaks)
    return 0


if __name__ == "__main__":
    sys.exit(main())
