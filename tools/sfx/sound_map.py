"""Writes assets/sfx/sound_map.json: the data that gives every keyword, region/set and champion a sound of its own.

All of these sounds are made in code by src/ui/sound_synth.gd from small recipes, so they cost nothing to download
and need no licence. Usage:
    python tools/sfx/sound_map.py          # rewrite the map from the bundled content
    python tools/sfx/sound_map.py --check  # fail if the map is out of date (CI: tests/test_sound_map.py)

What it writes:
  keywords   every keyword of every bundled pack: its own recipe (voice + root + note pattern, never shared),
             or {"clip": name} for the engine keywords that already have a hand-made sound in sound.gd.
  themes     every region and Worlds Beyond set (lower-case name): the instrument, scale and root of its stings and
             the short accent heard when one of its cards is played.
  champions  every champion's base card: its theme and a four-note motif (unique). The game builds the play sting
             and the level-up sting from them (SoundMap.champion_sting / level_sting).
  forms      levelled champion forms -> their base card, so every form plays its champion's sting.
  arrive     run status, or "<status>:<stop type>" -> the sound heard on arrival (shop bell, chest, book...).
  screens    menu screen -> the sound heard when it opens (else the soft "screen" swell).

New keywords, regions and champions also get a sound in game without this file (SoundMap derives one from the id),
but re-run the script after content batches so every sound is unique and checked. A new region or set needs a
THEMES row (else it borrows one by hash).
"""
import json, pathlib, sys, zlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sfx/sound_map.json"

# Scales as semitone steps from the root.
SCALES = {
    "minor": [0, 2, 3, 5, 7, 8, 10], "major": [0, 2, 4, 5, 7, 9, 11], "harmonic": [0, 2, 3, 5, 7, 8, 11],
    "dorian": [0, 2, 3, 5, 7, 9, 10], "mixolydian": [0, 2, 4, 5, 7, 9, 10], "lydian": [0, 2, 4, 6, 7, 9, 11],
    "phrygian": [0, 1, 3, 5, 7, 8, 10], "phrygian_dom": [0, 1, 4, 5, 7, 8, 10], "pent_major": [0, 2, 4, 7, 9],
    "pent_minor": [0, 3, 5, 7, 10], "in": [0, 1, 5, 7, 8], "whole": [0, 2, 4, 6, 8, 10], "diminished": [0, 2, 3, 5, 6, 8, 9, 11],
    "blues": [0, 3, 5, 6, 7, 10],
}

# region or set: (sting voice, scale, root MIDI note, accent recipe heard on that region's card plays)
THEMES = {
    # the nine base regions
    "Crimson Reach": ("dark", "harmonic", 50, {"v": "drain", "root": 62, "notes": [0], "len": 0.35}),
    "Iron Dominion": ("brass", "minor", 48, {"v": "drum", "root": 43, "notes": [0, 0], "gap": 0.11, "len": 0.3}),
    "Frostmere": ("glass", "pent_minor", 69, {"v": "ice", "root": 79, "notes": [0], "len": 0.4}),
    "Gearhaven": ("pluck", "mixolydian", 60, {"v": "wood", "root": 84, "notes": [0, 7, 0], "gap": 0.07, "len": 0.12}),
    "Cinderholt": ("brass", "phrygian", 52, {"v": "crackle", "root": 52, "notes": [0], "len": 0.45}),
    "Hollowfen": ("dark", "minor", 47, {"v": "bubble", "root": 55, "notes": [0], "len": 0.3}),
    "Saltspire": ("chime", "dorian", 62, {"v": "drip", "root": 74, "notes": [0, 5], "gap": 0.09, "len": 0.2}),
    "Starweald": ("glass", "lydian", 72, {"v": "chime", "root": 84, "notes": [0, 7, 12], "gap": 0.05, "len": 0.4}),
    "Thornwild": ("reed", "dorian", 57, {"v": "pluck", "root": 57, "notes": [0, 7], "gap": 0.08, "len": 0.3}),
    # Expansion 1 homelands that are also regions
    "Cinderforge": ("metal", "phrygian", 50, {"v": "crackle", "root": 45, "notes": [0], "len": 0.4}),
    "Gallowmere": ("dark", "phrygian", 45, {"v": "metal", "root": 40, "notes": [0], "len": 0.3}),
    "Greywall": ("brass", "dorian", 46, {"v": "drum", "root": 38, "notes": [0], "len": 0.35}),
    "Mirelight Fens": ("reed", "harmonic", 55, {"v": "bubble", "root": 62, "notes": [0, 3], "gap": 0.08, "len": 0.2}),
    "Oakhallow": ("pluck", "major", 55, {"v": "wood", "root": 67, "notes": [0, 5], "gap": 0.09, "len": 0.15}),
    "Thornhollow": ("reed", "minor", 59, {"v": "pluck", "root": 59, "notes": [0, 3], "gap": 0.09, "len": 0.3}),
    "Varrow Marches": ("brass", "mixolydian", 50, {"v": "whoosh", "root": 60, "notes": [0], "len": 0.3}),
    "Veilspire": ("choir", "lydian", 60, {"v": "glass", "root": 79, "notes": [0, 6], "gap": 0.07, "len": 0.35}),
    # Worlds Beyond sets
    "The Starfall": ("synth", "whole", 57, {"v": "zap", "root": 69, "notes": [0], "len": 0.3}),
    "The Moonward Isles": ("pluck", "in", 62, {"v": "wood", "root": 50, "notes": [0, 0], "gap": 0.13, "len": 0.2}),
    "Hikari Academy": ("chime", "pent_major", 72, {"v": "glass", "root": 88, "notes": [0, 4, 7], "gap": 0.04, "len": 0.3}),
    "The Ashfall Frontier": ("pluck", "blues", 52, {"v": "coin", "root": 64, "notes": [0], "len": 0.3}),
    "The Gaslit Veil": ("choir", "diminished", 53, {"v": "dark", "root": 41, "notes": [0], "len": 0.5}),
    "The Gilded Necropolis": ("reed", "phrygian_dom", 57, {"v": "metal", "root": 81, "notes": [0, 1], "gap": 0.06, "len": 0.25}),
    # Worlds Beyond sets being built now (the sounds are ready when their champions land)
    "The Drake Clans": ("brass", "minor", 43, {"v": "growl", "root": 40, "notes": [0], "len": 0.45}),
    "The Hollow Carnival": ("reed", "harmonic", 64, {"v": "bubble", "root": 72, "notes": [0, 4], "gap": 0.07, "len": 0.2}),
    "Neon Verge": ("synth", "minor", 52, {"v": "zap", "root": 76, "notes": [0, 7], "gap": 0.05, "len": 0.2}),
    "The Titanfall Steppe": ("drum", "pent_minor", 40, {"v": "thunder", "root": 36, "notes": [0], "len": 0.6}),
    "The Worldspine": ("drum", "pent_minor", 38, {"v": "thunder", "root": 34, "notes": [0], "len": 0.6}),
    "The Hellbreak": ("metal", "harmonic", 45, {"v": "crackle", "root": 41, "notes": [0, 6], "gap": 0.06, "len": 0.35}),
    "The Forgotten One": ("pluck", "major", 60, {"v": "wood", "root": 67, "notes": [0, 4], "gap": 0.09, "len": 0.25}),
    "The Void War": ("synth", "minor", 47, {"v": "metal", "root": 43, "notes": [0, 7], "gap": 0.06, "len": 0.35}),
    # Thomas's Astralab packs
    "Reign of Torment": ("dark", "harmonic", 44, {"v": "dark", "root": 38, "notes": [0, 1], "gap": 0.1, "len": 0.4}),
    "Order of the Eternal Light": ("choir", "major", 60, {"v": "chime", "root": 79, "notes": [0, 4, 7], "gap": 0.06, "len": 0.4}),
    "The Final Revelation": ("glass", "lydian", 64, {"v": "bell", "root": 76, "notes": [0, 6], "gap": 0.08, "len": 0.5}),
}

# Engine keywords whose moment already has a hand-made sound in sound.gd (Sound.KW_NAMES).
CLIPS = {"barrier": "kw_glass", "spellshield": "kw_rune", "tough": "kw_clang", "overwhelm": "kw_boom",
         "lifesteal": "kw_drain", "quick_attack": "kw_whoosh", "fury": "kw_roar", "regeneration": "kw_heal",
         "last_breath": "kw_soul"}

# Keyword families: (voice, lowest root, highest root, words matched in the id and name first, then the text).
FAMILIES = [
    ("ice", "ice", 64, 84, ["frost", "ice", "cold", "chill", "freez", "snow", "glacier", "winter"]),
    ("fire", "crackle", 45, 69, ["fire", "burn", "ember", "flame", "kindle", "solar", "sun", "foxfire", "heat", "fuse", "blaze", "pyre", "ash", "cinder"]),
    ("poison", "bubble", 52, 76, ["poison", "venom", "infest", "toxic", "decay", "wither", "rot", "carrion", "plague", "brew", "tonic", "mutagen", "gestate"]),
    ("death", "dark", 40, 58, ["death", "soul", "grave", "ghost", "spirit", "seance", "haunt", "wail", "curse", "gloom", "doom", "despair", "shroud", "embalm", "tomb", "torment", "spite", "dread", "fearsome", "corrupt", "canopic", "rebirth", "deathless", "ephemeral", "thrall", "puppet", "strings"]),
    ("holy", "choir", 55, 72, ["holy", "light", "hallow", "bless", "sanctify", "radiance", "anoint", "vow", "devotion", "ascend", "judgement", "judgment", "conviction", "oath", "martyr", "awakening", "meditation", "sacrifice", "serenity", "vigil", "fated", "legacy", "legend"]),
    ("guard", "metal", 48, 72, ["shield", "barrier", "tough", "armor", "armour", "aegis", "guard", "monument", "fortif", "formidable", "bulwark", "siege", "titanic", "immobile", "petrify", "stone", "lockup", "mantle", "reflect", "mask", "masquerade"]),
    ("speed", "whoosh", 60, 90, ["speed", "quick", "gust", "wind", "swift", "elusive", "scout", "quickdraw", "momentum", "tempo", "afterimage", "fleeting", "lurk", "pounce"]),
    ("beast", "growl", 40, 60, ["beast", "fury", "feral", "roar", "stampede", "brood", "hunger", "drake", "wolf", "scavenger", "brash", "grudge", "rivalry"]),
    ("arcane", "glass", 70, 90, ["spell", "arcane", "rune", "magic", "psi", "riddle", "study", "echo", "inked", "spellbound", "omen", "predict", "attune", "augment", "brimming", "clue", "rewind", "upturned"]),
    ("tech", "synth", 52, 76, ["tech", "drone", "hive", "signal", "pilot", "mech", "rails", "circuit", "neon", "cyber", "clone", "abduct", "crush", "salvage"]),
    ("gold", "coin", 64, 84, ["gold", "coin", "bounty", "prospect", "plunder", "pickpocket", "tithe", "toll", "gift", "treasure", "hoard"]),
    ("drum", "drum", 40, 60, ["drum", "rally", "muster", "warcry", "herald", "inspire", "council", "cadence", "clamour", "hushed", "promote", "duel", "challenger"]),
    ("nature", "pluck", 52, 76, ["nature", "bloom", "blossom", "regrow", "thorn", "prune", "seed", "grow", "evolve", "support", "spirit_of", "fickle"]),
    ("water", "drip", 60, 84, ["water", "tide", "deep", "undertow", "drown", "sea", "wave"]),
    ("time", "wood", 64, 88, ["time", "sandglass", "countdown", "clock", "hour", "rounds"]),
    ("blade", "blade", 64, 88, ["strike", "blade", "iai", "sunder", "edge", "cut", "double", "vulnerable", "cant_block"]),
    ("power", "thunder", 36, 52, ["impact", "titan", "smash", "quake", "overwhelm"]),
    ("blood", "drain", 55, 72, ["blood", "lifesteal", "drain", "crimson", "leech"]),
]
DEFAULT_VOICES = ["bell", "chime", "glass", "pluck"]
# Short note patterns (semitones) a keyword sound can take; families rotate through them.
MOTIFS = [[0], [0, 7], [0, 12], [0, 5], [0, 3, 7], [0, 4, 7], [7, 0], [12, 0], [0, 7, 12], [0, 0], [0, 2], [0, 5, 10],
          [12, 7, 0], [0, 6], [0, 3], [0, 4], [5, 0], [0, 10], [0, 3, 10], [0, 7, 7]]

# Where an adventure stop's arrival sounds come from (status or stop type -> sound name in sound.gd / sfx.json).
ARRIVE = {"shop": "shop_bell", "trader": "door", "healer": "heal_arrive", "event": "book", "removal": "page",
          "chapter": "fanfare", "draft": "flip", "defeated": "defeat_drum", "combat:boss": "gong",
          "reward:treasure": "chest", "reward:relic": "gem", "reward:gold": "coins", "reward:power": "rise",
          "reward:card": "flip", "reward:item": "equip", "reward:champion": "fanfare", "reward:upgrade": "equip"}
SCREENS = {"constellation": "star", "quests": "page", "codex": "book", "cache": "chest", "credits": "page",
           "champions": "open", "adventures": "page", "choose_adventure": "page", "cards": "flip",
           "cosmetics": "open", "tutorials": "book", "high_scores": "fanfare_soft"}


def crc(s):
    return zlib.crc32(s.encode("utf-8"))


def load_content(kind):
    out = []
    for f in sorted((ROOT / "content").rglob("*.json")):
        rel = f.relative_to(ROOT / "content").parts
        if rel[0] not in ("base", "packs"):
            continue
        # content/<pack>/<kind>.json or content/<pack>/<kind>/*.json (packs one level deeper)
        inner = rel[1:] if rel[0] == "base" else rel[2:]
        if not (inner == (kind + ".json",) or (len(inner) == 2 and inner[0] == kind)):
            continue
        data = json.loads(f.read_text(encoding="utf-8"))
        rows = data.get(kind, []) if isinstance(data, dict) else []
        out.extend(r for r in rows if isinstance(r, dict) and r.get("id"))
    return out


def family_of(kw):
    bare = kw["id"].split(":")[-1]
    head = (bare + " " + kw.get("name", "")).lower()
    for fam in FAMILIES:
        if any(w in head for w in fam[4]):
            return fam
    text = kw.get("text", "").lower()
    for fam in FAMILIES:
        if any(w in text for w in fam[4]):
            return fam
    return None


def keyword_sounds(keywords):
    out, used = {}, set()
    for kw in sorted(keywords, key=lambda k: k["id"]):
        kid = kw["id"]
        if kid in CLIPS:
            out[kid] = {"clip": CLIPS[kid]}
            continue
        fam = family_of(kw)
        if fam is None:
            voice, lo, hi = DEFAULT_VOICES[crc(kid) % len(DEFAULT_VOICES)], 64, 84
        else:
            voice, lo, hi = fam[1], fam[2], fam[3]
        h = crc(kid)
        for step in range(400):
            motif = MOTIFS[(h + step) % len(MOTIFS)]
            root = lo + ((h // 7 + step * 5) % (hi - lo + 1))
            key = (voice, root, tuple(motif))
            if key not in used:
                break
        used.add(key)
        gap = 0.06 if voice in ("glass", "coin", "wood", "drip", "blade") else 0.09
        length = {"whoosh": 0.3, "thunder": 0.7, "growl": 0.55, "choir": 0.7, "dark": 0.6, "drain": 0.45, "wood": 0.15,
                  "drip": 0.25, "coin": 0.35, "drum": 0.35, "crackle": 0.5}.get(voice, 0.45)
        out[kid] = {"v": voice, "root": root, "notes": motif, "gap": gap, "len": length, "gain": 0.4}
    return out


def champion_sounds(champions, cards):
    by_id = {c["id"]: c for c in cards}
    out, forms, used = {}, {}, set()
    for ch in sorted(champions, key=lambda c: c["id"]):
        card = ch.get("card")
        if not card or card not in by_id:
            continue
        region = ch.get("region") or by_id[card].get("region") or ""
        theme = region if region in THEMES else ""
        scale = SCALES[THEMES[theme][1]] if theme else SCALES["minor"]
        h = crc(card)
        for step in range(500):
            x = h + step * 7919
            # four scale steps, the last a resolution up an octave or back to the root
            idx = [(x >> s) % len(scale) for s in (0, 4, 8)]
            notes = [scale[idx[0]], scale[idx[1]] + (12 if idx[1] < idx[0] else 0), scale[idx[2]] + 12]
            notes = [0] + notes if (x >> 12) % 2 == 0 else notes + [notes[-1] + (5 if (x >> 13) % 2 else 7)]
            key = (theme, tuple(notes))
            if key not in used:
                break
        used.add(key)
        out[card] = {"theme": theme.lower(), "notes": notes}
        # every levelled form plays its champion's sting
        seen, todo = set(), [card]
        while todo:
            cid = todo.pop()
            if cid in seen or cid not in by_id:
                continue
            seen.add(cid)
            c = by_id[cid]
            nxt = []
            if isinstance(c.get("level_up"), dict) and c["level_up"].get("into"):
                nxt.append(c["level_up"]["into"])
            for p in c.get("level_paths", []) or []:
                if isinstance(p, dict) and p.get("into"):
                    nxt.append(p["into"])
            for n in nxt:
                if n != card and n in by_id:
                    forms[n] = card
                    todo.append(n)
            # final forms (tools/level3_forms.py) are named <form>_3 / _l3
            for suffix in ("_3", "_l3"):
                for base in (cid, cid.rsplit("_", 1)[0]):
                    f = base + suffix
                    if f in by_id and f != card and f not in forms:
                        forms[f] = card
                        todo.append(f)
    return out, forms


def themes():
    out = {}
    for name, (voice, scale, root, accent) in THEMES.items():
        out[name.lower()] = {"name": name, "voice": voice, "scale": SCALES[scale], "root": root, "accent": dict(accent, gain=0.28)}
    return out


def build():
    keywords = load_content("keywords")
    champions = load_content("champions")
    cards = load_content("cards")
    champs, forms = champion_sounds(champions, cards)
    return {
        "version": 1,
        "note": "Made by tools/sfx/sound_map.py. Recipes are played by src/ui/sound_synth.gd (all made in code).",
        "themes": themes(),
        "keywords": keyword_sounds(keywords),
        "champions": champs,
        "forms": dict(sorted(forms.items())),
        "arrive": ARRIVE,
        "screens": SCREENS,
    }


def check(doc):
    problems = []
    seen = {}
    for kid, r in doc["keywords"].items():
        key = json.dumps(r, sort_keys=True)
        if key in seen:
            problems.append(f"keywords {kid} and {seen[key]} sound the same")
        seen[key] = kid
    seen = {}
    for cid, r in doc["champions"].items():
        key = json.dumps(r, sort_keys=True)
        if key in seen:
            problems.append(f"champions {cid} and {seen[key]} share a sting")
        seen[key] = cid
        if r["theme"] == "":
            problems.append(f"champion {cid} has no region theme (add its region to THEMES)")
    return problems


def main():
    doc = build()
    text = json.dumps(doc, indent=1, sort_keys=False) + "\n"
    problems = check(doc)
    if "--check" in sys.argv:
        if not OUT.is_file() or OUT.read_text(encoding="utf-8") != text:
            problems.append("assets/sfx/sound_map.json is out of date: run python tools/sfx/sound_map.py")
        for p in problems:
            print(p)
        sys.exit(1 if problems else 0)
    OUT.write_text(text, encoding="utf-8")
    for p in problems:
        print("WARNING", p)
    print(f"{len(doc['keywords'])} keywords, {len(doc['themes'])} themes, {len(doc['champions'])} champions, {len(doc['forms'])} forms")


if __name__ == "__main__":
    main()
