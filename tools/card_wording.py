#!/usr/bin/env python3
"""Card wording checker (Thomas, 2026-12-06: "want to make the wording on cards simple as possible for the user").

Rules for the rules text of cards, relics, items and powers (star powers are skipped: the gameplay overhaul rewrites
them; run with --powers-only --star to hold that rewrite to the same rules):
  R1  No sentence that only repeats the card's own keywords: the keyword line and its icons already show them
      ("Quick Attack. Rivalry." under a "Quick Attack - Rivalry" keyword line).
  R2  One wording per trigger: "When summoned:", "When played:", "When I attack:", "When I block:", "When I die:",
      "Round Start:", "Round End:", "Last Breath:", "Game Start:" are headers with a colon, followed by a capital (the
      card sets a short phrase ending in ":" in bold, so the trigger stands out); longer conditions ("When an ally
      blocks, ...") take a comma.
  R3  Short: at most MAX_LEN characters (MAX_LEN_CHAMPION for champions and their level-ups, whose card view has room).
  R4  Plain words: no double spaces, no "Whenever" (say "When"), no "you may" where nothing is optional.

  python tools/card_wording.py            report (counts per rule, the longest texts)
  python tools/card_wording.py --fix      apply R1, R2 and R4 in the JSON files (R3 needs a person: see --long)
  python tools/card_wording.py --long     list every text over its limit, longest first
  python tools/card_wording.py --check    exit 1 if R1, R2 or R4 is broken, or a text is over its limit and not in
                                          LONG_OK (used by tests/test_card_wording.py)

Re-run --fix after a batch script rewrites card files (their text comes back in the batch's own words).
"""
import argparse
import glob
import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
KINDS = ("cards", "relics", "items", "powers")
MAX_LEN = 120
MAX_LEN_CHAMPION = 170

# R2: trigger wordings that mean the same as a canonical one
TRIGGER_FIXES = [
    (r"\bWhen I'm summoned,\s*", "When summoned: "),
    (r"\bWhen I am summoned,\s*", "When summoned: "),
    (r"\bWhen summoned,\s*", "When summoned: "),
    (r"\bOn summon:\s*", "When summoned: "),
    (r"\bWhen played,\s*", "When played: "),
    (r"\bAt Round Start,\s*", "Round Start: "),
    (r"\bAt the start of (?:each|the) round,\s*", "Round Start: "),
    (r"\bAt Round End,\s*", "Round End: "),
    (r"\bAt the end of (?:each|the) round,\s*", "Round End: "),
    (r"\bAt Game Start,\s*", "Game Start: "),
    (r"\bWhen I (attack|block|die|strike|level up),\s*", r"When I \1: "),
    (r"(^|\. )Attack:\s*", r"\1When I attack: "),
]
# R4: plain words
PLAIN_FIXES = [
    (r"\bWhenever\b", "When"),
    (r"  +", " "),
    (r" \.", "."),
]
# Texts allowed past their length limit, with the reason (a person decided they cannot get shorter).
LONG_OK = {
    # The Forgotten One (2026-12-09): forms name their dogs, Rugs, Spots or Lab Bench move plus the level-up
    "forgotten:emberlyn": "summons both dogs, their Devoted and the Protective strike",
    "forgotten:emberlyn_2": "Devoted, the Protective strike and bringing the dogs back",
    "forgotten:emberlyn_3": "Devoted with Challenger, the Protective strike and bringing the dogs back",
    "forgotten:jarek": "Rugs, the Barrier shield and its growth",
    "forgotten:jarek_2": "the Barrier shield, Rugs and the growth on a broken Barrier",
    "forgotten:juleth": "her first Spot, the Round Start Spot and the Telling Off",
    "forgotten:juleth_2": "two Spots, Vulnerable on a sprung Spot and the Telling Off",
    "forgotten:juleth_3": "Spots that never fade, their burst and the Telling Off",
    "forgotten:professor": "the Notebook, the study and the Lab Bench move",
    "forgotten:drystan_2": "Evelune's return, the Lesson growth and cheaper Lessons",
    # 2026-12-10 buffs (thread "Strengthen The Forgotten One champions"): each form gained a line
    "forgotten:jalena": "her Round Start point, the Nexus hit when an Insisted enemy dies and the level-up",
    "forgotten:jalena_2": "her harder point, cheaper Luxuries, the Nexus hit and the level-up",
    "forgotten:jalena_3": "Insisted on every enemy, cheaper Luxuries and growth plus a Nexus hit on a death",
    "forgotten:professor_2": "the study, the Round Start damage, the Lab Bench move and the level-up",
    "forgotten:professor_3": "the study, the Round Start damage, Antidote and the Grand Formula move",
    "forgotten:drystan_3": "Evelune's return, the Lesson growth with a new Lesson and cheaper Lessons",
    "expansion1:hrimgard": "the colossus's burial needs its count, its floor of 3 and its awake form (Thyra, 2026-12-07)",
    "expansion1:hrimgard_awake": "the burial and the two-part win (Thyra, 2026-12-07)",
    "expansion1:chime": "names the six blessings a Chime can give (Celandine, 2026-12-07)",
    "base:garrow": "lone-ally clauses for Round Start and block (Avalanche rework, 2026-12-07)",
    "base:garrow_2": "lone-ally clauses for Round Start, attack and block (Avalanche rework, 2026-12-07)",
    "base:garrow_3": "lone-ally clauses for Round Start, attack and block (Avalanche rework, 2026-12-07)",
    "expansion1:almer": "names what each of the four seasons does",
    "expansion1:almer_3": "names what each of the four seasons does",
    "expansion1:talisman": "the rarity roll is the whole card",
    "expansion1:power_the_table": "the rules of the Table (Jackpot and Bust) in one place",
    "expansion1:power_the_door": "lists the seven sigils and what marks each",
    # Nightmare final bosses of tools/set_adventures2.py: three phases (Round Start, half and a quarter health).
    "beyond:boss_voice_of_the_moot": "three boss phases",
    "beyond:boss_endless_lullaby": "three boss phases",
    "beyond:boss_every_copy_at_once": "three boss phases",
    "beyond:boss_spine_awakens": "three boss phases",
}
# Hand-written shorter texts (R3): id -> {"old", "new"}. --fix puts "new" in only while the text is still "old", so a
# batch script that redesigns a card is never overwritten with words for the old design.
REWRITES = os.path.join(ROOT, "tools", "card_wording_rewrites.json")


def content_files():
    out = []
    for base in ("content/base", "content/packs/*"):
        for kind in KINDS:
            out += glob.glob(os.path.join(ROOT, base, kind + ".json"))
            out += glob.glob(os.path.join(ROOT, base, kind, "*.json"))
    return sorted(set(out))


def keyword_names():
    names = {}
    for f in glob.glob(os.path.join(ROOT, "content/base/keywords.json")):
        for k in json.load(open(f, encoding="utf-8"))["keywords"]:
            names[k["id"]] = k["name"]
            names["base:" + k["id"]] = k["name"]
    for f in glob.glob(os.path.join(ROOT, "content/packs/*/keywords.json")) + glob.glob(os.path.join(ROOT, "content/packs/*/keywords/*.json")):
        for k in json.load(open(f, encoding="utf-8")).get("keywords", []):
            names[k["id"]] = k["name"]
    return names


def entries(star=False):
    """(file, kind, entry) for every entry with a text, star powers only with star=True (and then only those)."""
    for f in content_files():
        data = json.load(open(f, encoding="utf-8"))
        for kind in KINDS:
            for e in data.get(kind, []) or []:
                if not isinstance(e, dict) or not isinstance(e.get("text"), str) or e["text"] == "":
                    continue
                is_star = kind == "powers" and e.get("kind") == "star_power"
                if is_star != star:
                    continue
                yield f, kind, e


def _sentences(text):
    return [s for s in re.split(r"(?<=\.)\s+", text.strip()) if s]


def own_keyword_names(e, names):
    out = []
    for k in e.get("keywords", []) or []:
        n = names.get(k) or names.get("base:" + str(k))
        if n:
            out.append(n.lower())
    return out


def repeats_keywords(sentence, own):
    """A sentence made only of the card's own keyword names ("Tough." / "Quick Attack, Rivalry.")."""
    body = sentence.strip().rstrip(".").strip()
    if body == "" or not own:
        return False
    parts = [p.strip().lower() for p in re.split(r",| and |\s*◆\s*", body) if p.strip()]
    return bool(parts) and all(p in own for p in parts)


def _rewrites():
    return json.load(open(REWRITES, encoding="utf-8")) if os.path.exists(REWRITES) else {}


def fixed_text(e, names, kind="cards", rewrites=None):
    text = e["text"]
    r = (rewrites or {}).get(e.get("id"))
    if r and r.get("old") == text:
        text = r["new"]
    if kind == "cards":
        # relics, items and powers list the keywords they GIVE, so their text must keep naming them
        own = own_keyword_names(e, names)
        kept = [s for s in _sentences(text) if not repeats_keywords(s, own)]
        text = " ".join(kept)
    for pat, rep in TRIGGER_FIXES + PLAIN_FIXES:
        text = re.sub(pat, rep, text)
    # a header's next word starts with a capital ("When summoned: Deal 2")
    text = re.sub(r"(When summoned|When played|Round Start|Round End|Last Breath|Game Start|When I attack|When I block"
                  r"|When I die|When I strike|When I level up): ([a-z])",
                  lambda m: m.group(1) + ": " + m.group(2).upper(), text)
    return text.strip()


def limit_of(e):
    champ = e.get("champion") or e.get("supertype") == "champion" or bool(re.search(r"_(2|3|l2|l3)$", str(e.get("id", ""))) and e.get("champion"))
    return MAX_LEN_CHAMPION if champ else MAX_LEN


def problems(star=False):
    names = keyword_names()
    out = {"R1": [], "R2": [], "R3": [], "R4": []}
    for f, kind, e in entries(star):
        t = e["text"]
        own = own_keyword_names(e, names) if kind == "cards" else []
        r1 = any(repeats_keywords(s, own) for s in _sentences(t))
        r4 = any(re.search(p, t) for p, _ in PLAIN_FIXES)
        if r1:
            out["R1"].append(e["id"])
        if r4:
            out["R4"].append(e["id"])
        if any(re.search(p, t) for p, _ in TRIGGER_FIXES) or (not r1 and not r4 and fixed_text(e, names, kind) != t):
            out["R2"].append(e["id"])
        if len(t) > limit_of(e) and e["id"] not in LONG_OK:
            out["R3"].append((len(t), e["id"], kind, os.path.relpath(f, ROOT)))
    out["R3"].sort(reverse=True)
    return out


def _swap_text(raw, old, new):
    """Replace one "text" value in the file's own spelling, so the rest of the file keeps its layout."""
    for ascii_only in (True, False):
        for sep in ('"text": ', '"text":'):
            a = sep + json.dumps(old, ensure_ascii=ascii_only)
            if raw.count(a) >= 1:
                return raw.replace(a, sep + json.dumps(new, ensure_ascii=ascii_only), 1), True
    return raw, False


def fix(star=False):
    names = keyword_names()
    rewrites = _rewrites()
    changed = 0
    for f in content_files():
        raw = open(f, encoding="utf-8").read()
        data = json.loads(raw)
        touched = False
        fallback = False
        for kind in KINDS:
            for e in data.get(kind, []) or []:
                if not isinstance(e, dict) or not isinstance(e.get("text"), str) or e["text"] == "":
                    continue
                if (kind == "powers" and e.get("kind") == "star_power") != star:
                    continue
                new = fixed_text(e, names, kind, rewrites)
                if new != e["text"]:
                    raw, ok = _swap_text(raw, e["text"], new)
                    fallback = fallback or not ok
                    e["text"] = new
                    touched = True
                    changed += 1
        if touched and (fallback or json.loads(raw) != data):
            indent = 2 if raw.startswith("{\n  ") else None
            raw = json.dumps(data, indent=indent, ensure_ascii=False) + "\n"
        if touched:
            with open(f, "w", encoding="utf-8") as out:
                out.write(raw)
    return changed


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--fix", action="store_true")
    ap.add_argument("--long", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--star", action="store_true", help="star powers only (the overhaul's rewrite)")
    a = ap.parse_args()
    if a.fix:
        print("%d texts reworded" % fix(a.star))
    p = problems(a.star)
    if a.long:
        for n, i, kind, f in p["R3"]:
            print("%4d  %-40s %s" % (n, i, f))
        return 0
    for r in ("R1", "R2", "R4"):
        print("%s: %d %s" % (r, len(p[r]), p[r][:8]))
    print("R3: %d over the length limit (longest: %s)" % (len(p["R3"]), [x[1] for x in p["R3"][:5]]))
    if a.check:
        return 1 if any(p[r] for r in ("R1", "R2", "R3", "R4")) else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
