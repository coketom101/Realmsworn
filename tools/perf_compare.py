#!/usr/bin/env python3
"""Compares two tools/perf_report.gd results (out=<file>) side by side.

    python tools/perf_compare.py before.json after.json [--md]

Lines are the report's measurements (milliseconds unless the name says MB, frames or counts); the last column is
after minus before. --md prints a Markdown table for notes and pull requests.
"""
import json
import sys


def main(argv):
    md = "--md" in argv
    files = [a for a in argv if not a.startswith("--")]
    if len(files) != 2:
        print(__doc__)
        return 2
    with open(files[0]) as f:
        before = json.load(f)
    with open(files[1]) as f:
        after = json.load(f)
    keys = list(before) + [k for k in after if k not in before]
    if md:
        print("| Measurement | Before | After | Change |")
        print("|---|---:|---:|---:|")
    for k in keys:
        b = before.get(k)
        a = after.get(k)
        change = ""
        if isinstance(a, (int, float)) and isinstance(b, (int, float)):
            d = a - b
            change = "%+.1f" % d
            if b:
                change += " (%+d%%)" % round(100.0 * d / b)
        bs = "-" if b is None else str(b)
        as_ = "-" if a is None else str(a)
        if md:
            print("| %s | %s | %s | %s |" % (k, bs, as_, change))
        else:
            print("%-62s %10s %10s  %s" % (k, bs, as_, change))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
