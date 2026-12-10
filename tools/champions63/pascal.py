"""Pascal Brightbow (Saltspire, Expansion 1; design-space champion 2026-12-08, planned as "Ottavio" but renamed: too
close to Ottavia Vell): Reprise brings a spell you cast this battle back to hand as a Fleeting copy (op reprise, counter
reprises; counter reprise_discount makes every Reprise cheaper). His echo spells reuse Ilvane's Storm keyword (cast
again once for each other spell this round), the storm-style idea from the MTG list. Engine:
tests/suites/mechanics_batch1.gd."""
from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, heal, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "pascal")
SS = "Saltspire"
STORM = X + "storm"            # Ilvane's keyword (champions63/b5_starweald.py)
ROUND = C("spells_cast_round")


def storm(effects, cap=3):
    return list(effects) + [op("repeat", times={"min": [ROUND, cap]}, effects=list(effects))]


def reprise(less=0, count=1, pick="last"):
    kw = {"pick": pick}
    if less:
        kw["amount"] = less
    if count != 1:
        kw["count"] = count
    return op("reprise", **kw)


REPRISE = B.keyword("reprise", "Reprise",
                    "Reprise: A spell you cast this battle (not a Reprise spell) comes back to your hand as a Fleeting copy. Each cast comes "
                    "back only once, but the copy's own cast can be Reprised again.",
                    glyph="a lute with a looping golden ribbon of notes circling back to it", look="sparks",
                    ai_value=0.5)

ch = B.champion("pascal", "Pascal Brightbow", "the Encore", SS, "the harbour taverns of Saltspire",
                "Pascal plays the harbour taverns every night, and no tune he plays is ever really over. Shout for an "
                "encore and he will give you one, and another, and another, until the whole tide is singing it.",
                "combo", ["spells", "engine"], "intermediate", ["spells", "engine"], "pirate", "wave")
B.form("pascal", "Pascal Brightbow", 3, 3, 4, [REPRISE],
       "When summoned: Reprise your last spell, costing 1 less. Level up: You have Reprised 3 spells.",
       [ab("on_summon", reprise(1))],
       "a grinning bard in a sea-blue coat with a battered lute, standing on a tavern table",
       level_up=lu("reprises", 3, "pascal_2"))
B.form("pascal_2", "Pascal, Twice-Encored", 3, 4, 5, [REPRISE],
       "When summoned and Round Start: Reprise your last spell, costing 1 less. Level up: You have Reprised 7 spells.",
       [ab("on_summon", reprise(1)), rs(reprise(1))],
       "the bard playing on a harbour wall as the waves leap up in time to his song",
       level_up=lu("reprises", 7, "pascal_3"))
B.form("pascal_3", "Pascal, Maestro of the Tides", 3, 6, 7, [REPRISE, "elusive"],
       "Round Start: Reprise your last 2 spells, costing 1 less. When you cast a spell: Grant me +1|+0.",
       [rs(reprise(1, 2)), ab("spell_cast", perm("self", 1, 0))],
       "the bard on the prow of a ship conducting a storm, the sea rising in a great wave behind him")

# own cards
B.spell("sea_shanty", "Sea Shanty", 1, "burst", "Grant an ally +1|+1.", storm([perm("chosen", 1, 1)]), "common",
        "sailors singing arm in arm on a rolling deck", target="ally_unit", kw=[STORM])
B.spell("shout_for_more", "Shout for More", 2, "fast", "Reprise your last spell, costing 1 less. Draw 1.", [reprise(1), draw(1)],
        "common", "a bard bowing deep as the crowd throws flowers and shouts for more", kw=[REPRISE])
B.spell("tidal_refrain", "Tidal Refrain", 3, "slow", "Deal 1 to all enemies.", storm([dmg("all_enemies", 1)]),
        "rare", "a wave curling over a beach in the shape of a giant musical note", kw=[STORM])
B.unit("harbour_fiddler", "Harbour Fiddler", 2, 3, 4, [], "When you cast a spell: Grant me +1|+0.",
       [ab("spell_cast", perm("self", 1, 0))], "common",
       "an old fiddler sitting on a barrel at the harbour, gulls dancing around him")
B.unit("choir_of_gulls", "Choir of Gulls", 3, 3, 4, [REPRISE], "When summoned: Reprise your last spell.",
       [ab("on_summon", reprise())], "common", "a flock of gulls singing on a ship's rigging", subtypes=["beast"])
B.spell("wave_crash", "Wave Crash", 2, "fast", "Deal 3 to an enemy.", storm([dmg("chosen", 3)], cap=2), "common",
        "a huge wave crashing over a rocky pier onto a pirate", target="enemy_unit", kw=[STORM])
B.landmark("lighthouse_stage", "Lighthouse Stage", 3, "Round Start: Reprise your last spell.",
           [rs(reprise())], "rare", "a little wooden stage built on the gallery of a lighthouse, lanterns strung up",
           kw=[REPRISE])
B.unit("chorus_captain", "Chorus Captain", 4, 3, 4, [], "When you cast a spell: Grant all allies +1|+0 this round.",
       [ab("spell_cast", temp("all_allies", 1, 0))], "rare",
       "a pirate captain leading her crew in a roaring song as they board a ship")
B.spell("final_verse", "Final Verse", 6, "slow", "Reprise your last 3 spells. They cost 2 less.",
        [reprise(2, 3)], "epic", "a bard singing the last verse alone under a single spotlight of moonlight",
        kw=[REPRISE])
B.champion_spell("one_more_time", "One More Time!", 2, "fast", "Reprise your last spell, costing 2 less. Draw 1.",
                 [reprise(2), draw(1)],
                 "a harbour crowd on its feet cheering as a bard raises his lute high")

# support cards (8)
B.unit("deckhand_drummer", "Deckhand Drummer", 1, 3, 3, [], "When you cast a spell: Grant me +1|+0 this round.",
       [ab("spell_cast", temp("self", 1, 0))], "common", "a young deckhand drumming on an upturned bucket",
       support=True)
B.unit("tavern_tenor", "Tavern Tenor", 2, 3, 4, [REPRISE], "Last Breath: Reprise your last spell.",
       [ab("on_death", reprise())], "common", "a round-bellied tenor singing with a tankard raised", support=True)
B.spell("salt_spray", "Salt Spray", 1, "burst", "Deal 2 to an enemy.", storm([dmg("chosen", 2)]), "common",
        "a burst of stinging salt spray blasting off the rocks", target="enemy_unit", support=True, kw=[STORM])
B.spell("rousing_shanty", "Rousing Shanty", 3, "slow", "Grant all allies +1|+0.", storm([perm("all_allies", 1, 0)]),
        "rare", "a whole harbour singing together as ships cast off", support=True, kw=[STORM])
B.unit("harbour_bard", "Harbour Bard", 3, 3, 3, [REPRISE], "When summoned: Reprise your costliest spell.",
       [ab("on_summon", reprise(pick="costliest"))], "rare",
       "a woman bard with a harp made from a ship's figurehead", support=True)
B.landmark("echoing_cove", "Echoing Cove", 2,
           "Round End: If you cast 2 or more spells this round, Reprise your last spell.",
           [re_(reprise(), cond=cmp(ROUND, ">=", 2))], "rare",
           "a sea cave where every sound comes back twice as loud", support=True, kw=[REPRISE])
B.spell("breath_of_brine", "Breath of Brine", 2, "fast", "Heal an ally 3. Reprise a random spell.",
        [heal("chosen", 3), reprise(pick="random")], "common",
        "a sailor gasping for air on a beach as the music swells", target="ally_unit", support=True, kw=[REPRISE])
B.unit("siren_of_the_spire", "Siren of the Spire", 5, 4, 5, [REPRISE], "When summoned: Reprise your last 2 spells.",
       [ab("on_summon", reprise(count=2))], "epic", "a sea-siren singing from a rock below a white spire",
       support=True, subtypes=["deepkin"])

ch.deck = {X + "pascal": 2, X + "one_more_time": 2, X + "sea_shanty": 2, X + "shout_for_more": 2, X + "harbour_fiddler": 2,
           X + "choir_of_gulls": 2, X + "wave_crash": 2, X + "deckhand_drummer": 2, X + "salt_spray": 2,
           X + "tavern_tenor": 2}
ch.reward_cards = [X + "tidal_refrain", X + "lighthouse_stage", X + "chorus_captain"]

ch.stars = {
    1: S("Warm-Up", "Game Start: Create a Sea Shanty in hand and count 1 Reprise toward Pascal's level-up.",
         gs(create(X + "sea_shanty"), ctr("reprises", 1))),
    2: S("Tip Jar", "Game Start: Gain 1 mana gem and create a Shout for More in hand.", gs(gem(), create(X + "shout_for_more"))),
    3: S("Standing Ovation", "Round End: Reprise your last spell.", re_(reprise())),
    4: S("Crowd Favourite", "Your Reprised spells cost 1 less.", gs(ctr("reprise_discount", 1))),
    5: S("Sing Along", "When you cast a spell: Grant your champions +1|+1.",
         ab("spell_cast", perm("ally_champions", 1, 1))),
    6: S("The Endless Encore", "Round Start: Reprise your last 3 spells, costing 2 less.", rs(reprise(2, 3))),
}
ch.alone3 = True
ch.sig = ("Salt-Worn Lute", 1, 2, ["spellshield"])
ch.sig_text = "+1|+2 and SpellShield. When I attack: Reprise your last spell."
ch.sig_abilities = [ab("on_attack", reprise())]
ch.relic = ("Encore Shell", "Game Start: Create a Shout for More in hand.", [gs(create(X + "shout_for_more"))])
ch.mark3 = ("Mark of the Encore", "No song is ever really finished. It only waits for the crowd.",
            "When you cast a spell for the 3rd time in a round: Grant your champions +2|+2.",
            [ab("spell_cast", perm("ally_champions", 2, 2), cond=cmp(ROUND, "==", 3))])
ch.mark6 = ("Mark of the Tides' Song", "The sea learned his song and sings it back every night.",
            "Round Start: Reprise your last spell.", [rs(reprise())])
ch.item = dict(slug="tuning_shell", name="Tuning Shell", rarity="rare", slots=["unit"],
               text="When summoned: Reprise your last spell.", look="a spiral seashell carved into a little tuning fork",
               arch="spells", abilities=[ab("on_summon", reprise())])
ch.level_items = level_items(("harbour_fiddler", "Harbour Fiddler", VEST), ("choir_of_gulls", "Choir of Gulls", WHET),
                             ("deckhand_drummer", "Deckhand Drummer", VEST), ("tavern_tenor", "Tavern Tenor", WHET),
                             ("sea_shanty", "Sea Shanty", INSIGHT))
ch.story = [("The Silent Tavern", "Music has been banned in a tavern in {adventure}.",
             "Pascal hummed. Then the barman hummed. By midnight the magistrate was dancing on the table."),
            ("The Rival Bard", "A rival bard in {adventure} claims he knows every song in Saltspire.",
             "Pascal played him one song. It never ended. The rival is still trying to learn the ending."),
            ("The Drowned Choir", "The ghosts of a drowned ship's choir sing every night off {adventure}.",
             "Pascal sang the harmony. They finally finished their song, and went quietly to sleep."),
            ("The Storm Song", "A storm is bearing down on {adventure}, and the harbour is full of ships.",
             "Pascal played louder than the storm. The storm, in the end, sang along.")]
ch.look = ("a grinning bard in a sea-blue coat with a battered lute, standing on a tavern table",
           "a lantern-lit harbour tavern at night with ships' masts beyond the windows")
ch.final_look = "the bard on the prow of a ship conducting a storm, the sea rising in a great wave behind him"
ch.star_motif = "a lute with a looping ribbon of musical notes"
ch.relic_look = "a pearly conch shell with a tiny lute string stretched across its opening"

# general reward cards
B.unit("roving_songster", "Roving Songster", 2, 2, 2, [REPRISE], "When summoned: Reprise your last spell.",
       [ab("on_summon", reprise())], "common", "a minstrel with a feathered cap strolling down a coastal road",
       general=True)
B.spell("repeat_performance", "Repeat Performance", 2, "fast", "Reprise your last spell, costing 1 less.",
        [reprise(1)], "rare", "a stage curtain rising again on the same play, the audience roaring", general=True,
        kw=[REPRISE])
