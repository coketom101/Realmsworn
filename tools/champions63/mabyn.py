"""Mabyn Pagewright (Starweald, Expansion 1; design-space champion 2026-12-08): Chronicles, landmarks told in three
chapters (Chapter I when played, Chapter II at the next Round Start while the countdown shows 2, the Final Chapter when
the countdown ends; value {"countdown": "self"}), and Ripen (op ripen: stacks +1, countdowns advance 1, champions on
the board move 1 closer to levelling up). Engine: tests/suites/mechanics_batch1.gd."""
# 2026-12-10: Mabyn's rework/level-up change is a patch list in tools/champion_buffs_list.py (applied after build.py
# by tools/champion_buffs.py in run_chain.sh); this file keeps the original kit.

from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, one_of, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "mabyn")
SW = "Starweald"
CHAPTER_II = cmp({"countdown": "self"}, "==", 2)


def ripen(n=1):
    return op("ripen", amount=n)


CHRONICLE = B.keyword("chronicle", "Chronicle",
                      "A Chronicle is a landmark told in chapters. Chapter I happens when it is played, Chapter II at "
                      "the next Round Start, and the Final Chapter when its countdown ends.",
                      glyph="an open book whose pages turn into three rising stars", look="runes", ai_value=0.4)
RIPEN_KW = B.keyword("ripen", "Ripen",
                     "Ripen: Your stacking keywords get 1 more stack, your countdowns advance 1, and each of your "
                     "champions on the board moves 1 step closer to levelling up.",
                     glyph="a golden ear of wheat bending under a falling star", look="regrowth", ai_value=0.4)


def chronicle(key, name, cost, one, one_t, two, two_t, last, last_t, rarity, look, support=False):
    """A Chronicle landmark (countdown 2): Chapter I on play, Chapter II next Round Start, Final when it ends."""
    return B.landmark(key, name, cost, "Chapter I: %s Chapter II: %s Final Chapter: %s" % (one_t, two_t, last_t),
                      [ab("on_summon", *one), rs(*two, cond=CHAPTER_II), ab("on_countdown", *last, ctr("chronicles"))],
                      rarity, look, countdown=2, kw=[CHRONICLE], support=support, subtypes=["chronicle"])


ch = B.champion("mabyn", "Mabyn Pagewright", "Star-Scribe", SW, "the Lantern Library under the Starweald",
                "Mabyn copies the stories the stars tell at night into books that never close. Whatever she writes "
                "down starts to happen, one chapter at a time, and she has learned to write very fast.",
                "midrange", ["engine", "growth"], "intermediate", ["landmarks", "engine"], "mage", "lantern")
B.form("mabyn", "Mabyn Pagewright", 3, 4, 6, [CHRONICLE, RIPEN_KW],
       "When summoned: Create a random Chronicle. Round Start: If you have a landmark, Ripen. Level up: 2 of your "
       "Chronicles have reached their Final Chapter.",
       [ab("on_summon", one_of(X + "tale_of_the_wandering_star", X + "ballad_of_twin_moons",
                               X + "chronicle_of_the_falling_sky")),
        rs(ripen(), cond=cmp({"count": "landmarks"}, ">=", 1))],
       "a young woman scribe in midnight-blue robes writing in a glowing book, quill trailing starlight",
       level_up=lu("chronicles", 2, "mabyn_2"))
B.form("mabyn_2", "Mabyn, Keeper of Tales", 3, 5, 7, [CHRONICLE, RIPEN_KW],
       "When summoned and Round Start: Ripen. Level up: You have Ripened 6 times.",
       [ab("on_summon", ripen()), rs(ripen())],
       "the young woman scribe standing in a circular library where the books float open around her, stars pouring out",
       level_up=lu("ripens", 6, "mabyn_3"))
B.form("mabyn_3", "Mabyn, the Last Page", 3, 7, 9, [CHRONICLE, RIPEN_KW],
       "When summoned: Create a random Chronicle. Round Start: Ripen twice. When a Chronicle of yours ends: Grant all "
       "allies +1|+1.",
       [ab("on_summon", one_of(X + "tale_of_the_wandering_star", X + "ballad_of_twin_moons",
                               X + "chronicle_of_the_falling_sky")),
        rs(ripen(2)), ab("ally_countdown_completes", perm("all_allies", 1, 1),
                         cond=cond("event_card_subtype", subtype="chronicle"))],
       "the young woman scribe writing the last page of an enormous book that hangs in the night sky like a second moon")

# Chronicles
chronicle("tale_of_the_wandering_star", "Tale of the Wandering Star", 2, [draw(1)], "Draw 1.",
          [perm("strongest_ally", 2, 2)], "Grant your strongest ally +2|+2.",
          [summon(X + "starwatcher")], "Summon a Starwatcher.", "common",
          "a lone star wandering across a page of an open book, leaving a trail of ink")
chronicle("ballad_of_twin_moons", "Ballad of the Twin Moons", 3, [summon(X + "moon_acolyte")], "Summon a Moon Acolyte.",
          [perm("all_allies", 1, 0)], "Grant all allies +1|+0.",
          [perm("all_allies", 1, 1)], "Grant all allies +1|+1.", "common",
          "two moons rising over a sleeping village, drawn in silver ink on an old page")
chronicle("chronicle_of_the_falling_sky", "Chronicle of the Falling Sky", 4, [dmg("all_enemies", 1)],
          "Deal 1 to all enemies.", [dmg("strongest_enemy", 2)], "Deal 2 to the strongest enemy.",
          [dmg("all_enemies", 2)], "Deal 2 to all enemies.", "rare",
          "a page showing stars falling like rain onto an army, the ink still wet")
chronicle("epic_of_the_first_dawn", "Epic of the First Dawn", 6, [summon(X + "dawn_herald")], "Summon a Dawn Herald.",
          [draw(2)], "Draw 2.", [summon(X + "the_first_dawn")], "Summon The First Dawn.", "epic",
          "a golden illuminated page with a sunrise breaking out of it in real light")
B.unit("starwatcher", "Starwatcher", 3, 5, 5, [], "", [], "common",
       "a robed watcher with a brass telescope on a tower roof", token=True, subtypes=["celestial"])
B.unit("moon_acolyte", "Moon Acolyte", 1, 3, 4, [], "", [], "common",
       "a young acolyte holding a silver lantern shaped like a crescent moon", token=True, subtypes=["acolyte"])
B.unit("dawn_herald", "Dawn Herald", 3, 4, 4, ["barrier"], "", [], "common",
       "a herald in golden armour with a sunburst shield", token=True, subtypes=["celestial"])
B.unit("the_first_dawn", "The First Dawn", 8, 9, 9, ["overwhelm"], "", [], "epic",
       "a giant made of morning light striding over the hills", token=True, subtypes=["celestial"])

# own cards
B.unit("pagewrights_apprentice", "Pagewright's Apprentice", 1, 3, 4, [RIPEN_KW], "When summoned: Ripen.",
       [ab("on_summon", ripen())], "common", "an apprentice scribe with ink on her nose carrying a stack of books")
B.unit("ink_seer", "Ink Seer", 2, 4, 5, [], "Round End: If you have a landmark, draw 1.",
       [re_(draw(1), cond=cmp({"count": "landmarks"}, ">=", 1))], "common",
       "a blind seer reading a book by running her fingers over glowing ink")
B.spell("turn_the_page", "Turn the Page", 1, "burst", "Ripen.", [ripen()], "common",
        "a hand turning a page as stars spill out of the book", kw=[RIPEN_KW])
B.spell("fast_forward", "Fast Forward", 3, "fast", "Ripen twice. Draw 1.", [ripen(2), draw(1)], "rare",
        "pages of a book flipping by in a blur of light and wind", kw=[RIPEN_KW])
B.unit("gloaming_scribe", "Gloaming Scribe", 3, 4, 6, [],
       "When summoned: Create a random Chronicle.",
       [ab("on_summon", one_of(X + "tale_of_the_wandering_star", X + "ballad_of_twin_moons",
                               X + "chronicle_of_the_falling_sky"))], "rare",
       "a scribe writing by the light of dusk at a desk on a hilltop")
B.unit("bound_folio_golem", "Folio Golem", 4, 4, 6, [],
       "Round Start: Grant me +1|+1 for each landmark you have.",
       [rs(perm("self", {"count": "landmarks"}, {"count": "landmarks"}))], "rare",
       "a hulking golem made of stacked books and brass clasps", subtypes=["construct"])
B.champion_spell("write_the_ending", "Write the Ending", 3, "slow", "Ripen twice. Create a random Chronicle.",
                 [ripen(2), one_of(X + "tale_of_the_wandering_star", X + "ballad_of_twin_moons",
                                   X + "chronicle_of_the_falling_sky")],
                 "a scribe's quill writing 'The End' in glowing letters as a story comes true behind her")

# support cards (8)
B.unit("archive_moth", "Archive Moth", 1, 3, 3, [RIPEN_KW], "Last Breath: Ripen.",
       [ab("on_death", ripen())], "common", "a pale moth with page-print wings fluttering from a book",
       support=True, subtypes=["beast"])
B.unit("lantern_scholar", "Lantern Scholar", 2, 3, 3, [], "When summoned: Create a Turn the Page.",
       [ab("on_summon", create(X + "turn_the_page"))], "common",
       "a scholar with a lantern on a pole walking between bookshelves at night", support=True)
B.landmark("star_ledger", "Star Ledger", 3, "Round Start: Ripen.", [rs(ripen())], "rare",
           "a huge ledger open on a lectern under an open roof, recording the stars", support=True, kw=[RIPEN_KW])
B.unit("patient_reader", "Patient Reader", 3, 5, 5, [],
       "Round Start: If you have a landmark, grant me +1|+1.",
       [rs(perm("self", 1, 1), cond=cmp({"count": "landmarks"}, ">=", 1))], "common",
       "an old reader asleep in an armchair with a book on his chest, stars circling above", support=True)
B.unit("bookbinder", "Bookbinder", 4, 5, 7, [RIPEN_KW], "When summoned: Ripen twice.",
       [ab("on_summon", ripen(2))], "rare", "a bookbinder stitching a glowing book shut with silver thread",
       support=True)
B.spell("prologue", "Prologue", 2, "slow", "Create a random Chronicle. Draw 1.",
        [one_of(X + "tale_of_the_wandering_star", X + "ballad_of_twin_moons", X + "chronicle_of_the_falling_sky"),
         draw(1)], "common", "the first page of a new book, blank except for a single star", support=True)
B.spell("epilogue", "Epilogue", 3, "fast", "Advance your countdowns 2. Draw 2.",
        [op("advance_countdown", target="all_ally_landmarks", amount=2), draw(2)], "rare",
        "the last page of a book closing with a burst of light", support=True)
B.unit("tome_warden", "Tome Warden", 5, 5, 6, [],
       "When summoned: Grant all allies +1|+1 for each landmark you have (up to +3|+3).",
       [ab("on_summon", perm("all_allies", {"min": [{"count": "landmarks"}, 3]}, {"min": [{"count": "landmarks"}, 3]}))],
       "epic", "an armoured guardian holding a chained tome, standing at the library gate", support=True)

ch.deck = {X + "mabyn": 2, X + "write_the_ending": 2, X + "tale_of_the_wandering_star": 2,
           X + "ballad_of_twin_moons": 2, X + "pagewrights_apprentice": 2, X + "ink_seer": 2, X + "bookbinder": 2,
           X + "gloaming_scribe": 2, X + "archive_moth": 2, X + "patient_reader": 2}
ch.reward_cards = [X + "chronicle_of_the_falling_sky", X + "fast_forward", X + "bound_folio_golem"]

ch.stars = {
    1: S("First Draft", "Game Start: Create an Epic of the First Dawn in hand and count 1 Chronicle toward "
         "Mabyn's level-up.", gs(create(X + "epic_of_the_first_dawn"), ctr("chronicles", 1))),
    2: S("Spare Ink", "Game Start: Gain 1 mana gem and create a Turn the Page in hand.",
         gs(gem(), create(X + "turn_the_page"))),
    3: S("Ink That Remembers", "When a Chronicle of yours ends: Create a random Chronicle.",
         ab("ally_countdown_completes", one_of(X + "tale_of_the_wandering_star", X + "ballad_of_twin_moons",
                                               X + "chronicle_of_the_falling_sky"),
            cond=cond("event_card_subtype", subtype="chronicle"))),
    4: S("Season of Plenty", "Round Start: Ripen.", rs(ripen())),
    5: S("Margins Full of Stars", "When a Chronicle of yours ends: Grant your strongest ally +2|+2.",
         ab("ally_countdown_completes", perm("strongest_ally", 2, 2),
            cond=cond("event_card_subtype", subtype="chronicle"))),
    6: S("The Endless Book", "When your fifth Chronicle ends: You win.",
         ab("ally_countdown_completes", op("win_game", reason="the endless book is finished"),
            cond=[cond("event_card_subtype", subtype="chronicle"), cmp(C("chronicles"), ">=", 5)])),
}
ch.alone3 = True
ch.sig = ("Starlit Quill", 1, 2, ["barrier"])
ch.sig_text = "+1|+2 and Barrier. When summoned: Ripen."
ch.sig_abilities = [ab("on_summon", ripen())]
ch.relic = ("Never-Closing Book", "Game Start: Create a random Chronicle in hand.",
            [gs(one_of(X + "tale_of_the_wandering_star", X + "ballad_of_twin_moons", X + "chronicle_of_the_falling_sky"))])
ch.mark3 = ("Mark of the Star-Scribe", "Every story is already written. She only reads it out loud.",
            "When a Chronicle of yours ends: Draw 1.",
            [ab("ally_countdown_completes", draw(1), cond=cond("event_card_subtype", subtype="chronicle"),
                per_round=1)])
ch.mark6 = ("Mark of the Starlit Margin", "The last page is the one she writes first.",
            "Round Start: Ripen. Grant your champions +1|+1.", [rs(ripen(), perm("ally_champions", 1, 1))])
ch.item = dict(slug="ink_of_ages", name="Ink of Ages", rarity="rare", slots=["unit"],
               text="When summoned: Ripen.", look="a small crystal inkwell full of swirling starlit ink",
               arch="landmarks", abilities=[ab("on_summon", ripen())])
ch.level_items = level_items(("ink_seer", "Ink Seer", VEST), ("pagewrights_apprentice", "Pagewright's Apprentice", WHET),
                             ("patient_reader", "Patient Reader", WHET), ("bookbinder", "Bookbinder", WHET),
                             ("archive_moth", "Archive Moth", VEST))
ch.story = [("The Unfinished Saga", "A saga about {adventure} stops half way, and the people in it are stuck.",
             "Mabyn wrote them a better middle and a much better ending. They thanked her and walked out of the book."),
            ("The Thief of Pages", "Somebody in {adventure} is tearing pages out of Mabyn's books.",
             "She wrote the thief into a story about a thief who gets caught. It came true by morning."),
            ("The Falling Sky", "The stars over {adventure} have started to fall early.",
             "Mabyn turned the page faster than they could fall. The sky caught up, and stayed up."),
            ("The Last Page", "The final chapter of the Starweald is being written in {adventure}.",
             "Mabyn wrote it herself. It ends with everyone home and the lanterns lit.")]
ch.look = ("a young woman scribe in midnight-blue robes writing in a glowing book, quill trailing starlight",
           "a vast library under an open starry sky with floating lantern-lit books")
ch.final_look = "the young woman scribe writing the last page of an enormous book that hangs in the night sky like a second moon"
ch.star_motif = "an open book with three stars rising from its pages"
ch.relic_look = "a thick leather book with a star-shaped clasp that has been forced open, light pouring out"

# general reward cards
B.unit("wandering_bard", "Wandering Bard", 2, 2, 3, [], "When summoned: Advance your countdowns 1.",
       [ab("on_summon", op("advance_countdown", target="all_ally_landmarks", amount=1))], "common",
       "a travelling storyteller with a lute and a book of tales", general=True)
B.spell("autumn_harvest", "Autumn Harvest", 2, "slow", "Ripen. Draw 1.", [ripen(), draw(1)], "rare",
        "a field of golden wheat under falling stars, the harvest coming in", kw=[RIPEN_KW], general=True)
