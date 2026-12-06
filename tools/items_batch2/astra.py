"""Astralab packs items (items batch 2; game only, never exported to .astrapack): one item tied to each of the 18
Astralab champions, items that hand out each pack's own keywords, a Siege spell item and a legendary per pack.
Re-run tools/make_items_batch2.py after an Astralab re-import (tools/import_astralab.gd rewrites the pack folders)."""
from .kit import (U, C, UC, S, E, L, item, ab, dmg, heal, buff, kw, stacks, op, draw, counter, cond, cmp, needs, syn)

TORMENT = "astra_torment"
LIGHT = "astra_elight"
REV = "astra_rev"


def torment():
    P = TORMENT
    I = lambda *a, **k: item(P, *a, **k)
    ch = lambda c: [P + ":champ_" + c]
    k = lambda w: P + ":" + w
    return [
        I("poisoned_gift", "Poisoned Gift", "rare", U, "When summoned: Your opponent draws 1, then deal 1 to the enemy Nexus.",
          "a beautifully wrapped gift box leaking black smoke", "removal", champions=ch("torment_king"),
          abilities=[ab("on_summon", draw(1, side="enemy"), dmg("enemy_nexus", 1))]),
        I("weeping_letter", "Weeping Letter", "rare", U, "When summoned: Your opponent discards their cheapest card.",
          "a tear-stained black letter sealed with grey wax", "discard", champions=ch("sorrowyn"),
          abilities=[ab("on_summon", op("discard", amount=1, pick="cheapest", side="enemy"))]),
        I("marionette_cross", "Marionette Cross", "epic", U, "When summoned: Take the weakest enemy follower until Round End.",
          "a wooden marionette control cross with silver strings", "thievery", champions=ch("casimir"),
          abilities=[ab("on_summon", op("steal_unit", target="weakest_enemy_follower", until="round_end", mark=k("puppet")))]),
        I("spite_shard", "Spite Shard", "rare", U, "+0|+2. When your Nexus takes damage, grant me +1|+0.",
          "a jagged red crystal shard that bleeds when touched", "bulwark", champions=ch("ysgarde"), health=2,
          abilities=[ab("nexus_damaged", buff("self", 1, 0))]),
        I("hexbound_thimble", "Hexbound Thimble", "rare", U, "When a Hex you planted goes off, grant me +1|+1.",
          "a crooked iron thimble scratched with hex marks", "removal", champions=ch("grizelda"),
          abilities=[ab("hex_bursts", buff("self", 1, 1))]),
        I("headsmans_whetstone", "Headsman's Whetstone", "rare", U, "When summoned: Deal 1 to the weakest and the strongest enemy.",
          "a black whetstone resting against a headsman's axe", "removal", champions=ch("brask"),
          abilities=[ab("on_summon", dmg("weakest_enemy", 1), dmg("strongest_enemy", 1))]),
        # pack keywords for any deck
        I("torment_sigil", "Torment Sigil", "epic", UC, "Torment.",
          "a black iron sigil of a thorned crown", "removal", keywords=[k("torment_keyword")]),
        I("mourning_veil", "Mourning Veil", "rare", U, "Despair.",
          "a long black mourning veil drifting in still air", "discard", keywords=[k("despair")]),
        I("puppeteers_strings", "Puppeteer's Strings", "epic", U, "Strings.",
          "glowing violet puppet strings hanging from nowhere", "thievery", keywords=[k("strings")]),
        I("spite_thorn", "Spite Thorn", "rare", UC, "Spite, Tough.",
          "a single huge black thorn set in a silver ring", "bulwark", keywords=[k("spite"), "tough"]),
        I("hex_satchel", "Hex Satchel", "rare", U, "Hexcraft.",
          "a witch's satchel stuffed with charms and knotted hair", "removal", keywords=[k("hexcraft")]),
        I("gallows_rope", "Gallows Rope", "rare", U, "+1|+0, Execute.",
          "a coil of old gallows rope with a hangman's knot", "removal", power=1, keywords=[k("execute")]),
        I("pain_glyph", "Pain Glyph", "epic", S, "Siege. Also your opponent discards a random card.",
          "a glyph of a screaming face carved into obsidian", "siege", keywords=["siege"], fits=["enemy_target", "damage"],
          effects=[op("discard", amount=1, pick="random", side="enemy")]),
        I("grim_harvest", "Grim Harvest", "epic", C, "When an enemy dies, grant me +1|+0.",
          "a black scythe blade wreathed in pale souls", "removal",
          abilities=[ab("enemy_dies", buff("self", 1, 0))]),
        I("shackle_brand", "Shackle Brand", "rare", U, "When summoned: Stun the strongest enemy follower.",
          "a heavy iron shackle glowing with a red brand", "lockdown",
          abilities=[ab("on_summon", op("stun", target="strongest_enemy_follower"))]),
        I("black_diadem", "Black Diadem", "legendary", C, "When summoned: Your opponent discards 2 random cards.",
          "a jagged black diadem dripping shadow", "discard",
          abilities=[ab("on_summon", op("discard", amount=2, pick="random", side="enemy"))]),
    ]


def light():
    P = LIGHT
    I = lambda *a, **k: item(P, *a, **k)
    ch = lambda c: [P + ":champ_" + c]
    k = lambda w: P + ":" + w
    return [
        I("illuminated_psalter", "Illuminated Psalter", "rare", U, "When summoned: Draw 1 and heal your Nexus 2.",
          "an illuminated holy book with gold leaf pages", "healing", champions=ch("elight_aurelian"),
          abilities=[ab("on_summon", draw(1), heal("own_nexus", 2))]),
        I("chrism_vial", "Chrism Vial", "rare", U, "When summoned: Grant the costliest unit in your hand +2|+2 and add 1 Anoint.",
          "a crystal vial of golden holy oil", "empower", champions=ch("celestine"),
          abilities=[ab("on_summon", op("buff_hand", cards="costliest_hand_unit", power=2, health=2), counter("anoints"))]),
        I("shattering_ward", "Shattering Ward", "rare", U, "Barrier. When my Barrier breaks, grant me +2|+0.",
          "a glass shield cracking into shards of light", "bulwark", champions=ch("aldwin"), keywords=["barrier"],
          abilities=[ab("on_barrier_break", buff("self", 2, 0))]),
        I("ascetics_cord", "Ascetic's Cord", "rare", U, "+1|+1, Vow.",
          "a plain knotted rope belt worn by an ascetic", "empower", champions=ch("mirabel"), power=1, health=1,
          keywords=[k("vow")]),
        I("overflowing_chalice", "Overflowing Chalice", "rare", U, "When summoned: Heal your Nexus 4.",
          "a golden chalice overflowing with liquid light", "healing", champions=ch("seraphine"),
          abilities=[ab("on_summon", heal("own_nexus", 4))]),
        I("last_stand_banner", "Last Stand Banner", "rare", U,
          "When I attack: If your Nexus has 10 or less, grant your attacking allies +1|+1 this round.",
          "a torn white banner still flying over rubble", "assault", champions=ch("halvard"),
          abilities=[ab("on_attack", buff("attacking_allies", 1, 1, "round"), cond=cmp({"nexus": "own"}, "<=", 10))]),
        I("judgement_seal", "Judgement Seal", "rare", UC, "Judgement.",
          "a golden seal with a scale of judgement", "assault", keywords=[k("judgement_keyword")]),
        I("blessed_oil", "Blessed Oil", "common", U, "+0|+1, Blessed.",
          "a small flask of blessed oil with a halo stopper", "healing", health=1, keywords=[k("blessed_keyword")]),
        I("conviction_badge", "Conviction Badge", "common", U, "+0|+1, Conviction.",
          "a silver badge of a raised sword", "assault", health=1, keywords=[k("conviction_keyword")]),
        I("aegis_crest", "Aegis Crest", "epic", UC, "Barrier, Aegis.",
          "a shining crest shaped like a winged shield", "bulwark", keywords=["barrier", k("aegis")]),
        I("radiant_lens", "Radiant Lens", "rare", U, "Radiance.",
          "a round lens focusing a beam of white light", "healing", keywords=[k("radiance")]),
        I("valor_pin", "Valor Pin", "rare", UC, "Valor.",
          "a golden lion pin with ruby eyes", "assault", keywords=[k("valor")]),
        I("sunlance_glyph", "Sunlance Glyph", "epic", S, "Siege. Also heal your Nexus 2.",
          "a glyph of a spear of sunlight", "siege", keywords=["siege"], fits=["enemy_target", "damage"],
          effects=[heal("own_nexus", 2)]),
        I("sanctuary_bell", "Sanctuary Bell", "rare", L, "Round Start: Heal your allies 1.",
          "a white sanctuary bell in a stone arch", "healing", abilities=[ab("round_start", heal("all_allies", 1))]),
        I("candle_of_mercy", "Candle of Mercy", "common", U, "Last Breath: Heal your Nexus 2 and your allies 1.",
          "a tall white candle with a gentle flame", "healing", keywords=["last_breath"],
          abilities=[ab("on_death", heal("own_nexus", 2), heal("all_allies", 1))]),
        I("halo_of_the_eternal", "Halo of the Eternal", "legendary", C, "Round Start: Give your allies Barrier this round.",
          "a blazing golden halo with eternal light", "bulwark",
          abilities=[ab("round_start", kw("all_allies", "barrier", "round"))]),
    ]


def rev():
    P = REV
    I = lambda *a, **k: item(P, *a, **k)
    ch = lambda c: [P + ":champ_" + c]
    k = lambda w: P + ":" + w
    return [
        I("waking_bell", "Waking Bell", "epic", U, "When summoned: Awakening 2.",
          "a cracked bronze bell ringing with starlight", "giants", champions=ch("rev_eternus"),
          abilities=[ab("on_summon", op("reduce_cost", cards="hand", card="astra_rev:rev_eternus", deck=True, amount=2))]),
        I("womb_stone", "Womb Stone", "rare", U, "Gestate.",
          "a warm egg-shaped stone with a heartbeat glow", "giants", champions=ch("ilyth"), keywords=[k("gestate")]),
        I("ash_urn", "Ash Urn", "rare", U, "Petrify.",
          "a grey funeral urn spilling ash that turns things to stone", "removal", champions=ch("azrakel"),
          keywords=[k("petrify")]),
        I("hourglass_of_doom", "Hourglass of Doom", "rare", U, "Doom, Tough.",
          "a black hourglass running with red sand", "bulwark", champions=ch("vaeth"), keywords=[k("doom"), "tough"]),
        I("upside_coin", "Upside Coin", "rare", U, "When summoned: Invert the strongest enemy.",
          "a coin spinning upside down in mid-air", "lockdown", champions=ch("thessilune"),
          abilities=[ab("on_summon", op("swap_stats", target="strongest_enemy"))]),
        I("endless_patience", "Endless Patience", "rare", U, "+1|+1, Endure.",
          "a stone seated figure with moss growing over it", "bulwark", champions=ch("morvath"), power=1, health=1,
          keywords=[k("endure")]),
        I("petrifying_gaze", "Petrifying Gaze", "epic", U, "Petrify.",
          "a stone eye that turns its gaze to stone", "removal", keywords=[k("petrify")]),
        I("endure_sigil", "Endure Sigil", "rare", UC, "Endure, Tough.",
          "a carved sigil of a mountain that will not fall", "bulwark", keywords=[k("endure"), "tough"]),
        I("gestation_pod", "Gestation Pod", "rare", U, "Gestate.",
          "a glowing seed pod with a creature curled inside", "giants", keywords=[k("gestate")]),
        I("doomsday_bell", "Doomsday Bell", "rare", U, "+0|+1, Doom.",
          "a huge iron bell ringing a final hour", "giants", health=1, keywords=[k("doom")]),
        I("upturned_hourglass", "Upturned Hourglass", "rare", U, "Invert.",
          "an hourglass whose sand falls upward", "lockdown", keywords=[k("invert")]),
        I("revelation_glyph", "Revelation Glyph", "epic", S, "Siege. Costs 1 less.",
          "a glyph of an opening eye in a void", "siege", keywords=["siege"], fits=["enemy_target", "damage"], cost=-1),
        I("long_night_lantern", "Long Night Lantern", "rare", L, "Round Start: Grant your strongest ally +1|+1.",
          "a lantern burning with black flame", "empower", abilities=[ab("round_start", buff("strongest_ally", 1, 1))]),
        I("void_shard", "Void Shard", "rare", U, "When summoned: Deal 2 to the strongest enemy.",
          "a shard of pure darkness with stars inside", "removal",
          abilities=[ab("on_summon", dmg("strongest_enemy", 2))]),
        I("crown_of_endless_night", "Crown of Endless Night", "legendary", C, "Round End: Every enemy gets -1|-1.",
          "a crown of black stars over an endless night", "removal",
          abilities=[ab("round_end", buff("all_enemies", -1, -1))]),
    ]


def items():
    return {"content/packs/astra_torment": torment(), "content/packs/astra_elight": light(), "content/packs/astra_rev": rev()}
