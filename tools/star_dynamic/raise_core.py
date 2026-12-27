"""Words for tools/star_dynamic/raise_a.py and raise_b.py: a clause of a star written once, so that its text and what it
does can't differ.

    champion("hellbreak:sol", s5=at("The bar door swings open", body("hunter_for_hire")))
    -> star 5 gains "Round Start: The bar door swings open: summon a Hunter for Hire."

    at(says, *effects)                     Round Start            dusk(says, *effects)    Round End
    on("ally_attacks", says, *effects, who="hunter")              when something happens (WHEN; who: a subtype, a keyword or "champion")
    every(3, "Forge", "garn_steam", says, *effects)               every 3rd time a counter goes up (one that add_counter raises)
    tally(3, "ally_attacks", says, *effects, who=...)             the same for something nobody counts yet (its own meter)

An effect is a function of the champion's pack that gives (words, ability); names of cards and keywords are looked up in
that pack first, then in the base game.
"""
from star_dynamic.core import *  # noqa: F401,F403
from star_dynamic.core import A, FOE, M, P, RE, RS, buff, card_sub, dmg, draw, drain, full, gem, has_kw, heal, is_champ, kw, op, step, stun, summon, temp, tkw
import star_rewrite
from star_rewrite import N, cmp

RAISE = {}
_LISTS = {}
WHEN = {
    "ally_attacks": "%s attacks", "ally_blocks": "%s blocks", "ally_dies": "%s dies", "ally_kills": "%s kills a unit",
    "ally_strikes_nexus": "%s strikes the enemy Nexus", "ally_survives_damage": "%s survives damage", "ally_summoned": "you summon %s",
    "ally_equipped": "you equip %s", "enemy_dies": "an enemy dies", "enemy_attacks": "an enemy attacks", "spell_cast": "you cast a spell",
    "nexus_damaged": "your Nexus takes damage", "enemy_plays": "your opponent plays a card", "card_discarded": "you discard a card",
    "ally_barrier_breaks": "%s loses its Barrier", "you_capture": "you capture an enemy", "champion_levels_up": "your champion levels up",
    "ally_grafted": "you Graft", "signature_move": "your champion uses its Signature Move", "knot_played": "you play a Knot",
    "regalia_claimed": "you claim the Regalia", "ally_countdown_completes": "an allied countdown ends", "ally_wins_duel": "%s wins a duel",
    "mask_shatters": "one of your Masks shatters", "ally_joins": "a unit crosses over to you", "you_steal": "you take a unit",
    "gambit_pays": "one of your Gambits comes true", "partners_join": "Partners join", "card_rewritten": "you Rewrite a card",
    "card_created": "you create a card", "balloon_pops": "a Balloon pops", "ally_recurs": "%s Recurs", "ally_refuses_death": "%s refuses to die",
    "ally_throws": "an ally throws its equipment", "enemy_frostbitten": "you Frostbite an enemy", "you_invert": "you Invert a unit",
    "snare_sprung": "a Snare springs", "spot_springs": "your Spot springs", "on_beat": "you play a card On the Beat",
    "ally_unveils": "an ally unveils", "foreseen": "you Foresee", "ally_coalesces": "Kindred wake", "card_played": "you play a card",
    "card_tumbles": "a Domino falls again", "enemy_draws": "your opponent draws a card", "talisman_rolled": "you use a Talisman",
}


def _find(kind, name, pack):
    if kind not in _LISTS:
        _LISTS[kind] = star_rewrite._load(kind)
    for i in ([name] if ":" in name else [pack + ":" + name, name, "base:" + name, "expansion1:" + name]):
        if i in _LISTS[kind]:
            return i, _LISTS[kind][i]
    raise KeyError("no %s called %s for %s" % (kind, name, pack))


def _an(name):
    return ("an " if name[0] in "AEIOU" else "a ") + name


def _nth(n):
    return "%d%s" % (n, {2: "nd", 3: "rd"}.get(n, "th"))


def _stats(p, h):
    return ("%+d|%+d" % (p, h)).replace("+-", "-") if p >= 0 and h >= 0 else "-%d|-%d" % (-p, -h)


def _group(who, pack):
    """("your Hunters", filter for the effect, condition for the trigger, "a Hunter")"""
    if who is None:
        return "your allies", {}, None, "an ally"
    if who == "champion":
        return "your champions", None, is_champ(), "your champion"
    try:
        i, s = _find("subtypes", who, pack)
        return "your " + s["plural"], {"with_subtype": i}, card_sub(i), _an(s["name"])
    except KeyError:
        i, k = _find("keywords", who, pack)
        return "your allies with " + k["name"], {"with_keyword": i}, has_kw(i), "an ally with " + k["name"]


# ---------- effects ----------

def body(card, n=1):
    def f(pack):
        i, c = _find("cards", card, pack)
        return ("summon %s" % _an(c["name"]) if n == 1 else "summon %d of %s" % (n, c["name"])), summon(i, n if n > 1 else None)
    return f


def team(p, h, who=None):
    def f(pack):
        words, only, _, _ = _group(who, pack)
        return "%s get %s" % (words, _stats(p, h)), buff("ally_champions" if only is None else "all_allies", p, h, **(only or {}))
    return f


def best(p, h):
    return lambda pack: ("your strongest ally gets " + _stats(p, h), buff("strongest_ally", p, h))


def least(p, h):
    return lambda pack: ("your weakest ally gets " + _stats(p, h), buff("weakest_ally", p, h))


def it(p, h):
    return lambda pack: ("it gets " + _stats(p, h), buff("event_unit", p, h))


def gives(keyword, who=None, now=False):
    """Your allies get a keyword (now: this round only)."""
    def f(pack):
        words, only, _, _ = _group(who, pack)
        i, k = _find("keywords", keyword, pack)
        return "%s get %s%s" % (words, k["name"], " this round" if now else ""), (tkw if now else kw)("ally_champions" if only is None else "all_allies", i, **(only or {}))
    return f


def it_gives(keyword):
    def f(pack):
        i, k = _find("keywords", keyword, pack)
        return "it gets " + k["name"], kw("event_unit", i)
    return f


def best_gives(keyword, now=False):
    def f(pack):
        i, k = _find("keywords", keyword, pack)
        return "your strongest ally gets %s%s" % (k["name"], " this round" if now else ""), (tkw if now else kw)("strongest_ally", i)
    return f


def sweep(n):
    return lambda pack: ("deal %d to all enemies" % n, dmg("all_enemies", n))


def hit(n):
    return lambda pack: ("deal %d to the strongest enemy" % n, dmg("strongest_enemy", n))


def pick_off(n):
    return lambda pack: ("deal %d to the weakest enemy" % n, dmg("weakest_enemy", n))


def back(n):
    return lambda pack: ("deal %d to it" % n, dmg("event_unit", n))


def face(n):
    return lambda pack: ("deal %d to the enemy Nexus" % n, dmg("enemy_nexus", n))


def sip(n):
    return lambda pack: ("drain %d from the enemy Nexus" % n, drain("enemy_nexus", n))


def mend(n):
    return lambda pack: ("heal your Nexus %d" % n, heal("own_nexus", n))


def nurse(n):
    return lambda pack: ("heal all allies %d" % n, heal("all_allies", n))


def sap(p, h=0):
    return lambda pack: ("the strongest enemy gets -%d|-%d" % (p, h), buff("strongest_enemy", -p, -h))


def dull(p, h=0):
    return lambda pack: ("all enemies get -%d|-%d" % (p, h), buff("all_enemies", -p, -h))


def falter(p):
    return lambda pack: ("it gets -%d|-0 this round" % p, temp("event_unit", -p, 0))


def freeze(pack):
    return "Stun the strongest enemy", stun("strongest_enemy")


def cards(n):
    return lambda pack: ("draw %d" % n, draw(n))


def mana(n):
    return lambda pack: ("refill %d mana" % n, op("refill_mana", amount=n))


def gems(n):
    return lambda pack: ("gain %d mana gem%s" % (n, "s" if n > 1 else ""), gem(n))


def hand(p, h):
    return lambda pack: ("the units in your hand get " + _stats(p, h), op("buff_hand", cards="hand_units", power=p, health=h))


def restock(card, n):
    def f(pack):
        i, c = _find("cards", card, pack)
        return "shuffle %d of %s into your deck" % (n, c["name"]), op("shuffle_into_deck", card=i, count=n, side="own")
    return f


AT_FOES = ("all_enemies", "strongest_enemy", "weakest_enemy")


def _run(effects, pack):
    done = [e(pack) for e in effects]
    words = [w for w, _ in done]
    text = words[0] if len(words) == 1 else ", ".join(words[:-1]) + " and " + words[-1]
    abilities = [a for _, a in done]
    only_foes = all(a.get("target") in AT_FOES for a in abilities)
    return text, abilities, only_foes


def _conds(*cs):
    cs = [c for c in cs if c is not None]
    return None if not cs else cs[0] if len(cs) == 1 else cs


# ---------- clauses ----------

def refill(says, card, n=12, left=12):
    """For champions who draw so much that they lose with a full Nexus because their deck is empty."""
    def f(pack):
        words, ability = restock(card, n)(pack)
        return P("Round End: With %d or fewer cards in your deck, %s: %s." % (left, says, words.replace("into your deck", "into it")), RE(ability, cond=cmp(N("deck"), "<=", left)))
    return f


def thick_walls(says, n):
    """For champions beaten by a storm of small hits on their Nexus, too fast for healing to answer."""
    def f(pack):
        return P("Game Start: %s: your Nexus takes %d less damage from each hit." % (says, n), GS(rule("nexus", "tough", n)))
    return f


def at(says, *effects, start=True, cond=None, given=""):
    """given: the condition in words, "with 3 or fewer allies" (cond holds it)."""
    def f(pack):
        text, abilities, foes = _run(effects, pack)
        return P("%s: %s%s: %s." % ("Round Start" if start else "Round End", (given[0].upper() + given[1:] + ", " + says[0].lower() + says[1:]) if given else says, "", text),
                 (RS if start else RE)(*abilities, cond=_conds(cond, FOE if foes else None)))
    return f


def dusk(says, *effects, **kwargs):
    return at(says, *effects, start=False, **kwargs)


def on(trigger, says, *effects, who=None, cond=None):
    def f(pack):
        text, abilities, foes = _run(effects, pack)
        _, _, only, one = _group(who, pack)
        what = WHEN[trigger] % one if "%s" in WHEN[trigger] else WHEN[trigger]
        return P("When %s, %s: %s." % (what, says, text), A(trigger, *abilities, cond=_conds(only, cond, FOE if foes else None)))
    return f


def every(n, what, counter, says, *effects):
    def f(pack):
        text, abilities, foes = _run(effects, pack)
        return P("Every %s %s, %s: %s." % (_nth(n), what, says, text), A("counter_added", *abilities, cond=_conds(step(counter, n), FOE if foes else None)))
    return f


def tally(n, what, trigger, name, says, *effects, who=None):
    """A meter of the clause's own: `what` says what is counted ("block", "Hunter to attack")."""
    def f(pack):
        text, abilities, _ = _run(effects, pack)
        _, _, only, _ = _group(who, pack)
        return P("Every %s %s, %s: %s." % (_nth(n), what, says, text), *M(trigger, name, n, *abilities, cond=only))
    return f


def champion(who, **stars):
    """who: "<pack>:<name>" of the champion id "<pack>:champ_<name>"; s1..s6: a clause or a list of them."""
    pack, name = who.split(":")
    mine = RAISE.setdefault("%s:champ_%s" % (pack, name), {})
    for s, clauses in stars.items():
        done = [c(pack) for c in (clauses if isinstance(clauses, list) else [clauses])]
        if int(s[1]) in mine:  # raise_c.py adds to what raise_a.py or raise_b.py gave
            done.insert(0, mine[int(s[1])])
        mine[int(s[1])] = P(" ".join(p.text for p in done), *[a for p in done for a in p.abilities])


# {(champion id, 2 or 3): {star: P}}: the same for the spare star sets, read by tools/star_sets.py
SPARE = {}


def spare(who, number, **stars):
    pack, name = who.split(":")
    mine = SPARE.setdefault(("%s:champ_%s" % (pack, name), number), {})
    for s, clauses in stars.items():
        done = [c(pack) for c in (clauses if isinstance(clauses, list) else [clauses])]
        if int(s[1]) in mine:
            done.insert(0, mine[int(s[1])])
        mine[int(s[1])] = P(" ".join(p.text for p in done), *[a for p in done for a in p.abilities])
