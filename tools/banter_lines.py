"""Builds assets/dialogue/banter.json: what champions say to each other in battle (written lines, no audio).

Lines live in tools/banter_lines_data.py (CHAMPIONS: five lines each, for anyone they meet) and
tools/banter_bonds_data.py (BONDS: exchanges between champions who know each other). This script keys them by champion
id and adds the short name others call a champion by. src/content/banter.gd reads the file.

    python tools/banter_lines.py           # write the file
    python tools/banter_lines.py --check   # fail if it is stale, a champion has no lines or a line is too long
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import banter_bonds_data as bonds  # noqa: E402
import banter_lines_data as data  # noqa: E402
import champion_lines  # noqa: E402

OUT = os.path.join(ROOT, "assets", "dialogue", "banter.json")
MAX = 90
KINDS = ["hail", "answer", "challenge", "retort", "retort 2"]
SIDES = ["ally", "foe", "any"]
# What others call a champion, where it is not simply the first name.
TITLES = {"Captain", "Empress", "Queen", "Lady", "Lord", "Sir", "Ser", "Saint", "Brother", "Sister", "Mother", "Father",
          "Madame", "Dr.", "Marshal", "Ensign", "Treasurer", "Sergeant", "Warlord", "Skald", "Curator", "Domina", "Old",
          "Broodmother", "Kilnmother", "Smelter", "Warden", "Vizier", "Master", "Professor", "Ringmaster", "Iron", "The"}
CALLS = {"base:champ_specimen_v": "Specimen", "astra_rev:champ_unburdened": "Unburdened", "beyond:champ_mirthmaker": "Mirthmaker",
         "beyond:champ_pip_and_cinder": "Pip", "beyond:champ_warden": "Warden", "beyond:champ_thale": "Thale",
         "beyond:champ_pike": "Pike", "expansion1:champ_twins": "Corwen and Ilka", "expansion1:champ_wrack": "Wrack"}


def call_name(cid, name):
    if cid in CALLS:
        return CALLS[cid]
    words = name.split(",")[0].split()
    while len(words) > 1 and words[0] in TITLES:
        words.pop(0)
    return words[0]


def rows():
    """{champion id: [hail, answer, challenge, retort, retort 2]} and what is wrong with the table."""
    out, problems, pack = {}, [], ""
    for line in data.CHAMPIONS.splitlines():
        line = line.strip()
        if line.startswith("##"):
            pack = line[2:].strip()
        elif line:
            cells = [c.strip() for c in line.split("|")]
            cid = "%s:champ_%s" % (pack, cells[0])
            if len(cells) != len(KINDS) + 1 or not all(cells):
                problems.append("%s: %d lines wanted" % (cid, len(KINDS)))
                continue
            if cid in out:
                problems.append("twice in the table: %s" % cid)
            out[cid] = cells[1:]
    return out, problems


def build():
    lines, problems = rows()
    champions = {}
    names = {c["id"]: c["name"] for c in champion_lines.champions()}
    for cid, name in names.items():
        if cid not in lines:
            problems.append("no banter for %s" % cid)
            continue
        hail, answer, challenge, retort, retort2 = lines[cid]
        champions[cid] = {"call": call_name(cid, name), "hail": hail, "answer": answer, "challenge": challenge, "retort": [retort, retort2]}
    problems += ["banter for no bundled champion: %s" % cid for cid in lines if cid not in names]
    pairs = {}
    for side, a, b, first, second in bonds.BONDS:
        a, b = [i.replace(":", ":champ_") for i in (a, b)]
        if side not in SIDES or a == b or a not in names or b not in names:
            problems.append("bad bond: %s %s %s" % (side, a, b))
            continue
        pairs.setdefault("|".join(sorted([a, b])), []).append({"side": side, "a": a, "lines": [first, second]})
    said = [(cid, line) for cid, cells in lines.items() for line in cells]
    said += [(key, line) for key, found in pairs.items() for bond in found for line in bond["lines"]]
    for who, line in said:
        if len(line) > MAX or not line:
            problems.append("%s: line empty or over %d characters: %s" % (who, MAX, line))
        if set(re.findall(r"\{(\w+)\}", line)) - {"name"}:
            problems.append("%s: only {name} can be filled in: %s" % (who, line))
    return {"schema_version": 1, "champions": dict(sorted(champions.items())), "bonds": dict(sorted(pairs.items()))}, problems


def text(out):
    return json.dumps(out, indent=1, ensure_ascii=False) + "\n"


def main():
    out, problems = build()
    if "--check" in sys.argv:
        old = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if old != text(out):
            problems.append("assets/dialogue/banter.json is stale: run python tools/banter_lines.py")
        for p in problems:
            print(p)
        sys.exit(1 if problems else 0)
    with open(OUT, "w", encoding="utf-8") as fh:
        fh.write(text(out))
    print("%d champions, %d pairs who know each other" % (len(out["champions"]), len(out["bonds"])))
    for p in problems:
        print("PROBLEM", p)


if __name__ == "__main__":
    main()
