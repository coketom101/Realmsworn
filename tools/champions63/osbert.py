"""Osbert Daub (Greywall, Expansion 1, 2026-12-22): a sign painter who repaints what cards say. Rewrite (op rewrite): a card
in your hand gets bigger numbers, reaches everyone instead of one, or happens twice, and its text says so (items with a
"rewrite" rule, src/engine/card_rewrite.gd). Counter rewrites; trigger card_rewritten."""
from champions63.small_extras import *

B = Batch("expansion1", "osbert")
REW = B.keyword("rewrite", "Rewrite",
                "Rewrite: Choose one of three repainted cards from your hand: bigger numbers, everyone instead of one, or "
                "everything twice.", glyph="a paintbrush crossing out a word on a signboard", look="petals", ai_value=0.0)


def ink(key, name, rule, text, look):
    B.items.append({"id": X + "ink_" + key, "name": name, "rarity": "epic", "archetype": "rewrite", "weight": 0,
                    "applies_to": ["unit", "champion", "spell", "equipment", "landmark"], "text": text, "rewrite": rule})
    INK_LOOKS[X + "ink_" + key] = look


INK_LOOKS = {}
ink("bigger", "Bigger Letters", {"numbers": 2}, "Rewritten: Its numbers are 2 higher.",
    "a dripping brush painting a very large red numeral")
ink("wider", "For Everyone", {"targets": "all"}, "Rewritten: One becomes all.",
    "a brush painting many small figures in a ring")
ink("again", "Read It Twice", {"again": True}, "Rewritten: It happens twice.",
    "two identical painted signs, one overlapping the other, wet paint")
ink("smaller", "Smudged", {"numbers": -1}, "Rewritten: Its numbers are 1 lower.",
    "a thumb smearing the paint of a small number")


def rw(kind="any", **k):
    return op("rewrite", rewrite=kind, ask=True, **k)


SMUDGE = op("rewrite", rewrite="smaller", side="enemy")


def did(*e, **k):
    return ab("card_rewritten", *e, **k)


ch = B.champion("osbert", "Osbert Daub", "The Wandering Brush", "Greywall", "Signwright's Row, Greywall market",
                "Osbert paints signs. One night, a little drunk, he changed BEWARE OF THE DOG to BEWARE OF THE DOGS, and in "
                "the morning there were two. He has been very careful with his spelling since, and not careful with anything "
                "else.", "combo", ["spells", "engine"], "expert", ["spells", "engine"], "mage", "lantern")
B.form("osbert", "Osbert Daub", 3, 4, 4, [REW],
       "When summoned: Rewrite a card in your hand. Level up: Rewrite 3 cards.", [ab("on_summon", rw())],
       "a lanky grinning sign painter in a paint-spattered smock, giant brush over his shoulder, letters dripping off a tavern "
       "sign and walking away", level_up=lu("rewrites", 3, "osbert_2"))
B.form("osbert_2", "Osbert, Fresh Paint", 3, 5, 5, [REW],
       "Round Start: Rewrite a card, and smudge one of the enemy's. Level up: Rewrite 8 cards.",
       [rs(rw(), SMUDGE)],
       "the sign painter swinging his brush in a great arc, wet glowing words flying off it and becoming birds and swords",
       level_up=lu("rewrites", 8, "osbert_3"))
B.form("osbert_3", "Osbert, Author of the Street", 3, 8, 7, [REW],
       "Round Start: Rewrite 2 cards. When you Rewrite a card: Grant all allies +1|+1.",
       [rs(rw(), rw()), did(perm("all_allies", 1, 1))],
       "the sign painter standing on a rooftop repainting the whole sky above a town with one enormous stroke")

B.unit("letter_boy", "Letter Boy", 1, 3, 3, [], "When summoned: Deal 1 to an enemy at random.",
       [ab("on_summon", dmg("random_enemy", 1))], "common", "a boy carrying a tray of brass letters through a market")
B.unit("bill_poster", "Bill Poster", 2, 3, 3, [], "When summoned: Grant your strongest ally +1|+1.",
       [ab("on_summon", perm("strongest_ally", 1, 1))], "common", "a woman pasting posters on a stone wall with a long brush")
B.spell("one_small_change", "One Small Change", 1, "burst", "Rewrite a card in your hand.", [rw()], "common",
        "a tiny brush adding one stroke to a painted word", kw=[REW])
B.spell("wet_paint", "Wet Paint", 2, "fast", "Deal 2 to an enemy. Draw 1.", [dmg("chosen", 2), draw(1)], "common",
        "a bucket of bright red paint thrown from a ladder", target="enemy_unit")
B.unit("spelling_mistress", "Spelling Mistress", 3, 3, 4, [], "When you Rewrite a card: I get +2|+1.",
       [did(perm("self", 2, 1))], "common", "a stern woman pointing a ruler at a misspelled shop sign")
B.landmark("signwrights_row", "Signwright's Row", 2, "When you Rewrite a card: Grant a random ally +1|+1.",
           [did(perm("random_ally", 1, 1))], "rare", "a narrow market street crowded with hundreds of painted hanging signs")
B.unit("two_headed_guard", "The Dogs", 4, 4, 5, ["challenger"], "When summoned: Stun an enemy at random.",
       [ab("on_summon", stun("random_enemy"))], "rare", "two huge identical guard dogs stepping off a painted sign",
       subtypes=["beast"])
B.spell("bold_type", "Bold Type", 2, "slow", "Grant an ally +2|+2. Rewrite a card in your hand.", [perm("chosen", 2, 2), rw()],
        "rare", "a giant golden letter lowered onto a shop front by ropes", target="ally_unit", kw=[REW])
B.champion_spell("read_it_again", "Read It Again", 2, "burst", "Draw 1. Rewrite a card in your hand.", [draw(1), rw()],
                 "a painter turning a sign around to show completely different words", kw=[REW])

B.unit("ladder_holder", "Ladder Holder", 1, 2, 4, [], "When you Rewrite a card: I get +1|+0.", [did(perm("self", 1, 0))],
       "common", "a patient girl holding a very tall ladder, paint drops on her hat", support=True)
B.spell("market_rumour", "Market Rumour", 1, "burst", "Draw 1. Grant an ally at random +1|+1.",
        [draw(1), perm("random_ally", 1, 1)], "common", "two fishwives whispering, words rising like smoke", support=True)
B.unit("ink_cat", "Ink Cat", 2, 3, 3, [], "When summoned: Smudge a card in the enemy's hand.", [ab("on_summon", SMUDGE)],
       "common", "a black cat leaving inky paw prints across a document", support=True, subtypes=["beast"])
B.spell("no_entry", "No Entry", 2, "fast", "Stun an enemy. Deal 1 to it.", [stun("chosen"), dmg("chosen", 1)], "common",
        "a freshly painted NO ENTRY sign nailed across a gate, a soldier stopped in front of it", target="enemy_unit",
        support=True)
B.unit("town_crier", "Hoarse Town Crier", 3, 3, 4, [], "Round Start: Grant your weakest ally +1|+1.",
       [rs(perm("weakest_ally", 1, 1))], "common", "a town crier with a scarf around his throat holding up a painted board",
       support=True)
B.landmark("the_blank_sign", "The Blank Sign", 3, "Round Start: Rewrite a card in your hand.", [rs(rw())], "epic",
           "an empty white signboard hanging over a dark alley, glowing faintly", support=True, kw=[REW])
B.unit("master_gilder", "Master Letterer", 4, 4, 4, [], "When summoned: Rewrite a card, then draw 1.",
       [ab("on_summon", rw(), draw(1))], "rare", "an elderly craftswoman painting a perfect golden letter under a magnifier",
       support=True)
B.spell("strike_that", "Strike That", 3, "fast", "Deal 3 to the strongest enemy. Smudge an enemy card.",
        [dmg("strongest_enemy", 3), SMUDGE], "common", "a thick black brush stroke crossing out a painted knight", support=True)
big(B, "the_word_giant", "The Word GIANT", 7, 7, 8, ["overwhelm"], "When you Rewrite a card: I get +2|+2.",
    [did(perm("self", 2, 2))], "epic", "a colossal figure built entirely of huge painted wooden letters wading through a town",
    subtypes=["construct"])

ch.deck = {X + "osbert": 2, X + "read_it_again": 2, X + "letter_boy": 2, X + "bill_poster": 2, X + "one_small_change": 2,
           X + "wet_paint": 2, X + "spelling_mistress": 2, X + "ladder_holder": 1, X + "no_entry": 2, X + "town_crier": 2,
           X + "the_word_giant": 1}
ch.reward_cards = [X + "two_headed_guard", X + "bold_type", X + "signwrights_row"]
ch.stars = {
    1: S("Steady Hand", "Game Start: Add 1 Rewrite toward my level-up. When you Rewrite a card: Grant a random ally "
         "+2|+0 and heal your Nexus 1.", gs(ctr("rewrites", 1)), did(perm("random_ally", 2, 0), heal("own_nexus", 1))),
    2: S("Spare Brush", "Game Start: Gain 1 mana gem and create a One Small Change in hand.",
         gs(gem(), create(X + "one_small_change"))),
    3: S("Everything Is a Sign", "Round Start: Rewrite the newest card in your hand.",
         rs(op("rewrite", rewrite="any", newest=True))),
    4: S("Read Aloud", "When you Rewrite a card: Deal 1 to all enemies.", did(dmg("all_enemies", 1))),
    5: S("Smock of Many Colours", "When you Rewrite a card: Grant your champions +1|+2.", did(perm("ally_champions", 1, 2))),
    6: S("The Whole Street Reads", "Round Start: Rewrite 2 cards at random and gain 1 mana gem.",
         rs(op("rewrite", rewrite="any"), op("rewrite", rewrite="any"), gem())),
}
ch.alone3 = True
ch.sig = ("The Two-Ended Brush", 2, 2, ["elusive"])
ch.sig_text = "+2|+2 and Elusive. Attack: Rewrite a card at random."
ch.sig_abilities = [ab("on_attack", op("rewrite", rewrite="any"))]
ch.relic = ("Tin of Honest Red", "When you Rewrite a card: Draw 1 if you have room. Round Start: Smudge an enemy card.",
            [did(draw(1), cond=[cmp({"count": "hand"}, "<", 10)]), rs(SMUDGE)])
ch.mark3 = ("Mark of the Wandering Brush", "It said NO. Now it says NOW.",
            "When you Rewrite a card: Refill 1 mana.", [did(op("refill_mana", amount=1))])
ch.mark6 = ("Mark of the Unwritten Sign", "He left one blank. It worries people.",
            "Round Start: Rewrite a card at random and smudge one of the enemy's.",
            [rs(op("rewrite", rewrite="any"), SMUDGE)])
ch.item = dict(slug="stub_of_chalk", name="Stub of Red Chalk", rarity="rare", slots=["unit"],
               text="When summoned: Rewrite a card at random.", look="a short stub of red chalk on a paint-stained rag",
               arch="spells", abilities=[ab("on_summon", op("rewrite", rewrite="any"))])
ch.level_items = level_items(("letter_boy", "Letter Boy", VEST), ("bill_poster", "Bill Poster", WHET),
                             ("wet_paint", "Wet Paint", INSIGHT), ("no_entry", "No Entry", INSIGHT),
                             ("spelling_mistress", "Spelling Mistress", VEST))
ch.story = [("Beware of the Dogs", "Every sign in {adventure} has changed overnight, and so has everything they point to.",
             "Osbert apologised to both dogs and moved on."),
            ("The Misspelled Bridge", "The sign in {adventure} says BRIGDE, and nobody can cross it.",
             "He fixed one letter. The river looked embarrassed."),
            ("A Sign for the King", "The walls of {adventure} want a sign that will keep an army out.",
             "He painted CLOSED. The army tried the handle, then went home."),
            ("The Blank Board", "Somebody in {adventure} is painting over Osbert's signs with nothing at all.",
             "He wrote THE END, looked at it for a while, and added a question mark.")]
ch.look = ("a lanky grinning sign painter in a paint-spattered smock with a giant brush over his shoulder",
           "a crooked market street under a grey town wall, painted signs coming alive")
ch.final_look = "the sign painter on a rooftop repainting the whole sky above a town with one enormous stroke"
ch.star_motif = "a paintbrush dripping a glowing letter"
ch.relic_look = "a dented tin of bright red paint with a brush standing in it, one drip shaped like a letter"

B.unit("chalk_urchin", "Chalk Urchin", 1, 2, 2, [], "When summoned: Rewrite a card at random.",
       [ab("on_summon", op("rewrite", rewrite="any"))], "common", "a street child drawing monsters on cobbles in chalk",
       general=True)
B.spell("small_print", "Small Print", 1, "burst", "Smudge a card in the enemy's hand. Draw 1.", [SMUDGE, draw(1)], "common",
        "a magnifying glass over tiny crawling letters", general=True)
