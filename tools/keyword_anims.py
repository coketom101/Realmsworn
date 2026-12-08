"""Writes assets/keyword_anims.json: an animation of its own for every keyword, and for every kind of card effect.

Every keyword of every bundled pack gets a recipe that src/ui/keyword_sigils.gd draws in code (no files to download):
    motion  how its pieces move around the card (burst, spiral, rain, orbit, pillar...)
    shape   what the pieces are (flames, shards, leaves, coins, chain links, notes...)
    col     its main colour, col2 the glow behind it; n pieces; dir which way they turn
The look comes from what the keyword is about: words in its name and text pick the shape and colour (Ember burns,
Venom drips, Gust swirls, Bounty rains coins), and what its ability does picks the motion (a Round Start ability
circles the card like a halo, a death ability rises from it, a harmful keyword rains down on it). The base keywords
have hand-picked rows. No two keywords share the same motion, shape and colour family: when two would, the later one
(in id order) moves to its next motion. Card effects (a card's own When summoned / When I attack ... abilities) get
one recipe per kind of effect ("effects": damage, heal, buff, draw, summon...), all different too.

Usage:
    python tools/keyword_anims.py          # rewrite the file from the bundled content
    python tools/keyword_anims.py --check  # fail if it is out of date or two recipes clash (tests/test_keyword_anims.py)
New keywords still animate without a re-run (KeywordSigils derives a recipe from the id), but re-run it after content
batches so every keyword's animation is checked as unique.
"""
import colorsys, json, pathlib, re, sys, zlib

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/keyword_anims.json"

MOTIONS = ["burst", "implode", "rise", "rain", "orbit", "spiral", "fountain", "ring", "sweep", "pillar", "cross",
           "wave", "pulse", "swarm", "drip", "halo", "zigzag", "bloom"]
SHAPES = ["spark", "star", "diamond", "shard", "flame", "drop", "leaf", "petal", "crescent", "bolt", "swirl", "coin",
          "gear", "card", "heart", "chain", "eye", "note", "feather", "blade", "claw", "shield", "crown", "rune",
          "bubble", "hourglass", "wisp", "ray", "fang", "cube"]

C = {  # named colours
    "fire": (1.0, 0.5, 0.18), "ember": (1.0, 0.36, 0.12), "gold": (1.0, 0.84, 0.35), "sun": (1.0, 0.93, 0.55),
    "ice": (0.62, 0.88, 1.0), "frost": (0.8, 0.95, 1.0), "poison": (0.55, 0.95, 0.3), "venom": (0.7, 1.0, 0.2),
    "blood": (0.95, 0.15, 0.25), "storm": (0.45, 0.85, 1.0), "wind": (0.7, 1.0, 0.85), "moon": (0.78, 0.8, 1.0),
    "star": (0.95, 0.9, 1.0), "holy": (1.0, 0.97, 0.75), "shadow": (0.6, 0.35, 0.95), "curse": (0.8, 0.3, 0.85),
    "bone": (0.92, 0.88, 0.74), "coin": (1.0, 0.78, 0.25), "steel": (0.82, 0.86, 0.95), "copper": (0.9, 0.6, 0.35),
    "paper": (0.95, 0.92, 0.82), "love": (1.0, 0.45, 0.65), "leaf": (0.45, 0.95, 0.45), "petal": (1.0, 0.65, 0.85),
    "water": (0.3, 0.65, 1.0), "chain": (0.72, 0.74, 0.82), "eye": (0.55, 1.0, 0.95), "time": (0.95, 0.8, 0.55),
    "music": (0.85, 0.7, 1.0), "beast": (0.9, 0.62, 0.35), "stone": (0.78, 0.74, 0.66), "neon": (1.0, 0.3, 0.85),
    "toxic": (0.75, 0.9, 0.2), "void": (0.45, 0.3, 0.85), "rose": (1.0, 0.35, 0.45), "jade": (0.35, 0.9, 0.7),
    "sand": (0.95, 0.82, 0.55), "spirit": (0.7, 0.95, 1.0), "magma": (1.0, 0.3, 0.1), "teal": (0.3, 0.85, 0.85),
}

# words in a keyword's name or text -> (shape, colour); the first theme that matches the name wins, then the text
THEMES = [
    (r"fire|flame|burn|ember|blaze|kindle|kiln|smelt|hotblood|hellforged|foxfire|redline|bloodrush|scorch|ignite|infern", "flame", "fire"),
    (r"solar|sun|radian|dawn|daybreak|lightwatch", "ray", "sun"),
    (r"frost|ice|rime|thaw|freez|chill|glacier|quench|snow", "shard", "ice"),
    (r"venom|poison|toxin|virus|contagion|infest|plague|spore|mutagen", "drop", "venom"),
    (r"wither|decay|rot|carrion|blight", "wisp", "toxic"),
    (r"blood|lifesteal|drain|tithe|debt|offering|sacrific|vampir|hunger", "drop", "blood"),
    (r"storm|thunder|lightning|shock|overclock|uplink|hack|backdoor|install|patch|payload|sync|launch|signal|circuit|voltage", "bolt", "storm"),
    (r"wind|gust|breath|wing|leap|getaway|soar|gale", "swirl", "wind"),
    (r"moon|night|lullaby|asleep|slumber|dormant|dream", "crescent", "moon"),
    (r"star|constell|godspark|glint|spotlight|hype|augury|foretold|tarot|omen|fate|prophe", "star", "star"),
    (r"holy|hymn|anoint|sanctif|bless|hallow|vow|valor|devotion|aegis|radiance|judge|conviction|prayer|rite|bell", "ray", "holy"),
    (r"shadow|dread|terror|despair|gloom|shroud|hex|curse|doom|spite|torment|wail|seance|bewitch|haunt|ghost|fear", "wisp", "shadow"),
    (r"bone|grave|embalm|canopic|rebirth|recur|tomb|mummy|monument|undead|necro", "fang", "bone"),
    (r"coin|gold|bounty|prospect|levy|loot|nugget|plunder|treasure|pickpocket|wealth", "coin", "coin"),
    (r"gear|clock|mecha|pilot|assemble|drill|prototype|engine|machine|robot|tinker|smith|forge|armed|charge", "gear", "copper"),
    (r"card|clue|riddle|redact|study|council|ink|saga|letter|book|scroll|lore", "card", "paper"),
    (r"heart|bond|companion|allegian|clan|gift|friend|love|mount|tamer", "heart", "love"),
    (r"leaf|bloom|blossom|petal|thorn|prune|growth|flourish|serenity|meditat|garden|seed|vine|root|grove", "leaf", "leaf"),
    (r"water|tide|deep|undertow|flotsam|swell|swallow|engulf|wave|sea|drown|brine", "drop", "water"),
    (r"chain|lockup|shackle|cage|pinn|seal|detention|capture|abduct|string|puppet|bind|prison", "chain", "chain"),
    (r"eye|psi|vigil|sentry|scout|watch|see|vision|sight|hunt|quarry", "eye", "eye"),
    (r"time|sandglass|tempo|rewind|hour|fuse|countdown|delay|clockwork", "hourglass", "time"),
    (r"music|drum|song|chime|resonan|hymn|ring|choir|echo|melody|lull", "note", "music"),
    (r"balloon|pop|bubble|float|sporeburst", "bubble", "petal"),
    (r"feather|owl|bird|wingborne|plume", "feather", "spirit"),
    (r"blade|knive|iai|duel|execut|sharpshot|quickdraw|round|homing|pounce|ambush|flank|sword|strike|edge|cut", "blade", "steel"),
    (r"beast|feral|stampede|trample|roar|wolf|boar|elk|scaled|molt|egg|wyrm|drake|dragon|claw|fang|pounce|predator|titan", "claw", "beast"),
    (r"shield|bulwark|endure|preserv|fireproof|guard|ward|protect|armor|armour|tough", "shield", "steel"),
    (r"crown|promote|ascend|strongman|mighty|legacy|exhibit|king|queen|royal|champion", "crown", "gold"),
    (r"clone|hive|brood|gestate|splinter|swarm|copy|mirror|reflect|mask|distort|double", "cube", "neon"),
    (r"spirit|soul|wisp|elk spirit|spirit-walker|awaken", "wisp", "spirit"),
    (r"stone|petrif|statue|rock|crush|footfall|earth", "cube", "stone"),
    (r"rune|sigil|glyph|magic|spell|arcan|infus|unmake|equival|invert|upturn", "rune", "void"),
    (r"sand|desert|dust", "spark", "sand"),
]

# what a keyword's ability does -> the motion it starts from
TRIGGER_MOTION = {
    "round_start": "halo", "round_end": "orbit", "on_summon": "ring", "on_attack": "sweep", "on_strike": "cross",
    "on_nexus_strike": "zigzag", "on_struck": "burst", "on_block": "pulse", "on_death": "rise", "ally_dies": "fountain",
    "enemy_dies": "implode", "spell_cast": "spiral", "ally_attacks": "wave", "ally_summoned": "bloom",
    "champion_levels_up": "pillar", "on_kill": "burst", "on_draw": "fountain",
}
OP_MOTION = {"damage": "burst", "heal": "rise", "buff": "pillar", "draw": "fountain", "summon": "bloom",
             "create": "fountain", "add_stacks": "orbit", "spend_stacks": "implode", "recall": "implode", "kill": "cross",
             "steal_card": "implode", "drain": "implode"}

# hand-picked looks for the base keywords: (motion, shape, colour)
BASE = {
    "challenger": ("pulse", "eye", "rose"), "vulnerable": ("drip", "shard", "rose"), "overwhelm": ("zigzag", "claw", "fire"),
    "quick_attack": ("sweep", "spark", "storm"), "double_attack": ("cross", "blade", "gold"), "tough": ("pulse", "shield", "stone"),
    "barrier": ("ring", "shield", "sun"), "spellshield": ("halo", "rune", "shadow"), "regeneration": ("rise", "leaf", "leaf"),
    "lifesteal": ("implode", "drop", "blood"), "elusive": ("swarm", "wisp", "moon"), "fearsome": ("burst", "wisp", "shadow"),
    "ephemeral": ("rise", "wisp", "spirit"), "last_breath": ("fountain", "wisp", "spirit"), "fury": ("burst", "claw", "ember"),
    "scout": ("sweep", "eye", "wind"), "immobile": ("ring", "chain", "chain"), "cant_block": ("cross", "chain", "rose"),
    "deep": ("drip", "drop", "water"), "attune": ("spiral", "rune", "storm"), "hallowed": ("pillar", "ray", "holy"),
    "impact": ("burst", "cube", "fire"), "fated": ("orbit", "star", "star"), "corrupted": ("drip", "wisp", "curse"),
    "formidable": ("pulse", "shield", "gold"), "titanic": ("pillar", "cube", "stone"), "brash": ("burst", "fang", "beast"),
    "deathless": ("pillar", "fang", "bone"), "spirit": ("swarm", "feather", "spirit"), "gloom": ("rain", "wisp", "void"),
    "augment": ("orbit", "gear", "copper"), "evolve": ("bloom", "diamond", "jade"), "lurk": ("drip", "eye", "teal"),
    "support": ("wave", "heart", "gold"), "oathbound": ("wave", "crown", "holy"), "rivalry": ("cross", "eye", "fire"),
    "legacy": ("halo", "crown", "gold"), "sunder": ("zigzag", "shard", "magma"), "bloom": ("bloom", "petal", "petal"),
    "wither": ("drip", "leaf", "toxic"), "ember": ("rise", "flame", "ember"), "brood": ("fountain", "cube", "toxic"),
    "pickpocket": ("implode", "coin", "coin"), "muster": ("ring", "crown", "steel"), "herald": ("pillar", "card", "holy"),
    "echo_of_legend": ("pillar", "star", "gold"), "mantle": ("implode", "feather", "spirit"), "warcry": ("wave", "note", "fire"),
    "afterimage": ("swarm", "cube", "moon"), "brimming": ("fountain", "card", "storm"), "undertow": ("wave", "drop", "water"),
    "grudge": ("implode", "fang", "rose"), "momentum": ("sweep", "diamond", "fire"), "thorns": ("burst", "leaf", "jade"),
    "martyr": ("rise", "heart", "holy"), "scavenger": ("implode", "fang", "beast"), "omen": ("fountain", "eye", "void"),
    "spellbound": ("spiral", "rune", "music"), "ascendant": ("pillar", "crown", "star"), "inspire": ("ring", "note", "gold"),
    "fickle": ("swarm", "heart", "neon"), "reflect": ("ring", "diamond", "ice"), "hushed": ("halo", "note", "moon"),
    "clamour": ("burst", "note", "fire"), "masquerade": ("bloom", "cube", "petal"), "mask": ("pulse", "cube", "neon"),
    "fleeting": ("rise", "card", "wind"), "siege": ("zigzag", "cube", "copper"), "rampage": ("burst", "claw", "magma"),
    "everywhere": ("spiral", "star", "gold"), "frostbite": ("rain", "shard", "frost"), "stun": ("orbit", "star", "sun"),
    "silence": ("implode", "note", "void"),
}

# a card's own ability, by what it does first: (motion, shape, colour)
EFFECTS = {
    "damage": ("burst", "spark", "fire"), "drain": ("implode", "drop", "blood"), "heal": ("rise", "heart", "leaf"),
    "buff": ("pillar", "diamond", "gold"), "grant_keyword": ("spiral", "rune", "gold"), "draw": ("fountain", "card", "storm"),
    "create": ("bloom", "card", "paper"), "summon": ("ring", "cube", "moon"), "kill": ("cross", "fang", "rose"),
    "recall": ("implode", "swirl", "wind"), "frostbite": ("rain", "shard", "ice"), "stun": ("orbit", "star", "sun"),
    "add_stacks": ("orbit", "diamond", "jade"), "add_counter": ("halo", "rune", "time"), "debuff": ("drip", "wisp", "curse"),
    "steal_card": ("implode", "card", "shadow"), "tax": ("rain", "coin", "coin"), "obliterate": ("implode", "wisp", "void"),
    "transform": ("swarm", "star", "neon"), "revive": ("pillar", "feather", "spirit"), "gain_mana": ("spiral", "diamond", "water"),
    "other": ("pulse", "rune", "holy"),
}
# engine ops -> which of the EFFECTS rows they show
EFFECT_OF = {
    "damage": "damage", "drain": "drain", "heal": "heal", "buff": "buff", "buff_hand": "buff", "grant_keyword": "grant_keyword",
    "draw": "draw", "foresee": "draw", "conjure": "draw", "create": "create", "copy_to_hand": "create", "summon": "summon",
    "summon_copy": "summon", "recruit": "summon", "volley": "summon", "kill": "kill", "recall": "recall", "frostbite": "frostbite",
    "stun": "stun", "add_stacks": "add_stacks", "add_counter": "add_counter", "debuff": "debuff", "swap_stats": "debuff",
    "steal_card": "steal_card", "steal_unit": "steal_card", "capture": "recall", "tax": "tax", "shatter_gem": "tax",
    "obliterate": "obliterate", "transform": "transform", "revive": "revive", "gain_gems": "gain_mana", "refill_mana": "gain_mana",
    "gain_spell_mana": "gain_mana", "remove_keyword": "debuff", "silence": "debuff",
}

HUES = 12


def hue_bucket(col):
    h, l, s = colorsys.rgb_to_hls(*col)
    if s < 0.25:
        return "grey%d" % int(l * 3)
    return "h%d" % (int(h * HUES + 0.5) % HUES)


def signature(r):
    return (r["motion"], r["shape"], hue_bucket(r["col"]))


def load_keywords():
    files = sorted(ROOT.glob("content/base/keywords.json")) + sorted(ROOT.glob("content/base/keywords/*.json"))
    for pack in sorted((ROOT / "content/packs").iterdir()):
        files += sorted(pack.glob("keywords.json")) + sorted(pack.glob("keywords/*.json"))
    out = {}
    for f in files:
        for k in json.loads(f.read_text()).get("keywords", []):
            out[k["id"]] = k
    return out


def _theme(text):
    for pat, shape, col in THEMES:
        if re.search(pat, text):
            return shape, col
    return None


def _glow(col):
    # the glow behind the pieces: the colour, lighter and a little turned
    h, l, s = colorsys.rgb_to_hls(*col)
    r, g, b = colorsys.hls_to_rgb((h + 0.06) % 1.0, min(0.85, l + 0.18), s * 0.8)
    return [round(r, 2), round(g, 2), round(b, 2)]


def derive(kid, k):
    """A keyword's first-choice recipe (before clashes are settled)."""
    base = kid.split(":")[-1]
    h = zlib.crc32(kid.encode())
    if base in BASE and ":" not in kid:
        motion, shape, col = BASE[base]
    else:
        name = str(k.get("name", base)).lower()
        text = (str(k.get("description", "")) + " " + str(k.get("text", ""))).lower()
        found = _theme(name) or _theme(base.replace("_", " ")) or _theme(text)
        shape, col = found if found else (SHAPES[h % len(SHAPES)], list(C)[h % len(C)])
        abil = k.get("abilities", [])
        trig = abil[0].get("trigger", "") if abil else ""
        ops = [e.get("op", "") for a in abil for e in a.get("effects", [])]
        if k.get("harmful"):
            motion = "rain" if h % 2 else "drip"
        elif trig in TRIGGER_MOTION:
            motion = TRIGGER_MOTION[trig]
        elif ops and ops[0] in OP_MOTION:
            motion = OP_MOTION[ops[0]]
        else:
            motion = MOTIONS[h % len(MOTIONS)]
    c = C[col]
    r = {"motion": motion, "shape": shape, "col": [round(x, 2) for x in c], "col2": _glow(c),
         "n": 7 + h % 6, "dir": 1 if (h >> 3) % 2 else -1}
    if k.get("harmful") or (":" not in kid and base in BAD_BASE):
        r["bad"] = True   # a keyword that hurts its holder: shown when it lands on an enemy or wears off
    return r


# base keywords that hurt the unit that has them
BAD_BASE = {"vulnerable", "frostbite", "stun", "stunned", "silence", "silenced", "immobile", "ephemeral", "brash"}


def _turn(col, k):
    # a neighbouring colour family, for when every motion of a shape and colour is taken
    h, l, s = colorsys.rgb_to_hls(*col)
    r, g, b = colorsys.hls_to_rgb((h + k / HUES) % 1.0, l, max(s, 0.5))
    return [round(r, 2), round(g, 2), round(b, 2)]


def settle(order, recipes):
    """Make every signature unique: a clash moves to the next motion, then the next colour family."""
    taken = set()
    for kid in order:
        r = recipes[kid]
        start = MOTIONS.index(r["motion"])
        col = r["col"]
        done = False
        for turn in range(HUES):
            c = col if turn == 0 else _turn(col, turn)
            for i in range(len(MOTIONS)):
                m = MOTIONS[(start + i) % len(MOTIONS)]
                sig = (m, r["shape"], hue_bucket(c))
                if sig not in taken:
                    r["motion"], r["col"] = m, c
                    if turn:
                        r["col2"] = _glow(c)
                    taken.add(sig)
                    done = True
                    break
            if done:
                break
        if not done:
            raise SystemExit("no free look left for " + kid)
    return recipes


def build():
    kws = load_keywords()
    recipes = {kid: derive(kid, k) for kid, k in kws.items()}
    # hand-picked base rows claim their looks first, then everything else in id order
    order = [k for k in sorted(recipes) if ":" not in k and k in BASE] + [k for k in sorted(recipes) if not (":" not in k and k in BASE)]
    settle(order, recipes)
    effects = {}
    for name, (motion, shape, col) in EFFECTS.items():
        c = C[col]
        effects[name] = {"motion": motion, "shape": shape, "col": [round(x, 2) for x in c], "col2": _glow(c), "n": 9, "dir": 1}
    sigs = [signature(r) for r in effects.values()]
    assert len(sigs) == len(set(sigs)), "two card-effect looks are the same"
    return {"_about": "Made by tools/keyword_anims.py; drawn by src/ui/keyword_sigils.gd. Do not edit by hand.",
            "motions": MOTIONS, "shapes": SHAPES, "keywords": {k: recipes[k] for k in sorted(recipes)},
            "effects": effects, "effect_of": EFFECT_OF}


def dump(data):
    lines = ["{"]
    lines.append('  "_about": %s,' % json.dumps(data["_about"]))
    lines.append('  "motions": %s,' % json.dumps(data["motions"]))
    lines.append('  "shapes": %s,' % json.dumps(data["shapes"]))
    for part in ["keywords", "effects"]:
        lines.append('  "%s": {' % part)
        items = list(data[part].items())
        for i, (k, v) in enumerate(items):
            lines.append('    %s: %s%s' % (json.dumps(k), json.dumps(v), "," if i < len(items) - 1 else ""))
        lines.append("  },")
    lines.append('  "effect_of": %s' % json.dumps(data["effect_of"], sort_keys=True))
    lines.append("}")
    return "\n".join(lines) + "\n"


def main():
    data = build()
    text = dump(data)
    sigs = [signature(r) for r in data["keywords"].values()]
    clash = len(sigs) - len(set(sigs))
    if "--check" in sys.argv:
        old = OUT.read_text() if OUT.exists() else ""
        if old != text:
            print("assets/keyword_anims.json is out of date: run python tools/keyword_anims.py")
            sys.exit(1)
        if clash:
            print("%d keyword animations clash" % clash)
            sys.exit(1)
        print("keyword animations: %d keywords, all unique" % len(sigs))
        return
    OUT.write_text(text)
    moved = sum(1 for kid, r in data["keywords"].items() if kid.split(":")[-1] in BASE and ":" not in kid and r["motion"] != BASE[kid][0])
    print("wrote %s: %d keywords (%d unique looks), %d card effects; %d hand-picked rows moved by a clash"
          % (OUT.relative_to(ROOT), len(sigs), len(set(sigs)), len(data["effects"]), moved))


if __name__ == "__main__":
    main()
