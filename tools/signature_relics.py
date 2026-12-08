"""Signature relics in the overhaul style (Thomas, 2026-12-06): every champion's signature relic pushes its plan with a
repeating effect, a keyword giver or a keyword twist, written beside its two Marks in tools/kits/<pack>.py.

Edits the relic entries in place by id (the champion's "signature_relic"), in whatever pack file holds them: the
rules text (keeping the "<Name> only." start), the abilities, the name when the kit renames the relic, and the
"champion" field. Nothing else changes (rarity, art, ids), so saves that own a relic keep it.

Idempotent. Re-run it after any script that rewrites relic files (roster/expansion/beyond batch scripts,
tools/balance_astralab.py, tools/power_level_pass.py, tools/uncap_pass.py), then tools/card_wording.py --fix.
    python tools/signature_relics.py           # apply
    python tools/signature_relics.py --check   # exit 1 when a relic differs from its kit
tests/test_signature_relics.py runs --check in CI.
"""
import json
import os
import pathlib
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import champion_marks as cm  # noqa: E402
import kits  # noqa: E402
import uncap_pass  # noqa: E402
import everywhere_pass  # noqa: E402  (Everywhere buffs stay converted: tools/everywhere_pass.py)

ROOT = cm.ROOT
PREFIX = re.compile(r"^(.+? only\.)\s*")


def relic_files():
    out = []
    for d in cm.pack_dirs():
        if (d / "relics.json").exists():
            out.append(d / "relics.json")
        out += sorted((d / "relics").glob("*.json"))
    return out


def short_name(champ):
    name = champ.get("name", "")
    for sep in (",", " the ", " of "):
        if sep in name and not name.startswith("The "):
            name = name.split(sep)[0]
    return name.strip()


def wanted(relic, champ, k):
    text, abilities, new_name = k["relic"]
    m = PREFIX.match(relic.get("text", ""))
    prefix = m.group(1) if m else f"{short_name(champ)} only."
    out = dict(relic)
    out["text"] = f"{prefix} {text}"
    out["abilities"] = json.loads(json.dumps(abilities))
    out["champion"] = champ["id"]
    if new_name:
        out["name"] = new_name
    # no per-round caps or round gates (except triggered draws), the same rule as every other player relic
    probe = {"id": out["id"], "text": out["text"], "abilities": out["abilities"]}
    uncap_pass.process(probe, "relics")
    out["abilities"] = probe["abilities"]
    return everywhere_pass.convert(out, "relics")


def run(apply):
    champs = {cid: c for cid, (_, c) in cm.all_champions().items()}
    todo = {}
    for cid, k in kits.by_champion().items():
        if cid not in champs:
            print("PROBLEM: kit for unknown champion", cid)
            continue
        rid = champs[cid].get("signature_relic", "")
        if not rid:
            print("PROBLEM: no signature relic on", cid)
            continue
        todo[rid] = (champs[cid], k)
    seen = set()
    changed = []
    for path in relic_files():
        raw = path.read_text(encoding="utf-8")
        data = json.loads(raw)
        dirty = False
        for i, r in enumerate(data.get("relics", [])):
            if r["id"] not in todo:
                continue
            seen.add(r["id"])
            new = wanted(r, *todo[r["id"]])
            if new != r:
                changed.append(r["id"])
                data["relics"][i] = new
                dirty = True
        if dirty and apply:
            indent = uncap_pass.detect_indent(raw)
            path.write_text(json.dumps(data, indent=indent, ensure_ascii=False) + "\n", encoding="utf-8")
            print(f"wrote {path.relative_to(ROOT)}")
    missing = sorted(set(todo) - seen)
    for rid in missing:
        print("PROBLEM: signature relic not found in any relic file:", rid)
    return changed, missing


if __name__ == "__main__":
    check = "--check" in sys.argv
    changed, missing = run(apply=not check)
    if check:
        for rid in changed:
            print("OUT OF DATE:", rid, "(run python tools/signature_relics.py)")
        sys.exit(1 if changed or missing else 0)
    print(f"{len(changed)} signature relics rewritten")
