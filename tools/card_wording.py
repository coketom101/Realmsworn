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
  R3  Short (2026-12-10, Thomas: "champion text is getting way too large on cards"): at most MAX_LEN characters for
      cards, MAX_LEN_CHAMPION for champions and their levelled forms, MAX_LEN_OTHER for relics, items and powers.
      Measured with tools/card_text_fit.gd on the real card frame: up to ~90 characters a card keeps its full letter
      size, and past ~120 a champion's text panel climbs over the art (docs/card_text_length.md).
  R4  Plain words: no double spaces, no "Whenever" (say "When"), no "you may" where nothing is optional.
  R5  Short forms (2026-12-10): the trigger headers of the unit itself are one word, as on LoR cards ("Attack:",
      "Block:", "Strike:", "Nexus Strike:"; card_text.gd TERMS explains them on hover), "I get +1|+1" for
      "Grant me +1|+1", "per" for "for each", "(once a round)", and "Create a X" means in your hand.
  R6  Action keywords stay: a spell whose keyword names what it does (Unweave, Ripen, Harmonize...: the keyword's id
      is one of its effect ops) keeps that keyword's sentence, since the spell's text is the only place that says it.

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
MAX_LEN = 90             # cards
MAX_LEN_CHAMPION = 115   # champions and their levelled forms
MAX_LEN_OTHER = 100      # relics, items and powers (shown on medallion cards and in lists)
LONG_CAP = 180           # nothing goes past this, not even LONG_OK or a "long" rewrite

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
]
# R5: the short forms (applied after TRIGGER_FIXES, so "When I attack, deal" ends as "Attack: Deal")
SHORT_FORMS = [
    (r"\bWhen I strike the enemy Nexus[:,]\s*", "Nexus Strike: "),
    (r"\bWhen I attack:\s*", "Attack: "),
    (r"\bWhen I block:\s*", "Block: "),
    (r"\bWhen I strike:\s*", "Strike: "),
    (r"\b[Gg]rant me ([+-]\d+\|[+-]\d+)", r"I get \1"),
    (r"\(once per round\)", "(once a round)"),
    (r"\b([Cc]reate (?:a|an|\d+|two|three) (?:(?! and |, | to )[^.;:()])*?) in hand\b", r"\1"),
    (r"(?<=[a-z0-9|]) for (?:each|every) ", " per "),
]
# R4: plain words
PLAIN_FIXES = [
    (r"\bWhenever\b", "When"),
    (r"  +", " "),
    (r" \.", "."),
]
# Texts allowed past their length limit, with the reason (a person decided they cannot get shorter).
LONG_OK = {
    # Texts over their limit that have no hand rewrite. Hand rewrites that stay over the limit carry their reason in
    # tools/card_wording_rewrites.json ("long"). Nothing passes LONG_CAP.
    "base:bonus_wonder_giants": "a mana gem, the keyword and stats for big units, and the discount on the next",
    "expansion1:power_the_door": "lists the seven sigils and what marks each",
    # Playstyle swaps (2026-12-18): the old kit stays whole and the new style is added, cut as far as it goes.
    "base:tamsin_2": "spell ping, Ticking Shard and Backlash, with the level-up",
    "base:tamsin_3": "spell mana, spell ping, Ticking Shard and Backlash",
    "base:vesna_2": "discard ping, Round Start loot and the growing Ash Ledger, with the level-up",
    "expansion1:dagny": "Outriders, the attack buff with its Ephemeral share and Gallops, with the level-up",
    "expansion1:dagny_2": "Outriders, the attack buff with its Ephemeral share, Gallops and Rally, with the level-up",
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
    if r and text in _olds(r):
        text = r["new"]
    text = _auto(text, e, names, kind)
    if r and text in _olds(r):
        text = _auto(r["new"], e, names, kind)
    return text


_SHARED = {}


def reword(entry, kind):
    """For the tools that write entries themselves (through everywhere_pass.convert and a few others): puts the words
    --fix would give in place, so their --check stays in step with the content. Star powers are left alone."""
    if kind == "powers" and entry.get("kind") == "star_power":
        return entry
    if not isinstance(entry.get("text"), str) or entry["text"] == "":
        return entry
    if "names" not in _SHARED:
        _SHARED["names"] = keyword_names()
        _SHARED["rewrites"] = _rewrites()
    entry["text"] = fixed_text(entry, _SHARED["names"], kind, _SHARED["rewrites"])
    return entry


def long_ok(id, rewrites=None):
    """May this text go past its limit (up to LONG_CAP)? Only LONG_OK entries and hand rewrites marked "long": a dense
    kit that was already cut as far as it goes without losing a part or the level-up (2026-12-10)."""
    r = (rewrites if rewrites is not None else _rewrites()).get(id) or {}
    return id in LONG_OK or bool(r.get("long"))


def _olds(r):
    """A rewrite's "old" is one text or a list of them (the batch script's words and those after earlier passes)."""
    return r["old"] if isinstance(r.get("old"), list) else [r.get("old")]


def action_keywords(e):
    """R6: a spell's keywords that name one of its own effect ops (the keyword is what the spell does)."""
    if e.get("type") != "spell":
        return set()
    ops = set()

    def walk(x):
        if isinstance(x, dict):
            if "op" in x:
                ops.add(str(x["op"]))
            for v in x.values():
                walk(v)
        elif isinstance(x, list):
            for v in x:
                walk(v)
    walk(e.get("effects", []))
    return {k for k in e.get("keywords", []) or [] if str(k).split(":")[-1] in ops}


def _auto(text, e, names, kind):
    """The automatic rules R1, R2, R4 and R5."""
    if kind == "cards":
        # relics, items and powers list the keywords they GIVE, so their text must keep naming them
        own = own_keyword_names({"keywords": [k for k in e.get("keywords", []) or [] if k not in action_keywords(e)]},
                                names)
        kept = [s for s in _sentences(text) if not repeats_keywords(s, own)]
        text = " ".join(kept)
    for pat, rep in TRIGGER_FIXES + SHORT_FORMS + PLAIN_FIXES:
        text = re.sub(pat, rep, text)
    # a header's next word starts with a capital ("When summoned: Deal 2")
    text = re.sub(r"(When summoned|When played|Round Start|Round End|Last Breath|Game Start|Nexus Strike|Attack|Block"
                  r"|When I die|Strike|When I level up): ([a-z])",
                  lambda m: m.group(1) + ": " + m.group(2).upper(), text)
    return text.strip()


def limit_of(e, kind=None):
    if kind is None:   # callers that hold only the entry (everywhere_pass): cards have a type and a cost
        kind = "cards" if "type" in e and "cost" in e else "other"
    if kind != "cards":
        return MAX_LEN_OTHER
    champ = e.get("champion") or e.get("supertype") == "champion"
    return MAX_LEN_CHAMPION if champ else MAX_LEN


def problems(star=False):
    names = keyword_names()
    rewrites = _rewrites()
    out = {"R1": [], "R2": [], "R3": [], "R4": []}
    for f, kind, e in entries(star):
        t = e["text"]
        own = own_keyword_names({"keywords": [k for k in e.get("keywords", []) or [] if k not in action_keywords(e)]},
                                names) if kind == "cards" else []
        r1 = any(repeats_keywords(s, own) for s in _sentences(t))
        r4 = any(re.search(p, t) for p, _ in PLAIN_FIXES)
        if r1:
            out["R1"].append(e["id"])
        if r4:
            out["R4"].append(e["id"])
        if any(re.search(p, t) for p, _ in TRIGGER_FIXES + SHORT_FORMS) or (not r1 and not r4 and fixed_text(e, names, kind) != t):
            out["R2"].append(e["id"])
        if len(t) > LONG_CAP or (len(t) > limit_of(e, kind) and not long_ok(e["id"], rewrites)):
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
