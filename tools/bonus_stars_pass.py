"""Bonus stars that change how a champion plays (Thomas, 2026-12-06, gameplay overhaul).

Before this pass the five bonus stars of every constellation gave +2/+3 max Nexus, +15 gold, +2 healing and one
shared power (War Banner on 94 of 146). Thomas wanted them to have real impact, using the inspiration game's
constellations and community constellation ideas as a starting point (patterns only, all text original).

Each constellation keeps its five bonus nodes (ids, places, costs and prerequisites unchanged); their effects are
rewritten from the champion's own kit:

  Blessing Star  (after 2 stars)  Signature edge: an item on each of the champion's two key starting-deck cards (its
                                  champion spell when it has one in the deck, then its most-played cards of its main
                                  bucket), picked for the card type and the bucket.
  Bounty Star    (after 3 stars)  +2 rerolls and two run perks for the champion's main bucket (more card or power
                                  choices and cheaper shops, much cheaper shops, or better support champions).
  Discovery Star (after 4 stars)  Cards of the champion's second synergy bucket (the main one if it has one) that
                                  you gain in adventures arrive with that bucket's star item (unit, spell and, for
                                  equipment and landmark buckets, those types).
  Wonder Star    (after 5 stars)  A bucket power for the main bucket: a team keyword or a rule twist, active from the
                                  first round with no per-round limit.
  Legend Star    (after 6 stars)  A champion item for the champion's playstyle on your champion's cards, and the same
                                  item on every support champion that joins you.

Raised on 2026-12-24 (Thomas: "All star powers and bonues stars get buffs"): every number below went up, Blessing
gives two cards an item and Bounty two rerolls. Never lower them; enemies answer instead (docs/balance).

New content: content/base/items/bonus_stars.json (star items, archetype "bonus_star": never offered as random item
rewards) and content/base/powers/bonus_stars.json (Wonder powers, kind "bonus_star", weight 0, not universal).
The constellation files of every pack are edited in place by node id, so re-run this after any batch script that
rewrites constellations (roster_batchN, expansion1_batchN, beyond_batchN, balance_astralab.py, astralab_court.py)
and after a thread adds champion spells (the Blessing Star prefers them).

    python tools/bonus_stars_pass.py           # write
    python tools/bonus_stars_pass.py --check   # exit 1 if any constellation's bonus stars differ from this design
    python tools/bonus_stars_pass.py --report  # one line per champion
    python tools/bonus_stars_pass.py --pack-file <export.json>   # a pack export file (e.g. the Studio Champions pack)
"""
import collections
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "content")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import synergy_buckets  # noqa: E402  (card_buckets: the same card rules as src/content/synergies.gd)
import card_wording  # noqa: E402  (texts in the words tools/card_wording.py --fix gives them)

ITEMS_FILE = os.path.join(CONTENT, "base", "items", "bonus_stars.json")
POWERS_FILE = os.path.join(CONTENT, "base", "powers", "bonus_stars.json")
NODE_IDS = ("b_blessing", "b_bounty", "b_discovery", "b_wonder", "b_legends")
LEGEND_ID = "b_legends"   # the Legend node keeps its old id


# Thomas (2026-12-06): triggered draws keep a once-a-round limit (uncapped draws decked champions out).
ONCE = {"per_round": 1}


def _ab(trigger, effects, **extra):
    a = {"trigger": trigger, "effects": effects}
    a.update(extra)
    return a


def buff(target, p, h, duration="permanent"):
    return {"op": "buff", "target": target, "power": p, "health": h, "duration": duration}


def grant(target, kw, duration="permanent"):
    return {"op": "grant_keyword", "target": target, "keyword": kw, "duration": duration}


def _every(trigger, counter, n, effects):
    """Every nth time `trigger` happens, `effects` (a meter of the star's own, as in tools/star_dynamic)."""
    return [_ab(trigger, [{"op": "add_counter", "counter": counter, "amount": 1}]),
            _ab("counter_added", effects,
                conditions=[{"type": "compare", "left": {"counter_steps": counter, "every": n}, "op": ">=", "right": 1}])]


B = "base:syn_"

# ---------------------------------------------------------------- Wonder Star powers (one per main bucket)
WONDER = {
    "swarm": ("Teeming Sky", "When you summon an ally, grant all allies +1|+1 this round. Every 5th summon: Grant it for good.",
              [_ab("ally_summoned", [buff("all_allies", 1, 1, "round")])] + _every("ally_summoned", "bonus_teeming", 5, [buff("all_allies", 1, 1)]),
              "a sky of tiny lanterns swarming into a star"),
    "empower": ("Ever Rising", "Round End: Grant all allies +2|+1 and the units in your hand +1|+1.",
                [_ab("round_end", [buff("all_allies", 2, 1), {"op": "buff_hand", "cards": "hand_units", "power": 1, "health": 1}])],
                "a sapling of light growing out of a star"),
    "giants": ("Titan's Welcome", "Game Start: Gain 1 mana gem. Allies you summon that cost 5+ get Overwhelm, +3|+3 and make your costliest unit cost 1 less.",
               [_ab("game_start", [{"op": "gain_gem", "amount": 1}]),
                _ab("ally_summoned", [grant("event_unit", "overwhelm"), buff("event_unit", 3, 3),
                                      {"op": "reduce_cost", "cards": "costliest_hand_unit", "amount": 1}],
                    conditions=[{"type": "compare", "left": {"stat": "cost", "of": "event_unit"}, "op": ">=", "right": 5}])],
               "a giant's silhouette rising behind a mountain of stars"),
    "spells": ("Spellstorm", "When you cast a spell, deal 2 to the strongest enemy and grant your champions +1|+1.",
               [_ab("spell_cast", [{"op": "damage", "target": "strongest_enemy", "amount": 2}, buff("ally_champions", 1, 1)])],
               "a whirling storm of glowing runes"),
    "equipment": ("Starforged Arms", "When you equip an ally, grant it Overwhelm and +2|+2.",
                  [_ab("ally_equipped", [grant("event_unit", "overwhelm"), buff("event_unit", 2, 2)])],
                  "an anvil striking sparks shaped like stars"),
    "healing": ("Wellspring", "Allies you summon gain Lifesteal. Heal past full: 3 to the enemy Nexus, strongest ally +1|+1.",
                [_ab("ally_summoned", [grant("event_unit", "lifesteal")]),
                 _ab("nexus_overheals", [{"op": "damage", "target": "enemy_nexus", "amount": 3}, buff("strongest_ally", 1, 1)])],
                "a spring of red light overflowing a stone basin"),
    "bulwark": ("Unbroken Line", "Allies you summon gain Tough and +0|+1. When an ally blocks, grant it +2|+2.",
                [_ab("ally_summoned", [grant("event_unit", "tough"), buff("event_unit", 0, 1)]), _ab("ally_blocks", [buff("event_unit", 2, 2)])],
                "a row of tower shields glowing like stars"),
    "assault": ("Endless Charge", "Allies you summon gain Scout. When an ally strikes the enemy Nexus, deal 2 more and it gets +1|+1.",
                [_ab("ally_summoned", [grant("event_unit", "scout")]),
                 _ab("ally_strikes_nexus", [{"op": "damage", "target": "enemy_nexus", "amount": 2}, buff("event_unit", 1, 1)])],
                "a charging banner trailing comet fire"),
    "evasion": ("Veilwalk", "Round Start: Strongest ally gets Elusive, +2|+0 this round. First Nexus strike a round: draw 1.",
                [_ab("round_start", [grant("strongest_ally", "elusive", "round"), buff("strongest_ally", 2, 0, "round")]),
                 _ab("ally_strikes_nexus", [{"op": "draw", "amount": 1}], restriction=ONCE)],
                "a hooded shadow stepping through a veil of stars"),
    "removal": ("Falling Stars", "Round Start: Deal 3 to the strongest enemy. When an enemy dies, grant your strongest ally +2|+1.",
                [_ab("round_start", [{"op": "damage", "target": "strongest_enemy", "amount": 3}]),
                 _ab("enemy_dies", [buff("strongest_ally", 2, 1)])],
                "meteors falling on a dark battlefield"),
    "lockdown": ("Frozen Court", "Round Start: Frostbite the strongest enemy. Frostbite: 2 to the enemy Nexus, strongest ally +1|+1.",
                 [_ab("round_start", [{"op": "frostbite", "target": "strongest_enemy"}]),
                  _ab("enemy_frostbitten", [{"op": "damage", "target": "enemy_nexus", "amount": 2}, buff("strongest_ally", 1, 1)])],
                 "an ice throne under a frozen star"),
    "death": ("Restless Dead", "When an ally dies, grant your strongest ally +2|+1 and deal 2 to the enemy Nexus.",
              [_ab("ally_dies", [buff("strongest_ally", 2, 1), {"op": "damage", "target": "enemy_nexus", "amount": 2}])],
              "pale spirits rising from graves toward a star"),
    "engine": ("Endless Library", "Round Start: Foresee 2. When you create a card, it costs 1 less and your strongest ally gets +1|+1.",
               [_ab("round_start", [{"op": "foresee", "amount": 2}]),
                _ab("card_created", [{"op": "reduce_cost", "cards": "newest_hand_card", "amount": 1}, buff("strongest_ally", 1, 1)])],
               "an open book with pages turning into stars"),
    "discard": ("Ashen Pact", "When you discard a card, deal 2 to the enemy Nexus and grant your strongest ally +2|+1.",
                [_ab("card_discarded", [{"op": "damage", "target": "enemy_nexus", "amount": 2}, buff("strongest_ally", 2, 1)])],
                "a burning card crumbling into glowing ash"),
    "landmarks": ("Monument Ward", "Round Start: Advance your landmarks 1. When an allied countdown ends, grant all allies +2|+2.",
                  [_ab("round_start", [{"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1}]),
                   _ab("ally_countdown_completes", [buff("all_allies", 2, 2)])],
                  "a stone monument crowned with a star"),
    "thievery": ("Pilfered Stars", "When you steal a card or unit, grant all allies +2|+1 this round and, once a round, draw 1.",
                 [_ab("you_steal", [buff("all_allies", 2, 1, "round")]), _ab("you_steal", [{"op": "draw", "amount": 1}], restriction=ONCE)],
                 "a gloved hand plucking a star from the sky"),
}

# ---------------------------------------------------------------- Discovery Star items (per bucket, per card type)
# slot -> (name, text, fields); a bucket's items all share its look.
def unit(name, text, **f):
    return ("unit", name, text, f)


def spell(name, text, **f):
    return ("spell", name, text, f)


def kit(slot, name, text, **f):
    return (slot, name, text, f)


DISCOVERY = {
    "swarm": ([unit("Starling Pin", "When summoned: Grant your other allies +2|+1 this round.",
                    abilities=[_ab("on_summon", [buff("other_allies", 2, 1, "round")])]),
               spell("Swarm Sigil", "Also summon 2 Wisps, then grant all allies +1|+0 this round.",
                     effects=[{"op": "summon", "card": "base:wisp", "count": 2}, buff("all_allies", 1, 0, "round")])],
              "a brass pin shaped like a flock of tiny birds"),
    "empower": ([unit("Growing Star", "Round End: Grant me +2|+2.", abilities=[_ab("round_end", [buff("self", 2, 2)])]),
                 spell("Kindling Sigil", "Also grant your weakest ally +3|+3.", effects=[buff("weakest_ally", 3, 3)])],
                "a glowing seed sprouting a small star"),
    "giants": ([unit("Titan Seed", "+3|+3. Costs 1 less.", power=3, health=3, cost=-1),
                spell("Rootdeep Sigil", "Also reduce the cost of the costliest unit in your hand by 2.",
                      effects=[{"op": "reduce_cost", "cards": "costliest_hand_unit", "amount": 2}])],
               "a huge stone seed glowing with green light"),
    "spells": ([unit("Spellbound Charm", "When you cast a spell, grant me +1|+1.",
                     abilities=[_ab("spell_cast", [buff("self", 1, 1)])]),
                spell("Echoing Sigil", "Costs 1 less. Also deal 2 to the enemy Nexus.", cost=-1,
                      effects=[{"op": "damage", "target": "enemy_nexus", "amount": 2}])],
               "a ring of floating rune stones"),
    "equipment": ([unit("Quartermaster's Mark", "When summoned: Grant me +2|+2 and Tough.",
                        abilities=[_ab("on_summon", [buff("self", 2, 2), grant("self", "tough")])]),
                   spell("Tinker's Sigil", "Costs 1 less. Also grant your strongest ally +2|+2.", cost=-1,
                         effects=[buff("strongest_ally", 2, 2)]),
                   kit("equipment", "Starforged Edge", "+2|+2. Costs 1 less.", power=2, health=2, cost=-1)],
                  "a star-shaped smith's hammer mark"),
    "healing": ([unit("Mending Star", "+1|+1 and Lifesteal. When summoned: Heal your Nexus 3.", power=1, health=1, keywords=["lifesteal"],
                      abilities=[_ab("on_summon", [{"op": "heal", "target": "own_nexus", "amount": 3}])]),
                 spell("Mercy Sigil", "Also heal all allies and your Nexus 4.",
                       effects=[{"op": "heal", "target": "all_allies", "amount": 4}, {"op": "heal", "target": "own_nexus", "amount": 4}])],
                "a red crystal heart with a soft glow"),
    "bulwark": ([unit("Bulwark Star", "+1|+4 and Tough.", power=1, health=4, keywords=["tough"]),
                 spell("Aegis Sigil", "Also grant your weakest ally Barrier this round and +1|+2.",
                       effects=[grant("weakest_ally", "barrier", "round"), buff("weakest_ally", 1, 2)])],
                "a small round shield with a star boss"),
    "assault": ([unit("Charging Star", "Quick Attack. When I attack: Grant me +2|+1.", keywords=["quick_attack"],
                      abilities=[_ab("on_attack", [buff("self", 2, 1)])]),
                 spell("War Sigil", "Also grant all allies +2|+0 this round.", effects=[buff("all_allies", 2, 0, "round")])],
                "a spearhead blazing like a comet"),
    "evasion": ([unit("Shadowstep Star", "+2|+1. When I strike the enemy Nexus: Draw 1 (once each round).", power=2, health=1,
                      abilities=[_ab("on_nexus_strike", [{"op": "draw", "amount": 1}], restriction=ONCE)]),
                 spell("Veil Sigil", "Also grant your strongest ally Elusive and +2|+0 this round.",
                       effects=[grant("strongest_ally", "elusive", "round"), buff("strongest_ally", 2, 0, "round")])],
                "a dark hooded cloak clasp with a star"),
    "removal": ([unit("Hunter's Star", "When summoned: Deal 3 to the weakest enemy.",
                      abilities=[_ab("on_summon", [{"op": "damage", "target": "weakest_enemy", "amount": 3}])]),
                 spell("Ruin Sigil", "Also deal 3 to the strongest enemy.", effects=[{"op": "damage", "target": "strongest_enemy", "amount": 3}])],
                "a hunter's arrowhead trailing starfire"),
    "lockdown": ([unit("Rime Star", "+1|+1. When summoned: Frostbite the strongest enemy.", power=1, health=1,
                       abilities=[_ab("on_summon", [{"op": "frostbite", "target": "strongest_enemy"}])]),
                  spell("Binding Sigil", "Also deal 2 to the weakest enemy and Stun it.",
                        effects=[{"op": "stun", "target": "weakest_enemy"}, {"op": "damage", "target": "weakest_enemy", "amount": 2}])],
                 "a frozen chain wrapped around a star"),
    "death": ([unit("Grave Star", "Last Breath: Summon a Wisp and grant your strongest ally +2|+1.", keywords=["last_breath"],
                    abilities=[_ab("on_death", [{"op": "summon", "card": "base:wisp"}, buff("strongest_ally", 2, 1)])]),
               spell("Soul Sigil", "Also revive your most recently dead ally as Ephemeral and grant your strongest ally +1|+1.",
                     effects=[{"op": "revive", "count": 1, "ephemeral": True}, buff("strongest_ally", 1, 1)])],
              "a pale lantern hanging from a grave marker"),
    "engine": ([unit("Scholar's Star", "+1|+1. When summoned: Foresee 1 and draw 1 (once each round).", power=1, health=1,
                     abilities=[_ab("on_summon", [{"op": "foresee", "amount": 1}, {"op": "draw", "amount": 1}], restriction=ONCE)]),
                spell("Insight Sigil", "Costs 1 less. Also draw 1 and Foresee 1.", cost=-1, effects=[{"op": "draw", "amount": 1}, {"op": "foresee", "amount": 1}])],
               "a scholar's quill writing a star"),
    "discard": ([unit("Ember Star", "When summoned: Discard your cheapest card, then deal 3 to the enemy Nexus.",
                      abilities=[_ab("on_summon", [{"op": "discard", "amount": 1, "pick": "cheapest"},
                                                   {"op": "damage", "target": "enemy_nexus", "amount": 3}])]),
                 spell("Ash Sigil", "Also the enemy discards the top 4 cards of their deck.", effects=[{"op": "mill", "amount": 4, "side": "enemy"}])],
                "a smouldering card edge glowing with embers"),
    "landmarks": ([unit("Mason's Star", "+1|+2. When summoned: Advance your landmarks 1.", power=1, health=2,
                        abilities=[_ab("on_summon", [{"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1}])]),
                   spell("Keystone Sigil", "Also advance your landmarks 1 and grant all allies +1|+0.",
                         effects=[{"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1}, buff("all_allies", 1, 0)]),
                   kit("landmark", "Cornerstar", "Countdown 1 less. When played: Grant all allies +1|+1.", countdown=-1,
                       abilities=[_ab("on_play", [buff("all_allies", 1, 1)])])],
                  "a carved keystone with a star in its face"),
    "thievery": ([unit("Cutpurse Star", "+1|+1. When summoned: Filch 1 from the enemy deck.", power=1, health=1,
                       abilities=[_ab("on_summon", [{"op": "steal_card", "from": "deck", "amount": 1}])]),
                  spell("Pilfer Sigil", "Costs 1 less. Also Filch 1 from the enemy deck.", cost=-1, effects=[{"op": "steal_card", "from": "deck", "amount": 1}])],
                 "a small coin purse spilling stars"),
}

# ---------------------------------------------------------------- Legend Star champion items (per playstyle)
LEGEND = {
    "aggro": ("Vanguard Star", "+3|+2, Quick Attack and Overwhelm.", dict(power=3, health=2, keywords=["quick_attack", "overwhelm"]),
              "a burning vanguard banner topped with a star"),
    "midrange": ("Captain's Star", "+3|+3. When summoned: Grant your other allies +2|+1.",
                 dict(power=3, health=3, abilities=[_ab("on_summon", [buff("other_allies", 2, 1)])]), "a captain's star-shaped medal"),
    "control": ("Warden's Star", "+2|+5 and Tough. When summoned: Frostbite the strongest enemy.",
                dict(power=2, health=5, keywords=["tough"], abilities=[_ab("on_summon", [{"op": "frostbite", "target": "strongest_enemy"}])]),
                "a warden's key ring with a cold blue star"),
    "combo": ("Schemer's Star", "+1|+2. Costs 1 less. When summoned: Draw 1 (once each round).",
              dict(power=1, health=2, cost=-1, abilities=[_ab("on_summon", [{"op": "draw", "amount": 1}], restriction=ONCE)]), "a folded letter sealed with a star"),
    "tempo": ("Duelist's Star", "+2|+3, Challenger and Quick Attack.", dict(power=2, health=3, keywords=["challenger", "quick_attack"]),
              "two crossed rapiers under a star"),
    "ramp": ("Colossus Star", "+5|+5 and Overwhelm.", dict(power=5, health=5, keywords=["overwhelm"]), "a giant's crown with a star jewel"),
}

# ---------------------------------------------------------------- Blessing Star: existing items for the key card
BLESS_UNIT = {
    "assault": ["base:item_swift_greaves", "base:item_duelists_ribbon"], "evasion": ["base:item_gale_boots", "base:item_swift_greaves"],
    "bulwark": ["base:item_ward_charm", "base:item_padded_vest"], "healing": ["base:item_blood_thorn", "base:item_ward_charm"],
    "swarm": ["base:item_lantern_wisp", "base:item_hasty_boots"], "death": ["base:item_last_gift", "base:item_cinder_soul"],
    "empower": ["base:item_blood_bandage", "base:item_giants_pulse"], "giants": ["base:item_ram_plating", "base:item_lean_build"],
    "removal": ["base:item_ember_heart", "base:item_duelists_ribbon"], "lockdown": ["base:item_spellward_charm", "base:item_ward_charm"],
    "engine": ["base:item_last_gift", "base:item_lean_build"], "discard": ["base:item_scrappers_glove", "base:item_last_gift"],
    "thievery": ["base:item_ink_stain", "base:item_gale_boots"], "equipment": ["base:item_duelists_ribbon", "base:item_ward_charm"],
    "landmarks": ["base:item_padded_vest", "base:item_lean_build"], "spells": ["base:item_spellward_charm", "base:item_lean_build"],
}
BLESS_SPELL = {
    "spells": ["base:item_echo_rune", "base:item_thrift_rune"], "removal": ["base:item_spark_rune", "base:item_echo_rune"],
    "lockdown": ["base:item_rime_rune", "base:item_thrift_rune"], "engine": ["base:item_insight_rune", "base:item_thrift_rune"],
    "healing": ["base:item_mending_rune", "base:item_thrift_rune"], "assault": ["base:item_spark_rune", "base:item_thrift_rune"],
    "discard": ["base:item_insight_rune", "base:item_thrift_rune"],
}
BLESS_SPELL_DEFAULT = ["base:item_thrift_rune", "base:item_insight_rune"]
BLESSED_CARDS = 2   # how many of the champion's key cards start with an item
BLESS_OTHER = {"equipment": ["base:item_masterwork", "base:item_tempered"], "landmark": ["base:item_quick_gears", "base:item_surveyors_stake"]}

# ---------------------------------------------------------------- Bounty Star perks (by main bucket)
BOUNTY = {
    "card_options": ["engine", "spells", "discard", "thievery", "removal"],
    "power_options": ["assault", "evasion", "empower", "lockdown"],
    "shop_discount": ["equipment", "giants", "landmarks", "bulwark"],
    "support_options": ["swarm", "death", "healing"],
}
BOUNTY_VALUES = {"card_options": {"card_options": 1, "shop_discount": 15}, "power_options": {"power_options": 1, "shop_discount": 15},
                 "shop_discount": {"shop_discount": 35, "item_options": 1}, "support_options": {"support_options": 1, "support_item_bonus": 2}}
BOUNTY_REROLLS = 2


def wonder_id(b):
    return f"base:bonus_wonder_{b}"


def item_id(b, slot):
    return f"base:bonus_item_{b}_{slot}"


def legend_id(style):
    return f"base:bonus_legend_{style}"


SLOT_LOOK = {"unit": "%s", "spell": "a round glowing rune sigil carved with the image of %s",
             "equipment": "a gleaming weapon fitting engraved with %s", "landmark": "a small stone keystone engraved with %s"}


def looks():
    """Picture prompts' subjects for the new items and powers: {(kind, id): look} (tools/bonus_stars_art.py)."""
    out = {}
    for b, (entries, look) in DISCOVERY.items():
        for slot, *_ in entries:
            out[("items", item_id(b, slot))] = SLOT_LOOK[slot] % look
    for style, (*_, look) in LEGEND.items():
        out[("items", legend_id(style))] = look
    for b, (*_, look) in WONDER.items():
        out[("powers", wonder_id(b))] = look
    return out


def build_items():
    out = []
    for b, (entries, look) in DISCOVERY.items():
        for slot, name, text, f in entries:
            it = {"id": item_id(b, slot), "name": name, "rarity": "epic", "applies_to": [slot], "archetype": "bonus_star",
                  "text": text}
            it.update(f)
            out.append(it)
    for style, (name, text, f, look) in LEGEND.items():
        it = {"id": legend_id(style), "name": name, "rarity": "legendary", "applies_to": ["champion"], "archetype": "bonus_star",
              "text": text}
        it.update(f)
        out.append(it)
    return [card_wording.reword(it, "items") for it in out]


def build_powers():
    out = []
    for b, (name, text, abilities, look) in WONDER.items():
        out.append({"id": wonder_id(b), "name": name, "rarity": "legendary", "kind": "bonus_star", "weight": 0, "text": text,
                    "abilities": abilities})
    return [card_wording.reword(e, "powers") for e in out]


# ---------------------------------------------------------------- loading
def pack_dirs():
    return [os.path.join(CONTENT, "base")] + sorted(glob.glob(os.path.join(CONTENT, "packs", "*")))


def kind_files(pack, kind):
    out = []
    if os.path.exists(os.path.join(pack, kind + ".json")):
        out.append(os.path.join(pack, kind + ".json"))
    return out + sorted(glob.glob(os.path.join(pack, kind, "*.json")))


def load_all(kind):
    out = {}
    for pack in pack_dirs():
        for f in kind_files(pack, kind):
            with open(f, encoding="utf-8") as fh:
                for e in json.load(fh).get(kind, []):
                    out[e["id"]] = e
    return out


def short(bucket_id):
    return bucket_id.split("syn_", 1)[-1]


def slot_of(card):
    if card.get("type") == "unit" and card.get("champion"):
        return "champion"
    return card.get("type", "")


def key_cards(champ, decks, cards, synergies, main):
    """The champion's key starting-deck cards, best first: its champion spell when the deck holds one, then its other
    non-champion cards (those that fit its main bucket first, then the most-played, the costliest, the id)."""
    deck = decks.get(champ.get("starter_deck", ""), {})
    counts = deck.get("cards", {})
    champ_card = champ.get("card", "")
    own = [cid for cid in sorted(counts) if cards.get(cid, {}).get("champion_spell_of") == champ_card][:1]
    ranked = []
    for cid, n in counts.items():
        c = cards.get(cid)
        if c is None or cid in own or c.get("champion") or slot_of(c) not in ("unit", "spell", "equipment", "landmark"):
            continue
        fits = main in synergy_buckets.card_buckets(c, synergies)
        ranked.append((not fits, -n, -int(c.get("cost", 0)), cid))
    ranked.sort()
    return own + [r[3] for r in ranked]


def blessing_item(card, main, items, taken):
    slot = slot_of(card)
    if slot == "unit":
        options = BLESS_UNIT.get(main, []) + ["base:item_whetstone"]
    elif slot == "spell":
        options = BLESS_SPELL.get(main, BLESS_SPELL_DEFAULT) + BLESS_SPELL_DEFAULT
    else:
        options = BLESS_OTHER.get(slot, [])
    for it in options:
        if it in items and slot in items[it].get("applies_to", []) and it not in taken:
            return it
    return ""


def deck_buckets(champ, decks, cards, synergies):
    """For champions with no "synergies" (studio-made ones): the two buckets most of their starting deck fits."""
    tally = collections.Counter()
    for cid, n in decks.get(champ.get("starter_deck", ""), {}).get("cards", {}).items():
        if cid in cards and not cards[cid].get("champion"):
            for b in synergy_buckets.card_buckets(cards[cid], synergies):
                tally[b] += n
    return [b for b, _ in sorted(tally.items(), key=lambda kv: (-kv[1], kv[0]))[:2]]


def pack_file(path, write=True):
    """Applies the design to a pack export file ({"content": {...}}, e.g. the Studio Champions pack). Returns the
    number of changed nodes."""
    with open(path, encoding="utf-8") as fh:
        doc = json.load(fh)
    content = doc["content"]
    as_dict = lambda v: v if isinstance(v, dict) else {e["id"]: e for e in v}
    champs, decks, cards = load_all("champions"), load_all("decks"), load_all("cards")
    champs.update(as_dict(content.get("champions", {})))
    decks.update(as_dict(content.get("decks", {})))
    cards.update(as_dict(content.get("cards", {})))
    synergies, items = load_all("synergies"), load_all("items")
    for it in build_items():
        items[it["id"]] = it
    cons = content.get("constellations", {})
    changed = 0
    for con in (cons.values() if isinstance(cons, dict) else cons):
        champ = champs.get(con.get("champion"))
        if champ is None:
            continue
        plan = design(champ, decks, cards, synergies, items)
        for n in con.get("nodes", []):
            if n.get("kind") != "star" and n["id"] in plan and n.get("effect") != plan[n["id"]]:
                n["effect"] = plan[n["id"]]
                changed += 1
    if write and changed:
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(doc, fh, ensure_ascii=False, indent=2, sort_keys=True)  # the studio export layout
    return changed


def design(champ, decks, cards, synergies, items):
    """The five bonus-node effects for one champion: {node id: (effect, text)}."""
    buckets = [b for b in champ.get("synergies", []) if b in synergies] or deck_buckets(champ, decks, cards, synergies) \
        or ["base:syn_engine"]
    main = short(buckets[0])
    second = short(buckets[1]) if len(buckets) > 1 else main
    style = champ.get("playstyle", "midrange") if champ.get("playstyle") in LEGEND else "midrange"
    out = {}
    # Blessing
    pairs = []
    for kc in key_cards(champ, decks, cards, synergies, buckets[0]):
        taken = {pair.get("item") for e in champ.get("level_rewards", []) for pair in e.get("reward", {}).get("items", [])
                 if pair.get("card") == kc}
        bi = blessing_item(cards[kc], main, items, taken)
        if bi:
            pairs.append({"card": kc, "item": bi})
        if len(pairs) == BLESSED_CARDS:
            break
    out["b_blessing"] = {"items": pairs} if pairs else {"perks": {"card_options": 2}}
    # Bounty
    perk = next((k for k, v in BOUNTY.items() if main in v), "card_options")
    eff = {"rerolls": BOUNTY_REROLLS, "perks": dict(BOUNTY_VALUES[perk])}
    out["b_bounty"] = eff
    # Discovery
    entries = [{"bucket": B + second, "item": item_id(second, slot)} for slot, *_ in DISCOVERY[second][0]]
    out["b_discovery"] = {"acquire_items": entries}
    # Wonder
    out["b_wonder"] = {"powers": [wonder_id(main)]}
    # Legend
    legend = {"support_items": [legend_id(style)]}
    if champ.get("card") in cards:
        legend["items"] = [{"card": champ["card"], "item": legend_id(style)}]
    out[LEGEND_ID] = legend
    return out


def constellation_files():
    out = []
    for pack in pack_dirs():
        out += kind_files(pack, "constellations")
    return out


def run(write=True):
    champs = load_all("champions")
    decks = load_all("decks")
    cards = load_all("cards")
    synergies = load_all("synergies")
    items = load_all("items")
    for it in build_items():
        items[it["id"]] = it
    changed, report, missing = 0, [], []
    for f in constellation_files():
        with open(f, encoding="utf-8") as fh:
            raw = fh.read()
        doc = json.loads(raw)
        lines = raw.splitlines()
        indent = (len(lines[1]) - len(lines[1].lstrip(" "))) if len(lines) > 1 else 1
        ascii_only = "\\u" in raw
        dirty = False
        for con in doc.get("constellations", []):
            if con.get("set"):
                continue   # a spare star set gets its bonus stars from tools/star_sets.py
            champ = champs.get(con.get("champion"))
            if champ is None:
                missing.append(con["id"])
                continue
            plan = design(champ, decks, cards, synergies, items)
            for n in con.get("nodes", []):
                if n.get("kind") == "star" or n["id"] not in plan:
                    continue
                if n.get("effect") != plan[n["id"]]:
                    n["effect"] = plan[n["id"]]
                    dirty = True
                    changed += 1
            report.append((con["id"], plan))
        if dirty and write:
            # keep each file's own layout so the diff shows only the changed stars
            with open(f, "w", encoding="utf-8") as fh:
                fh.write(json.dumps(doc, indent=indent or None, ensure_ascii=ascii_only) + ("\n" if raw.endswith("\n") else ""))
    return changed, report, missing


LOOKS_FILE = os.path.join(ROOT, "tools", "art", "power_looks.json")


def write_looks():
    """Adds the new items' and powers' picture subjects to tools/art/power_looks.json (make_art_list.py reads it)."""
    with open(LOOKS_FILE, encoding="utf-8") as fh:
        data = json.load(fh)
    for (_, id_), look in looks().items():
        data[id_] = look
    with open(LOOKS_FILE, "w", encoding="utf-8") as fh:
        json.dump(data, fh, indent=1, ensure_ascii=False)
        fh.write("\n")


def write_content():
    for path, kind, entries in ((ITEMS_FILE, "items", build_items()), (POWERS_FILE, "powers", build_powers())):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as fh:
            json.dump({"schema_version": 1, kind: entries}, fh, indent=1, ensure_ascii=False)
            fh.write("\n")


def content_matches():
    for path, kind, entries in ((ITEMS_FILE, "items", build_items()), (POWERS_FILE, "powers", build_powers())):
        if not os.path.exists(path):
            return False
        with open(path, encoding="utf-8") as fh:
            if json.load(fh).get(kind) != entries:
                return False
    return True


def main():
    if "--check" in sys.argv:
        changed, _, missing = run(write=False)
        ok = changed == 0 and content_matches() and not missing
        print(f"{changed} bonus nodes differ from the design; content files {'match' if content_matches() else 'differ'}")
        sys.exit(0 if ok else 1)
    if "--pack-file" in sys.argv:
        path = sys.argv[sys.argv.index("--pack-file") + 1]
        print(f"{pack_file(path)} bonus nodes changed in {path}")
        return
    if "--report" in sys.argv:
        _, report, _ = run(write=False)
        for cid, plan in report:
            print(cid, "| bless", *[f"{b['card']} {b['item']}" for b in plan["b_blessing"].get("items", [])], "| bounty", plan["b_bounty"]["perks"],
                  "| disc", plan["b_discovery"]["acquire_items"][0]["bucket"], "| wonder", plan["b_wonder"]["powers"][0],
                  "| legend", plan[LEGEND_ID]["support_items"][0])
        return
    write_content()
    write_looks()
    changed, report, missing = run(write=True)
    print(f"wrote {len(build_items())} items, {len(build_powers())} powers; {changed} bonus nodes changed on {len(report)} constellations")
    if missing:
        print("constellations of unknown champions:", missing)
    combos = collections.Counter(json.dumps([p["b_wonder"], p["b_discovery"], p[LEGEND_ID]["support_items"]], sort_keys=True) for _, p in report)
    print(f"{len(combos)} different Discovery/Wonder/Legend mixes")


if __name__ == "__main__":
    main()
