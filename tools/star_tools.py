"""2-star tools that improve instead of stacking (uniqueness report direction 4; Thomas, 2026-12-10: "do 1 and 4").

Most 2-stars were "Game Start: Gain 1 mana gem and create a <card> in hand" (or "... summon a <card>"): a one-off card
that made the 2-stars blur together and did nothing after the first round. This pass, applied by tools/star_rewrite.py
after tools/star_openers.py, turns each of them into a tool that comes back every round and never clogs the hand:

  create  Round Start: create the card; if you already hold one, that copy gets better instead (a unit +1|+1, any
          other card 1 cheaper while it costs more than 0). Engine: create's improve_cost/improve_power/improve_health.
  summon  Round Start: summon the unit; if you already have one on your board, each copy there gets +1|+1 instead.
          Engine: summon's improve_power/improve_health.

The mana gem stays at Game Start. Never weaker than before (the old Game Start card still arrives in Round 1). Landmarks, counts above one, extra effects and champions listed in KEEP are left alone.

    python tools/star_tools.py      # list what would change (star_rewrite.py applies it)
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from star_rewrite import (A, GS, RS, S, gem, kw, buff, rule, op, cmp, N, _load)  # noqa: E402

# champion id -> reason: 2-stars that stay one-off cards (tools/star_audit.py hand_clog: the champion's own forms
# already make that card every round, so a recurring maker would only add copies).
_FORMS_MAKE_IT = "its forms already make this card every round"
KEEP = {
    "astra_elight:champ_benedikt": _FORMS_MAKE_IT, "beyond:champ_ragna": _FORMS_MAKE_IT,
    "expansion1:champ_orrin": _FORMS_MAKE_IT, "expansion1:champ_tharald": _FORMS_MAKE_IT,
    "forgotten:champ_drystan": _FORMS_MAKE_IT, "hellbreak:champ_bridget": _FORMS_MAKE_IT,
}

# {X}: the card's name. The texts name the card twice and keep the shared words few, so two 2-stars only read alike
# when their cards do (tools/uniqueness_check.py compares word pairs).
CREATE_TEXT = "Game Start: Gain 1 mana gem. Round Start: Create a {X}, or your {X} in hand {up}."
UNIT_UP = "gets +1|+1"
CARD_UP = "costs 1 less"
SUMMON_TEXT = "Game Start: Gain 1 mana gem. Round Start: Summon a {X}, or grant your {X} on the board +1|+1."

_CARDS = {}


def cards():
    if not _CARDS:
        _CARDS.update(_load("cards"))
    return _CARDS


def _named(text, name):
    """Puts the card name in, with "an" before a vowel."""
    art = "an" if name[:1].lower() in "aeiou" else "a"
    return text.replace("a {X}", art + " {X}").replace("{X}", name)


def shape(star):
    """("create"|"summon", card id) when the star is exactly Game Start: gain 1 gem + one card, else None."""
    if len(star.abilities) != 1:
        return None
    a = star.abilities[0]
    if a.get("trigger") != "game_start" or a.get("conditions") or a.get("restriction"):
        return None
    effs = a.get("effects", [])
    if len(effs) != 2 or effs[0] != gem():
        return None
    e = effs[1]
    if e.get("op") not in ("create", "summon") or set(e) - {"op", "card"}:
        return None
    card = cards().get(str(e["card"]))
    if not card or card.get("type") == "landmark":
        return None
    if e["op"] == "summon" and card.get("type") != "unit":
        return None
    return e["op"], str(e["card"])


def tool(cid, star):
    """The new 2-star for `star`, or None when it stays."""
    if cid in KEEP:
        return None
    sh = shape(star)
    if not sh:
        return None
    kind, card_id = sh
    card = cards()[card_id]
    name = card.get("name", card_id)
    if kind == "create":
        unit = card.get("type") == "unit"
        eff = {"op": "create", "card": card_id}
        if unit:
            eff.update({"improve_power": 1, "improve_health": 1})
        else:
            eff["improve_cost"] = -1
        text = _named(CREATE_TEXT, name).replace("{up}", UNIT_UP if unit else CARD_UP)
    else:
        eff = {"op": "summon", "card": card_id, "improve_power": 1, "improve_health": 1}
        text = _named(SUMMON_TEXT, name)
    # the Game Start card still comes in Round 1 (Round Start runs then too), so nothing is lost
    return S(star.name, text, GS(gem()), RS(eff))


# ------------------------------------------------------------------------------------------- 4-star verbs
# Uniqueness report direction 5 (2026-12-10): the plainest 4-stars only handed a keyword to each summoned ally. Each
# one below keeps that effect and adds a verb from the report's menu (Double, Threshold, Copy, Reach), so it bends
# the champion's own rule instead of reading like the others. Never weaker: the old ability stays (Reach replaces a
# summon grant with an Everywhere grant, which covers every unit the old one did and the ones in hand and deck too).
def _old(star):
    return list(star.abilities)


def _verbs():
    def oswin(st):   # Threshold: Deep turns on sooner
        return S(st.name, st.text.rstrip() + " Deep turns on with 5 more cards left in your deck.",
                 *_old(st), GS(rule("deep", "threshold", 5)))

    def hadda(st):   # Double: Tough takes off more
        return S(st.name, st.text.rstrip() + " Tough blocks 1 more damage.", *_old(st), GS(rule("tough", "amount", 1)))

    def dain(st):    # Threshold: a crowd of rivals grows
        return S(st.name, st.text.rstrip() + " Round Start: With 3 or more allies, your allies with Rivalry get +1|+1.",
                 *_old(st), RS(buff("all_allies", 1, 1, with_keyword="rivalry"), cond=cmp(N("allies"), ">=", 3)))

    def lumen(st):   # Double: every Hype gain is bigger
        return S(st.name, st.text.rstrip() + " Whenever an ally gains Hype, it gains 1 more.",
                 *_old(st), GS(rule("beyond:hype", "stacks", 1)))

    def moxie(st):   # Copy: a popped Balloon leaves a card behind
        return S(st.name, st.text.rstrip() + " When a Balloon pops, create a Fleeting copy of the card it copied.",
                 *_old(st), A("balloon_pops", op("copy_to_hand", count=1, fleeting=True)))

    def tiko(st):    # Reach: every Titan, wherever it is
        return S(st.name, "Your Titans have Growth Spurt Everywhere: in play, in hand and in your deck.",
                 GS(kw("all_allies", "beyond:growth_spurt", with_subtype="titan", everywhere=True)))

    def caldera(st):  # Reach: the whole deck is fireproof
        return S(st.name, "Your allies have Fireproof Everywhere: in play, in hand and in your deck.",
                 GS(kw("all_allies", "expansion1:fireproof", everywhere=True)))

    return {"base:champ_oswin": oswin, "expansion1:champ_hadda": hadda, "expansion1:champ_dain": dain,
            "beyond:champ_lumen": lumen, "beyond:champ_moxie": moxie, "beyond:champ_tiko": tiko,
            "expansion1:champ_caldera": caldera}


def apply(designs):
    for cid, c in designs.items():
        if 2 in c.stars:
            new = tool(cid, c.stars[2])
            if new is not None:
                c.stars[2] = new
    verbs = _verbs()
    missing = sorted(set(verbs) - set(designs))
    assert not missing, "star_tools: no star design for " + ", ".join(missing)
    for cid, make in verbs.items():
        designs[cid].stars[4] = make(designs[cid].stars[4])


if __name__ == "__main__":
    import star_rewrite
    out = {}
    for m in star_rewrite.MODULES:
        try:
            mod = __import__(m)
        except ModuleNotFoundError:
            continue
        for c in mod.CHAMPIONS:
            out[c.cid] = c
    n = 0
    for cid, c in sorted(out.items()):
        if 2 in c.stars and tool(cid, c.stars[2]):
            n += 1
            print("%-40s %s" % (cid, tool(cid, c.stars[2]).text))
    print(n, "2-stars become tools")
