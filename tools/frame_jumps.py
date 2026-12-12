"""Find jumps in a battle recorded frame by frame (game feel, 2026-12-12).

Record with tools/feel_probe.gd frames=<dir> under xvfb (not --headless) with --fixed-fps 30, then:
    python tools/frame_jumps.py <dir> [top=15]
Lists the redraws whose picture changed most between the frame before and two frames after (a card or panel that
pops instead of moving shows up here), with what the redraw animated. Look at those frames by eye.
Under --fixed-fps the game clock runs slower than the real one, so held moves and enemy waits (real-clock timers)
come early in a recording: a cut animation there is not always cut in the game. In the cloud, text drawn on the first
frame of a new page shows as white boxes (font upload under xvfb), which is why the frame right after a redraw is skipped.
"""
import os
import sys

import numpy as np
from PIL import Image


def load(d, i):
    p = os.path.join(d, "f%05d.jpg" % i)
    return np.asarray(Image.open(p).convert("L"), dtype=np.int16) if os.path.exists(p) else None


def main(argv):
    d = argv[1]
    top = 15
    for a in argv[2:]:
        if a.startswith("top="):
            top = int(a[4:])
    redraws = {}
    with open(os.path.join(d, "redraws.txt")) as f:
        for line in f:
            n, rest = line.split(" ", 1)
            redraws[int(n)] = rest.strip()
    rows = []
    for n, plan in sorted(redraws.items()):
        a, b, c = load(d, n - 1), load(d, n + 2), load(d, n + 5)
        if a is None or b is None or c is None:
            continue
        rows.append((float(np.abs(b - a).mean()), float(np.abs(c - b).mean()), n, plan))
    for jump, after, n, plan in sorted(rows, reverse=True)[:top]:
        print("frame %5d  jump %5.1f  then %4.1f  %s" % (n, jump, after, plan[:90]))


if __name__ == "__main__":
    main(sys.argv)
