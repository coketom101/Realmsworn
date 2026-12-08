"""Orsolya and Imre (Cinderholt, Expansion 1; design-space champion 2026-12-08): partners who merge. Orsolya is the
champion, Imre her non-champion partner card. Partners: when summoned, if a partner pair is on your board, the elder
takes in the younger (its Power and Health; it is obliterated). Op fuse {host: [ids], partner: id}, counter fused.
Engine: tests/suites/mechanics_batch2.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "orsolya")
CH = "Cinderholt"
FORMS = [X + "orsolya", X + "orsolya_2", X + "orsolya_3"]

PARTNERS = B.keyword("partners", "Partners",
                     "When summoned: If my partner is on your board, we become one. The elder takes in the younger's "
                     "Power and Health.", glyph="two hands clasped together inside a ring of fire", look="embers",
                     ai_value=0.5)


def fuse(host, partner):
    return op("fuse", host=host if isinstance(host, list) else [X + host], partner=X + partner)


def pair_unit(key, name, cost, p, h, kw, host, partner, text, extra_ab, rarity, look, **k):
    return B.unit(key, name, cost, p, h, [PARTNERS] + list(kw), text,
                  [ab("on_summon", fuse(host, partner))] + list(extra_ab), rarity, look, **k)


GROW = perm("all_allies", 1, 1, with_keyword=PARTNERS)

ch = B.champion("orsolya", "Orsolya and Imre", "The Twin Flames", CH, "the bellows-halls of Emberdeep",
                "Orsolya works the hammer and her little brother Imre works the bellows. Apart, each is a fine smith. "
                "Side by side at one anvil, they burn hot enough to melt a mountain.",
                "midrange", ["growth", "swarm"], "beginner", ["empower", "swarm"], "smith", "flame")
B.form("orsolya", "Orsolya", 3, 3, 4, [PARTNERS],
       "Partners with Imre. When summoned: Create an Imre in hand. Level up: Partners have joined once.",
       [ab("on_summon", fuse(FORMS, "imre"), create(X + "imre"))],
       "a dark-haired woman glassblower with a leather mask pushed up on her head, turning a glowing ball of molten glass on a long iron pipe in a glass furnace",
       level_up=lu("fused", 1, "orsolya_2"))
B.form("orsolya_2", "Orsolya, Twin Flame", 3, 4, 5, [PARTNERS],
       "Partners with Imre. Round Start: Grant your Partners +1|+1 and create an Imre in hand. Level up: Partners "
       "have joined 3 times.",
       [ab("on_summon", fuse(FORMS, "imre")), rs(GROW, create(X + "imre"))],
       "the dark-haired glassblower and a lanky shaven-headed young man shaping one huge glowing glass sculpture together on two pipes",
       level_up=lu("fused", 3, "orsolya_3"))
B.form("orsolya_3", "Orsolya and Imre, One Fire", 3, 7, 7, [PARTNERS, "overwhelm"],
       "Partners with Imre. Round Start: Grant your Partners +2|+2. When I attack: Deal 2 to all enemies.",
       [ab("on_summon", fuse(FORMS, "imre")), rs(perm("all_allies", 2, 2, with_keyword=PARTNERS)),
        ab("on_attack", dmg("all_enemies", 2))],
       "a dark-haired sister and shaven-headed brother back to back inside a spinning sphere of molten glass and fire, iron pipes raised")
pair_unit("imre", "Imre, the Bellows Boy", 3, 3, 2, ["quick_attack"], FORMS, "imre",
          "Partners with Orsolya.", [], "epic",
          "a lanky shaven-headed young man with soot on his face carrying a long glowing glass pipe over his shoulder through a busy glass workshop", subtypes=["smith"])

# own cards: more partner pairs
pair_unit("anvil_twin", "Anvil Twin", 2, 2, 3, [], "anvil_twin", "hammer_twin", "Partners with Hammer Twin.", [],
          "common", "a stocky woman smith with a riveted iron buckler and long tongs, braced in a doorway of sparks", subtypes=["smith"])
pair_unit("hammer_twin", "Hammer Twin", 2, 3, 2, [], "anvil_twin", "hammer_twin", "Partners with Anvil Twin.", [],
          "common", "a stocky smith swinging a heavy hammer, grinning", subtypes=["smith"])
pair_unit("cinder_hound", "Grate Hound", 3, 3, 3, [], "cinder_hound", "ash_pup", "Partners with Ash Pup.", [],
          "common", "a lean coal-black hound with a glowing iron grate for a ribcage, embers spilling from its jaws", subtypes=["elemental"])
pair_unit("ash_pup", "Ash Pup", 1, 1, 2, [], "cinder_hound", "ash_pup",
          "Partners with Grate Hound. Last Breath: Create a Grate Hound in hand.",
          [ab("on_death", create(X + "cinder_hound"))], "common",
          "a small puppy of smouldering ash with ember eyes", subtypes=["elemental"])
B.spell("side_by_side", "Side by Side", 2, "burst", "Grant your Partners +2|+1.",
        [perm("all_allies", 2, 1, with_keyword=PARTNERS)], "common",
        "a woman and a young man back to back shielding a glowing glass furnace from a storm of sparks", kw=[PARTNERS])
B.spell("call_for_help", "Call for Help", 1, "burst", "Create an Imre in hand.", [create(X + "imre")], "common",
        "a smith leaning out of a forge door shouting for her brother")
B.landmark("shared_forge", "Shared Forge", 3, "Round Start: Grant your Partners +1|+1.", [rs(GROW)], "rare",
           "a double forge with two anvils facing each other under one chimney")
B.unit("emberdeep_smith", "Emberdeep Smith", 4, 4, 4, [], "When summoned: Grant your Partners +1|+0.",
       [ab("on_summon", perm("all_allies", 1, 0, with_keyword=PARTNERS))], "rare",
       "an old smith with a braided white beard quenching a glowing blade in a water barrel, steam rising", subtypes=["smith"])
B.champion_spell("two_hammers_one_anvil", "Two Hammers, One Anvil", 3, "slow",
                 "Summon an Imre. Grant your Partners +1|+1.", [summon(X + "imre"), GROW],
                 "two hammers striking one glowing anvil at the same moment in a burst of sparks")

# support cards (8)
pair_unit("bellows_crone", "Bellows Crone", 2, 1, 4, ["tough"], "bellows_crone", "coal_runner",
          "Partners with Coal Runner.", [], "common", "an old woman working a forge bellows with her foot",
          support=True, subtypes=["smith"])
pair_unit("coal_runner", "Coal Runner", 1, 2, 1, [], "bellows_crone", "coal_runner",
          "Partners with Bellows Crone.", [], "common", "a boy running with a basket of glowing coals",
          support=True, subtypes=["smith"])
B.unit("forge_cousin", "Forge Cousin", 2, 2, 2, [], "When summoned: Create an Anvil Twin in hand.",
       [ab("on_summon", create(X + "anvil_twin"))], "common", "a lanky young glassblower with goggles on his forehead blowing a glowing glass bubble on a long pipe",
       support=True, subtypes=["smith"])
B.spell("kindle_together", "Kindle Together", 1, "burst", "Grant your Partners +1|+1. Draw 1.", [GROW, draw(1)],
        "common", "two people blowing on one small flame until it roars", support=True, kw=[PARTNERS])
B.spell("family_trade", "Family Trade", 3, "slow", "Summon an Anvil Twin and a Hammer Twin.",
        [summon(X + "anvil_twin"), summon(X + "hammer_twin")], "rare",
        "a family of smiths at work in one forge, three generations", support=True)
B.landmark("twin_chimneys", "Twin Chimneys", 2, "Round Start: Create an Ash Pup in hand.",
           [rs(create(X + "ash_pup"))], "common", "two tall brick chimneys leaning together, smoke twining",
           support=True)
pair_unit("slag_brute", "Slag Brute", 6, 6, 6, ["overwhelm"], "slag_brute", "slag_whelp",
          "Partners with Slag Whelp. When summoned: Summon a Slag Whelp.",
          [ab("on_summon", summon(X + "slag_whelp"))], "epic",
          "a hunched beast of black slag with a molten glowing belly, cradling a small slag creature in its huge hands", support=True,
          subtypes=["elemental"])
pair_unit("slag_whelp", "Slag Whelp", 2, 2, 2, [], "slag_brute", "slag_whelp", "Partners with Slag Brute.", [],
          "common", "a small blob of glowing slag with stubby arms", support=True, subtypes=["elemental"])

ch.deck = {X + "orsolya": 2, X + "two_hammers_one_anvil": 2, X + "imre": 2, X + "anvil_twin": 2,
           X + "hammer_twin": 2, X + "ash_pup": 2, X + "side_by_side": 2, X + "call_for_help": 2,
           X + "bellows_crone": 2, X + "coal_runner": 2}
ch.reward_cards = [X + "cinder_hound", X + "shared_forge", X + "emberdeep_smith"]

ch.stars = {
    1: S("Big Sister", "Game Start: Create an Imre in hand. Orsolya counts 1 join toward her level-up.",
         gs(create(X + "imre"), ctr("fused", 1))),
    2: S("Family Anvil", "Game Start: Gain 1 mana gem and create a Hammer Twin in hand.",
         gs(gem(), create(X + "hammer_twin"))),
    3: S("Kindred Fire", "When Partners join: Grant that unit +2|+2 and draw 1.",
         ab("partners_join", perm("event_unit", 2, 2), draw(1))),
    4: S("Never Alone", "Round Start: If you have 2 or fewer allies, summon a Coal Runner.",
         rs(when(summon(X + "coal_runner"), cmp({"count": "allies"}, "<=", 2)))),
    5: S("Hammer and Tongs", "When you summon an ally with Partners: Grant your Partners +1|+0.",
         ab("ally_summoned", perm("all_allies", 1, 0, with_keyword=PARTNERS),
            cond=cond("event_unit_has_keyword", keyword=PARTNERS))),
    6: S("Fire of Two Hearts", "When Partners join: Grant that unit Overwhelm and +3|+0, then deal 3 to all "
         "enemies.", ab("partners_join", grant("event_unit", "overwhelm"), perm("event_unit", 3, 0),
                        dmg("all_enemies", 3))),
}
ch.alone3 = True
ch.sig = ("Twin-Forged Hammer", 2, 2, ["overwhelm"])
ch.sig_text = "+2|+2 and Overwhelm. When I attack: Grant your Partners +1|+1."
ch.sig_abilities = [ab("on_attack", GROW)]
ch.relic = ("Shared Ember", "Game Start: Summon an Ash Pup.", [gs(summon(X + "ash_pup"))])
ch.mark3 = ("Mark of the Twin Flames", "Two sparks, one fire.",
            "When Partners join: Grant your champions +1|+1.",
            [ab("partners_join", perm("ally_champions", 1, 1))])
ch.mark6 = ("Mark of the One Forge", "Whatever they make, they make together.",
            "Round Start: Grant your Partners +1|+1 and your champions +1|+0.",
            [rs(GROW, perm("ally_champions", 1, 0))])
ch.item = dict(slug="matched_tongs", name="Matched Tongs", rarity="rare", slots=["unit"],
               text="When summoned: Grant your Partners +1|+0.", look="two pairs of smith's tongs crossed and tied",
               arch="empower", abilities=[ab("on_summon", perm("all_allies", 1, 0, with_keyword=PARTNERS))])
ch.level_items = level_items(("anvil_twin", "Anvil Twin", VEST), ("hammer_twin", "Hammer Twin", WHET),
                             ("imre", "Imre", WHET), ("side_by_side", "Side by Side", INSIGHT),
                             ("ash_pup", "Ash Pup", VEST))
ch.story = [("The Cold Forge", "The great forge of {adventure} has gone cold.",
             "Orsolya brought the hammer. Imre brought the bellows. The forge has not been cold since."),
            ("The Lost Brother", "Imre wandered into {adventure} chasing a spark and got lost.",
             "Orsolya found him by following the smoke. He had built a forge out of rocks."),
            ("The Rival Smiths", "Two rival smiths in {adventure} each claim to be the best.",
             "The twins beat both of them. Then they hired both of them."),
            ("One Fire", "A thing of living ice sleeps under {adventure}.",
             "Alone, either twin would have frozen. Together they made a fire it could not put out.")]
ch.look = ("a dark-haired woman glassblower with a leather mask pushed up beside a lanky shaven-headed young man",
           "a roaring double forge in a cavern of black rock and lava")
ch.final_look = "a dark-haired sister and shaven-headed brother back to back inside a spinning sphere of molten glass and fire, iron pipes raised"
ch.star_motif = "two flames twined into one"
ch.relic_look = "a single glowing ember held in two cupped hands"

# general reward cards
pair_unit("tin_soldier", "Tin Soldier", 2, 2, 2, [], "tin_soldier", "tin_drummer", "Partners with Toy Drummer.", [],
          "common", "a little soldier made of tin with a wooden sword", general=True, subtypes=["construct"])
pair_unit("tin_drummer", "Toy Drummer", 1, 1, 2, [], "tin_soldier", "tin_drummer", "Partners with Tin Soldier.", [],
          "common", "a little tin drummer boy with a tiny drum", general=True, subtypes=["construct"])
