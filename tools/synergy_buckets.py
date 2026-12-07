"""Synergy buckets: which playstyle groups each champion belongs to, and which cards fit each group.

Thomas asked (2026-12-06, gameplay overhaul Phase 1c) for every champion to sit in a "bucket of synergies" so that
shop card offers and support champion offers favour cards and champions that fit the run's champion.

  content/base/synergies.json   the buckets: id, name, description and "rules" that decide which cards fit
                                (packs may add their own buckets in <pack>/synergies.json or synergies/*.json)
  champion "synergies"          1 to 3 bucket ids per champion, the main one first (written by this script)

src/content/synergies.gd reads both in the game (AdventureRun favours fitting cards and champions);
this file holds the same card matcher in Python for the checks (tests/test_synergies.py, validate_content.py).

Usage:
  python tools/synergy_buckets.py            write the table below into every bundled champion file
  python tools/synergy_buckets.py --check    report drift and problems only (exit 1 if any)
  python tools/synergy_buckets.py --report   how many offer-pool cards fit each bucket, champions per bucket

New champions: add them to TABLE (or write "synergies" in the batch script / studio) and re-run this script.
Re-run it after any batch script that rewrites champion files (beyond_batchN, expansion1_batchN, astralab_court ...).
The JSON is the source of truth afterwards.

A card fits a bucket when any of the bucket's rules matches. Inside one rule every field given must match:
  types [card types], subtypes [..], min_cost / max_cost, keywords [printed or granted by grant_keyword],
  triggers [ability triggers], ops [effect ops] with optional targets [the op's target must be one of these].
"""
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

MIN_POOL_CARDS = 12      # every base bucket must fit at least this many cards of the base adventures' card pool
MAX_BUCKETS = 3

# Short names; the script writes "base:syn_<name>".
TABLE = {
    # ---- base roster ----
    "base:champ_veyra": ["bulwark", "empower"],
    "base:champ_orla": ["equipment", "empower"],
    "base:champ_kael": ["removal", "assault"],
    "base:champ_ysolde": ["lockdown", "landmarks"],
    "base:champ_tamsin": ["spells", "assault"],
    "base:champ_corvin": ["death", "swarm"],
    "base:champ_nerra": ["evasion", "assault"],
    "base:champ_kaito": ["empower", "healing"],
    "base:champ_varek": ["assault", "removal"],
    "base:champ_gorm": ["swarm", "death"],
    "base:champ_sorvane": ["swarm", "death"],
    "base:champ_specimen_v": ["death", "empower"],
    "base:champ_grask": ["bulwark", "death"],
    "base:champ_velzhar": ["lockdown", "removal"],
    "base:champ_hessa": ["equipment", "bulwark"],
    "base:champ_mirela": ["engine", "spells"],
    "base:champ_lio": ["spells", "empower"],
    "base:champ_rhoswen": ["bulwark", "empower"],
    "base:champ_tova": ["empower", "assault"],
    "base:champ_skarn": ["discard", "engine"],
    "base:champ_oren": ["empower", "assault"],
    "base:champ_brisa": ["healing", "spells", "bulwark"],
    "base:champ_idris": ["discard", "engine"],
    "base:champ_sefa": ["death", "swarm"],
    "base:champ_hollis": ["landmarks", "empower"],
    "base:champ_vesna": ["discard", "removal"],
    "base:champ_caius": ["spells", "engine"],
    "base:champ_tibbet": ["swarm", "empower"],
    "base:champ_rosalind": ["swarm", "empower", "death"],
    "base:champ_hesper": ["spells", "removal"],
    "base:champ_garrow": ["bulwark", "empower"],
    "base:champ_ilse": ["engine", "spells"],
    "base:champ_kettu": ["giants", "bulwark"],
    "base:champ_aldous": ["engine", "healing"],
    "base:champ_mordaunt": ["evasion", "lockdown"],
    "base:champ_corra": ["engine", "bulwark"],
    "base:champ_liesl": ["engine", "spells"],
    "base:champ_maren": ["healing", "bulwark"],
    "base:champ_anselm": ["engine", "swarm"],
    "base:champ_oswin": ["discard", "empower"],
    # ---- Astralab packs (Thomas's own champions and their court) ----
    "astra_elight:champ_elight_aurelian": ["healing", "spells"],
    "astra_elight:champ_celestine": ["empower", "healing"],
    "astra_elight:champ_aldwin": ["bulwark", "empower"],
    "astra_elight:champ_mirabel": ["healing", "empower"],
    "astra_elight:champ_seraphine": ["healing", "removal"],
    "astra_elight:champ_halvard": ["assault", "bulwark"],
    "astra_rev:champ_rev_eternus": ["giants", "engine"],
    "astra_rev:champ_ilyth": ["giants", "empower"],
    "astra_rev:champ_azrakel": ["removal", "giants"],
    "astra_rev:champ_vaeth": ["bulwark", "giants"],
    "astra_rev:champ_thessilune": ["lockdown", "empower"],
    "astra_rev:champ_morvath": ["removal", "bulwark"],
    "astra_torment:champ_torment_king": ["removal", "lockdown"],
    "astra_torment:champ_sorrowyn": ["discard", "engine"],
    "astra_torment:champ_casimir": ["thievery", "removal"],
    "astra_torment:champ_ysgarde": ["bulwark", "removal"],
    "astra_torment:champ_grizelda": ["engine", "removal"],
    "astra_torment:champ_brask": ["removal", "spells"],
    # ---- Worlds Beyond ----
    "beyond:champ_ixa": ["landmarks", "empower"],
    "beyond:champ_quorra": ["thievery", "lockdown"],
    "beyond:champ_nnel": ["empower", "bulwark"],
    "beyond:champ_hayato": ["bulwark", "assault"],
    "beyond:champ_chiyo": ["swarm", "death"],
    "beyond:champ_kuroha": ["evasion", "removal"],
    "beyond:champ_hoshi": ["removal", "engine"],
    "beyond:champ_haru": ["swarm", "empower"],
    "beyond:champ_kaiden": ["spells", "death"],
    "beyond:champ_koharu": ["assault", "empower"],
    "beyond:champ_takumi": ["equipment", "giants"],
    "beyond:champ_tokiko": ["death", "engine"],
    "beyond:champ_ayame": ["lockdown", "removal"],
    "beyond:champ_kyo": ["lockdown", "engine"],
    "beyond:champ_reiko": ["swarm", "empower"],
    "beyond:champ_ezra": ["thievery", "lockdown"],
    "beyond:champ_grady": ["death", "removal"],
    "beyond:champ_jed": ["giants", "spells"],
    "beyond:champ_mae": ["removal", "assault"],
    "beyond:champ_wren": ["assault", "swarm"],
    "beyond:champ_odessa": ["removal", "lockdown"],
    "beyond:champ_hosea": ["giants", "empower"],
    "beyond:champ_linnet": ["lockdown", "swarm"],
    "beyond:champ_thale": ["engine", "removal"],
    "beyond:champ_edmund": ["empower", "assault"],
    "beyond:champ_aisling": ["death", "removal"],
    "beyond:champ_lucan": ["lockdown", "healing"],
    "beyond:champ_nell": ["death", "removal"],
    "beyond:champ_grimwald": ["bulwark", "empower"],
    "beyond:champ_mereku": ["death", "engine"],
    "beyond:champ_ashenti": ["evasion", "lockdown"],
    "beyond:champ_nebkhet": ["bulwark", "empower"],
    "beyond:champ_saphiri": ["spells", "removal"],
    "beyond:champ_hekau": ["engine", "lockdown"],
    "beyond:champ_ourin": ["empower", "removal"],
    "beyond:champ_abaket": ["assault", "swarm"],
    "beyond:champ_seskra": ["removal", "lockdown"],
    "beyond:champ_tomoe": ["removal", "empower"],
    "beyond:champ_rin": ["evasion", "empower"],
    "beyond:champ_silas": ["removal", "assault"],
    "beyond:champ_ada": ["removal", "assault"],
    "beyond:champ_hettie": ["spells", "engine"],
    "beyond:champ_morwen": ["thievery", "death"],
    "beyond:champ_ottilie": ["death", "swarm"],
    "beyond:champ_pike": ["death", "engine"],
    "beyond:champ_teremun": ["lockdown", "engine"],
    "beyond:champ_nefrekka": ["death", "bulwark"],
    "beyond:champ_takharu": ["swarm", "death"],
    "beyond:champ_velorrun": ["lockdown", "removal"],
    "beyond:champ_oxx": ["giants", "empower"],
    "beyond:champ_kessa": ["swarm", "empower"],
    "beyond:champ_ulshen": ["thievery", "engine"],
    "beyond:champ_vrell": ["swarm", "death"],
    "beyond:champ_aunee": ["empower", "evasion"],
    "beyond:champ_sumi": ["spells", "swarm"],
    "beyond:champ_daigo": ["empower", "assault"],
    "beyond:champ_hisoka": ["lockdown", "evasion"],
    "beyond:champ_tsubaki": ["removal", "lockdown"],
    "beyond:champ_hanae": ["bulwark", "empower"],
    "beyond:champ_kenzo": ["empower", "bulwark"],
    # ---- Expansion 1 ----
    "expansion1:champ_wynn": ["engine", "spells"],
    "expansion1:champ_twins": ["bulwark", "evasion"],
    "expansion1:champ_orrin": ["spells", "engine"],
    "expansion1:champ_severine": ["assault", "engine"],
    "expansion1:champ_nim": ["empower", "death"],
    "expansion1:champ_sola": ["equipment", "empower"],
    "expansion1:champ_dagny": ["assault", "swarm"],
    "expansion1:champ_quenna": ["removal", "lockdown"],
    "expansion1:champ_juniper": ["engine", "swarm"],
    "expansion1:champ_gilda": ["equipment", "empower"],
    "expansion1:champ_peregrine": ["equipment", "engine"],
    "expansion1:champ_agathe": ["thievery", "swarm"],
    "expansion1:champ_dorrit": ["removal", "empower"],
    "expansion1:champ_wenna": ["bulwark", "engine"],
    "expansion1:champ_corisande": ["engine", "removal"],
    "expansion1:champ_tessaly": ["spells", "engine"],
    "expansion1:champ_sabine": ["evasion", "swarm"],
    "expansion1:champ_kesh": ["assault", "engine"],
    "expansion1:champ_almer": ["swarm", "empower"],
    "expansion1:champ_tansy": ["thievery", "evasion"],
    "expansion1:champ_seren": ["assault", "removal"],
    "expansion1:champ_brannoc": ["empower", "giants"],
    "expansion1:champ_oriel": ["empower", "lockdown"],
    "expansion1:champ_dain": ["removal", "assault"],
    "expansion1:champ_vessa": ["swarm", "empower"],
    "expansion1:champ_hallam": ["swarm", "assault"],
    "expansion1:champ_ebba": ["swarm", "assault"],
}
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from worlds2 import build as _worlds2  # noqa: E402  second-wave Worlds Beyond sets keep their buckets in their designs
TABLE.update(_worlds2.table("synergies"))


# The 63 new champions (2026-12-07): their rows live with each kit in tools/champions63/.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import champions63  # noqa: E402

TABLE.update(champions63.synergy_rows())


# ---------- content loading ----------
def pack_dirs():
    return [os.path.join(ROOT, "content/base")] + sorted(glob.glob(os.path.join(ROOT, "content/packs/*")))


def kind_files(pack, kind):
    out = []
    main = os.path.join(pack, kind + ".json")
    if os.path.isfile(main):
        out.append(main)
    out += sorted(glob.glob(os.path.join(pack, kind, "*.json")))
    return out


def load_all(kind):
    out = {}
    for pack in pack_dirs():
        for path in kind_files(pack, kind):
            with open(path, encoding="utf-8") as f:
                for e in json.load(f).get(kind, []):
                    out[e["id"]] = e
    return out


# ---------- the card matcher (same rules as src/content/synergies.gd) ----------
RULE_KEYS = {"types", "subtypes", "min_cost", "max_cost", "keywords", "triggers", "ops", "targets"}


def features(card):
    kws = set(card.get("keywords", []))
    ops, triggers = [], set()

    def walk(x):
        if isinstance(x, dict):
            if isinstance(x.get("op"), str):
                tgt = x.get("target")
                ops.append((x["op"], tgt if isinstance(tgt, str) else ""))
                if x["op"] == "grant_keyword" and isinstance(x.get("keyword"), str):
                    kws.add(x["keyword"])
            if isinstance(x.get("trigger"), str):
                triggers.add(x["trigger"])
            for v in x.values():
                walk(v)
        elif isinstance(x, list):
            for v in x:
                walk(v)

    walk(card.get("abilities", []))
    walk(card.get("effects", []))
    return {"keywords": kws, "ops": ops, "triggers": triggers}


def rule_matches(rule, card, f):
    if "types" in rule and card.get("type") not in rule["types"]:
        return False
    if "subtypes" in rule and not set(card.get("subtypes", [])) & set(rule["subtypes"]):
        return False
    if "min_cost" in rule and int(card.get("cost", 0)) < rule["min_cost"]:
        return False
    if "max_cost" in rule and int(card.get("cost", 0)) > rule["max_cost"]:
        return False
    if "keywords" in rule and not f["keywords"] & set(rule["keywords"]):
        return False
    if "triggers" in rule and not f["triggers"] & set(rule["triggers"]):
        return False
    if "ops" in rule:
        targets = rule.get("targets")
        if not any(op in rule["ops"] and (targets is None or tgt in targets) for op, tgt in f["ops"]):
            return False
    return True


def card_buckets(card, synergies):
    f = features(card)
    return [sid for sid, s in synergies.items() if any(rule_matches(r, card, f) for r in s.get("rules", []))]


# ---------- checks ----------
def check_definitions(synergies, keywords):
    errs = []
    for sid, s in synergies.items():
        if not s.get("name") or not s.get("description"):
            errs.append(f"{sid}: needs a name and a description")
        rules = s.get("rules")
        if not isinstance(rules, list) or not rules:
            errs.append(f"{sid}: needs at least one rule")
            continue
        for r in rules:
            if not isinstance(r, dict) or not r or set(r) - RULE_KEYS or set(r) == {"targets"}:
                errs.append(f"{sid}: a rule uses only {sorted(RULE_KEYS)} (targets goes with ops)")
                continue
            if "targets" in r and "ops" not in r:
                errs.append(f"{sid}: targets goes with ops")
            errs += [f"{sid}: unknown keyword {k}" for k in r.get("keywords", []) if k not in keywords]
    return errs


def check_champions(champions, synergies):
    errs = []
    for cid, c in sorted(champions.items()):
        got = c.get("synergies")
        if not isinstance(got, list) or not got:
            errs.append(f"{cid}: needs synergies (1 to {MAX_BUCKETS} buckets, tools/synergy_buckets.py)")
            continue
        if len(got) > MAX_BUCKETS or len(set(got)) != len(got):
            errs.append(f"{cid}: synergies must be 1 to {MAX_BUCKETS} different buckets")
        errs += [f"{cid}: unknown synergy {s}" for s in got if s not in synergies]
    return errs


def pool_counts(cards, synergies, adventures):
    pool = set()
    for a in adventures.values():
        if a["id"].startswith("base:"):
            pool |= set(a.get("pools", {}).get("cards", []))
    counts = {sid: 0 for sid in synergies}
    for cid in pool:
        if cid in cards:
            for sid in card_buckets(cards[cid], synergies):
                counts[sid] += 1
    return counts, len(pool)


def check():
    """Every problem with the buckets and the champions' synergies (empty list = fine)."""
    synergies = load_all("synergies")
    errs = check_definitions(synergies, load_all("keywords"))
    errs += check_champions(load_all("champions"), synergies)
    counts, _ = pool_counts(load_all("cards"), synergies, load_all("adventures"))
    errs += [f"{sid}: only {n} offer-pool cards fit (at least {MIN_POOL_CARDS})" for sid, n in counts.items()
             if sid.startswith("base:") and n < MIN_POOL_CARDS]
    return errs


# ---------- writing ----------
def full_id(name):
    return name if ":" in name else "base:syn_" + name


def apply(write=True):
    changed = []
    for pack in pack_dirs():
        for path in kind_files(pack, "champions"):
            with open(path, encoding="utf-8") as f:
                raw = f.read()
            data = json.loads(raw)
            dirty = False
            for c in data.get("champions", []):
                if c["id"] not in TABLE:
                    continue
                want = [full_id(n) for n in TABLE[c["id"]]]
                if c.get("synergies") != want:
                    c["synergies"] = want
                    dirty = True
            if dirty:
                changed.append(os.path.relpath(path, ROOT))
                if write:
                    with open(path, "w", encoding="utf-8") as f:
                        f.write(json.dumps(data, indent=2, ensure_ascii=False) + ("\n" if raw.endswith("\n") else ""))
    return changed


def report():
    synergies = load_all("synergies")
    champions = load_all("champions")
    counts, size = pool_counts(load_all("cards"), synergies, load_all("adventures"))
    print(f"Base offer pool: {size} cards")
    for sid, s in synergies.items():
        main = [c["name"].split(",")[0] for c in champions.values() if (c.get("synergies") or [""])[0] == sid]
        also = [c for c in champions.values() if sid in (c.get("synergies") or [])[1:]]
        print(f"{s['name']:<26} {counts[sid]:>4} cards  {len(main):>3} main + {len(also):>3} also  {', '.join(sorted(main))}")


if __name__ == "__main__":
    if "--report" in sys.argv:
        report()
        sys.exit(0)
    check_only = "--check" in sys.argv
    drift = apply(write=not check_only)
    if drift:
        print(("Out of date: " if check_only else "Updated: ") + ", ".join(drift))
    problems = check()
    print("\n".join(problems) or "Synergy buckets OK")
    sys.exit(1 if problems or (check_only and drift) else 0)
