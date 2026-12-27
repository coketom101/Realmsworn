"""Counts for the Windows build's pictures (tools/windows/build_windows.sh).

write <art folder> <out.json>  {"<kind>": pictures}: goes in the build as res://art_count.json, which the game compares
                               with the art folder beside it (src/content/pc_art.gd short_of).
check <game folder>            fails when the folder holds .import files or more than MOST_FILES files.
"""
import json
import os
import sys

EXTS = (".png", ".jpg", ".jpeg", ".webp")
MOST_FILES = 30000   # every file makes unpacking longer; a zip's plain list ends at 65,535 (3.3 had 32,910)


def count(art):
    out = {}
    for kind in sorted(os.listdir(art)):
        folder = os.path.join(art, kind)
        if os.path.isdir(folder):
            n = sum(1 for f in os.listdir(folder) if f.lower().endswith(EXTS))
            if n:
                out[kind] = n
    return out


def problems(game):
    names = [os.path.join(d, f) for d, _, files in os.walk(game) for f in files]
    out = []
    imports = [n for n in names if n.endswith(".import")]
    if imports:
        out.append("%d .import files in the game folder, such as %s" % (len(imports), imports[0]))
    if len(names) > MOST_FILES:
        out.append("%d files in the game folder (at most %d)" % (len(names), MOST_FILES))
    return out


def main(args):
    if len(args) == 3 and args[0] == "write":
        with open(args[2], "w", encoding="utf-8") as f:
            json.dump(count(args[1]), f, sort_keys=True)
        return 0
    if len(args) == 2 and args[0] == "check":
        found = problems(args[1])
        for p in found:
            print(p, file=sys.stderr)
        return 1 if found else 0
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
