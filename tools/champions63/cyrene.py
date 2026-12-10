"""Cyrene Stillword (Iron Dominion, Expansion 1; design-space champion 2026-12-08): Unweave. An Unweave cancels the
newest enemy spell waiting on the stack before it can happen (op unweave {max_cost}; counter unwoven). Her Silences
count as Unweaves for her level-up. Engine: tests/suites/mechanics_batch3.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "cyrene")
ID = "Iron Dominion"

UNWEAVE = B.keyword("unweave", "Unweave",
                    "Unweave: The newest enemy spell waiting to happen is cancelled. It never happens.",
                    glyph="a quill cutting a glowing thread in two", look="chains", ai_value=0.0)


def unweave(max_cost=None):
    return op("unweave", max_cost=max_cost) if max_cost is not None else op("unweave")


def hush(t):
    return [op("silence", target=t), ctr("unwoven")]


ch = B.champion("cyrene", "Cyrene Stillword", "The Last Word", ID, "the silent courts of Highvault",
                "Cyrene sits on the High Court of the Iron Dominion, where every spell cast in the city must first be "
                "written down. When she reads one she does not like, she draws a line through it, and the spell "
                "simply never was.", "control", ["removal", "spells"], "expert", ["lockdown", "spells"], "mage",
                "eye")
B.form("cyrene", "Cyrene Stillword", 3, 3, 5, [UNWEAVE],
       "When summoned: Create a Snip the Thread in hand. Level up: You've Unwoven or Silenced 3 times.",
       [ab("on_summon", create(X + "snip_the_thread"))],
       "a stern grey-haired woman judge in black and silver robes holding a quill like a blade, a glowing thread cut "
       "in two before her", level_up=lu("unwoven", 3, "cyrene_2"))
B.form("cyrene_2", "Cyrene, Reader of Spells", 3, 4, 6, [UNWEAVE],
       "Round Start: Create a Fleeting Snip the Thread in hand. When you cast a spell: Deal 1 to the strongest enemy "
       "and the enemy Nexus. Level up: 7 Unweaves or Silences.",
       [rs(create(X + "snip_the_thread", fleeting=True)), ab("spell_cast", dmg("strongest_enemy", 1), dmg("enemy_nexus", 1))],
       "the judge reading a scroll of burning spells and striking them out one by one",
       level_up=lu("unwoven", 7, "cyrene_3"))
B.form("cyrene_3", "Cyrene, the Last Word", 3, 6, 8, [UNWEAVE, "spellshield"],
       "Round Start: Create a Fleeting Unweave in hand and Silence the strongest enemy. When you cast a spell: Deal "
       "1 to all enemies and the enemy Nexus.",
       [rs(create(X + "unweave_spell", fleeting=True), op("silence", target="strongest_enemy")),
        ab("spell_cast", dmg("all_enemies", 1), dmg("enemy_nexus", 1))],
       "the judge standing in a vast silent hall as every spell in the air unravels into loose glowing threads")

# own cards
B.spell("unweave_spell", "Unweave", 3, "fast", "Unweave. Draw 1.", [unweave(), draw(1)], "rare",
        "a single glowing thread of magic being pulled loose and unravelling", kw=[UNWEAVE])
B.spell("snip_the_thread", "Snip the Thread", 1, "burst", "Unweave a spell that costs 3 or less.",
        [unweave(3)], "common", "a small pair of silver scissors cutting a thread of light", kw=[UNWEAVE])
B.spell("gag_order", "Gag Order", 2, "fast", "Silence an enemy. Draw 1.", hush("chosen") + [draw(1)], "common",
        "a court seal pressed over a sorcerer's mouth, glowing silver", target="enemy_unit")
B.spell("stilled_tongue", "Stilled Tongue", 3, "fast", "Silence and Stun an enemy.",
        hush("chosen") + [op("stun", target="chosen")], "common",
        "a mage frozen mid-word, the spell dying on his lips", target="enemy_unit")
B.unit("court_scribe", "Court Scribe", 1, 1, 3, [], "When summoned: Create a Snip the Thread in hand.",
       [ab("on_summon", create(X + "snip_the_thread"))], "common",
       "a young scribe with ink-stained fingers writing on a long scroll", subtypes=["mage"])
B.unit("thread_warden", "Thread-Warden", 3, 3, 4, [], "When summoned: Silence the strongest enemy.",
       [ab("on_summon", *hush("strongest_enemy"))], "common",
       "a guard in grey plate holding a staff wound with silver thread", subtypes=["soldier"])
B.unit("hushed_inquisitor", "Hushed Inquisitor", 4, 4, 6, ["tough"], "When you cast a spell: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0))], "rare", "a masked inquisitor in black robes with a sealed book",
       subtypes=["mage"])
B.landmark("hall_of_quiet", "Hall of Quiet", 3, "Round Start: Create a Fleeting Snip the Thread in hand.",
           [rs(create(X + "snip_the_thread", fleeting=True))], "rare",
           "a vast silent courtroom of grey stone with tall windows and empty benches")
B.champion_spell("strike_from_the_record", "Strike from the Record", 3, "fast",
                 "Unweave. Grant your champions +2|+2.", [unweave(), perm("ally_champions", 2, 2)],
                 "a quill drawing a bold line through a burning line of spell-writing", kw=[UNWEAVE])

# support cards (8)
B.unit("silent_clerk", "Silent Clerk", 1, 2, 2, [], "When you cast a spell: Grant me +0|+1.",
       [ab("spell_cast", perm("self", 0, 1))], "common", "a clerk with a finger to her lips stamping a document",
       support=True, subtypes=["mage"])
B.spell("objection", "Objection", 2, "burst", "Unweave a spell that costs 4 or less.", [unweave(4)], "common",
        "a silver quill drawing a glowing line through a spell's floating runes, the runes cracking apart", support=True, kw=[UNWEAVE])
B.spell("sealed_lips", "Sealed Lips", 1, "burst", "Silence an enemy follower.",
        hush("chosen"), "common", "a wax seal stamped over a scroll", target="enemy_unit", support=True)
B.unit("bailiff", "Bailiff", 3, 3, 5, [], "When summoned: Create a Sealed Lips in hand.",
       [ab("on_summon", create(X + "sealed_lips"))], "common", "a burly bailiff in a grey uniform with a heavy key ring",
       support=True, subtypes=["soldier"])
B.spell("recess", "Recess", 3, "slow", "Draw 2. Grant your champions +1|+1.", [draw(2), perm("ally_champions", 1, 1)],
        "common", "a courtroom emptying for a break, papers left on the benches", support=True)
B.landmark("archive_of_struck_spells", "Archive of Struck Spells", 1, "When you cast a spell: Grant your strongest "
           "ally +1|+1.", [ab("spell_cast", perm("strongest_ally", 1, 1))], "common",
           "shelves of scrolls with every line crossed out in silver ink", support=True)
B.unit("high_justice", "High Justice", 6, 5, 7, ["spellshield"], "When summoned: Silence all enemies.",
       [ab("on_summon", *hush("all_enemies"))], "epic", "a towering judge in a silver mask on a high throne",
       support=True, subtypes=["knight"])
B.unit("oathbound_witness", "Oathbound Witness", 2, 2, 4, [], "When summoned: Draw 1.",
       [ab("on_summon", draw(1))], "common", "a nervous witness with a hand raised, swearing an oath on a book",
       support=True, subtypes=["soldier"])

ch.deck = {X + "cyrene": 2, X + "strike_from_the_record": 2, X + "snip_the_thread": 2, X + "gag_order": 2,
           X + "court_scribe": 2, X + "thread_warden": 2, X + "stilled_tongue": 2, X + "silent_clerk": 2,
           X + "objection": 2, X + "bailiff": 2}
ch.reward_cards = [X + "unweave_spell", X + "hall_of_quiet", X + "hushed_inquisitor"]

ch.stars = {
    1: S("Opening Statement", "Game Start: Create an Unweave in hand. Cyrene counts 1 Unweave toward her level-up.",
         gs(create(X + "unweave_spell"), ctr("unwoven", 1))),
    2: S("Court Robes", "Game Start: Gain 1 mana gem and create a Court Scribe in hand.",
         gs(gem(), create(X + "court_scribe"))),
    3: S("Struck Out", "When you cast a spell: Grant your champions +1|+0 and deal 1 to the weakest enemy.",
         ab("spell_cast", perm("ally_champions", 1, 0), dmg("weakest_enemy", 1))),
    4: S("Silence in Court", "Round Start: Silence the strongest enemy. It counts as an Unweave.",
         rs(op("silence", target="strongest_enemy"), ctr("unwoven"))),
    5: S("Precedent", "When you cast a spell: Grant your other allies +0|+1.",
         ab("spell_cast", perm("other_allies", 0, 1))),
    6: S("The Final Verdict", "Round Start: Unweave and Silence all enemies.",
         rs(unweave(), op("silence", target="all_enemies"))),
}
ch.alone3 = True
ch.sig = ("Silver Quill of Judgement", 2, 2, ["spellshield"])
ch.sig_text = "+2|+2 and SpellShield. When I attack: Silence the strongest enemy."
ch.sig_abilities = [ab("on_attack", *hush("strongest_enemy"))]
ch.relic = ("Book of Struck Spells", "Game Start: Create a Snip the Thread and a Sealed Lips in hand.",
            [gs(create(X + "snip_the_thread"), create(X + "sealed_lips"))])
ch.mark3 = ("Mark of the Last Word", "She reads every spell. Most never happen.",
            "Once a round, when you cast a spell: Draw 1 and grant your champions +0|+1.",
            [ab("spell_cast", perm("ally_champions", 0, 1), draw(1), per_round=1)])
ch.mark6 = ("Mark of the Silent Court", "In her court, only one voice is heard.",
            "Round Start: Silence the weakest enemy and grant your champions +1|+1.",
            [rs(op("silence", target="weakest_enemy"), perm("ally_champions", 1, 1))])
ch.item = dict(slug="silver_scissors", name="Silver Scissors", rarity="rare", slots=["unit"],
               text="When summoned: Create a Snip the Thread in hand.", look="a small pair of silver scissors",
               arch="spells", abilities=[ab("on_summon", create(X + "snip_the_thread"))])
ch.level_items = level_items(("court_scribe", "Court Scribe", VEST), ("thread_warden", "Thread-Warden", WHET),
                             ("silent_clerk", "Silent Clerk", VEST), ("snip_the_thread", "Snip the Thread", INSIGHT),
                             ("gag_order", "Gag Order", THRIFT))
ch.story = [("The Loud Mage", "A mage in {adventure} casts spells in the street to frighten people.",
             "Cyrene struck out every one. He is learning to juggle instead."),
            ("The Forbidden Spell", "Someone in {adventure} is writing a spell that must never be cast.",
             "Cyrene read it once. Then she unwove every word."),
            ("The Trial", "A war-witch of {adventure} stands trial for breaking the peace.",
             "The witch cast her worst spell in the courtroom. It never happened."),
            ("The Last Word", "The oldest spell in the world is waking under {adventure}.",
             "Cyrene had the last word. It was \"no\".")]
ch.look = ("a stern grey-haired woman judge in black and silver robes holding a quill like a blade",
           "a vast silent courtroom of grey stone and silver light")
ch.final_look = ("the judge standing in a vast silent hall as every spell in the air unravels into loose glowing "
                 "threads")
ch.star_motif = "a quill cutting a thread"
ch.relic_look = "a heavy grey book with every page crossed out in silver ink"

# general reward cards
B.spell("countermand", "Countermand", 2, "burst", "Unweave a spell that costs 2 or less. Draw 1.",
        [unweave(2), draw(1)], "common", "an officer raising a hand to halt a casting mage", general=True,
        kw=[UNWEAVE])
B.unit("magistrate", "Magistrate", 3, 3, 3, [], "When summoned: Silence the weakest enemy. Draw 1.",
       [ab("on_summon", op("silence", target="weakest_enemy"), draw(1))], "common",
       "a magistrate in a grey wig reading a sentence", general=True, subtypes=["mage"])
