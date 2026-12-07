"""Writes the content fragments of the 63 new champions: content/<pack>/<kind>/champions63_<batch>.json.

    python tools/champions63/build.py            # write every batch
    python tools/champions63/build.py --check    # exit 1 if a fragment differs from what would be written

The shared tools then edit some of these files in place (bonus stars, signature relics, star powers, card wording,
support card picks), so run the whole chain with tools/champions63/run_chain.sh, never build.py alone.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import champions63  # noqa: E402
from champions63.core import CONTENT  # noqa: E402

KINDS = ("cards", "champions", "decks", "constellations", "relics", "powers", "keywords")


def pack_dir(pack):
    return os.path.join(CONTENT, "base") if pack == "base" else os.path.join(CONTENT, "packs", pack)


def outputs():
    out = {}
    for b in champions63.batches():
        rows = b.rows()
        for kind in KINDS:
            if not rows[kind]:
                continue
            path = os.path.join(pack_dir(b.pack), kind, "champions63_%s.json" % b.tag)
            out[path] = {"schema_version": 1, kind: rows[kind]}
    return out


def main():
    check = "--check" in sys.argv
    bad = []
    for path, data in outputs().items():
        text = json.dumps(data, indent=2, ensure_ascii=False) + "\n"
        old = open(path, encoding="utf-8").read() if os.path.exists(path) else None
        if old == text:
            continue
        bad.append(os.path.relpath(path, CONTENT))
        if not check:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "w", encoding="utf-8") as f:
                f.write(text)
    if check:
        if bad:
            print("differs:", ", ".join(bad))
        return 1 if bad else 0
    print("wrote %d fragments" % len(bad))
    return 0


if __name__ == "__main__":
    sys.exit(main())
