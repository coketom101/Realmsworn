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

KINDS = ("cards", "champions", "decks", "constellations", "relics", "powers", "keywords", "items")


def pack_dir(pack):
    return os.path.join(CONTENT, "base") if pack == "base" else os.path.join(CONTENT, "packs", pack)


def outputs():
    out = {}
    for b in champions63.batches():
        rows = b.rows()
        for kind in KINDS:
            if not rows.get(kind):
                continue
            path = os.path.join(pack_dir(b.pack), kind, "champions63_%s.json" % b.tag)
            out[path] = {"schema_version": 1, kind: rows[kind]}
    return out


def problems(outs):
    """What the Godot pack loader would refuse but validate_content.py lets through: an id used by any other content
    file, and champion themes that champion_filters.gd does not know."""
    import glob
    import re
    ours = set(outs)
    seen = {}
    for path in glob.glob(os.path.join(CONTENT, "**", "*.json"), recursive=True):
        if path in ours:
            continue
        try:
            data = json.load(open(path, encoding="utf-8"))
        except (ValueError, OSError):
            continue
        if isinstance(data, dict):
            for kind, v in data.items():
                for e in v if isinstance(v, list) else []:
                    if isinstance(e, dict) and isinstance(e.get("id"), str):
                        seen.setdefault((kind, e["id"]), path)
    filters = open(os.path.join(os.path.dirname(CONTENT), "src", "content", "champion_filters.gd"), encoding="utf-8").read()
    block = filters[filters.find("const THEMES"):]
    themes = set(re.findall(r'^\t\["([a-z_]+)"', block[:block.find("\n]")], re.M))
    out = []
    mine = {}
    for path, data in outs.items():
        for kind, v in data.items():
            for e in v if isinstance(v, list) else []:
                if not isinstance(e, dict):
                    continue
                if (kind, e.get("id")) in seen:
                    out.append("%s: id already used in %s" % (e["id"], os.path.relpath(seen[(kind, e["id"])], CONTENT)))
                elif isinstance(e.get("id"), str) and (kind, e["id"]) in mine and mine[(kind, e["id"])] != path:
                    out.append("%s: id used by two batches (%s and %s)" % (e["id"], os.path.relpath(mine[(kind, e["id"])], CONTENT),
                                                                         os.path.relpath(path, CONTENT)))
                if isinstance(e.get("id"), str):
                    mine.setdefault((kind, e["id"]), path)
                for t in e.get("themes", []):
                    if t not in themes:
                        out.append("%s: unknown theme %s (champion_filters.gd THEMES)" % (e.get("id"), t))
    return out


def main():
    check = "--check" in sys.argv
    bad = []
    outs = outputs()
    issues = problems(outs)
    if issues:
        print("\n".join("PROBLEM: " + x for x in issues))
        return 1
    for path, data in outs.items():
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
