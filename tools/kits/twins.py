"""Twin rewrites for kit pieces (uniqueness step 3, 2026-12-08; Thomas: every Mark and relic as unique as possible).

Signature relics and Champion Marks that read like another relic, power, Mark or star (tools/uniqueness_check.py)
keep what they did and gain a twist of their own: OVERRIDES[champion][part] = (old text, new text, extra abilities).
kits.all_kits() applies them over the pack kit modules; the old text guards each one, so a kit changed since fails
loudly instead of being overwritten. Never weaker (Thomas's rule), no new once-a-round limits except on draws.
"""
from .fx import buff, kw, stacks, dmg, heal, ab, cmp, has, HAS_ALLY, HAS_ENEMY

FIRES = HAS_ENEMY

OVERRIDES = {
    "base:champ_orla": {
        "mark3": ("Round Start: Grant your equipped allies +1|+1.",
                  "Round Start: Grant your equipped allies +1|+1. When you equip an ally, heal it 3.",
                  [ab("ally_equipped", heal("event_unit", 3))]),
        "mark6": ("When you equip an ally, grant all your equipped allies +1|+1 and Overwhelm.",
                  "When you equip an ally, every equipped ally gets +1|+1 and Overwhelm, and the strongest enemy takes 2.",
                  [ab("ally_equipped", dmg("strongest_enemy", 2), cond=HAS_ENEMY)]),
    },
    "base:champ_anselm": {
        "mark3": ("When you summon an ally, grant it Quick Attack this round.",
                  "When you summon an ally, the tide lifts it: Quick Attack this round and +0|+1 for good.",
                  [ab("ally_summoned", buff("event_unit", 0, 1))]),
    },
    "expansion1:champ_juniper": {
        "mark3": ("When you play your 3rd card in a round, grant all allies +1|+1 this round.",
                  "When you play your 3rd card in a round, grant all allies +1|+1 this round and your champions +1|+0 "
                  "for good.",
                  [ab("card_played", buff("ally_champions", 1, 0), cond=cmp({"counter": "cards_played_round"}, "==", 3))]),
    },
    "expansion1:champ_ruska": {
        "mark3": ("When you summon an ally that costs 2 or less, grant it Scout.",
                  "Allies you summon that cost 2 or less join the raid: Scout and +1|+0.",
                  [ab("ally_summoned", buff("event_unit", 1, 0), cond=cmp({"event_cost": True}, "<=", 2))]),
    },
    "beyond:champ_grimwald": {
        "mark6": ("When an ally blocks, grant all allies +0|+1 and deal 1 to the enemy Nexus.",
                  "When an ally blocks, the watch rings out: all allies get +0|+1, the blocker +1|+0, and the enemy "
                  "Nexus loses 1.",
                  [ab("ally_blocks", buff("event_unit", 1, 0))]),
    },
    "base:champ_idris": {
        "mark6": ("Round Start: The enemy discards the top 3 cards of their deck.",
                  "Round Start: The enemy discards the top 3 cards of their deck. Round End: If their deck is smaller "
                  "than yours, draw 1.",
                  [ab("round_end", {"op": "draw", "amount": 1},
                      cond=cmp({"count": "enemy_deck"}, "<", {"count": "deck"}))]),
    },
    "beyond:champ_hisoka": {
        "mark3": ("When you summon an ally, grant it Elusive this round.",
                  "When you summon an ally, grant it Elusive this round. Round Start: Your Elusive allies get +1|+0.",
                  [ab("round_start", buff("all_allies", 1, 0, with_keyword="elusive"))]),
    },
    "beyond:champ_hosea": {
        "mark6": ("When you play a card that costs 5 or more, grant all allies +2|+2.",
                  "When you play a card that costs 5 or more, the train pulls in: all allies get +2|+2 and the "
                  "strongest enemy takes 3.",
                  [ab("card_played", dmg("strongest_enemy", 3), cond=[cmp({"event_cost": True}, ">=", 5), HAS_ENEMY])]),
    },
    "beyond:champ_mae": {
        "mark3": ("When you summon an ally, deal 1 to the weakest enemy.",
                  "When you summon an ally, fire from the hip: deal 1 to the weakest enemy, or 2 if the ally has "
                  "Quick Attack.",
                  [ab("ally_summoned", dmg("weakest_enemy", 1), cond=[has("quick_attack"), HAS_ENEMY])]),
    },
    "beyond:champ_linnet": {
        "mark6": ("Round Start: Give the strongest enemy Cursed and Vulnerable.",
                  "Round Start: Give the strongest enemy Cursed, Vulnerable and -1|-0 for good.",
                  [ab("round_start", buff("strongest_enemy", -1, 0), cond=HAS_ENEMY)]),
    },
    "beyond:champ_takumi": {
        "mark6": ("When you equip an ally, create a Fleeting Training Frame in hand.",
                  "When you equip an ally, create a Fleeting Training Frame in hand and grant your equipped allies "
                  "+1|+0.",
                  [ab("ally_equipped", buff("all_equipped_allies", 1, 0))]),
    },
    "expansion1:champ_dain": {
        "mark6": ("When you summon an ally, grant it Rivalry and Challenger.",
                  "When you summon an ally, grant it Rivalry and Challenger, then name its rival: the strongest enemy "
                  "becomes Vulnerable.",
                  [ab("ally_summoned", kw("strongest_enemy", "vulnerable"), cond=HAS_ENEMY)]),
    },
    "base:champ_rhoswen": {
        "relic": ("When an ally blocks, grant it +1|+2.",
                  "When an ally blocks, grant it +1|+2 and your other allies +0|+1.",
                  [ab("ally_blocks", buff("other_allies", 0, 1))]),
    },
    "beyond:champ_aunee": {
        "relic": ("Round Start: Grant your strongest ally +1|+1.",
                  "Round Start: Grant your strongest ally +1|+1, or +2|+2 if it has Ascended.",
                  [ab("round_start", buff("strongest_ally", 1, 1, with_keyword="beyond:ascended"), cond=HAS_ALLY)]),
    },
}

_TEXT_AT = {"relic": 0, "mark3": 0, "mark6": 2}
_ABL_AT = {"relic": 1, "mark3": 1, "mark6": 3}


def apply(kits):
    """kits: the list of kit rows; returns a new list with the listed pieces rewritten (the pack modules stay as they are)."""
    seen, out = set(), []
    for k in kits:
        k = dict(k)
        out.append(k)
        for part, (old, text, extra) in OVERRIDES.get(k["champion"], {}).items():
            piece = list(k[part])
            t, a = _TEXT_AT[part], _ABL_AT[part]
            assert piece[t] == old, "kits/twins.py: %s %s changed since its rewrite: %r" % (k["champion"], part, piece[t])
            piece[t] = text
            piece[a] = list(piece[a]) + list(extra)
            k[part] = tuple(piece)
        if k["champion"] in OVERRIDES:
            seen.add(k["champion"])
    missing = set(OVERRIDES) - seen
    assert not missing, "kits/twins.py: no kit for " + ", ".join(sorted(missing))
    return out
