"""Hellbreak (own pack, 2026-12-07): the five demon villains. Playable champions AND the bosses of the pack's
adventure (Thomas chose both). Wholly original demons, not modelled on any other game's bosses.

    Vaultmaw, the Debt Emperor  Debt      enemies carry Debt (-1|-0 each); a debtor that dies pays you Souls
    Cressida Lune               Infused   demon blood: +1|+1 a stack, but the host takes 1 damage each Round End
    Harrow Crane                Quarry    marks prey (Vulnerable each round); a Quarry that dies pays a Trophy
    Velvetine                   Bewitched borrows enemy followers until Round End; Velvet Moths
    Gorrow, the Last Train      Carriage  carriages couple onto your strongest ally (op graft)
"""
from champions63.core import (Batch, S, ab, op, when, cond, cmp, C, N, perm, temp, grant, dmg, heal, draw, summon,
                              create, ctr, stun, HAS_ENEMY)
from champions63.hellbreak import FIEND, X, HB, lu, gs, rs, re_, gem

B = Batch("hellbreak", "hellbreak_villains")


def stacks(kw, of="self"):
    return {"stacks": kw, "of": of}


# ------------------------------------------------------------------------------------------------- pack keywords
DEBT = B.keyword("debt", "Debt", "I have -1|-0 for each Debt. When I die, my creditor gains a Soul for each Debt.",
                 [ab("on_death", ctr("souls", stacks(X + "debt"), side="enemy"))],
                 glyph="a gold coin with a chain through its centre", look="gilded", stacking=True, harmful=True,
                 ai_value=-0.8)
B.keywords[-1]["stat_per_stack"] = {"power": -1, "health": 0}
INF = B.keyword("infused", "Infused", "I have +1|+1 for each Infused. Round End: I take 1 damage.",
                [ab("round_end", dmg("self", 1))],
                glyph="a glass syringe full of glowing violet blood", look="veins", stacking=True, ai_value=0.7)
B.keywords[-1]["stat_per_stack"] = {"power": 1, "health": 1}
QR = B.keyword("quarry", "Quarry", "Round Start: I'm Vulnerable this round. When I die, my hunter gains a Trophy.",
               [ab("round_start", grant("self", "vulnerable", "round")),
                ab("on_death", ctr("trophies", 1, side="enemy"))],
               glyph="a stag skull with an arrow through it", look="exposed", harmful=True, ai_value=-0.7)
BW = B.keyword("bewitched", "Bewitched", "Borrowed by a spell of red smoke. I go home at Round End.", None,
               glyph="a red lipstick kiss mark wreathed in smoke", look="mist", ai_value=0.0)
CG = B.keyword("carriage", "Carriage", "When summoned: If you have another ally, graft me into your strongest other ally.",
               [ab("on_summon", op("graft", target="self", into="strongest_other_ally"),
                   cond=cmp(N("allies"), ">=", 2))],
               glyph="a rusted subway carriage coupling hook", look="stone", ai_value=0.4)


def debt(t, n=1):
    return op("add_stacks", target=t, keyword=DEBT, amount=n)


def infuse(t, n=1):
    return [op("add_stacks", target=t, keyword=INF, amount=n), ctr("infusions", n)]


def borrow(t, **kw):
    return op("steal_unit", target=t, until="round_end", mark=BW, **kw)


SOULS, TROPHIES = C("souls"), C("trophies")
QUARRY_DIES = cond("event_unit_has_keyword", keyword=QR)
HAS_FOLLOWER = cmp(N("enemies"), ">=", 1)
MOTH, CAR = X + "velvet_moth", X + "rusted_carriage"

# =====================================================================================================================
# 1. Vaultmaw, the Debt Emperor: Debt on every enemy; debtors that die pay Souls; 20 Souls wins at 6 stars.
# =====================================================================================================================
ch = B.champion("vaultmaw", "Vaultmaw, the Debt Emperor", "The Debt Emperor", HB, "a gold-lit vault beneath the old bank",
                "Every demon in the Hellbreak owes Vaultmaw something, and most humans do too. He never raises his "
                "voice. He just writes your name in the ledger, and the debt grows until it eats you.",
                "control", ["removal", "alt_win"], "expert", ["removal", "death"], "fiend", "crown")
ch.short = "Vaultmaw"
B.form("vaultmaw", "Vaultmaw, the Debt Emperor", 4, 3, 6, [],
       "When summoned: Give every enemy 1 Debt. Level up: You have 4 Souls.",
       [ab("on_summon", debt("all_enemies"), cond=HAS_ENEMY)],
       "a tall demon in an immaculate black three-piece suit whose head is a swirling cloud of black smoke with a "
       "grinning gold-toothed mouth, a gold pocket-watch chain and a ledger in one hand",
       level_up=lu("souls", 4, "vaultmaw_2"))
B.form("vaultmaw_2", "Vaultmaw, Interest Compounding", 4, 5, 7, ["tough"],
       "Round End: Give every enemy 1 Debt. Level up: You have 10 Souls.",
       [re_(debt("all_enemies"), cond=HAS_ENEMY)],
       "the smoke-headed demon grown huge, his suit splitting over a body of stacked gold coins, contracts swirling "
       "around him like a storm",
       level_up=lu("souls", 10, "vaultmaw_3"))
B.form("vaultmaw_3", "Vaultmaw, Lord of the Ledger", 4, 7, 9, ["tough"],
       "Round End: Give every enemy 2 Debt. When an enemy dies, grant me +1|+1.",
       [re_(debt("all_enemies", 2), cond=HAS_ENEMY), ab("enemy_dies", perm("self", 1, 1))],
       "a colossal demon of gold and smoke seated on a throne of bank vaults over the city, a crown of floating coins")
B.unit("loan_shark_imp", "Loan Shark Imp", 1, 1, 2, [], "When summoned: Give the strongest enemy 1 Debt.",
       [ab("on_summon", debt("strongest_enemy"), cond=HAS_ENEMY)], "common",
       "a small grinning imp in a loud suit counting cash with sharp claws", subtypes=FIEND)
B.unit("debt_collector", "Bailiff Fiend", 3, 3, 3, [], "When an enemy with Debt dies, grant me +1|+1.",
       [ab("enemy_dies", perm("self", 1, 1), cond=cond("event_unit_has_stacks", keyword=DEBT, value=1))], "common",
       "a hulking demon with a brass knuckled fist and a clipboard, knocking on a door", subtypes=FIEND)
B.spell("fine_print", "Small Print Clause", 1, "burst", "Give an enemy 2 Debt. Draw 1.", [debt("chosen", 2), draw(1)],
        "common", "a contract with tiny glowing gold words crawling off the page", target="enemy_unit")
B.spell("foreclosure", "Foreclosure", 2, "slow", "Deal 2 plus its Debt to an enemy.",
        [dmg("chosen", {"add": [2, stacks(DEBT, "chosen")]})], "rare",
        "a demon's house folding shut like a ledger with the demon inside", target="enemy_unit")
B.landmark("gilded_contract", "Gilded Contract", 1, "Round Start: Give the strongest enemy 1 Debt.",
           [rs(debt("strongest_enemy"), cond=HAS_ENEMY)], "common",
           "a huge gold-framed contract hanging in a marble hall, signatures glowing")
B.unit("vault_guardian", "Vault Guardian", 5, 3, 7, ["tough"], "When summoned: Give every enemy 1 Debt.",
       [ab("on_summon", debt("all_enemies"), cond=HAS_ENEMY)], "rare",
       "a demon of riveted steel shaped like a walking bank vault door", subtypes=FIEND)
B.spell("soul_ledger", "Soul Ledger", 1, "fast", "Gain 2 Souls. Give an enemy 2 Debt.",
        [ctr("souls", 2), debt("chosen", 2)], "common", "an open black ledger with souls trapped between its pages",
        target="enemy_unit")
B.champion_spell("call_in_the_debt", "Call in the Debt", 3, "slow",
                 "Give every enemy 1 Debt, then deal 1 to every enemy.",
                 [debt("all_enemies"), dmg("all_enemies", 1)],
                 "a smoke-headed demon snapping his fingers as every debtor in the room drops to their knees")
# support (8)
B.unit("coin_eyed_clerk", "Coin-Eyed Clerk", 2, 2, 3, [], "When summoned: Give the weakest enemy 1 Debt.",
       [ab("on_summon", debt("weakest_enemy"), cond=HAS_ENEMY)], "common",
       "a thin demon clerk with gold coins for eyes behind a teller's window", subtypes=FIEND, support=True)
B.spell("late_fee", "Late Fee", 1, "fast", "Give an enemy 1 Debt and deal 1 to it.", [debt("chosen"), dmg("chosen", 1)],
        "common", "a red stamp reading nothing but a skull, slammed onto a bill", target="enemy_unit", support=True)
B.unit("smoke_accountant", "Smoke Accountant", 3, 2, 5, [], "Round Start: Give a random enemy 1 Debt.",
       [rs(debt("random_enemy"), cond=HAS_ENEMY)], "common",
       "a demon of grey smoke in half-moon glasses tapping an abacus", subtypes=FIEND, support=True)
B.unit("penny_wraith", "Penny Wraith", 1, 2, 1, ["elusive"], "When I die, gain 1 Soul.",
       [ab("on_death", ctr("souls"))], "common", "a tiny ghost made of tarnished copper pennies", subtypes=FIEND,
       support=True)
B.spell("repossess", "Repossess", 6, "slow", "Take control of an enemy follower.",
        [op("steal_unit", target="chosen")], "epic",
        "smoke hands dragging a demon across the floor into a gold vault", target="enemy_unit", support=True)
B.spell("collateral", "Collateral", 2, "fast", "Grant an ally +2|+2 this round. Give the strongest enemy 1 Debt.",
        [temp("chosen", 2, 2), debt("strongest_enemy")], "common", "a demon holding a glowing gold deed as a shield",
        target="ally_unit", support=True)
B.unit("ledger_golem", "Ledger Golem", 4, 4, 5, [], "When an enemy with Debt dies, gain 1 Soul.",
       [ab("enemy_dies", ctr("souls"), cond=cond("event_unit_has_stacks", keyword=DEBT, value=1))], "common",
       "a golem of stacked leather ledgers bound with gold chains", subtypes=FIEND, support=True)
B.spell("compound_interest", "Interest on Interest", 4, "slow", "Give every enemy 2 Debt.", [debt("all_enemies", 2)],
        "rare", "gold numbers doubling and doubling in the air over a terrified crowd", support=True)
ch.deck = {X + "vaultmaw": 2, X + "call_in_the_debt": 2, X + "loan_shark_imp": 2, X + "debt_collector": 2,
           X + "fine_print": 2, X + "foreclosure": 2, X + "gilded_contract": 2, X + "vault_guardian": 2,
           X + "coin_eyed_clerk": 2, X + "late_fee": 2}
ch.reward_cards = [X + "soul_ledger"]
ch.stars = {
    1: S("First Entry", "Game Start: Gain 1 Soul. Round Start: Give the strongest enemy 1 Debt.",
         gs(ctr("souls")), rs(debt("strongest_enemy"), cond=HAS_ENEMY)),
    2: S("Fine Margins", "Game Start: Gain 1 mana gem and create a Small Print Clause in hand.", gs(gem(), create(X + "fine_print"))),
    3: S("Standing Order", "Game Start: Gain 2 Souls. Round Start: Give every enemy 1 Debt.",
         gs(ctr("souls", 2)), rs(debt("all_enemies"), cond=HAS_ENEMY)),
    4: S("Everyone Pays", "When your opponent plays a card, give the strongest enemy 1 Debt.",
         ab("enemy_plays", debt("strongest_enemy"), cond=HAS_ENEMY)),
    5: S("Golden Handshake", "When an enemy with Debt dies, grant your allies +1|+0.",
         ab("enemy_dies", perm("all_allies", 1, 0), cond=cond("event_unit_has_stacks", keyword=DEBT, value=1))),
    6: S("Debt Emperor", "Round Start: If you have 20+ Souls, you win the game.",
         rs(op("win_game", reason="The debt is paid in full."), cond=cmp(SOULS, ">=", 20))),
}
ch.sig = ("Gold Tooth", 0, 3, ["spellshield", "tough"])
ch.relic = ("Bottomless Coin Purse", "When an enemy with Debt dies, draw 1 (once a round).",
            [ab("enemy_dies", draw(1), cond=cond("event_unit_has_stacks", keyword=DEBT, value=1), per_round=1)])
ch.mark3 = ("Mark of the Gold Tooth", "Your name is already written down.",
            "Round Start: Give the weakest enemy 1 Debt.",
            [rs(debt("weakest_enemy"), cond=HAS_ENEMY)])
ch.mark6 = ("Mark of the Vault", "Nothing that goes in ever comes out.",
            "When an enemy with Debt dies, gain 1 more Soul.",
            [ab("enemy_dies", ctr("souls"), cond=cond("event_unit_has_stacks", keyword=DEBT, value=1))])
ch.item = dict(slug="gold_pocket_watch", name="Debtor's Pocket Watch", rarity="rare", slots=["unit"],
               text="When summoned: Give the strongest enemy 1 Debt.",
               look="a heavy gold pocket watch whose face is a tiny ledger page", arch="removal",
               abilities=[ab("on_summon", debt("strongest_enemy"), cond=HAS_ENEMY)])
ch.level_items = [(X + "loan_shark_imp", "base:item_whetstone", "Your Loan Shark Imps start with Whetstone (+2|+0)"),
                  (X + "fine_print", "base:item_thrift_rune", "Your Small Print Clauses start with Thrift Rune (cost 1 less)"),
                  (X + "debt_collector", "base:item_padded_vest", "Your Bailiff Fiends start with Padded Vest (+0|+3)"),
                  (X + "foreclosure", "base:item_insight_rune", "Your Foreclosures start with Insight Rune (also draw 1)"),
                  (X + "vault_guardian", "base:item_giants_pulse", "Your Vault Guardians start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Collections", "Somebody in {adventure} has been late on a payment for three hundred years.",
             "They paid. Vaultmaw added the interest anyway."),
            ("Hostile Takeover", "A rival demon is buying up souls in {adventure} at a discount. Vaultmaw does not "
             "allow discounts.",
             "The rival's soul now sits in the ledger, filed under 'bad investments'."),
            ("Audit", "The hunters are counting how many souls Vaultmaw really holds. He goes to {adventure} to make "
             "sure the books balance.",
             "The books balance. They always balance. The hunters just don't like the answer."),
            ("Paid in Full", "Vaultmaw means to call in every debt in the city at once, starting in {adventure}.",
             "The ledger is closed. For one quiet night, nobody in the Hellbreak owes anyone anything.")]
ch.look = ("a tall demon in an immaculate black three-piece suit, his head a swirling cloud of black smoke with a "
           "grinning gold-toothed mouth, a gold pocket-watch chain and a black ledger",
           "a marble bank vault lit by gold, coins floating in the air, violet hellfire under the floor")
ch.final_look = "a colossal demon of gold and smoke on a throne of bank vaults, a crown of floating coins"
ch.star_motif = "a gold coin with a smoke crown above it"
ch.relic_look = "a black velvet coin purse with gold coins spilling out that never empties"
ch.portraits = ("vlt_c_modern", "vlt_c2_modern", "vlt_c3_modern")

# =====================================================================================================================
# 2. Cressida Lune: Infused. Demon blood makes allies huge, and the host takes 1 damage each Round End.
# =====================================================================================================================
ch = B.champion("cressida", "Cressida Lune", "Director of Bloodwork", HB, "the top floor of the Lune Biotech tower",
                "Cressida runs the city's biggest research lab, and the cracks under the city are her supply line. "
                "She injects demon blood into anyone who signs the form, and into a few who didn't. Most of them get "
                "stronger. Most of them.",
                "combo", ["growth", "sacrifice"], "intermediate", ["empower", "healing"], "fiend", "helix")
B.form("cressida", "Cressida Lune", 3, 2, 4, [],
       "Round Start: Give your strongest other ally 1 Infused. Level up: You've Infused 6 times.",
       [rs(infuse("strongest_other_ally"), cond=cmp(N("allies"), ">=", 2))],
       "an elegant scientist woman with dark hair in a sharp bob with one white streak, a white lab coat over a "
       "dark green dress, a glowing violet syringe in her hand",
       level_up=lu("infusions", 6, "cressida_2"))
B.form("cressida_2", "Cressida, Bloodline Director", 3, 4, 5, [INF],
       "Round Start: Give your other allies 1 Infused. Level up: You've Infused 15 times.",
       [rs(infuse("other_allies"), cond=cmp(N("allies"), ">=", 2))],
       "the scientist half-turned demon: violet veins glowing under her skin, extra clawed arms holding syringes "
       "unfolding from her back, lab coat torn",
       level_up=lu("infusions", 15, "cressida_3"))
B.form("cressida_3", "Cressida, the Perfected", 3, 6, 7, [INF, "regeneration"],
       "Round Start: Give your other allies 1 Infused, then heal them 2.",
       [rs(infuse("other_allies"), heal("other_allies", 2), cond=cmp(N("allies"), ">=", 2))],
       "a six-armed demon queen of glass and violet blood with a crown of syringes, floating in a shattered lab")
B.unit("test_subject", "Test Subject", 1, 1, 1, [], "When summoned: Give me 1 Infused.",
       [ab("on_summon", infuse("self"))], "common", "a young man in a hospital gown with glowing violet veins",
       subtypes=FIEND)
B.unit("lab_orderly", "Lab Orderly", 2, 2, 3, [], "When summoned: Give your strongest other ally 1 Infused.",
       [ab("on_summon", infuse("strongest_other_ally"), cond=cmp(N("allies"), ">=", 2))], "common",
       "a big orderly in scrubs pushing a cart of glowing vials", subtypes=FIEND)
B.spell("syringe_volley", "Syringe Volley", 1, "burst", "Give an ally 2 Infused.", infuse("chosen", 2), "common",
        "three violet syringes flying across a lab", target="ally_unit")
B.spell("containment_breach", "Containment Breach", 3, "fast", "Give your allies 1 Infused.", infuse("all_allies"),
        "rare", "alarm lights flashing as glass tanks crack open and glowing figures step out")
B.unit("failed_experiment", "Failed Experiment", 3, 4, 4, [], "Round End: Give a random ally 1 Infused.",
       [re_(infuse("random_ally"))], "common", "a hulking mismatched demon stitched together in a lab, oozing violet",
       subtypes=FIEND)
B.landmark("bloodwork_lab", "Bloodwork Lab", 2, "Round Start: Give your weakest ally 1 Infused.",
           [rs(infuse("weakest_ally"), cond=cmp(N("allies"), ">=", 1))], "common",
           "a white laboratory with rows of glowing violet blood bags")
B.unit("hybrid_brute", "Hybrid Brute", 5, 5, 5, [INF], "", [], "rare",
       "a huge man half-turned to demon, horns breaking through a security uniform", subtypes=FIEND,
       stacks={INF: 1})
B.champion_spell("overdose", "Overdose", 3, "slow", "Give an ally 3 Infused. It gains Overwhelm this round.",
                 infuse("chosen", 3) + [grant("chosen", "overwhelm", "round")],
                 "a scientist driving a huge glowing syringe into a demon's chest", target="ally_unit")
# support (8)
B.unit("night_nurse", "Night Nurse", 2, 1, 4, [], "Round Start: Heal your allies 1.",
       [rs(heal("all_allies", 1))], "common", "a calm nurse in a dark uniform with a lantern and glowing vials",
       subtypes=FIEND, support=True)
B.spell("booster_shot", "Booster Shot", 1, "burst", "Give an ally 1 Infused. Draw 1.", infuse("chosen") + [draw(1)],
        "common", "a small glowing syringe on a steel tray", target="ally_unit", support=True)
B.unit("volunteer", "Paid Volunteer", 1, 2, 1, [], "When summoned: Give me 1 Infused.",
       [ab("on_summon", infuse("self"))], "common", "a broke student signing a consent form under a flickering lamp",
       subtypes=FIEND, support=True)
B.unit("lab_chimera", "Lab Chimera", 4, 3, 5, [INF], "When summoned: Give your other allies 1 Infused.",
       [ab("on_summon", infuse("other_allies"), cond=cmp(N("allies"), ">=", 2))], "rare",
       "a chimera of three demon animals stitched into one, glowing tubes in its back", subtypes=FIEND, support=True,
       stacks={INF: 1})
B.spell("stabilise", "Stabilise", 2, "fast", "Heal an ally 3 and grant it +1|+2.", [heal("chosen", 3), perm("chosen", 1, 2)],
        "common", "a scientist's gloved hands pressing a glowing patch onto a demon's wound", target="ally_unit",
        support=True)
B.unit("blood_courier", "Blood Courier", 2, 2, 2, ["quick_attack"], "When summoned: Give your weakest other ally 1 Infused.",
       [ab("on_summon", infuse("weakest_other_ally"), cond=cmp(N("allies"), ">=", 2))], "common",
       "a motorbike courier with a cooler box of glowing blood bags", subtypes=FIEND, support=True)
B.spell("trial_results", "Trial Results", 3, "slow", "Draw 2. Give a random ally 1 Infused.",
        [draw(2)] + infuse("random_ally"), "common", "a clipboard of charts beside a cage that has burst open",
        support=True)
B.unit("apex_specimen", "Apex Specimen", 6, 5, 6, [INF, "overwhelm"], "", [], "epic",
       "a towering perfect demon in a shattered glass tank, violet blood dripping", subtypes=FIEND, support=True,
       stacks={INF: 2})
ch.deck = {X + "cressida": 2, X + "overdose": 2, X + "test_subject": 2, X + "lab_orderly": 2,
           X + "syringe_volley": 2, X + "failed_experiment": 2, X + "containment_breach": 2, X + "bloodwork_lab": 2,
           X + "night_nurse": 2, X + "booster_shot": 2}
ch.reward_cards = [X + "hybrid_brute"]
ch.stars = {
    1: S("Consent Form", "Game Start: Add 1 Infusion toward my level-up. When you summon a unit that costs 3 or "
                         "more, give it 1 Infused.",
         gs(ctr("infusions")), ab("ally_summoned", *infuse("event_unit"), cond=cmp({"stat": "cost", "of": "event_unit"}, ">=", 3))),
    2: S("Cold Storage", "Game Start: Gain 1 mana gem and create a Syringe Volley in hand.",
         gs(gem(), create(X + "syringe_volley"))),
    3: S("Mass Trial", "Game Start: Add 3 Infusions toward my level-up. When you summon an ally, give it 1 Infused.",
         gs(ctr("infusions", 3)), ab("ally_summoned", *infuse("event_unit"))),
    4: S("Controlled Dose", "Round End: Heal your Infused allies 1.",
         re_(op("heal", target="all_allies", amount=1, with_keyword=INF))),
    5: S("Clinical Precision", "When an ally gains Infused, grant it +1|+0.",
         ab("ally_gains_stacks", perm("event_unit", 1, 0), cond=cond("event_unit_has_keyword", keyword=INF))),
    6: S("Perfect Specimen", "Round Start: Your Infused allies gain Overwhelm and Regeneration this round.",
         rs(op("grant_keyword", target="all_allies", keyword="overwhelm", duration="round", with_keyword=INF),
            op("grant_keyword", target="all_allies", keyword="regeneration", duration="round", with_keyword=INF))),
}
ch.sig = ("Violet Vial", 1, 1, ["regeneration", "lifesteal"])
ch.relic = ("Unmarked Blood Bag", "Round Start: Give your weakest ally 1 Infused.",
            [rs(infuse("weakest_ally"), cond=cmp(N("allies"), ">=", 1))])
ch.mark3 = ("Mark of the Needle", "Just a little scratch.",
            "When you summon an ally with Infused, draw 1 (once a round).",
            [ab("ally_summoned", draw(1), cond=cond("event_unit_has_keyword", keyword=INF), per_round=1)])
ch.mark6 = ("Mark of the Bloodline", "Every subject carries her signature now.",
            "When an Infused ally dies, give your strongest ally 1 Infused.",
            [ab("ally_dies", *infuse("strongest_ally"), cond=cond("event_unit_has_keyword", keyword=INF))])
ch.item = dict(slug="steel_syringe", name="Steel Syringe", rarity="rare", slots=["unit"], text="Infused.",
               look="a heavy steel syringe with a violet glowing barrel", arch="empower", keywords=[INF])
ch.level_items = [(X + "test_subject", "base:item_whetstone", "Your Test Subjects start with Whetstone (+2|+0)"),
                  (X + "syringe_volley", "base:item_thrift_rune", "Your Syringe Volleys start with Thrift Rune (cost 1 less)"),
                  (X + "lab_orderly", "base:item_padded_vest", "Your Lab Orderlies start with Padded Vest (+0|+3)"),
                  (X + "containment_breach", "base:item_insight_rune", "Your Containment Breaches start with Insight Rune (also draw 1)"),
                  (X + "failed_experiment", "base:item_giants_pulse", "Your Failed Experiments start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Fresh Samples", "The lab is running low on demon blood. Cressida goes down to {adventure} to collect "
             "her own.",
             "Twelve fresh samples, all labelled in her neat handwriting. One of them is still screaming."),
            ("Peer Review", "A rival lab in {adventure} claims its serum is better than hers.",
             "Cressida reviewed their work in person. The rival lab is closed."),
            ("Side Effects", "Something Cressida made has escaped and is loose in {adventure}.",
             "She brought it home. It's sleeping now, and much bigger than before."),
            ("The Perfect Subject", "Cressida runs out of volunteers, so she tests the serum on herself in "
             "{adventure}.",
             "The results are perfect. She writes them down with three hands.")]
ch.look = ("an elegant scientist woman with dark hair in a sharp bob with one white streak, a white lab coat over a "
           "dark green dress, a glowing violet syringe",
           "a dark high-tech laboratory with glass tanks of violet blood, city lights through tall windows")
ch.final_look = "a six-armed demon queen of glass and violet blood with a crown of syringes"
ch.star_motif = "a syringe crossed with a DNA helix in violet blood"
ch.relic_look = "a plain hospital blood bag glowing violet with no label"
ch.portraits = ("cre_c_modern", "cre_c2_modern", "cre_c3_modern")

# =====================================================================================================================
# 3. Harrow Crane: Quarry. The old hunter marks prey; every Quarry that dies is a Trophy.
# =====================================================================================================================
ch = B.champion("harrow", "Harrow Crane", "The Hunter Who Turned", HB, "a burnt-out hunting lodge in the city park",
                "Harrow hunted demons for forty years. Somewhere along the way the forest under the city got into "
                "him, and now the antlers are growing back every morning. He still hunts. He just doesn't care what "
                "he hunts any more.",
                "midrange", ["removal", "growth"], "intermediate", ["assault", "removal"], "fiend", "horns")
B.form("harrow", "Harrow Crane", 4, 5, 5, ["challenger"],
       "When summoned: Make the strongest enemy Quarry and deal 2 to it. Level up: You have 2 Trophies.",
       [ab("on_summon", grant("strongest_enemy", QR), dmg("strongest_enemy", 2), cond=HAS_ENEMY)],
       "a weathered old hunter with a grey beard and long grey hair, a long brown oilskin coat, a revolver and a "
       "wood-axe, a scar across one eye",
       level_up=lu("trophies", 2, "harrow_2"))
B.form("harrow_2", "Harrow, Antlered", 4, 7, 7, ["challenger"],
       "Round Start: Make the strongest enemy Quarry. When a Quarry dies, grant me +1|+1. Level up: You have 5 "
       "Trophies.",
       [rs(grant("strongest_enemy", QR), cond=HAS_ENEMY), ab("enemy_dies", perm("self", 1, 1), cond=QUARRY_DIES)],
       "the old hunter half-turned demon: bone antlers bursting from his head, bark growing over one arm, eyes "
       "glowing green",
       level_up=lu("trophies", 5, "harrow_3"))
B.form("harrow_3", "Harrow, the Wild Hunt", 4, 9, 9, ["challenger", "overwhelm"],
       "Round Start: Make the strongest and the weakest enemy Quarry. When a Quarry dies, summon a Hunting Stag.",
       [rs(grant("strongest_enemy", QR), grant("weakest_enemy", QR), cond=HAS_ENEMY),
        ab("enemy_dies", summon(X + "hunting_stag"), cond=QUARRY_DIES)],
       "a towering faceless forest demon with a stag skull for a head, huge antlers hung with trophies, a ragged "
       "coat of moss and a great axe")
B.unit("hunting_stag", "Hunting Stag", 2, 2, 2, ["challenger"], "", [], None,
       "a black stag with burning green eyes and thorned antlers", subtypes=FIEND, token=True)
B.unit("bloodhound", "Bloodhound Fiend", 2, 2, 3, ["challenger"], "When summoned: Make the weakest enemy Quarry.",
       [ab("on_summon", grant("weakest_enemy", QR), cond=HAS_ENEMY)], "common",
       "a gaunt demon hound with its nose to the wet pavement", subtypes=FIEND)
B.spell("bone_arrow", "Bone Arrow", 2, "fast", "Deal 3 to an enemy and make it Quarry.",
        [dmg("chosen", 3), grant("chosen", QR)], "common", "a carved bone arrow trailing green fire",
        target="enemy_unit")
B.spell("old_snare", "Old Snare", 1, "burst", "Make an enemy Quarry and Stun it.", [grant("chosen", QR), stun("chosen")],
        "common", "a rusted wire snare tightening around a demon's leg", target="enemy_unit")
B.unit("taxidermist", "Taxidermist", 3, 2, 4, [], "When a Quarry dies, draw 1 (once a round).",
       [ab("enemy_dies", draw(1), cond=QUARRY_DIES, per_round=1)], "common",
       "a hunched demon stitching a stuffed demon head onto a plaque", subtypes=FIEND)
B.landmark("trap_line", "Trap Line", 2, "Round Start: Make the weakest enemy Quarry and deal 1 to it.",
           [rs(grant("weakest_enemy", QR), dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "common",
           "a line of rusted bear traps across a park path at night")
B.unit("thorn_stalker", "Thorn Stalker", 4, 4, 4, ["challenger"], "When a Quarry dies, grant me +2|+0.",
       [ab("enemy_dies", perm("self", 2, 0), cond=QUARRY_DIES)], "rare",
       "a lean demon of thorns and bark crouched on a park statue", subtypes=FIEND)
B.landmark("trophy_wall", "Lodge of Antlers", 2,
           "Round Start: Grant your allies +1|+0 this round. With 3+ Trophies, +1|+1 instead.",
           [rs(temp("all_allies", 1, 0)), rs(temp("all_allies", 0, 1), cond=cmp(TROPHIES, ">=", 3))], "rare",
           "a lodge wall covered in mounted demon heads and antlers")
B.champion_spell("call_the_hunt", "Call the Hunt", 3, "fast", "Make an enemy Quarry. Grant your allies +1|+1 this round.",
                 [grant("chosen", QR), temp("all_allies", 1, 1)],
                 "an old hunter blowing a bone horn as green-eyed beasts pour out of the trees", target="enemy_unit")
# support (8)
B.unit("park_ranger", "Fallen Ranger", 2, 3, 3, [], "When summoned: Make the strongest enemy Quarry.",
       [ab("on_summon", grant("strongest_enemy", QR), cond=HAS_ENEMY)], "common",
       "a park ranger with moss growing over her uniform and a rifle", subtypes=FIEND, support=True)
B.spell("tracking", "Tracking", 1, "burst", "Make an enemy Quarry. Draw 1.", [grant("chosen", QR), draw(1)], "common",
        "muddy demon tracks lit by a torch", target="enemy_unit", support=True)
B.unit("crow_caller", "Crow Caller", 1, 1, 2, ["elusive"], "When a Quarry dies, grant me +1|+1.",
       [ab("enemy_dies", perm("self", 1, 1), cond=QUARRY_DIES)], "common",
       "a ragged demon with crows on its arms in a dead tree", subtypes=FIEND, support=True)
B.spell("skinning_knife", "Field Dressing", 1, "fast", "Heal an ally 3. If you have 2+ Trophies, draw 1.",
        [heal("chosen", 3), when(draw(1), cmp(TROPHIES, ">=", 2))], "common",
        "an old hunter stitching a wound by lantern light, trophies on the wall", target="ally_unit", support=True)
B.unit("antler_brute", "Antler Brute", 5, 5, 5, ["challenger"], "When summoned: Make every enemy Quarry.",
       [ab("on_summon", grant("all_enemies", QR), cond=HAS_ENEMY)], "rare",
       "a huge bark-skinned demon with antlers like a dead tree", subtypes=FIEND, support=True)
B.spell("drive_the_herd", "Drive the Herd", 3, "slow", "Summon 2 Hunting Stags.", [summon(X + "hunting_stag", 2)],
        "common", "black stags charging out of the dark between parked cars", support=True)
B.unit("lodge_keeper", "Lodge Keeper", 3, 2, 4, [], "Round Start: If you have 2+ Trophies, grant me +1|+1.",
       [rs(perm("self", 1, 1), cond=cmp(TROPHIES, ">=", 2))], "common",
       "an old woman with a shotgun by a lodge fireplace full of trophies", subtypes=FIEND, support=True)
B.spell("last_stand_of_the_prey", "Run It Down", 1, "fast",
        "An ally duels an enemy (it strikes first). If it wins, gain 1 Trophy.",
        [op("duel", target="chosen2", fighter="chosen", on_win=[ctr("trophies")])], "common",
        "an antlered demon running down a fleeing creature in the rain",
        targets=["ally_unit", "enemy_unit"], support=True)
ch.deck = {X + "harrow": 2, X + "call_the_hunt": 2, X + "bloodhound": 2, X + "bone_arrow": 2, X + "old_snare": 2,
           X + "taxidermist": 2, X + "trap_line": 2, X + "thorn_stalker": 2, X + "park_ranger": 2,
           X + "tracking": 2}
ch.reward_cards = [X + "trophy_wall"]
ch.stars = {
    1: S("Old Habits", "Game Start: Gain 1 Trophy. When a Quarry dies, grant your strongest ally +1|+0.",
         gs(ctr("trophies")), ab("enemy_dies", perm("strongest_ally", 1, 0), cond=QUARRY_DIES)),
    2: S("Hunting Season", "Game Start: Gain 1 mana gem and create an Old Snare in hand.",
         gs(gem(), create(X + "old_snare"))),
    3: S("Forty Years", "Game Start: Gain 2 Trophies. When a Quarry dies, grant your allies +1|+0.",
         gs(ctr("trophies", 2)), ab("enemy_dies", perm("all_allies", 1, 0), cond=QUARRY_DIES)),
    4: S("No Escape", "When an ally attacks, make the strongest enemy Quarry.",
         ab("ally_attacks", grant("strongest_enemy", QR), cond=HAS_ENEMY)),
    5: S("Stag Run", "When a Quarry dies, summon a Hunting Stag.",
         ab("enemy_dies", summon(X + "hunting_stag"), cond=QUARRY_DIES)),
    6: S("The Wild Hunt Rides", "Round Start: Make every enemy Quarry. Your allies have Challenger this round.",
         rs(grant("all_enemies", QR), grant("all_allies", "challenger", "round"), cond=HAS_ENEMY)),
}
ch.sig = ("Scarred Eye", 2, 1, ["challenger", "overwhelm"])
ch.relic = ("Antler Charm", "When a Quarry dies, heal your Nexus 2.",
            [ab("enemy_dies", heal("own_nexus", 2), cond=QUARRY_DIES)])
ch.mark3 = ("Mark of the Hunter", "He's already picked you out.",
            "Round Start: Make the strongest enemy Quarry (first round only).",
            [rs(grant("strongest_enemy", QR), cond=HAS_ENEMY, per_game=1)])
ch.mark6 = ("Mark of the Antlers", "The forest keeps count.",
            "When a Quarry dies, draw 1 (once a round).",
            [ab("enemy_dies", draw(1), cond=QUARRY_DIES, per_round=1)])
ch.item = dict(slug="bone_whistle", name="Bone Whistle", rarity="rare", slots=["unit"],
               text="When summoned: Make the weakest enemy Quarry.",
               look="a whistle carved from a stag's antler on a leather thong", arch="removal",
               abilities=[ab("on_summon", grant("weakest_enemy", QR), cond=HAS_ENEMY)])
ch.level_items = [(X + "bloodhound", "base:item_whetstone", "Your Bloodhound Fiends start with Whetstone (+2|+0)"),
                  (X + "bone_arrow", "base:item_thrift_rune", "Your Bone Arrows start with Thrift Rune (cost 1 less)"),
                  (X + "taxidermist", "base:item_padded_vest", "Your Taxidermists start with Padded Vest (+0|+3)"),
                  (X + "old_snare", "base:item_insight_rune", "Your Old Snares start with Insight Rune (also draw 1)"),
                  (X + "thorn_stalker", "base:item_giants_pulse", "Your Thorn Stalkers start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("One More Job", "Harrow's old crew asks him for one last hunt in {adventure}. He says yes. He always "
             "says yes.",
             "The job is done. The crew doesn't ask why he kept the antlers."),
            ("Old Prey", "The demon that scarred Harrow's eye thirty years ago has come back to {adventure}.",
             "Harrow finally mounted its head on the lodge wall. It looks smaller than he remembered."),
            ("The Forest Calls", "The roots under the city are pulling Harrow toward {adventure}, and he lets them.",
             "He came back with green eyes and bark on his hands. He says he feels younger."),
            ("Wild Hunt", "The antlers have grown all the way in. Harrow leads the hunt through {adventure} one more "
             "time.",
             "The city heard the horn all night. In the morning, the hunters were the ones hiding.")]
ch.look = ("a weathered old hunter with a grey beard and long grey hair, a long brown oilskin coat, a revolver and a "
           "wood-axe, a scar across one eye",
           "an overgrown city park at night, roots breaking through the paths, violet hellfire under the trees")
ch.final_look = "a towering forest demon with a stag skull head and huge antlers hung with trophies"
ch.star_motif = "a stag skull with an arrow through it"
ch.relic_look = "a small charm of carved antler and twine with a green glowing bead"
ch.portraits = ("har_c_modern", "har_c2_modern", "har_c3_modern")

# =====================================================================================================================
# 4. Velvetine: Bewitched. Borrows enemy followers until Round End; Velvet Moths fill the club.
# =====================================================================================================================
ch = B.champion("velvetine", "Velvetine", "Queen of the Red Smoke", HB, "the Velvet Room, a club with no address",
                "Velvetine owns the best club in the Hellbreak, and nobody remembers how they got in. She sings, the "
                "red smoke rolls out, and for one song you'll do anything she asks. The moths always find their way "
                "home.",
                "tempo", ["swarm", "evasion"], "intermediate", ["thievery", "swarm"], "fiend", "lantern")
B.form("velvetine", "Velvetine", 4, 2, 5, [],
       "When summoned: Borrow the weakest enemy follower until Round End. Level up: You've borrowed 3 units.",
       [ab("on_summon", borrow("weakest_enemy_follower"), cond=HAS_FOLLOWER)],
       "a glamorous nightclub singer with long wavy crimson hair, a red velvet off-shoulder gown and long black "
       "gloves, an old-fashioned microphone, red smoke and moths swirling around her",
       level_up=lu("units_borrowed", 3, "velvetine_2"))
B.form("velvetine_2", "Velvetine, Red Smoke Queen", 4, 4, 6, [],
       "Round Start: Borrow the weakest enemy follower until Round End and summon a Velvet Moth. Level up: You've "
       "borrowed 7 units.",
       [rs(borrow("weakest_enemy_follower"), cond=HAS_FOLLOWER), rs(summon(MOTH))],
       "the singer half-turned demon: wings of red smoke and moth wings, wax dripping from her gloves like candles, "
       "glowing red eyes",
       level_up=lu("units_borrowed", 7, "velvetine_3"))
B.form("velvetine_3", "Velvetine, the Last Dance", 4, 6, 8, ["elusive"],
       "Round Start: Borrow the strongest enemy follower until Round End and summon a Velvet Moth. When you borrow "
       "a unit, grant it +1|+0.",
       [rs(borrow("strongest_enemy_follower"), cond=HAS_FOLLOWER), rs(summon(MOTH)),
        ab("you_steal", perm("event_unit", 1, 0))],
       "a demon queen of red smoke and candle wax with a crown of candles and moth wings filling the whole club")
B.unit("velvet_moth", "Velvet Moth", 1, 1, 1, ["elusive"], "", [], None,
       "a large crimson moth with velvet wings and glowing red eyes", subtypes=FIEND, token=True)
B.unit("coat_check_girl", "Coat Check Fiend", 2, 2, 2, [], "When summoned: Summon a Velvet Moth.",
       [ab("on_summon", summon(MOTH))], "common", "a smiling demon girl behind a coat check counter full of moths",
       subtypes=FIEND)
B.spell("last_song", "Last Song", 2, "fast",
        "Borrow an enemy follower with 3 or less Power until Round End. Summon a Velvet Moth.",
        [borrow("chosen", max_power=3), summon(MOTH)], "common", "a red spotlight on a singer as a demon walks toward her, dazed",
        target="enemy_unit")
B.unit("wax_bouncer", "Wax Bouncer", 3, 3, 4, ["tough"], "When you borrow a unit, grant me +1|+0.",
       [ab("you_steal", perm("self", 1, 0))], "common", "a hulking bouncer made of half-melted red wax",
       subtypes=FIEND)
B.landmark("red_smoke_machine", "Red Smoke Machine", 2, "Round Start: Summon a Velvet Moth.", [rs(summon(MOTH))],
           "common", "a brass smoke machine on a club stage pouring out red smoke")
B.spell("one_more_song", "One More Song", 1, "burst", "Grant an ally +2|+1 this round. Summon a Velvet Moth.",
        [temp("chosen", 2, 1), summon(MOTH)],
        "common", "a singer raising a gloved hand as the crowd sways", target="ally_unit")
B.unit("dance_floor_fiend", "Dance Floor Fiend", 4, 4, 4, [], "When you borrow a unit, summon a Velvet Moth.",
       [ab("you_steal", summon(MOTH))], "rare", "a demon dancing alone under a disco ball full of moths",
       subtypes=FIEND)
B.spell("chandelier_drop", "Chandelier Drop", 4, "slow", "Deal 3 to an enemy. Summon a Velvet Moth.",
        [dmg("chosen", 3), summon(MOTH)], "rare", "a huge candle chandelier crashing down onto a demon",
        target="enemy_unit")
B.champion_spell("velvet_kiss", "Smoke-Red Kiss", 2, "slow", "Borrow an enemy follower until Round End. Grant it +1|+0.",
                 [borrow("chosen"), perm("chosen", 1, 0)],
                 "a red lipstick kiss glowing on a demon's cheek as red smoke pulls it away", target="enemy_unit")
# support (8)
B.unit("cigarette_girl", "Tray Girl", 1, 1, 2, [], "When summoned: Summon a Velvet Moth.",
       [ab("on_summon", summon(MOTH))], "common", "a smiling demon with a tray of glowing red sweets", subtypes=FIEND,
       support=True)
B.spell("dim_the_lights", "Dim the Lights", 2, "fast", "Grant your allies Elusive this round.",
        [grant("all_allies", "elusive", "round")], "common", "a club going dark except for red eyes", support=True)
B.unit("moth_keeper", "Moth Keeper", 3, 2, 4, [], "Round Start: Summon a Velvet Moth.", [rs(summon(MOTH))], "common",
       "a pale demon with a lantern full of crimson moths", subtypes=FIEND, support=True)
B.spell("call_and_response", "Call and Response", 2, "burst",
        "Borrow the weakest enemy follower until Round End. Draw 1.", [borrow("weakest_enemy_follower"), draw(1)], "common", "a crowd of demons singing along, eyes glazed red",
        support=True)
B.unit("velvet_rope_guard", "Velvet Rope Guard", 2, 2, 3, ["challenger"], "When you borrow a unit, grant me +1|+1.",
       [ab("you_steal", perm("self", 1, 1))], "common",
       "a demon bouncer behind a red velvet rope", subtypes=FIEND, support=True)
B.spell("swarm_of_moths", "Swarm of Moths", 3, "slow", "Summon 3 Velvet Moths.", [summon(MOTH, 3)], "common",
        "a cloud of crimson moths bursting out of a club door into the rain", support=True)
B.unit("torch_singer", "Torch Singer", 4, 3, 5, [], "When summoned: Borrow the weakest enemy follower until Round End.",
       [ab("on_summon", borrow("weakest_enemy_follower"), cond=HAS_FOLLOWER)], "rare",
       "a sad demon singer in a sequinned dress at a piano", subtypes=FIEND, support=True)
B.spell("encore_please", "Roaring Applause", 3, "fast", "Grant your Elusive allies +2|+1 this round. Draw 1.",
        [op("buff", target="all_allies", power=2, health=1, duration="round", with_keyword="elusive"), draw(1)],
        "common",
        "a demon crowd on its feet clapping, moths rising like confetti", support=True)
ch.deck = {X + "velvetine": 2, X + "velvet_kiss": 2, X + "coat_check_girl": 2, X + "last_song": 2,
           X + "wax_bouncer": 2, X + "red_smoke_machine": 2, X + "one_more_song": 2, X + "dance_floor_fiend": 2,
           X + "cigarette_girl": 2, X + "call_and_response": 2}
ch.reward_cards = [X + "chandelier_drop"]
ch.stars = {
    1: S("Opening Number", "Game Start: Add 1 borrow toward my level-up. When you borrow a unit, grant it +1|+1.",
         gs(ctr("units_borrowed")), ab("you_steal", perm("event_unit", 1, 1))),
    2: S("VIP Table", "Game Start: Gain 1 mana gem and create a Last Song in hand.", gs(gem(), create(X + "last_song"))),
    3: S("Packed Dance Floor", "Game Start: Add 2 borrows toward my level-up. When you borrow a unit, grant it +1|+1 and "
                       "summon a Velvet Moth.",
         gs(ctr("units_borrowed", 2)), ab("you_steal", perm("event_unit", 1, 1), summon(MOTH))),
    4: S("Nobody Leaves Early", "When a borrowed unit attacks, it gets +2|+0 this round.",
         ab("ally_attacks", temp("event_unit", 2, 0), cond=cond("event_unit_has_keyword", keyword=BW))),
    5: S("Velvet Touch", "When you summon a Velvet Moth, grant it +1|+0.",
         ab("ally_summoned", perm("event_unit", 1, 0), cond=cond("event_card_is", card=MOTH))),
    6: S("The Song Never Ends", "Round Start: Borrow every enemy follower with 2 or less Power until Round End.",
         rs(borrow("all_enemies", max_power=2), cond=HAS_ENEMY)),
}
ch.sig = ("Red Lipstick", 1, 2, ["elusive", "lifesteal"])
ch.relic = ("Cracked Gramophone", "When you borrow a unit, summon a Velvet Moth.", [ab("you_steal", summon(MOTH))])
ch.mark3 = ("Mark of the Kiss", "You'll remember the song, not the singer.",
            "When you borrow a unit, draw 1 (once a round).", [ab("you_steal", draw(1), per_round=1)])
ch.mark6 = ("Mark of the Red Smoke", "Every exit leads back to the dance floor.",
            "Round End: Grant your Elusive allies +1|+0.",
            [re_(op("buff", target="all_allies", power=1, health=0, duration="permanent", with_keyword="elusive"))])
ch.item = dict(slug="velvet_glove", name="Velvet Glove", rarity="rare", slots=["unit"],
               text="When summoned: Summon a Velvet Moth.", look="a long black velvet opera glove with a red moth on it",
               arch="swarm", abilities=[ab("on_summon", summon(MOTH))])
ch.level_items = [(X + "coat_check_girl", "base:item_whetstone", "Your Coat Check Fiends start with Whetstone (+2|+0)"),
                  (X + "one_more_song", "base:item_thrift_rune", "Your One More Songs start with Thrift Rune (cost 1 less)"),
                  (X + "wax_bouncer", "base:item_padded_vest", "Your Wax Bouncers start with Padded Vest (+0|+3)"),
                  (X + "last_song", "base:item_insight_rune", "Your Last Songs start with Insight Rune (also draw 1)"),
                  (X + "dance_floor_fiend", "base:item_giants_pulse", "Your Dance Floor Fiends start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Opening Night", "Velvetine is opening a new club in {adventure}, and the locals haven't been invited "
             "yet.",
             "Everyone came. Nobody remembers leaving."),
            ("Hecklers", "A gang of demons in {adventure} has been talking over Velvetine's songs.",
             "They're quiet now. They're also her new waiters."),
            ("Lost Moth", "One of Velvetine's moths flew off to {adventure} and didn't come back.",
             "She found it, and two hundred more. The club is very full."),
            ("Last Dance", "Velvetine plans one song loud enough for the whole Hellbreak to hear, starting in "
             "{adventure}.",
             "The whole city danced until morning. Then the smoke cleared, and the moths went home.")]
ch.look = ("a glamorous nightclub singer with long wavy crimson hair, a red velvet off-shoulder gown and long black "
           "gloves, an old-fashioned microphone",
           "a smoky red-lit nightclub stage, crimson moths and candles, violet hellfire under the dance floor")
ch.final_look = "a demon queen of red smoke and candle wax with a crown of candles and huge moth wings"
ch.star_motif = "a crimson moth over a lipstick kiss"
ch.relic_look = "a cracked brass gramophone horn spilling red smoke and moths"
ch.portraits = ("vel_c_modern", "vel_c2_modern", "vel_c3_modern")

# =====================================================================================================================
# 5. Gorrow, the Last Train: Carriage. Carriages graft onto your strongest ally; Gorrow grows with every graft.
# =====================================================================================================================
ch = B.champion("gorrow", "Gorrow, the Last Train", "The Last Train", HB, "the abandoned line under the river",
                "Nobody takes the last train home any more. Gorrow is what it turned into: a centipede of rusted "
                "carriages with a headlight for an eye, and every carriage it swallows makes it longer.",
                "ramp", ["growth", "swarm"], "beginner", ["giants", "swarm"], "fiend", "maw")
ch.short = "Gorrow"
B.form("gorrow", "Gorrow, the Last Train", 5, 4, 6, ["tough"],
       "When you Graft, grant me +1|+1. Level up: You've Grafted 3 times.",
       [ab("ally_grafted", perm("self", 1, 1))],
       "a huge demon centipede made of a rusted subway train, carriage segments for a body, a single glaring "
       "headlight eye and a jaw of twisted rails, crawling out of a tunnel",
       level_up=lu("grafts", 3, "gorrow_2"))
B.form("gorrow_2", "Gorrow, Night Express", 5, 6, 8, ["tough", "overwhelm"],
       "Round Start: Summon a Rusted Carriage. When you Graft, grant me +1|+1. Level up: You've Grafted 7 times.",
       [rs(summon(CAR)), ab("ally_grafted", perm("self", 1, 1))],
       "the train-centipede longer and burning, sparks flying from its legs, carriage windows glowing with hellfire",
       level_up=lu("grafts", 7, "gorrow_3"))
B.form("gorrow_3", "Gorrow, End of the Line", 5, 9, 11, ["tough", "overwhelm"],
       "Round Start: Summon 2 Rusted Carriages. When you Graft, grant me +1|+1 and deal 1 to every enemy.",
       [rs(summon(CAR, 2)), ab("ally_grafted", perm("self", 1, 1), dmg("all_enemies", 1))],
       "a colossal train-centipede coiled around a whole subway station, a giant fanged maw of rails and a ring of "
       "headlights")
B.unit("rusted_carriage", "Rusted Carriage", 1, 1, 1, [CG], "", [], None,
       "a single rusted subway carriage on stubby demon legs", subtypes=FIEND, token=True)
B.unit("passenger_fiend", "Passenger Fiend", 2, 2, 2, [CG], "", [], "common",
       "a grey demon commuter with a newspaper melting into a train seat", subtypes=FIEND)
B.unit("freight_car", "Freight Car", 4, 3, 5, [CG, "tough"], "", [], "common",
       "a heavy steel freight wagon with claws for wheels", subtypes=FIEND)
B.spell("third_rail", "Third Rail", 2, "fast", "Deal 2 to an enemy. Grant your strongest ally +1|+0.",
        [dmg("chosen", 2), perm("strongest_ally", 1, 0)], "common", "a blue spark arcing from a subway rail into a demon",
        target="enemy_unit")
B.landmark("signal_box", "Signal Box", 2, "Round Start: Summon a Rusted Carriage.", [rs(summon(CAR))], "common",
           "an old brick signal box on a dark railway with one red light glowing")
B.unit("track_worker", "Track Worker", 1, 1, 2, [], "When summoned: Create a Passenger Fiend in hand.",
       [ab("on_summon", create(X + "passenger_fiend"))], "common",
       "a tired demon track worker in an orange vest with a lantern", subtypes=FIEND)
B.spell("full_steam", "Open Throttle", 3, "slow", "Grant your strongest ally +2|+2 and Overwhelm.",
        [perm("strongest_ally", 2, 2), grant("strongest_ally", "overwhelm")], "common",
        "a train's headlight blazing as it bursts out of a tunnel", )
B.unit("tunnel_crawler", "Tunnel Crawler", 3, 3, 3, [CG], "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", dmg("weakest_enemy", 1), cond=HAS_ENEMY)], "rare",
       "a demon with a train's bogie for legs scuttling down a tunnel wall", subtypes=FIEND)
B.champion_spell("mind_the_gap", "Mind the Gap", 4, "slow", "Summon 2 Rusted Carriages. Grant your strongest ally Overwhelm.",
                 [summon(CAR, 2), grant("strongest_ally", "overwhelm")],
                 "a subway platform edge glowing as the gap fills with hungry rusted carriages")
# support (8)
B.unit("ticket_inspector", "Ticket Inspector", 2, 2, 3, [], "When summoned: Summon a Rusted Carriage.",
       [ab("on_summon", summon(CAR))], "common", "a demon ticket inspector with a hole punch and a lantern",
       subtypes=FIEND, support=True)
B.spell("coupling", "Coupling", 1, "burst", "Summon a Rusted Carriage. Draw 1.", [summon(CAR), draw(1)], "common",
        "two subway carriages clanking together in a shower of sparks", support=True)
B.unit("dining_car", "Dining Car", 3, 2, 5, [CG], "When summoned: Heal your allies 2.",
       [ab("on_summon", heal("all_allies", 2))], "common", "an old dining carriage with tables set for ghosts",
       subtypes=FIEND, support=True)
B.unit("night_bus_fiend", "Night Bus Fiend", 4, 4, 4, [CG, "quick_attack"], "", [], "common",
       "a double-decker bus demon with headlight eyes", subtypes=FIEND, support=True)
B.spell("rush_hour", "Rush Hour", 3, "slow", "Summon 3 Rusted Carriages.", [summon(CAR, 3)], "common",
        "a flood of rusted carriages pouring out of a tunnel", support=True)
B.unit("conductor", "Ghost Conductor", 3, 3, 3, [], "When you Graft, draw 1 (once a round).",
       [ab("ally_grafted", draw(1), per_round=1)], "rare", "a faceless conductor in a peaked cap with a lantern",
       subtypes=FIEND, support=True)
B.spell("emergency_brake", "Emergency Brake", 2, "fast", "Stun an enemy. Grant your strongest ally +0|+2.",
        [stun("chosen"), perm("strongest_ally", 0, 2)], "common", "a red emergency brake handle pulled down in sparks",
        target="enemy_unit", support=True)
B.unit("sleeper_car", "Sleeper Car", 5, 4, 7, [CG, "tough"], "", [], "rare",
       "a long sleeper carriage with glowing eyes in every bunk", subtypes=FIEND, support=True)
ch.deck = {X + "gorrow": 2, X + "mind_the_gap": 2, X + "passenger_fiend": 2, X + "freight_car": 2,
           X + "third_rail": 2, X + "signal_box": 2, X + "track_worker": 2, X + "full_steam": 2,
           X + "ticket_inspector": 2, X + "coupling": 2}
ch.reward_cards = [X + "tunnel_crawler"]
ch.stars = {
    1: S("First Stop", "Game Start: Add 1 Graft toward my level-up. When you Graft, grant your strongest ally +0|+1.",
         gs(ctr("grafts")), ab("ally_grafted", perm("strongest_ally", 0, 1))),
    2: S("Timetable", "Game Start: Gain 1 mana gem and create a Coupling in hand.", gs(gem(), create(X + "coupling"))),
    3: S("Express Service", "Game Start: Add 2 Grafts toward my level-up. When you Graft, grant your strongest ally "
                            "+1|+1.",
         gs(ctr("grafts", 2)), ab("ally_grafted", perm("strongest_ally", 1, 1))),
    4: S("All Aboard", "When you summon a unit with Carriage, grant your strongest ally Tough.",
         ab("ally_summoned", grant("strongest_ally", "tough"), cond=cond("event_unit_has_keyword", keyword=CG))),
    5: S("Through Train", "When you Graft, deal 1 to the weakest enemy.",
         ab("ally_grafted", dmg("weakest_enemy", 1), cond=HAS_ENEMY)),
    6: S("End of the Line", "Round Start: Summon a Rusted Carriage for each ally you have, up to 3.",
         rs(op("repeat", times={"min": [N("allies"), 3]}, effects=[summon(CAR)]))),
}
ch.sig = ("Headlight Eye", 2, 3, ["overwhelm", "tough"])
ch.relic = ("Punched Ticket", "Game Start: Create a Rush Hour in hand.",
            [gs(create(X + "rush_hour"))])
ch.mark3 = ("Mark of the Rails", "You can hear it coming long before you see it.",
            "Round Start: Summon a Rusted Carriage (first round only).",
            [rs(summon(CAR), per_game=1)])
ch.mark6 = ("Mark of the Last Train", "No one gets off.",
            "When you Graft, grant your other allies +1|+0.",
            [ab("ally_grafted", perm("other_allies", 1, 0))])
ch.item = dict(slug="rail_spike", name="Rail Spike", rarity="rare", slots=["unit"], text="Carriage.",
               look="a long iron rail spike glowing with violet sparks", arch="swarm", keywords=[CG])
ch.level_items = [(X + "passenger_fiend", "base:item_whetstone", "Your Passenger Fiends start with Whetstone (+2|+0)"),
                  (X + "third_rail", "base:item_thrift_rune", "Your Third Rails start with Thrift Rune (cost 1 less)"),
                  (X + "freight_car", "base:item_padded_vest", "Your Freight Cars start with Padded Vest (+0|+3)"),
                  (X + "full_steam", "base:item_insight_rune", "Your Open Throttles start with Insight Rune (also draw 1)"),
                  (X + "ticket_inspector", "base:item_giants_pulse", "Your Ticket Inspectors start with Giant's Pulse (+3|+3 and Regeneration)")]
ch.story = [("Last Departure", "The last train leaves for {adventure} at midnight. Gorrow is the last train.",
             "Every passenger arrived. None of them got off."),
            ("New Line", "Gorrow is digging a new tunnel straight through {adventure}.",
             "The tunnel is finished. The city has one less street and one more station."),
            ("Rush Hour", "There are more carriages to swallow in {adventure} than anywhere else in the city.",
             "Gorrow is longer than it has ever been. It still isn't long enough."),
            ("End of the Line", "Gorrow's tracks all lead to {adventure}, where the oldest station waits.",
             "The station is gone. Somewhere under the river, a headlight is still glowing.")]
ch.look = ("a huge demon centipede made of a rusted subway train, carriage segments for a body, a single glaring "
           "headlight eye and a jaw of twisted rails",
           "a flooded subway tunnel at night, sparks and violet hellfire along the rails")
ch.final_look = "a colossal train-centipede coiled around a subway station with a ring of headlights"
ch.star_motif = "a train headlight inside a fanged maw of rails"
ch.relic_look = "a punched paper subway ticket glowing at the holes"
ch.portraits = ("gor_c_modern", "gor_c2_modern", "gor_c3_modern")

# =====================================================================================================================
# General reward cards (reward_pool), two per villain.
# =====================================================================================================================
B.use("vaultmaw")
B.unit("gold_teeth_imp", "Gold-Teeth Imp", 2, 3, 2, [], "When summoned: Give the strongest enemy 1 Debt.",
       [ab("on_summon", debt("strongest_enemy"), cond=HAS_ENEMY)], "common",
       "a grinning imp with a mouth full of gold teeth", subtypes=FIEND, general=True)
B.spell("ious", "IOU", 1, "burst", "Give an enemy 1 Debt. Draw 1.", [debt("chosen"), draw(1)], "common",
        "a crumpled IOU note glowing gold", target="enemy_unit", general=True)
B.use("cressida")
B.unit("glowing_volunteer", "Glow-Vein Runner", 2, 2, 2, [INF], "", [], "common",
       "a runner with violet glowing veins sprinting through traffic", subtypes=FIEND, general=True,
       stacks={INF: 1})
B.spell("adrenaline", "Demon Adrenaline", 1, "fast", "Give an ally 1 Infused and +1|+0 this round.",
        infuse("chosen") + [temp("chosen", 1, 0)], "common", "a cracked adrenaline pen leaking violet light",
        target="ally_unit", general=True)
B.use("harrow")
B.unit("trapper", "Sewer Trapper", 2, 2, 3, [], "When summoned: Make the weakest enemy Quarry.",
       [ab("on_summon", grant("weakest_enemy", QR), cond=HAS_ENEMY)], "common",
       "a trapper in waders setting a snare in a sewer tunnel", subtypes=FIEND, general=True)
B.spell("mark_the_prey", "Paint the Prey", 1, "burst", "Make an enemy Quarry. Grant an ally +1|+0 this round.",
        [grant("chosen", QR), temp("strongest_ally", 1, 0)], "common", "a smear of green paint on a demon's back",
        target="enemy_unit", general=True)
B.use("velvetine")
B.unit("club_moth", "Club Moth Swarm", 3, 2, 2, ["elusive"], "When summoned: Summon a Velvet Moth.",
       [ab("on_summon", summon(MOTH))], "common", "a swirl of crimson moths around a neon club sign",
       subtypes=FIEND, general=True)
B.spell("spotlight", "Red Spotlight", 2, "fast", "Stun an enemy. Summon a Velvet Moth.", [stun("chosen"), summon(MOTH)],
        "common", "a red spotlight pinning a demon in place on stage", target="enemy_unit", general=True)
B.use("gorrow")
B.unit("rail_rat", "Rail Rat", 1, 1, 1, [CG], "", [], "common", "a rat-like demon riding a sparking rail",
       subtypes=FIEND, general=True)
B.spell("signal_failure", "Signal Failure", 2, "fast", "Stun an enemy. Summon a Rusted Carriage.",
        [stun("chosen"), summon(CAR)], "common", "a broken red signal light flickering over a dark tunnel",
        target="enemy_unit", general=True)
