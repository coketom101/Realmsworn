"""Lifts for the weakest champions' own star sets (Thomas, 2026-12-25: help for the weakest champions, theirs rated lowest).

Everybody whose own set rated D (assets/ratings/champion_ratings.json, 24 Nightmare roads each) gains a clause or two on
top of the designs in the other modules. What their lost battles had in common was an empty or outnumbered board by
Round 4 to 6: their stars made units bigger that were not there. So nearly every lift brings a unit of the champion's
own kind when its mechanic works, and a second one turns that into pressure or protection. Applied last by
star_dynamic.apply(), nothing is ever taken away. Numbers: docs/balance/weakest_champions_2026-12-25.md.
"""
from star_dynamic.core import *  # noqa: F401,F403

E, B, L, R, H = "expansion1:", "beyond:", "astra_elight:", "astra_rev:", "hellbreak:"
ALONE = cmp(N("allies"), "==", 1)
OUTNUMBERED = cmp(N("allies"), "<", N("enemies"))


def refill(text, card, count, at=8):
    """For the champions whose own card draw emptied their deck: Zell lost every one of her runs that way."""
    return P(text % at, RE(op("shuffle_into_deck", card=card, count=count, side="own"), cond=cmp(N("deck"), "<=", at)))


LIFTS = {
    E + "champ_ulla": {
        1: P("A cub crawls in beside it: summon a Barrow Cub.", RS(summon(E + "barrow_cub"))),
        3: P("Every 5th Slumber, the den wakes: your allies get +2|+0 and Overwhelm.",
             A("counter_added", buff("all_allies", 2, 0), kw("all_allies", "overwhelm"), cond=step("slumbers", 5))),
    },
    B + "champ_durga": {
        2: P("The first fitting is free: equip your strongest ally with your cheapest equipment in hand.",
             RS(op("equip_from_hand", target="strongest_ally", pick="cheapest"), cond=ALLY)),
        3: P("Every 2nd equip, another pair of hands: summon a Forge Apprentice.",
             M("ally_equipped", "durga_hands", 2, summon(B + "forge_apprentice"))),
        6: P("The plates lock: they also get Barrier this round.", RS(tkw("all_equipped_allies", "barrier"))),
    },
    "base:champ_garrow": {
        1: P("When you are outnumbered and an enemy attacks, the cold bites it first: deal 3 to it and it gets -3|-0 this round.",
             A("enemy_attacks", temp("event_unit", -3, 0), dmg("event_unit", 3), cond=OUTNUMBERED)),
        3: P("The pass stays shut behind the snow: heal your Nexus 2 for each enemy.",
             A("ally_attacks", heal("own_nexus", {"mul": [N("enemies"), 2]}), cond=ALONE)),
    },
    E + "champ_nim": {
        2: P("Every 2nd enemy to die, a pupil climbs out of the kiln: summon a Clay Apprentice.",
             M("enemy_dies", "nim_pupils", 2, summon(E + "clay_apprentice"))),
        4: P("Round Start: A new pupil turns up: summon a Clay Apprentice.", RS(summon(E + "clay_apprentice"))),
    },
    R + "champ_orvanne": {
        1: P("Round Start: If an ally has died, something answers: draw 1 and your allies with Recur get +1|+1.",
             RS(draw(1), buff("all_allies", 1, 1, with_keyword=R + "recur"), cond=cmp(N("dead_allies"), ">=", 1))),
        4: P("Round Start: A voice you know steps out: summon an Echo Squire.", RS(summon(R + "echo_squire"))),
    },
    E + "champ_gilda": {
        1: P("Round Start: A customer walks in: summon an Apprentice Fitter.", RS(summon(E + "apprentice_fitter"))),
        5: P("When a Soldier attacks, the kit pays off: +2|+0.", A("ally_attacks", buff("event_unit", 2, 0), cond=card_sub("soldier"))),
    },
    E + "champ_ulfra": {
        2: P("Every 5th Might, a youngster wants to train: summon an Iron Whelp.",
             A("counter_added", summon(E + "iron_whelp"), cond=step("might", 5))),
        6: P("With fewer, the mountain waits: grant all allies +1|+2.", RS(buff("all_allies", 1, 2), cond=cmp(N("strong_allies"), "<", 3))),
    },
    L + "champ_benedikt": {
        2: P("A novice answers the bell: summon a Forge Novice.", RS(summon(L + "forge_novice"))),
        6: P("When an equipped ally attacks, the saints strike first: deal 2 to the strongest enemy.",
             A("ally_attacks", dmg("strongest_enemy", 2), cond=[cmp(N("equipped_allies"), ">=", 1), FOE])),
    },
    B + "champ_pike": {
        1: P("Round Start: Help is cheap on this street: summon a Lab Assistant.", RS(summon(B + "lab_assistant"))),
        6: P("Round End: The storm breaks: your Constructs get +2|+2.", RE(buff("all_allies", 2, 2, with_subtype="construct"))),
    },
    E + "champ_hulda": {
        2: P("Every 2nd enemy to die, the shift grows: summon a Slag Pit Worker.",
             M("enemy_dies", "hulda_shift", 2, summon(E + "slag_pit_worker"))),
        4: P("Round Start: The furnace spits: deal 3 to the weakest enemy.", RS(dmg("weakest_enemy", 3), cond=FOE)),
    },
    B + "champ_silas": {
        1: P("A hired gun rides in: summon a Deputy Gunhand.", RS(summon(B + "deputy_gunhand"))),
        2: P("Every 5th shot, they dive for cover: Stun the strongest enemy.",
             A("counter_added", stun("strongest_enemy"), cond=[step("shots_fired", 5), FOE])),
        4: P("When an ally blocks, it shoots back: Load 2 on it.", A("ally_blocks", stacks("event_unit", B + "rounds", 2))),
        5: P("Round Start: Payday: your Outlaws get +2|+2.", RS(buff("all_allies", 2, 2, with_subtype="outlaw"))),
    },
    L + "champ_odile": {
        2: P("Every 2nd toll, a candle is lit: summon a Candle Bearer.", A("counter_added", summon(L + "candle_bearer"), cond=step("tolls", 2))),
        5: P("Round Start: Your Hallowed allies get +2|+0.", RS(buff("all_allies", 2, 0, with_keyword="hallowed"))),
    },
    B + "champ_ada": {
        1: P("The town sends help: recruit 1 Lawman costing 3 or less.", RS(op("recruit", count=1, max_cost=3, subtype="lawman"))),
        5: P("When a Lawman attacks, the badge does the talking: deal 2 to the strongest enemy.",
             A("ally_attacks", dmg("strongest_enemy", 2), cond=[card_sub("lawman"), FOE])),
    },
    B + "champ_kaz": {
        2: P("Every 2nd Getaway leaves smoke behind: heal your Nexus 3 and Stun the strongest enemy.",
             A("counter_added", heal("own_nexus", 3), stun("strongest_enemy"), cond=step("getaways", 2))),
        4: P("Round Start: The crew picks you up: summon a Bike Courier.", RS(summon(B + "bike_courier"))),
    },
    B + "champ_zell": {
        1: P("Round Start: The next customer sits down: summon a Palm Reader.", RS(summon(B + "palm_reader"))),
        2: P("When an enemy attacks, you saw it coming: it gets -3|-0 this round.", A("enemy_attacks", temp("event_unit", -3, 0))),
        # her Fortunes chain and draw many cards in one round, so the deck is looked at with each of them
        3: P("With 8 or fewer cards in your deck, she deals again: shuffle 6 Veiled Seers into it.",
             A("hex_bursts", op("shuffle_into_deck", card=B + "veiled_seer", count=6, side="own"), cond=cmp(N("deck"), "<=", 8))),
        5: P("Round Start: The house always wins: your Performers get +2|+2.", RS(buff("all_allies", 2, 2, with_subtype="performer"))),
    },
    B + "champ_kenzo": {
        2: P("Every 3rd Prune, a cutting takes root: summon a Seedling.", A("counter_added", summon(B + "seedling"), cond=step("pruned", 3))),
        5: P("When an ally survives damage, its thorns do too: deal 1 to a random enemy.", A("ally_survives_damage", dmg("random_enemy", 1), cond=FOE)),
    },
    B + "champ_grady": {
        2: P("Every 2nd ally to explode, another crate rolls off the cart: summon a Crate of Blasting Powder.",
             A("counter_added", summon(B + "tnt_crate"), cond=step("blasts", 2))),
        4: P("When an ally dies, the smoke covers you: heal your Nexus 2.", A("ally_dies", heal("own_nexus", 2))),
    },
    B + "champ_nefrekka": {
        1: P("Round Start: A servant rises from the sand: summon a Shabti Servant.", RS(summon(B + "shabti_servant"))),
        3: P("The curse settles on the strongest enemy: -2|-2.", A("ally_refuses_death", buff("strongest_enemy", -2, -2), cond=FOE)),
    },
    E + "champ_livia": {
        3: P("If it holds 6 or more, hire a guard: summon a Vault Guard.", RS(summon(E + "vault_guard"), cond=at_least("treasury", 6))),
        4: refill("Round End: With %d or fewer cards in your deck, you hire: shuffle 4 Vault Guards into it.", E + "vault_guard", 4),
        5: P("Round Start: Wages: your Soldiers get +2|+0.", RS(buff("all_allies", 2, 0, with_subtype="soldier"))),
    },
    B + "champ_hinako": {
        2: P("Round Start: Someone always walks her home: summon a Shrine Sweeper.", RS(summon(B + "shrine_sweeper"))),
        5: P("When Hinako attacks, her friends cheer: your allies get +2|+1.", A("ally_attacks", buff("all_allies", 2, 1), cond=is_champ())),
    },
    B + "champ_ixa": {
        2: P("With no landmark of yours calling, plant a Signal Spire.", RS(summon(B + "signal_spire"), cond=cmp(N("landmarks"), "==", 0))),
        5: P("Your Aliens land running: they get Overwhelm.", RS(kw("all_allies", "overwhelm", with_subtype="alien"))),
    },
    E + "champ_quenna": {
        2: P("Every 2nd Bounty, the pack comes home: summon a Tracker Hound.", A("counter_added", summon(E + "tracker_hound"), cond=step("bounties", 2))),
        3: refill("Round End: With %d or fewer cards in your deck, the pack answers the horn: shuffle 5 Tracker Hounds into it.", E + "tracker_hound", 5),
        5: P("Round Start: Your Hunters smell blood: they get +2|+2.", RS(buff("all_allies", 2, 2, with_subtype="hunter"))),
    },
    E + "champ_vosk": {
        2: P("Every 3rd Overclock, a spare engine catches: summon a Spark Jockey.",
             A("counter_added", summon(E + "spark_jockey"), cond=step("overclocks", 3))),
        6: P("The heat keeps them off you: Round Start: deal 2 to all enemies.", RS(dmg("all_enemies", 2), cond=FOE)),
    },
    H + "champ_bridget": {
        2: P("Every 2nd gun, somebody has to carry it: summon a Range Officer.",
             M("ally_equipped", "bridget_range", 2, summon(H + "range_officer"), cond=card_sub("gun"))),
        4: P("When an enemy attacks, it walks into your sights: deal 2 to it.", A("enemy_attacks", dmg("event_unit", 2))),
    },
    R + "champ_unburdened": {
        1: P("Round Start: A pilgrim falls in beside you: summon an Ash Pilgrim.", RS(summon(R + "ash_pilgrim"))),
        3: refill("Round End: With %d or fewer cards in your deck, more follow you: shuffle 6 Ash Pilgrims into it.", R + "ash_pilgrim", 6),
        5: P("When a Herald attacks, nothing holds it back: +2|+0 and Overwhelm.",
             A("ally_attacks", buff("event_unit", 2, 0), kw("event_unit", "overwhelm"), cond=card_sub("herald"))),
    },
    B + "champ_hrafa": {
        2: P("If your enemy has more units, the eagle comes: summon a Storm Eagle.", RS(summon(B + "storm_eagle"), cond=OUTNUMBERED)),
        5: P("When a Titan attacks, the ground lifts it: +2|+2.", A("ally_attacks", buff("event_unit", 2, 2), cond=card_sub("titan"))),
    },
    E + "champ_ottavia": {
        2: P("A recruit fills the gap: summon a Line Recruit.", RS(summon(E + "line_recruit"))),
        5: P("When an ally with Flank attacks, the line advances: your allies get +1|+0.",
             A("ally_attacks", buff("all_allies", 1, 0), cond=has_kw(E + "flank"))),
    },
    B + "champ_kessa": {
        1: P("Round Start: The vat never stops: summon a Vat Tender Clone.", RS(summon(B + "vat_tender_clone"))),
        5: P("Spare parts for everyone: heal your Nexus 1.", A("ally_dies", heal("own_nexus", 1), cond=has_kw("ephemeral"))),
    },
    E + "champ_hadda": {
        2: P("The offcuts get up and walk: summon a Pot-Shard Sprite.", RS(summon(E + "pot_shard_sprite"))),
        5: P("When a Construct dies, its clay goes back in: your Constructs get +1|+1.",
             A("ally_dies", buff("all_allies", 1, 1, with_subtype="construct"), cond=card_sub("construct"))),
    },
    E + "champ_hrodna": {
        1: P("Round Start: The pit opens its gate: summon a Bonepit Brawler.", RS(summon(E + "bonepit_brawler"))),
        5: P("When a Gladiator kills, the crowd roars: heal your Nexus 3.", A("ally_kills", heal("own_nexus", 3), cond=card_sub("gladiator"))),
    },
}
