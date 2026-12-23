"""Overhaul Phase 1 (Thomas, 2026-12-06: "Powers should not be limited to round 4 ... no limits").

Removes, from every player card, keyword, relic and power (star powers excluded: the star rewrite owns them, and
enemy powers excluded: bosses, elites, enemy node effects, Nightmares and curses keep theirs):
  * per-round caps (ability "restriction": {"per_round": n}), and
  * round gates (an ability condition {"type": "round_at_least"}; only on relics and powers, since a few Astralab
    champion cards are built around the round number).
A cap stays where the ability could fire itself again and again (LOOP below: a spell copy that casts a spell, a
rally that starts a new attack, a heal that triggers on heals...). "Once per battle" style limits stay.
The rules text loses the matching words ("Once per round.", "(twice a round)", "from round 3", "The first time ...
each round," becomes "When ...,"). Entries whose words it cannot fix are listed (TEXT?) for a hand fix in TEXT_FIXES.

Edits the JSON in place by id and is idempotent: re-run it after any batch script that rewrites cards, relics or
powers (after tools/balance_astralab.py and tools/power_level_pass.py, before tools/card_wording.py --fix).
tests/test_uncap_pass.py fails while anything is left to do.

    python tools/uncap_pass.py           # apply
    python tools/uncap_pass.py --check   # report only, exit 1 when something is left
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KINDS = ("cards", "keywords", "relics", "powers", "items")
ENEMY_PREFIXES = ("boss_", "elite_", "fx_", "nightmare_", "curse_", "miniboss_", "foe_",
                  "portent_",   # a Portent is a rule for both sides (tools/portents_batch1.py), and its round is part of the rule
                  "dark_", "dawn_")   # Dark curses and dawn perks (tools/encroaching_dark.py)
ENEMY_TEXT = ("Boss power", "Miniboss power", "Elite power", "Enemy effect", "Giant part", "Monster", "Second phase", "Hunting Kit", "Nightmare", "Curse.")

# trigger -> ops that can make the same trigger fire again inside one resolution
LOOP = {
    # a spell that copies itself into hand (cheaper each time) would let you cast it again and again
    "spell_cast": {"copy_spell", "cast", "cast_copy", "copy_to_hand"},
    "card_played": {"copy_spell", "cast", "cast_copy"},
    "on_attack": {"rally"}, "ally_attacks": {"rally"}, "on_kill": {"rally"}, "ally_kills": {"rally"},
    "on_nexus_strike": {"rally"}, "ally_strikes_nexus": {"rally"},
    "ally_countdown_completes": {"advance_countdown"},
    "you_heal": {"heal", "drain"}, "nexus_overheals": {"heal", "drain"},
    "card_drawn": {"draw"}, "enemy_draws": {"draw"},
    "card_created": {"create", "create_copy", "copy_to_hand", "conjure"},
    "foreseen": {"foresee"},
    "card_discarded": {"discard"},
    "enemy_frostbitten": {"frostbite"},
    "ally_summoned": {"summon", "summon_copy", "revive", "recruit"},
    # an ally brought back when it dies could die and come back again (Gravekeeper's Lantern)
    "ally_dies": {"revive"},
    "ally_gains_stacks": {"add_stacks"},
}
# triggers that damage can re-fire when it lands on your own side
SELF_DAMAGE = {"ally_survives_damage", "on_survive_damage", "nexus_damaged", "ally_dies"}
OWN_SIDE = re.compile(r"ally|allies|any|all_units|own|self|event_unit")

# Hand-written rules text for entries the word rules below cannot fix (id -> new text).
TEXT_FIXES = {
    "base:tamsin_2": "When you cast a spell, deal 1 to the enemy Nexus and create a Ticking Shard in hand. Level up: cast 8 spells.",
    "base:ysolde_3": "Round Start: Frostbite the strongest enemy, advance your landmarks 1. When your countdown ends, deal 2 to each Frostbitten enemy and create a Frost Obelisk.",
    "base:tamsin_3": "Round Start: Gain 1 spell mana. When you cast a spell, deal 2 to the enemy Nexus and create a Ticking Shard in hand.",
    "base:corvin_3": "When an ally dies, grant me +1|+0 and heal your Nexus 1. Round End: Revive your 2 most recently dead allies.",
    "base:hesper_3": "Round Start: 3 Charge. Spells add 1 Charge and deal 1 to the strongest enemy. Round End: At 8+, deal it all to all enemies, half (max 6) to the enemy Nexus.",
    "base:power_lantern_ward": "When you summon an ally, grant it Barrier this round.",
    "base:power_mirrored_script": "The first spell you cast each round is cast again.",
    "base:power_warlords_banner": "When an ally attacks, grant it +2|+0 and Overwhelm this round.",
    "base:power_ink_bound": "When you cast a spell, grant your strongest ally Spellbound.",
    "base:power_misers_lockbox": "When you summon an ally, grant it Brimming.",
    "base:power_mark_ysolde": "When you Frostbite an enemy, deal 1 to it and advance your landmarks 1.",
    "base:duo_clockwork_echo": "Duo. When you cast a spell, deal 1 to the enemy Nexus.",
    "base:duo_scrapfire": "Duo. When you discard a card, deal 1 to the enemy Nexus.",
    "astra_torment:torment_keyword": "Each card your opponent draws or overdraws deals 1 to their Nexus.",
    "beyond:kessa": "When you play a follower, summon an Ephemeral clone of it. Level up: you've made 4 clones.",
    "beyond:embrace": "When an enemy follower dies, raise it on your side as an Ephemeral thrall.",
    "beyond:power_mark_nnel": "When you summon an ally, it mutates: Quick Attack, Tough, Overwhelm or Lifesteal.",
    # "in round N" gates (2026-12-07, Thomas: no powers that only work on some rounds)
    "base:power_late_letters": "Round Start: Draw 1.",
    "base:power_roll_call_bell": "Round Start: Recruit 1 (summon the first unit in your deck that costs 2 or less).",
    "base:power_late_bloom": "Round Start: Gain 1 mana gem.",
    "base:power_fog_cloak": "Round Start: Grant your weakest ally Elusive.",
    "base:power_royal_summons": "Round Start: Reduce the cost of the champions in your hand by 1.",
    "base:power_rivals_mark": "Round Start: Grant your strongest ally Rivalry and +2|+2.",
    "base:power_gilded_glove": "Round Start: Filch 1 from the enemy hand (steal a random card).",
    "base:power_muster_horn": "Round Start: Recruit 1 (summon the first unit in your deck that costs 3 or less).",
    "base:power_carrion_feast": "Round Start: Grant your weakest ally Scavenger.",
    "base:power_martyrs_candle": "Round Start: Grant your weakest ally Martyr.",
    "base:power_battle_hymn": "Round Start: Grant your strongest ally Warcry.",
    "base:power_spring_wound_hands": "Game Start and Round Start: Create a Spark in hand.",
    "base:power_legion_muster": "Round Start: Summon 2 Legion Soldiers.",
    "base:power_spare_parts": "Round Start: Summon a Lab Drone.",
    "base:power_thistle_horn": "Round Start: Summon a Thistling and add 1 Thistling called.",
    "base:power_steppe_wells": "Round Start: Gain 1 mana gem.",
    "base:power_magpies_nest": "Game Start: Add 1 Hoard. Round Start: Draw 1.",
    "astra_rev:relic_apocalypse_scroll": "Round Start: The prophecy burns every enemy for 2.",
    "astra_rev:sand_seer": "When summoned: Draw 1.",
    "astra_rev:dusk_bell": "Round Start: Heal your Nexus 1 and deal 1 to all enemies.",
    "expansion1:item_slag_gauntlet": "+1|+0. When an enemy dies, the slag hardens: grant me +1|+1.",
}


def ops_in(o, out):
    if isinstance(o, dict):
        if "op" in o:
            out.append(o)
        for v in o.values():
            ops_in(v, out)
    elif isinstance(o, list):
        for v in o:
            ops_in(v, out)
    return out


ENEMY_TARGETS = re.compile(r"enemy|enemies")


def useful_conditions(ability):
    out = []
    effects = ops_in(ability.get("effects", []), [])
    if any(e.get("op") == "revive" for e in effects):
        out.append({"type": "compare", "left": {"count": "dead_allies"}, "op": ">=", "right": 1})
    if any(ENEMY_TARGETS.search(str(e.get("target", ""))) and "nexus" not in str(e.get("target", "")) for e in effects):
        out.append({"type": "compare", "left": {"count": "enemies"}, "op": ">=", "right": 1})
    return out


# Triggers that fire at most once a round anyway: a cap there changes nothing.
ONCE_A_ROUND = {"round_start", "round_end", "game_start"}


def loops(ability):
    """True when the cap must stay: the ability fires itself again, or it draws cards (uncapped draw powers decked
    their own champion out in the sims, e.g. Aldous's Mark 72% -> 52% wins; Thomas's choice pending, 2026-12-06)."""
    trig = ability.get("trigger", "")
    for e in ops_in(ability.get("effects", []), []):
        op = e.get("op", "")
        if op == "draw" and trig not in ONCE_A_ROUND:
            return True
        if op in LOOP.get(trig, ()):
            return True
        if trig in SELF_DAMAGE and op in ("damage", "drain", "toll") and OWN_SIDE.search(str(e.get("target", ""))):
            return True
    return False


def is_enemy_power(e):
    tail = e["id"].split(":", 1)[-1]
    return tail.startswith(ENEMY_PREFIXES) or str(e.get("text", "")).startswith(ENEMY_TEXT)


_REWRITTEN = None


def rewritten_champions():
    """Champions whose stars tools/star_rewrite.py has rewritten: their star powers follow these rules too."""
    global _REWRITTEN
    if _REWRITTEN is None:
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import star_rewrite
        _REWRITTEN = set(star_rewrite.designs())
    return _REWRITTEN


def in_scope(kind, e):
    if kind == "powers":
        if e.get("kind") == "star_power":
            return e.get("champion") in rewritten_champions()
        return not is_enemy_power(e)
    return True


def files():
    out = []
    for pat in ("content/*/%s.json", "content/*/%s/*.json", "content/packs/*/%s.json", "content/packs/*/%s/*.json"):
        for kind in KINDS:
            out += glob.glob(os.path.join(ROOT, pat % kind))
    return sorted(set(out))


NUM = r"(?:once|twice|three times|two times|\d+ times)"
PER = r"(?:a|each|per) (?:round|turn)"
CAP_WORDS = [
    re.compile(r"\s*\(" + NUM + r" " + PER + r"\)", re.I),          # "(once a round)"
    re.compile(r"\s*\b" + NUM + r" " + PER + r"\.", re.I),           # "Once per round." / "Twice each round."
    re.compile(r",\s*" + NUM + r" " + PER + r"(?=[.:])", re.I),      # ", twice per round."
    re.compile(r"\s*\(?\bmax(?:imum)? \d+ " + PER + r"\)?\.?", re.I),
]
FIRST_TIME = [
    # "...; the first time each round, also draw 1" -> "... and draw 1"
    (re.compile(r"[;.,] [Tt]he first time each round, also (\w)"), lambda m: " and " + m.group(1)),
    # "The first time you X each round, Y" -> "When you X, Y"
    (re.compile(r"\b[Tt]he first time (.+?) each round(,|:)"), lambda m: "When %s%s" % (m.group(1), m.group(2))),
    # "The first time each round an ally attacks, Y" -> "When an ally attacks, Y"
    (re.compile(r"\b[Tt]he first time each round,? "), lambda m: "When "),
    (re.compile(r"\b[Tt]he first (spell|unit|card|ally|follower|champion) (.+?) each round(,|:| is)"),
     lambda m: "Each %s %s%s" % (m.group(1), m.group(2), m.group(3))),
]
GATE_WORDS = [
    (re.compile(r"(Round (?:Start|End)) (?:from|on) round \d+(,|:)"), lambda m: m.group(1) + m.group(2)),
    (re.compile(r"(Round (?:Start|End)): (?:From|from) round \d+, (\w)"), lambda m: "%s: %s" % (m.group(1), m.group(2).upper())),
    (re.compile(r"(Round (?:Start|End)): Once, from round \d+, "), lambda m: "%s: Once, " % m.group(1)),
    (re.compile(r"^From round \d+, (\w)"), lambda m: m.group(1).upper()),
    (re.compile(r"(\. |^)From round \d+, (\w)"), lambda m: m.group(1) + m.group(2).upper()),
    (re.compile(r" from round \d+"), lambda m: ""),
]


def fix_text(text, caps, gates):
    t = text
    if caps:
        for rx in CAP_WORDS:
            t = rx.sub(".", t) if rx.pattern.startswith(",") else rx.sub("", t)
        for rx, fn in FIRST_TIME:
            t = rx.sub(fn, t)
    if gates:
        for rx, fn in GATE_WORDS:
            t = rx.sub(fn, t)
    t = re.sub(r"(^|\. )Each time (you|your|an?|I) ", lambda m: m.group(1) + "When " + m.group(2) + " ", t)
    t = re.sub(r"\.\.+", ".", t)
    t = re.sub(r"\s+\.", ".", t)
    t = re.sub(r"\s{2,}", " ", t).strip()
    return t


WORDS_LEFT = re.compile(r"(" + NUM + r" " + PER + r"|each round,|first time|from round \d|round \d+ or later)", re.I)


# Cards whose round gate goes too (2026-12-07). Vaeth's own forms keep theirs: his level-up counts rounds from 6.
GATED_CARDS = {"astra_rev:sand_seer", "astra_rev:dusk_bell"}


def _names_round(x):
    if isinstance(x, dict):
        return x.get("round") is True or any(_names_round(v) for v in x.values())
    if isinstance(x, list):
        return any(_names_round(v) for v in x)
    return False


def is_round_gate(c):
    """A condition that lets an ability work only on some rounds: "from round 3" (round_at_least), "in round 4",
    "in rounds 3 and 6", "on even rounds" (a compare on the round number, or an `any` made only of those)."""
    if not isinstance(c, dict):
        return False
    if c.get("type") == "round_at_least":
        return True
    if c.get("type") == "compare":
        return _names_round(c.get("left")) or _names_round(c.get("right"))
    if c.get("type") == "any":
        subs = c.get("conditions") or []
        return bool(subs) and all(is_round_gate(x) for x in subs)
    return False


def process(e, kind):
    """Returns (changed, notes)."""
    changed = False
    notes = []
    caps = gates = 0
    kept = 0
    for a in e.get("abilities", []) or []:
        r = a.get("restriction")
        if isinstance(r, dict) and "per_round" in r:
            if loops(a):
                kept += 1
            else:
                del r["per_round"]
                if not r:
                    del a["restriction"]
                caps += 1
                changed = True
        if (kind in ("relics", "powers", "items") or e["id"] in GATED_CARDS) and isinstance(a.get("conditions"), list):
            keep = [c for c in a["conditions"] if not is_round_gate(c)]
            if len(keep) != len(a["conditions"]):
                gates += 1
                changed = True
                # A limited ability ("once per battle") that lost its round gate must not spend itself on round 1
                # with nothing to do: it waits for a dead ally to revive or an enemy to aim at.
                if "per_game" in (a.get("restriction") or {}):
                    keep += useful_conditions(a)
                if keep:
                    a["conditions"] = keep
                else:
                    del a["conditions"]
    if changed and isinstance(e.get("text"), str):
        if e["id"] in TEXT_FIXES:
            e["text"] = TEXT_FIXES[e["id"]]
        elif kept == 0:
            e["text"] = fix_text(e["text"], caps, gates)
            if WORDS_LEFT.search(e["text"]):
                notes.append("TEXT? " + e["text"])
        else:
            notes.append("TEXT? (a looping cap stays) " + e["text"])
    if kept:
        notes.append("kept %d looping cap(s)" % kept)
    return changed, notes, caps, gates


def detect_indent(raw):
    m = re.search(r"\n( +)\"", raw)
    return len(m.group(1)) if m else 2


def run(apply):
    left = 0
    tot_caps = tot_gates = 0
    for path in files():
        with open(path, encoding="utf-8") as f:
            raw = f.read()
        data = json.loads(raw)
        dirty = False
        for kind in KINDS:
            for e in data.get(kind, []) if isinstance(data.get(kind), list) else []:
                if not isinstance(e, dict) or not in_scope(kind, e):
                    continue
                changed, notes, caps, gates = process(e, kind)
                tot_caps += caps
                tot_gates += gates
                if changed:
                    dirty = True
                    left += 1
                for n in notes:
                    if n.startswith("TEXT?"):
                        print("%s %s" % (e["id"], n))
        if dirty and apply:
            sort = raw.rstrip("\n") == json.dumps(json.loads(raw), indent=detect_indent(raw), ensure_ascii=False, sort_keys=True)
            text = json.dumps(data, indent=detect_indent(raw), ensure_ascii=False, sort_keys=sort)
            if raw.endswith("\n"):
                text += "\n"
            with open(path, "w", encoding="utf-8") as f:
                f.write(text)
    print("%d entries %s: %d caps, %d round gates" % (left, "changed" if apply else "to change", tot_caps, tot_gates))
    return left


if __name__ == "__main__":
    check = "--check" in sys.argv
    n = run(not check)
    sys.exit(1 if check and n else 0)
