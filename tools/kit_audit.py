"""Champion kit audit (overhaul Phase 3, 2026-12-06).

Thomas asked: "have we done a check of champions that do not fit their kit at all?" A kit is everything a champion
brings into a run besides its own card: the champion spell, the six star powers, the signature relic and its
5-star signature item, the 3- and 6-star Marks, its champion-tied card items, its support cards, its starting deck
and its synergy buckets. Each of those was written by a different batch script, so a piece can drift away from what
the champion actually does (a Frostbite star on a swarm champion, a deck full of another region's spells...).

The tool builds each champion's PLAN from its own cards (every levelled form, its level-up counters, the tokens it
makes, its subtypes and keywords, its champion spell) plus its synergy buckets, then scores every kit piece:

    tied     the piece names something of the plan (a token, a counter, a subtype, a keyword the plan uses)
    bucket   the piece only shares a synergy bucket with the plan
    MISFIT   the piece shares nothing with the plan

ERRORS (CI fails, tests/test_kit_audit.py):
    misfit        a star power, signature relic, Mark, signature item or champion item shares nothing with the plan
    deck_drift    fewer than DECK_MIN of the starting deck's non-champion cards fit the plan
    deck_filler   the starting deck holds plain engine filler (FILLER: Recruit, Shieldbearer, Duelist, Troll...)
    reward_filler the champion's own reward_cards hold that filler
    support_drift a support card shares nothing with the plan
    bucket_drift  a declared synergy bucket that none of the champion's own cards, spell, stars or deck feed
WARNINGS (listed with --warnings):
    loose         a star power or Mark that fits only through a generic bucket (buffs, Nexus damage...)
    sig_keyword   the 5-star signature item gives the champion a keyword its plan doesn't use (Tough, Barrier,
                  SpellShield and Regeneration are always fine: they keep the champion alive)

Deliberate exceptions go in ALLOW with a reason.

    python tools/kit_audit.py                      # errors per champion, exit 1 when any
    python tools/kit_audit.py --warnings           # also warnings
    python tools/kit_audit.py --dump [champion]    # plan and every piece with its texts (for a read-through)
"""
import glob
import json
import os
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CONTENT = os.path.join(ROOT, "content")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import synergy_buckets as SB  # noqa: E402

DECK_MIN = 0.6
# Plain engine cards (no text, or the baseline test cards hundreds of tests use): no part of anyone's plan, so they
# don't belong in a 20-card starting deck or a champion's own reward cards.
FILLER = {"base:recruit", "base:shieldbearer", "base:duelist", "base:troll", "base:skirmisher"}
# The baseline test spells and gear are filler too, unless the champion's plan uses them (Orla makes Iron Edges,
# a spell champion is glad of a cheap Bolt): kept when tied to the plan or in the bucket named here.
SOFT_FILLER = {"base:bolt": "base:syn_spells", "base:spark": "base:syn_spells", "base:pyre": "base:syn_spells",
               "base:iron_edge": "base:syn_equipment"}


STATUS_TARGETS = {"frostbitten_allies": "frostbite", "stunned_allies": "stun", "frostbitten_enemies": "frostbite",
                  "stunned_enemies": "stun"}
POSITION_TARGETS = {"neighbours", "event_neighbours", "chosen_neighbours", "leftmost_ally", "rightmost_ally", "centre_ally"}


def is_filler(db, plan, card_id):
    if card_id in FILLER:
        return True
    if card_id not in SOFT_FILLER or card_id not in db.cards:
        return False
    verdict, _ = plan.fit(hooks_of(db, db.cards[card_id]))
    return not (verdict == "tied" or SOFT_FILLER[card_id] in plan.declared and verdict == "bucket")

# (champion id, piece key) -> reason. Piece keys: star1..star6, relic, mark3, mark6, sig_item, item:<id>,
# support:<id>, deck, bucket:<id>.
ALLOW = {
    ("base:champ_kettu", "relic"): "pays off units that cost 6 or more, the ramp plan's goal (a cost condition)",
    ("astra_elight:champ_celestine", "star5"): "Barrier on 5+ cost units: the big units her hand buffs grow into",
    ("astra_torment:champ_torment_king", "mark3"): "the enemy draws from his own champion spell; he feeds on their cards",
    ("beyond:champ_teremun", "star5"): "Tithe makes enemy cards cost more, so their 5+ cost plays pay you",
    ("expansion1:champ_peregrine", "star4"): "Talisman roll rule (counter read by the Talisman engine)",
    ("expansion1:champ_peregrine", "star6"): "Talisman roll rule (counter read by the Talisman engine)",
    ("expansion1:champ_corisande", "star4"): "echoes the Gambit payout trigger (run by the Gambit power)",
    ("expansion1:champ_annis", "star4"): "Mirror Law rule (counter annis_mirror_law makes each Distorted copy attack its original twice)",
    ("expansion1:champ_halja", "star4"): "Fivefold Key rule (counter halja_key_rule lowers the shards her level-1 power needs)",
    ("expansion1:champ_halja", "star6"): "Fivefold Key rule (counter halja_key_rule: one fewer shard again)",
    ("expansion1:champ_pascal", "star4"): "Reprise rule (counter reprise_discount makes every Reprise cheaper)",
    ("expansion1:champ_kesh", "star6"): "every card On the Beat (counter read by the Cadence engine)",
    ("beyond:champ_morwen", "bucket:base:syn_thievery"): "Embrace raises enemy followers on her side",
    ("beyond:champ_ulshen", "bucket:base:syn_thievery"): "Study copies enemy units into her hand",
    ("beyond:champ_tsubaki", "bucket:base:syn_lockdown"): "Foxfire is a harmful keyword stacked on enemies",
    ("expansion1:champ_oriel", "bucket:base:syn_lockdown"): "Wither is a harmful keyword given to enemies",
    ("expansion1:champ_peregrine", "bucket:base:syn_equipment"): "Talismans work like one-use card items",
}

# Generic keywords that alone don't tie a piece to a plan (almost every champion touches them).
# Keywords that keep the champion alive: fine on any champion's own signature item.
PROTECTIVE = {"spellshield", "tough", "barrier", "regeneration"}
GENERIC_KEYWORDS = {"tough", "barrier", "quick_attack", "overwhelm", "elusive", "challenger", "regeneration",
                    "lifesteal", "spellshield", "fleeting", "ephemeral"}
# Built-in counters every game raises; they tie only when the champion's level-up or forms read them.
BUILTIN_COUNTERS = {"self_kills", "ally_kills", "allies_survived_damage", "allies_equipped", "countdowns_completed",
                    "spells_cast", "allies_died", "nexus_strikes", "enemies_died", "cards_drawn", "cards_discarded",
                    "cards_created", "cards_tossed", "forges", "foresees", "blocks", "grafts", "attacks",
                    "attacks_round", "gold_gained", "cards_played_round"}
# Triggers, ops and conditions every kind of champion uses: sharing them says nothing about a plan.
GENERIC_TRIGGERS = {"round_start", "round_end", "game_start", "on_summon", "on_play", "card_played", "on_attack",
                    "champion_levels_up"}
GENERIC_OPS = {"add_counter", "buff", "grant_keyword", "damage", "draw", "create", "summon", "heal", "sequence",
               "choose_random", "repeat", "transform", "<=", ">=", "==", "<", ">", "!=", "+", "-", "*", "/",
               "gain_gem", "keyword_rule", "echo"}
GENERIC_CONDS = {"compare", "not", "any", "all", "event_is_other", "event_unit_is_ally", "champion_on_board",
                 "event_card_is_champion", "event_unit_is_champion", "counter_at_least", "event_card_is",
                 "event_unit_has_keyword", "event_unit_subtype", "event_card_subtype", "event_card_type", "chance", "round_at_least"}
# Board counts every champion reads (other counts, like unspent mana or the enemy deck, are part of a plan).
GENERIC_COUNTS = {"enemies", "allies", "attackers", "attack_token"}
# A trigger that answers one of the plan's ops: "when you Forge" fits a champion that Forges.
TRIGGER_OPS = {"ally_forged": "forge", "enemy_frostbitten": "frostbite", "you_capture": "capture",
               "you_steal": "steal_card", "foreseen": "foresee", "ally_honed": "hone", "ally_grafted": "graft",
               "card_discarded": "discard", "gambit_pays": "gambit", "mask_shatters": "masquerade",
               "reflection_shatters": "reflect", "knot_played": "knot", "talisman_rolled": "talisman",
               "season_turns": "season", "ally_wins_duel": "duel", "discord_kill": "discord",
               "card_tumbles": "tumble", "guard_broken": "batter", "card_rewritten": "rewrite", "beast_bursts": "climb",
               "ultimate_used": "charge_ultimate", "throne_changed": "change_throne", "champion_levels_up": "boil_over"}
# A counter that answers one of the plan's ops: every climb is longer, every boil over counts as a level-up.
COUNTER_OPS = {"climb_more": "climb", "champion_levelups": "boil_over"}
# Keywords that work as a pair: Vulnerable enemies are what a Challenger champion hunts.
KEYWORD_PAIRS = {"challenger": {"vulnerable"}, "vulnerable": {"challenger"}}
# Ops that stand for a bucket the synergy rules don't catch on a power (no card type, odd targets).
OP_BUCKETS = {"buff_hand": "base:syn_empower", "gain_spell_mana": "base:syn_spells", "refill_mana": "base:syn_giants",
              "reduce_cost": "base:syn_giants", "lose_power": "base:syn_lockdown", "tax": "base:syn_lockdown"}
# A built-in counter stands for these triggers (Tamsin levels on spells_cast: spell_cast pieces are tied).
COUNTER_TRIGGERS = {
    "spells_cast": {"spell_cast"}, "allies_died": {"ally_dies"}, "enemies_died": {"enemy_dies", "ally_kills"},
    "ally_kills": {"ally_kills", "enemy_dies"}, "self_kills": {"ally_kills"},
    "allies_survived_damage": {"ally_survives_damage"}, "nexus_strikes": {"ally_strikes_nexus"},
    "allies_equipped": {"ally_equipped"}, "forges": {"ally_equipped"}, "countdowns_completed": {"on_countdown",
    "ally_countdown_completes"}, "cards_discarded": {"card_discarded"}, "cards_created": {"card_created"},
    "foresees": {"foreseen"}, "blocks": {"ally_blocks"}, "attacks": {"ally_attacks"}, "attacks_round": {"ally_attacks"},
    "cards_drawn": {"card_drawn"}, "cards_tossed": {"card_discarded"}, "grafts": {"ally_grafted"},
}


def _files(pack, kind):
    out = []
    if os.path.exists(os.path.join(pack, kind + ".json")):
        out.append(os.path.join(pack, kind + ".json"))
    out += sorted(glob.glob(os.path.join(pack, kind, "*.json")))
    return out


def load(kind, content=CONTENT):
    out = {}
    packs = [os.path.join(content, "base")] + sorted(glob.glob(os.path.join(content, "packs", "*")))
    for pack in packs:
        for f in _files(pack, kind):
            with open(f, encoding="utf-8") as fh:
                for e in json.load(fh).get(kind, []):
                    out[e["id"]] = e
    return out


class Db:
    def __init__(self, content=CONTENT):
        self.champions = load("champions", content)
        self.cards = load("cards", content)
        self.powers = load("powers", content)
        self.relics = load("relics", content)
        self.items = load("items", content)
        self.marks = load("marks", content)
        self.decks = load("decks", content)
        self.constellations = load("constellations", content)
        self.keywords = load("keywords", content)
        self.synergies = load("synergies", content)
        self.spells = {}
        for c in self.cards.values():
            if c.get("champion_spell_of"):
                self.spells.setdefault(c["champion_spell_of"], []).append(c["id"])
        self.support_of = {}
        for c in self.cards.values():
            for owner in _as_list(c.get("support_of")):
                self.support_of.setdefault(owner, []).append(c["id"])
        self.champ_items = {}
        for i in self.items.values():
            if i.get("archetype") in ("star_signature", "bonus_star"):
                continue
            for owner in i.get("champions", []) or []:
                self.champ_items.setdefault(owner, []).append(i["id"])


def _as_list(v):
    if v is None:
        return []
    return v if isinstance(v, list) else [v]


def forms(db, card_id):
    """The champion card and every form it can level or change into."""
    out, todo = [], [card_id]
    while todo:
        cid = todo.pop(0)
        if cid in out or cid not in db.cards:
            continue
        out.append(cid)
        c = db.cards[cid]
        if isinstance(c.get("level_up"), dict) and c["level_up"].get("into"):
            todo.append(c["level_up"]["into"])
        for p in c.get("level_paths", []) or []:
            if p.get("into"):
                todo.append(p["into"])
    return out


class Hooks:
    """What a piece of content names: card ids, counters, subtypes, keywords, triggers, buckets."""

    def __init__(self):
        self.cards, self.counters, self.subtypes = set(), set(), set()
        self.keywords, self.triggers, self.buckets = set(), set(), set()
        self.ops, self.conds = set(), set()

    def add(self, other):
        for k in ("cards", "counters", "subtypes", "keywords", "triggers", "buckets", "ops", "conds"):
            getattr(self, k).update(getattr(other, k))
        return self


def hooks_of(db, entry, follow_tokens=True):
    h = Hooks()

    def walk(x):
        if isinstance(x, dict):
            op = x.get("op")
            if isinstance(op, str):
                h.ops.add(op)
                if op in OP_BUCKETS:
                    h.buckets.add(OP_BUCKETS[op])
                if op == "buff" and (_negative(x.get("power")) or _negative(x.get("health"))):
                    h.ops.add("debuff")      # -1|-1 to enemies: Entropy, Crush, Wither...
            if x.get("round") is True:
                h.counters.add("count:round")
            # Position (63 new champions, Flank): the allies beside a unit and the ends or centre of the line.
            if x.get("target") in POSITION_TARGETS:
                h.ops.add("position")
            # Slumber (63 new champions batch 2): your own Frostbitten / Stunned allies belong to a lockdown plan.
            if x.get("target") in STATUS_TARGETS:
                h.ops.add(STATUS_TARGETS[x["target"]])
            if x.get("type") == "source_has_status":
                h.ops.add("frostbite" if x.get("status") == "frostbitten" else "stun")
            if isinstance(x.get("type"), str) and ("conditions" not in x or x.get("type") in ("any", "all")):
                h.conds.add(x["type"])
            for key in ("card", "into", "item"):
                v = x.get(key)
                if isinstance(v, str) and ":" in v and key != "item":
                    h.cards.add(v)
            for v in _as_list(x.get("cards")) + _as_list(x.get("pool")):
                if isinstance(v, str) and ":" in v:
                    h.cards.add(v)
            if isinstance(x.get("copies_in_deck"), str):
                h.cards.add(x["copies_in_deck"])
            if isinstance(x.get("counter"), str):
                h.counters.add(x["counter"])
                if x["counter"] in COUNTER_OPS:
                    h.ops.add(COUNTER_OPS[x["counter"]])
            if isinstance(x.get("counter_steps"), str):
                h.counters.add(x["counter_steps"])
            if isinstance(x.get("count"), str) and x["count"] not in GENERIC_COUNTS:
                h.counters.add("count:" + x["count"])
                if x["count"] == "dead_allies":
                    h.buckets.add("base:syn_death")
            for key in ("with_keyword", "without_keyword"):
                if isinstance(x.get(key), str):
                    h.keywords.add(x[key])
            if isinstance(x.get("trigger"), str) and x["trigger"] in TRIGGER_OPS:
                h.ops.add(TRIGGER_OPS[x["trigger"]])
            for key in ("subtype", "with_subtype"):
                if isinstance(x.get(key), str):
                    h.subtypes.add(x[key].lower())
            for v in _as_list(x.get("subtypes")):
                if isinstance(v, str):
                    h.subtypes.add(v.lower())
            if isinstance(x.get("keyword"), str):
                h.keywords.add(x["keyword"])
            for v in _as_list(x.get("keywords")):
                if isinstance(v, str):
                    h.keywords.add(v)
            if isinstance(x.get("trigger"), str):
                h.triggers.add(x["trigger"])
            if op == "keyword_rule" and isinstance(x.get("keyword"), str):
                h.keywords.add(x["keyword"])
                h.ops.add(x["keyword"])          # a Frostbite rule fits a champion that Frostbites
            for v in x.values():
                walk(v)
        elif isinstance(x, list):
            for v in x:
                walk(v)

    for key in ("abilities", "effects", "level_up", "level_paths", "move", "tumble"):
        walk(entry.get(key))
    # The eight small lands (src/engine/small_lands.gd): a card field that is a rule of its own.
    for key, op_name in (("tumble", "tumble"), ("bribe", "fill_purse"), ("climbs", "climb"), ("rewrite", "rewrite")):
        if entry.get(key):
            h.ops.add(op_name)
    if isinstance(entry.get("move"), dict):
        # Signature Move (Ilyo): the move button is the plan; cards that answer it or add uses fit.
        h.triggers.add("signature_move")
        h.ops.add("extra_moves")
        h.counters.add("moves")
    for k in entry.get("keywords", []) or []:
        if isinstance(k, str):
            h.keywords.add(k)
    # A keyword brings the counters its own rules raise (Gestate raises "gestated").
    for k in list(h.keywords):
        kd = db.keywords.get(k)
        if kd:
            h.counters |= _counters(kd)
            if kd.get("abilities"):     # Canopic (when I die, ...) feeds Death and revival
                h.buckets.update(SB.card_buckets({"abilities": kd["abilities"]}, db.synergies))
                h.ops |= {o for o in _ops(kd["abilities"]) if o not in GENERIC_OPS}
    for c in h.counters:                 # "if an ally has died this battle" reads allies_died
        h.triggers |= COUNTER_TRIGGERS.get(c, set())
        if c == "allies_died":
            h.buckets.add("base:syn_death")
    pseudo = dict(entry)
    pseudo.setdefault("type", entry.get("type"))
    h.buckets.update(SB.card_buckets(pseudo, db.synergies))
    if "spells" in h.keywords:          # keyword_rule on "spells" (your spells deal 1 more...)
        h.buckets.add("base:syn_spells")
        h.triggers.add("spell_cast")
    if follow_tokens:
        for cid in list(h.cards):
            c = db.cards.get(cid)
            if c and not c.get("champion"):
                t = hooks_of(db, c, follow_tokens=False)
                h.keywords |= t.keywords
                h.subtypes |= t.subtypes
                h.counters |= t.counters
                h.buckets |= t.buckets
    return h


def _negative(v):
    return isinstance(v, (int, float)) and v < 0


def _ops(x, out=None):
    out = set() if out is None else out
    if isinstance(x, dict):
        if isinstance(x.get("op"), str):
            out.add(x["op"])
        for v in x.values():
            _ops(v, out)
    elif isinstance(x, list):
        for v in x:
            _ops(v, out)
    return out


def _counters(x, out=None):
    out = set() if out is None else out
    if isinstance(x, dict):
        for key, v in x.items():
            if key in ("counter", "counter_steps") and isinstance(v, str):
                out.add(v)
            else:
                _counters(v, out)
    elif isinstance(x, list):
        for v in x:
            _counters(v, out)
    return out


class Plan:
    def __init__(self, db, champ):
        self.champ = champ
        self.card = champ["card"]
        self.forms = forms(db, self.card)
        self.spells = db.spells.get(self.card, [])
        for f in self.forms:
            self.spells += [s for s in db.spells.get(f, []) if s not in self.spells]
        self.declared = set(champ.get("synergies", []))
        h = Hooks()
        for cid in self.forms + self.spells:
            c = db.cards[cid]
            h.add(hooks_of(db, c))
            h.subtypes.update(s.lower() for s in c.get("subtypes", []) or [])
        for cid in self.forms:
            c = db.cards[cid]
            for lu in [c.get("level_up")] + list(c.get("level_paths", []) or []):
                if isinstance(lu, dict) and lu.get("counter"):
                    h.counters.add(lu["counter"])
                    h.triggers |= COUNTER_TRIGGERS.get(lu["counter"], set())
        # Keywords the starting deck is built on (3+ copies carry it) are part of the plan too.
        deck_kw = {}
        for cid, n in deck_cards(db, champ).items():
            for kw_ in db.cards.get(cid, {}).get("keywords", []) or []:
                deck_kw[kw_] = deck_kw.get(kw_, 0) + n
        h.keywords |= {kw_ for kw_, n in deck_kw.items() if n >= 3 and kw_ not in GENERIC_KEYWORDS}
        for kw_ in list(h.keywords):
            h.keywords |= KEYWORD_PAIRS.get(kw_, set())
        # Keywords whose own rules raise one of the plan's counters belong to the plan (Ilyth levels on Gestate).
        for kid, kd in db.keywords.items():
            if _counters(kd) & h.counters:
                h.keywords.add(kid)
        self.hooks = h
        self.own_cards = set(self.forms) | set(self.spells)
        # Cards of the champion's own run: starting deck, support cards, reward cards.
        self.kit_cards = set(deck_cards(db, champ)) | set(supports(db, champ)) | \
            set(champ.get("reward_cards", []) or [])
        self.kit_cards -= self.own_cards
        self.tokens = {c for c in h.cards if c not in self.own_cards}
        self.buckets = self.declared | h.buckets
        self.special_keywords = {k for k in h.keywords if k not in GENERIC_KEYWORDS}
        self.custom_counters = {c for c in h.counters if c not in BUILTIN_COUNTERS} | \
                               {c for c in h.counters if c in BUILTIN_COUNTERS}

    def fit(self, h):
        """('tied', why) / ('bucket', why) / ('MISFIT', '')."""
        why = []
        if h.cards & self.tokens:
            why.append("token " + ",".join(sorted(c.split(":")[-1] for c in h.cards & self.tokens)))
        if h.cards & self.kit_cards:
            why.append("deck card " + ",".join(sorted(c.split(":")[-1] for c in h.cards & self.kit_cards)))
        if h.cards & self.own_cards:
            why.append("names champion")
        if h.counters & self.hooks.counters:
            why.append("counter " + ",".join(sorted(h.counters & self.hooks.counters)))
        if h.subtypes & self.hooks.subtypes:
            why.append("subtype " + ",".join(sorted(h.subtypes & self.hooks.subtypes)))
        kws = (h.keywords & self.special_keywords) | (h.keywords & self.hooks.keywords & GENERIC_KEYWORDS)
        if kws:
            why.append("keyword " + ",".join(sorted(kws)))
        trig = (h.triggers - GENERIC_TRIGGERS) & self.hooks.triggers
        if trig:
            why.append("trigger " + ",".join(sorted(trig)))
        ops = (h.ops - GENERIC_OPS) & self.hooks.ops
        if ops:
            why.append("op " + ",".join(sorted(ops)))
        conds = (h.conds - GENERIC_CONDS) & self.hooks.conds
        if conds:
            why.append("condition " + ",".join(sorted(conds)))
        # "names champion" alone (While X is on board...) is not a fit by itself.
        strong = [w for w in why if w != "names champion"]
        if strong:
            return "tied", "; ".join(why)
        shared = h.buckets & self.buckets
        if shared:
            return "bucket", ",".join(sorted(s.split(":")[-1] for s in shared))
        return "MISFIT", "; ".join(why)


def star_powers(db, champ_id):
    out = {}
    for con in db.constellations.values():
        if con.get("champion") != champ_id or con.get("default") is not True:
            continue
        for n in con.get("nodes", []):
            if n.get("kind") == "star" and n.get("star"):
                for pid in n.get("effect", {}).get("powers", []) or []:
                    out["star%d" % n["star"]] = pid
                for it in n.get("effect", {}).get("items", []) or []:
                    out["sig_item"] = it.get("item")
    return out


def pieces(db, champ):
    """[(key, kind, id, entry)] for every kit piece of a champion."""
    cid = champ["id"]
    out = []
    for key, pid in sorted(star_powers(db, cid).items()):
        if key == "sig_item":
            if pid in db.items:
                out.append((key, "item", pid, db.items[pid]))
        elif pid in db.powers:
            out.append((key, "power", pid, db.powers[pid]))
    rid = champ.get("signature_relic")
    if rid in db.relics:
        out.append(("relic", "relic", rid, db.relics[rid]))
    for m in db.marks.values():
        if m.get("champion") == cid and m.get("power") in db.powers:
            key = "mark6" if int(m.get("stars", 3)) >= 6 else "mark3"
            out.append((key, "power", m["power"], db.powers[m["power"]]))
    for iid in db.champ_items.get(cid, []):
        out.append(("item:" + iid, "item", iid, db.items[iid]))
    return out


def supports(db, champ):
    ids = list(champ.get("support_cards", []) or [])
    for c in [champ["card"]] + forms(db, champ["card"]):
        ids += [x for x in db.support_of.get(c, []) if x not in ids]
    ids += [x for x in db.support_of.get(champ["id"], []) if x not in ids]
    return [i for i in ids if i in db.cards]


def deck_cards(db, champ):
    d = db.decks.get(champ.get("starter_deck"))
    if not d:
        return {}
    cards = d.get("cards", {})
    if isinstance(cards, list):
        out = {}
        for c in cards:
            out[c] = out.get(c, 0) + 1
        return out
    return dict(cards)


def without_gem(entry):
    """2-stars are "Gain 1 mana gem" plus a small themed perk: score the perk only."""
    out = dict(entry)
    abl = []
    for a in entry.get("abilities", []) or []:
        effs = [e for e in a.get("effects", []) or [] if not (isinstance(e, dict) and e.get("op") == "gain_gem")]
        if effs:
            abl.append(dict(a, effects=effs))
    out["abilities"] = abl
    return out


def audit(db, champ):
    """{"errors": [(key, msg)], "warnings": [...], "rows": [(key, id, verdict, why, text)]}"""
    plan = Plan(db, champ)
    cid = champ["id"]
    errors, warnings, rows = [], [], []

    def allowed(key):
        return (cid, key) in ALLOW

    fed = set()
    for key, kind, pid, entry in pieces(db, champ):
        if key == "star2":
            entry = without_gem(entry)
        h = hooks_of(db, entry)
        verdict, why = plan.fit(h)
        if key == "sig_item" and verdict == "MISFIT" and set(entry.get("keywords", [])) <= PROTECTIVE:
            verdict, why = "bucket", "keeps the champion alive"
        rows.append((key, pid, verdict, why, entry.get("text", "")))
        fed |= h.buckets
        if verdict == "MISFIT" and key == "sig_item" and not allowed(key):
            warnings.append((key, "sig_keyword: %s gives a keyword the plan doesn't use" % pid))
        elif verdict == "MISFIT" and not allowed(key):
            errors.append((key, "misfit: %s shares nothing with the plan" % pid))
        elif verdict == "bucket" and key.startswith(("star", "mark")) and not allowed(key):
            warnings.append((key, "loose: %s fits only through bucket %s" % (pid, why)))
    for sid in supports(db, champ):
        c = db.cards[sid]
        h = hooks_of(db, c)
        verdict, why = plan.fit(h)
        rows.append(("support", sid, verdict, why, c.get("text", "") or c.get("name", "")))
        if verdict == "MISFIT" and not allowed("support:" + sid):
            errors.append(("support:" + sid, "support_drift: %s shares nothing with the plan" % sid))
    deck = deck_cards(db, champ)
    total = fits = 0
    misfits = []
    for card_id, n in deck.items():
        c = db.cards.get(card_id)
        if not c or c.get("champion") or card_id in plan.own_cards:
            continue
        h = hooks_of(db, c)
        fed |= h.buckets
        verdict, why = plan.fit(h)
        total += n
        if verdict != "MISFIT":
            fits += n
        else:
            misfits.append(card_id)
    filler = sorted(c for c in deck if is_filler(db, plan, c))
    if filler and not allowed("deck"):
        errors.append(("deck", "deck_filler: the starting deck holds plain filler (%s)" %
                       ", ".join("%dx %s" % (deck[c], c.split(":")[-1]) for c in filler)))
    loose_rewards = sorted(c for c in champ.get("reward_cards", []) or [] if is_filler(db, plan, c))
    if loose_rewards and not allowed("reward_cards"):
        errors.append(("reward_cards", "reward_filler: reward_cards hold plain filler (%s)" %
                       ", ".join(c.split(":")[-1] for c in loose_rewards)))
    share = fits / total if total else 1.0
    rows.append(("deck", champ.get("starter_deck"), "%.0f%%" % (share * 100), ",".join(misfits), ""))
    if share < DECK_MIN and not allowed("deck"):
        errors.append(("deck", "deck_drift: %.0f%% of the starting deck fits (misfits: %s)" %
                       (share * 100, ", ".join(misfits))))
    for cid2 in plan.forms + plan.spells:
        fed |= hooks_of(db, db.cards[cid2]).buckets
    for b in sorted(plan.declared):
        if b not in fed and not allowed("bucket:" + b):
            errors.append(("bucket:" + b, "bucket_drift: nothing in the kit feeds %s" % b))
    return {"errors": errors, "warnings": warnings, "rows": rows, "plan": plan}


def dump(db, champ):
    a = audit(db, champ)
    p = a["plan"]
    print("=" * 100)
    print("%s  [%s / %s]  %s  buckets=%s" % (champ["id"], champ.get("region"), champ.get("playstyle"),
                                              ",".join(champ.get("themes", [])),
                                              ",".join(b.split(":")[-1] for b in champ.get("synergies", []))))
    print("  ", champ.get("description", ""))
    for f in p.forms:
        print("   FORM", f, "|", db.cards[f].get("text", ""))
    for s in p.spells:
        print("   SPELL", s, "|", db.cards[s].get("text", ""))
    print("   plan: tokens=%s counters=%s subtypes=%s kws=%s" % (
        sorted(t.split(":")[-1] for t in p.tokens), sorted(p.hooks.counters), sorted(p.hooks.subtypes),
        sorted(k.split(":")[-1] for k in p.special_keywords)))
    for key, pid, verdict, why, text in a["rows"]:
        print("   %-8s %-7s %s | %s  (%s)" % (key[:8], verdict, pid.split(":")[-1] if pid else "", text, why))
    for key, msg in a["errors"]:
        print("   !! " + msg)


def main(argv):
    db = Db()
    if "--dump" in argv:
        rest = [a for a in argv if not a.startswith("--")]
        for champ in db.champions.values():
            if not rest or any(r in champ["id"] for r in rest):
                dump(db, champ)
        return 0
    n_err = n_warn = 0
    for champ in db.champions.values():
        a = audit(db, champ)
        msgs = list(a["errors"]) + (list(a["warnings"]) if "--warnings" in argv else [])
        n_err += len(a["errors"])
        n_warn += len(a["warnings"])
        if msgs:
            print(champ["id"])
            for key, msg in msgs:
                print("   " + msg)
    print("%d champions, %d errors, %d warnings" % (len(db.champions), n_err, n_warn))
    return 1 if n_err else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
