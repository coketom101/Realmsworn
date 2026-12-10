"""Halja Fivefold (Frostmere, Expansion 1; design-space champion 2026-12-08): the Fivefold Key. Five different Key
Shard spells (subtype keyshard); hold all five in hand and you win (her level-1 power checks value
{"hand_distinct": "keyshard"} when you draw or create a card and at Round End). Shards are useful spells too, so every
cast is a choice between their effect and the key. Engine: tests/suites/mechanics_batch1.gd (hand_distinct)."""
# 2026-12-10: Halja's rework/level-up change is a patch list in tools/champion_buffs_list.py (applied after build.py
# by tools/champion_buffs.py in run_chain.sh); this file keeps the original kit.

from champions63.core import Batch, S, ab, op, when, cond, cmp, C, perm, temp, grant, dmg, draw, create, summon, ctr
from champions63.x20_extras import X, gs, rs, re_, gem, lu, one_of, level_items, VEST, WHET, INSIGHT, THRIFT

B = Batch("expansion1", "halja")
FM = "Frostmere"
SHARDS = [X + "shard_of_rime", X + "shard_of_embers", X + "shard_of_stone", X + "shard_of_gales",
          X + "shard_of_night"]
HELD = {"hand_distinct": "keyshard"}
NEED = {"sub": [5, {"min": [C("halja_key_rule"), 2]}]}


def held(n):
    return cmp(HELD, ">=", n)


def seek(n=1):
    return draw(n, subtype="keyshard")


RANDOM_SHARD = one_of(*SHARDS)
KEYSHARD = B.keyword("key_shard", "Key Shard",
                     "There are five different Key Shards. Hold all five in your hand at once and you win. Each is "
                     "also a spell, so every cast is a choice: its effect, or the key.",
                     glyph="a five-pointed key made of five ice shards fitting together", look="frost", ai_value=0.3)

ch = B.champion("halja", "Halja Fivefold", "Keeper of the Key", FM, "the sealed vault under Hrimhall",
                "The Fivefold Key opens the door under Hrimhall, and nobody alive knows what is behind it. Halja "
                "broke the key into five shards to keep it shut. Now she is the only one who can put it back together.",
                "combo", ["alt_win", "spells"], "expert", ["spells", "engine"], "rimeborn", "snowflake")
WIN = [op("win_game", reason="the Fivefold Key turns")]
ch.innate = [{"id": X + "power_the_fivefold_key", "name": "The Fivefold Key", "rarity": "rare",
              "text": "When you draw or create a card, and at Round End: If you hold 5 different Key Shards, you win.",
              "abilities": [ab("card_drawn", *WIN, cond=cmp(HELD, ">=", NEED)),
                            ab("card_created", *WIN, cond=cmp(HELD, ">=", NEED)),
                            re_(*WIN, cond=cmp(HELD, ">=", NEED))]}]
B.form("halja", "Halja Fivefold", 4, 3, 6, [KEYSHARD],
       "When summoned: Draw a Key Shard. Round End: If you hold 2 different Key Shards, count it. Level up: Counted "
       "once.",
       [ab("on_summon", seek()), re_(ctr("halja_three"), cond=held(2))],
       "a stout middle-aged woman vault-warden with short black hair, a dark red quilted coat and a heavy iron key-ring belt, holding one glowing shard of a broken key",
       level_up=lu("halja_three", 1, "halja_2"))
B.form("halja_2", "Halja, Keeper of Four", 4, 4, 7, [KEYSHARD, "tough"],
       "When summoned and Round Start: Draw a Key Shard. Round End: If you hold 3 different Key Shards, count it. "
       "Level up: Counted once.",
       [ab("on_summon", seek()), rs(seek()), re_(ctr("halja_four"), cond=held(3))],
       "the black-haired vault-warden in her dark red quilted coat in a frozen vault, four glowing key shards floating around her hands",
       level_up=lu("halja_four", 1, "halja_3"))
B.form("halja_3", "Halja, the Fivefold Key", 4, 5, 9, [KEYSHARD, "tough"],
       "When summoned: Draw a Key Shard. Round Start: Create a random Key Shard. Grant all allies +1|+1 for each "
       "different Key Shard you hold.",
       [ab("on_summon", seek()), rs(RANDOM_SHARD, perm("all_allies", HELD, HELD))],
       "the black-haired vault-warden in her dark red quilted coat before a vast frozen door with five keyholes, the whole five-shard key blazing in her hand")

# the five shards
for key, name, text, effects, target, look in [
        ("shard_of_rime", "Shard of Rime", "Frostbite an enemy. Draw 1.", [op("frostbite", target="chosen"), draw(1)],
         "enemy_unit", "a shard of pale blue ice shaped like a key's tooth, frost creeping from it"),
        ("shard_of_embers", "Shard of Embers", "Deal 3 to an enemy.", [dmg("chosen", 3)], "enemy_unit",
         "a shard of red crystal with a flame trapped inside, shaped like a key's bit"),
        ("shard_of_stone", "Shard of Stone", "Grant an ally +1|+3.", [perm("chosen", 1, 3)], "ally_unit",
         "a heavy grey stone shard carved with runes, part of a great key"),
        ("shard_of_gales", "Shard of Gales", "Draw 1. Grant an ally Elusive this round.",
         [draw(1), grant("chosen", "elusive", duration="round")], "ally_unit",
         "a shard of clear glass with a tiny whirlwind spinning inside it"),
        ("shard_of_night", "Shard of Night", "Kill an enemy follower with 3 or less Power.",
         [op("kill", target="chosen", max_power=3)], "enemy_unit",
         "a shard of black ice that swallows the light around it, the handle of a key")]:
    B.spell(key, name, 2, "burst", text, effects, "rare", look, target=target, kw=[KEYSHARD], subtypes=["keyshard"])

# own cards
B.unit("shard_seeker", "Shard Seeker", 2, 3, 3, [], "When summoned: Create a random Key Shard.",
       [ab("on_summon", RANDOM_SHARD)], "common", "a young rimeborn scout digging through snow with a glowing lantern")
B.unit("rune_warden", "Rune Warden", 3, 3, 6, ["tough"],
       "Round End: If you hold 3 or more different Key Shards, grant all allies +1|+1.",
       [re_(perm("all_allies", 1, 1), cond=held(3))], "common",
       "a stone-faced warden in runed armour guarding a sealed door")
B.landmark("vault_of_the_key", "Vault of the Key", 3, "Round Start: Draw a Key Shard.", [rs(seek())], "rare",
           "a vault door of black ice with a five-pointed keyhole, faint light leaking out")
B.spell("fivefold_ward", "Fivefold Ward", 2, "fast",
        "Grant an ally +1|+1 for each different Key Shard in your hand.", [perm("chosen", HELD, HELD)], "common",
        "five glowing shards circling a warrior like a shield", target="ally_unit")
B.unit("hrimhall_sentry", "Hrimhall Sentry", 1, 2, 4, [], "Last Breath: Create a random Key Shard.",
       [ab("on_death", RANDOM_SHARD)], "common", "a young guard in white furs standing at a frozen gate")
B.unit("vault_breaker", "Vault Breaker", 5, 5, 6, [],
       "When summoned: Draw a Key Shard. Grant me +1|+1 for each different Key Shard in your hand.",
       [ab("on_summon", seek(), perm("self", HELD, HELD))], "epic",
       "a huge rimeborn thief with an ice pick, standing before a cracked vault", subtypes=["giant"])
B.champion_spell("the_seeking_rite", "The Seeking Rite", 3, "slow", "Draw a Key Shard and create a random Key Shard.",
                 [seek(), RANDOM_SHARD],
                 "an ice-warden kneeling in a circle of runes as key shards rise glowing from the snow")

# support cards (8)
B.unit("rime_scout", "Rime Scout", 1, 2, 3, [], "Last Breath: Draw a Key Shard.", [ab("on_death", seek())],
       "common", "a small scout on skis with a bow, peering into a blizzard", support=True)
B.unit("keepers_hound", "Keeper's Hound", 2, 3, 4, [], "When summoned: Draw a Key Shard.",
       [ab("on_summon", seek())], "common", "a white wolfhound with a glowing shard in its jaws", support=True,
       subtypes=["beast"])
B.unit("glacier_sentry", "Glacier Sentry", 3, 2, 7, ["tough"], "", [], "common",
       "a sentry carved from glacier ice, holding a shield taller than a man", support=True,
       subtypes=["elemental"])
B.spell("glittering_squall", "Glittering Squall", 4, "slow", "Deal 1 to all enemies for each different Key Shard in your hand.",
        [dmg("all_enemies", HELD)], "rare", "a blizzard of glittering shards tearing across a battlefield",
        support=True)
B.landmark("frozen_archive", "Frozen Archive", 2, "Round End: If you hold 4 or more different Key Shards, draw 1.",
           [re_(draw(1), cond=held(4))], "rare", "shelves of ice holding frozen scrolls in a silent hall", support=True)
B.unit("oracle_of_the_north", "Oracle of the North", 4, 4, 5, [], "When summoned: Create a random Key Shard. Draw 1.",
       [ab("on_summon", RANDOM_SHARD, draw(1))], "rare",
       "a blind oracle in white robes reading the aurora with outstretched hands", support=True)
B.spell("ice_lock", "Ice Lock", 2, "fast", "Frostbite the strongest enemy. Draw 1.",
        [op("frostbite", target="strongest_enemy"), draw(1)], "common",
        "a great padlock of ice snapping shut around a monster's chains", support=True)
B.unit("winter_colossus", "Winter Colossus", 6, 7, 8, [], "When summoned: Create a random Key Shard.",
       [ab("on_summon", RANDOM_SHARD)], "epic", "a giant of packed snow and ice with a shard glowing in its chest",
       support=True, subtypes=["giant"])

ch.deck = {X + "halja": 2, X + "the_seeking_rite": 2, X + "shard_of_rime": 1, X + "shard_of_embers": 1,
           X + "shard_of_stone": 1, X + "shard_of_gales": 1, X + "shard_of_night": 1, X + "shard_seeker": 2,
           X + "rune_warden": 2, X + "fivefold_ward": 1, X + "hrimhall_sentry": 2, X + "keepers_hound": 2,
           X + "rime_scout": 2}
ch.reward_cards = [X + "vault_of_the_key", X + "vault_breaker", X + "fivefold_ward"]

ch.stars = {
    1: S("The First Shard", "Game Start: Draw a Key Shard and count 1 toward Halja's level-up.",
         gs(seek(), ctr("halja_three", 1))),
    2: S("Warden's Pack", "Game Start: Gain 1 mana gem and create a Shard Seeker in hand.",
         gs(gem(), create(X + "shard_seeker"))),
    3: S("Echo of the Key", "When you cast a Key Shard: Grant all allies +1|+1. Once a round, also draw a Key Shard.",
         ab("spell_cast", perm("all_allies", 1, 1), cond=cond("event_card_subtype", subtype="keyshard")),
         ab("spell_cast", seek(), cond=cond("event_card_subtype", subtype="keyshard"), per_round=1)),
    4: S("The Lock Turns", "The Fivefold Key needs only 4 different Key Shards.",
         gs(ctr("halja_key_rule", 1))),
    5: S("Glittering Hoard", "Round Start: Grant all allies +1|+0 for each different Key Shard in your hand.",
         rs(perm("all_allies", HELD, 0))),
    6: S("The Door Opens", "Three different Key Shards are enough to turn the Fivefold Key. When you draw a Key "
         "Shard: Grant all allies +1|+0.", gs(ctr("halja_key_rule", 1)),
         ab("card_drawn", perm("all_allies", 1, 0), cond=cond("event_card_subtype", subtype="keyshard"))),
}
ch.alone3 = True
ch.sig = ("Fivefold Chain", 1, 3, ["tough"])
ch.sig_text = "+1|+3 and Tough. When I attack: Create a random Key Shard."
ch.sig_abilities = [ab("on_attack", RANDOM_SHARD)]
ch.relic = ("Broken Key Ring", "Game Start: Draw a Key Shard.", [gs(seek())])
ch.mark3 = ("Mark of the Fivefold Key", "Five pieces. One door. Nobody should open it. She might.",
            "Round End: If you hold 3 or more different Key Shards, grant your champions +2|+2.",
            [re_(perm("ally_champions", 2, 2), cond=held(3))])
ch.mark6 = ("Mark of the Sealed Vault", "Behind the door is something very cold and very patient.",
            "Round Start: Create a random Key Shard.", [rs(RANDOM_SHARD)])
ch.item = dict(slug="shard_compass", name="Shard Compass", rarity="rare", slots=["unit"],
               text="When summoned: Draw a Key Shard.", look="a brass compass whose needle is a sliver of blue ice",
               arch="engine", abilities=[ab("on_summon", seek())])
ch.level_items = level_items(("shard_seeker", "Shard Seeker", VEST), ("rune_warden", "Rune Warden", WHET),
                             ("hrimhall_sentry", "Hrimhall Sentry", WHET), ("keepers_hound", "Keeper's Hound", VEST),
                             ("rime_scout", "Rime Scout", VEST))
ch.story = [("The Shard in the Ice", "A Key Shard has turned up frozen in a lake in {adventure}.",
             "Halja cut it out of the ice herself. The lake has never frozen since."),
            ("The Collector", "A merchant in {adventure} has been buying up strange shards.",
             "He had two real ones and forty fakes. Halja paid him for the real ones. Generously."),
            ("Four of Five", "Four shards are found, and the fifth is somewhere in {adventure}.",
             "Halja found it in the last place she looked. It was in her own pocket. It always is."),
            ("The Door Under Hrimhall", "Someone in {adventure} has the whole key and means to use it.",
             "Halja took the key back at the very threshold. She did not look through the door. Nearly.")]
ch.look = ("a stout black-haired woman vault-warden in a dark red quilted coat with an iron key-ring belt",
           "a vast frozen vault under a mountain hall, a great sealed door of black ice")
ch.final_look = "the black-haired vault-warden in her dark red quilted coat before a vast frozen door with five keyholes, the whole five-shard key blazing in her hand"
ch.star_motif = "a five-pointed key made of ice shards"
ch.relic_look = "an iron key ring holding five empty hooks and one glowing shard of ice"

# general reward cards
B.unit("shard_hunter", "Shard Hunter", 3, 3, 2, [], "When summoned: Create a random Key Shard.",
       [ab("on_summon", RANDOM_SHARD)], "common", "a hooded treasure hunter holding a glowing crystal up to the light",
       general=True)
B.spell("rimecut", "Rimecut", 2, "fast", "Frostbite an enemy. Grant an ally +1|+1.",
        [op("frostbite", target="chosen"), perm("chosen2", 1, 1)], "common",
        "a blade of ice cutting through the air, frost spreading where it passes",
        targets=["enemy_unit", "ally_unit"], general=True)
