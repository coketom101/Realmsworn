"""Star openers (uniqueness step 2, 2026-12-08; Thomas: every star unique to its champion and very powerful).

The 1-star and 3-star are the stars a champion shows first, and they had drifted into a few templates:
"Game Start: Count N toward my level-up." in front of a generic engine ("Round Start: Grant your allies +1|+0 this
round"), and 3-stars written from one sentence with the keyword swapped ("When an ally with <X> attacks, grant it
+2|+0 this round", "Round End: Grant your <Subtype> allies Everywhere +1|+1"). This module, applied by
tools/star_rewrite.py after the design modules and the standalone 3-stars (tools/star_unique_<pack>.py), does two things:

  NOUNS   the head start names what it counts ("Add 2 Roars toward my level-up"), from the level-up counter the
          ability raises, so no two champions open with the same words;
  ENGINES new engines for the 1-stars and 3-stars that were generic or read like another champion's star. Each one
          works through the champion's own keyword, token, subtype or counter. Never weaker than the star it
          replaces (Thomas's rule): an engine keeps the old payoff and adds the tie, or trades a "this round" bonus
          for a lasting one. No once-a-round limits except on draws (tools/uncap_pass.py).

1-star entries only write the engine: the head start (every Game Start ability of the current 1-star) and its sentence
stay. tools/uniqueness_check.py --stars checks the result: no 1-star or 3-star engine may read like another champion's
star (tests/test_uniqueness.py).
"""
import re

from star_rewrite import (A, GS, RS, RE, S, dmg, heal, buff, temp, kw, tkw, draw, ctr, create, stacks, op, C, N, SUB,
                          cmp, at_least, card_type, card_sub, card_is, has_kw, is_champ, is_other, not_, any_)

ENEMY_UP = cmp(N("enemies"), ">=", 1)
ALLY_UP = cmp(N("allies"), ">=", 1)


def stat(what, of):
    return {"stat": what, "of": of}


# ------------------------------------------------------------------------------------------- head start nouns
# level-up counter -> (one, many): "Add 1 Roar" / "Add 2 Roars toward my level-up".
NOUNS = {
    "allies_survived_damage": ("survival", "survivals"), "anoints": ("Anoint", "Anoints"),
    "barriers_broken": ("broken Barrier", "broken Barriers"), "vows_kept": ("kept Vow", "kept Vows"),
    "valor": ("Valor charge", "Valor charges"), "gestated": ("Gestate growth", "Gestate growths"),
    "petrified": ("Ash Statue", "Ash Statues"), "inverts": ("Invert", "Inverts"),
    "entropy": ("worn-down unit", "worn-down units"), "enemy_discards": ("enemy discard", "enemy discards"),
    "units_borrowed": ("taken unit", "taken units"), "nexus_hits": ("Nexus hit", "Nexus hits"),
    "hexes_burst": ("burst Hex", "burst Hexes"), "executions": ("execution", "executions"),
    "countdowns_completed": ("finished countdown", "finished countdowns"), "units_captured": ("capture", "captures"),
    "mutations": ("mutation", "mutations"), "blocks": ("block", "blocks"), "petals": ("fallen petal", "fallen petals"),
    "ambushes": ("Ambush", "Ambushes"), "seals": ("seal", "seals"), "bonds": ("Bond", "Bonds"),
    "momentum": ("Tempo", "Tempo"), "sorties": ("Pilot sortie", "Pilot sorties"), "rewinds": ("Rewind", "Rewinds"),
    "detentions": ("Detention", "Detentions"), "psi": ("Psi surge", "Psi surges"), "votes": ("Council vote", "Council votes"),
    "blasts": ("blast", "blasts"), "nuggets": ("Gold Nugget", "Gold Nuggets"), "shots": ("shot", "shots"),
    "stampedes": ("Stampede charge", "Stampede charges"), "envenomed": ("Venom", "Venom"), "track": ("track", "track"),
    "curses": ("Curse strike", "Curse strikes"), "clues": ("Clue", "Clues"), "frenzy": ("Feral growth", "Feral growths"),
    "wails": ("Wail", "Wails"), "sanctified": ("Silence", "Silences"), "feasts": ("feast", "feasts"),
    "vigils": ("Vigil block", "Vigil blocks"), "jars": ("opened Jar", "opened Jars"), "shrouded": ("Shroud", "Shrouds"),
    "monuments": ("Monument tribute", "Monument tributes"), "spells_cast": ("spell", "spells"),
    "foresees": ("Foresee", "Foresees"), "hours": ("struck hour", "struck hours"), "pounces": ("Pounce", "Pounces"),
    "hatchings": ("hatching", "hatchings"), "duels_won": ("won duel", "won duels"), "promotions": ("promotion", "promotions"),
    "shots_fired": ("shot fired", "shots fired"), "bounties": ("Bounty", "Bounties"), "tonics": ("Tonic", "Tonics"),
    "thralls": ("thrall", "thralls"), "ghosts": ("ghost", "ghosts"), "tithed": ("Tithe", "Tithes"),
    "refused_death": ("refused death", "refused deaths"), "scarabs_reborn": ("reborn Scarab", "reborn Scarabs"),
    "crushed": ("Crush", "Crushes"), "hunger": ("eaten mana", "eaten mana"), "clones": ("clone", "clones"),
    "studied": ("Study", "Studies"), "inherited": ("inheritance", "inheritances"), "ascended": ("Ascension", "Ascensions"),
    "ink_grown": ("Ink growth", "Ink growths"), "beats_spent": ("spent Drumbeat", "spent Drumbeats"),
    "gusted": ("Gust", "Gusts"), "foxfire_lit": ("Foxfire", "Foxfire"), "serene": ("Serene round", "Serene rounds"),
    "pruned": ("Prune", "Prunes"), "hacks": ("Hack", "Hacks"), "overclocks": ("Overclock", "Overclocks"),
    "syncs": ("Sync", "Syncs"), "installs": ("Install", "Installs"), "patches": ("upgrade", "upgrades"),
    "drones": ("Drone", "Drones"), "getaways": ("Getaway", "Getaways"), "shows": ("Hype payout", "Hype payouts"),
    "infections": ("infection", "infections"), "wakes": ("waking", "wakings"), "footfalls": ("Footfall", "Footfalls"),
    "splinters": ("Splinter", "Splinters"), "titans": ("Titan", "Titans"), "engulfs": ("Engulf", "Engulfs"),
    "hurls": ("Hurl", "Hurls"), "tramples": ("Trample", "Tramples"), "roars": ("Roar", "Roars"),
    "spurts": ("Growth Spurt", "Growth Spurts"), "parts": ("Part", "Parts"), "thistlings_called": ("Thistling called", "Thistlings called"),
}
COUNT_RE = re.compile(r"\b([Cc])ount (\d+) toward my level-up")
NAMED_COUNT_RE = re.compile(r"\b([Cc])ount (\d+ [A-Za-z' -]+? toward my level-up)")


def head_counter(star):
    for a in star.abilities:
        if a.get("trigger") != "game_start":
            continue
        for e in a.get("effects", []):
            if e.get("op") == "add_counter" and e.get("counter") in NOUNS:
                return e["counter"]
    return None


def name_head(star):
    """"Count 2 toward my level-up" -> "Add 2 Roars toward my level-up" (the counter the head start raises)."""
    named = NAMED_COUNT_RE.search(star.text)
    if named and not COUNT_RE.search(star.text):  # "count 2 equips toward ..." already names it: say "add"
        verb = "Add" if named.group(1) == "C" else "add"
        star.text = star.text[:named.start()] + verb + " " + named.group(2) + star.text[named.end():]
        return star
    m = COUNT_RE.search(star.text)
    counter = head_counter(star)
    if not m or not counter:
        return star
    n = int(m.group(2))
    one, many = NOUNS[counter]
    verb = "Add" if m.group(1) == "C" else "add"
    star.text = star.text[:m.start()] + "%s %d %s toward my level-up" % (verb, n, one if n == 1 else many) + star.text[m.end():]
    return star


# ------------------------------------------------------------------------------------------- engines
def head_of(star):
    """(first sentence, Game Start abilities) of a 1-star: the head start that stays."""
    m = re.match(r"(Game Start: [^.]*\.)\s*", star.text)
    sentence = m.group(1) if m else ""
    return sentence, [a for a in star.abilities if a.get("trigger") == "game_start"]


class E:
    """A new engine. For a 1-star, text and abilities follow the head start; for a 3-star they are the whole star.
    keep=True: the engine is added after the whole star as it is (1-stars that were only a Game Start)."""

    def __init__(self, text, *abilities, keep=False):
        self.text, self.abilities, self.keep = text, list(abilities), keep


# Keyword ids used below.
JUDGEMENT, HALLOWED, VALOR = "astra_elight:judgement_keyword", "hallowed", "astra_elight:valor"
ENDURE, GESTATE = "astra_rev:endure", "astra_rev:gestate"
TERROR, SHACKLE = "astra_torment:terror", "astra_torment:shackle"
TRAMPLE, BLOSSOM, SCALED, SWALLOW = "beyond:trample", "beyond:blossom", "beyond:scaled", "beyond:swallow"
PATCH, SERENITY, BONDED, FOOTFALL = "beyond:patch", "beyond:serenity", "beyond:bonded", "beyond:footfall"
QUICKDRAW, SYNC, STRONGMAN, SANDGLASS = "beyond:quickdraw", "beyond:sync", "beyond:strongman", "beyond:sandglass"
IMPRINT, CLANBOND, CLUE, ENGULF = "beyond:imprint", "beyond:clanbond", "beyond:clue", "beyond:engulf"
BREATH, FUSE, VIGIL, VENOM, OVERCLOCK = "beyond:breath", "beyond:fuse", "beyond:vigil", "beyond:venom", "beyond:overclock"
FIREPROOF, MIGHTY, SLUMBER = "expansion1:fireproof", "expansion1:mighty", "expansion1:slumber"
SHARPSHOT, INFUSED = "hellbreak:sharpshot", "hellbreak:infused"


def hand_has(n):
    return cmp(N("hand"), ">=", n)


ENGINES = {
    # ---------------------------------------------------------------- Order of the Eternal Light
    "astra_elight:champ_elight_aurelian": {3: E(
        "When you draw a card, grant a random ally Judgement.",
        A("card_drawn", kw("random_ally", JUDGEMENT), cond=ALLY_UP))},
    "base:champ_orla": {1: E(
        "When you equip an ally, grant it +2|+1, and +1|+1 more if it's a Smith.",
        A("ally_equipped", buff("event_unit", 2, 1)),
        A("ally_equipped", buff("event_unit", 1, 1, with_subtype="smith")))},
    "astra_elight:champ_benedikt": {1: E(
        "Every ally you equip is blessed at the forge: +2|+2 and Reliquary.",
        A("ally_equipped", buff("event_unit", 2, 2), kw("event_unit", "astra_elight:reliquary")))},
    "astra_elight:champ_celestine": {1: E(
        "Round Start: Grant the costliest unit in your hand +1|+1. When you summon an ally that costs 5 or more, "
        "Anoint once more.",
        RS(op("buff_hand", cards="costliest_hand_unit", power=1, health=1)),
        A("ally_summoned", op("buff_hand", cards="costliest_hand_unit", power=1, health=1), ctr("anoints", 1),
          cond=cmp(stat("cost", "event_unit"), ">=", 5)))},
    "astra_elight:champ_halvard": {1: E(
        "Round Start: Your allies with Valor get +1|+0. If your Nexus is at half health or less, grant your allies "
        "+1|+1 this round.",
        RS(buff("all_allies", 1, 0, with_keyword=VALOR)),
        RS(temp("all_allies", 1, 1), cond=cmp({"mul": [{"nexus": "own"}, 2]}, "<=", {"nexus_max": "own"})))},
    "astra_elight:champ_lumen": {3: E(
        "Round End: Advance your Beacons 1, then your Knight allies get Everywhere +0|+2.",
        RE(op("advance_countdown", target="all_ally_landmarks", amount=1),
           buff("all_allies", 0, 2, with_subtype="knight", everywhere=True)))},
    "astra_elight:champ_odile": {
        1: E("Round Start: Your Hallowed allies get +0|+1. Hallowed allies you summon get +1|+1.",
             RS(buff("all_allies", 0, 1, with_keyword=HALLOWED)),
             A("ally_summoned", buff("event_unit", 1, 1), cond=has_kw(HALLOWED))),
        3: E("When a Hallowed ally dies, the bell tolls again: add 1 toll, heal your Nexus 2 and draw 1 (draw once a round).",
             A("ally_dies", ctr("tolls", 1), heal("own_nexus", 2), cond=has_kw(HALLOWED)),
             A("ally_dies", draw(1), cond=has_kw(HALLOWED), once_round=True))},
    "astra_elight:champ_seraphine": {1: E(
        "Round Start: Heal your Nexus 2. When you heal your Nexus past full, store 1 more Radiance.",
        RS(heal("own_nexus", 2)), A("nexus_overheals", ctr("nexus_overhealed", 1)))},
    "astra_elight:champ_ysmeine": {3: E(
        "Round End: Grant your Pilgrim allies +1|+1. When you summon an ally with Hymn, they sing along: Everywhere +1|+1.",
        RE(buff("all_allies", 1, 1, with_subtype="pilgrim")),
        A("ally_summoned", buff("all_allies", 1, 1, with_subtype="pilgrim", everywhere=True),
          cond=has_kw("astra_elight:hymn")))},
    # ---------------------------------------------------------------- The Final Revelation
    "astra_rev:champ_azrakel": {
        1: E("Round Start: Give the weakest enemy follower -1|-1. When an Ash Statue dies, heal your Nexus 2.",
             RS(buff("weakest_enemy_follower", -1, -1), cond=ENEMY_UP),
             A("enemy_dies", heal("own_nexus", 2), cond=card_is("astra_rev:ash_statue"))),
        3: E("When an enemy dies, grant your Herald allies +1|+1. If it was an Ash Statue, they get Tough too.",
             A("enemy_dies", buff("all_allies", 1, 1, with_subtype="herald")),
             A("enemy_dies", kw("all_allies", "tough", with_subtype="herald"), cond=card_is("astra_rev:ash_statue")))},
    "astra_rev:champ_ilyth": {3: E(
        "When you summon an ally with Gestate or with 5 or more Power, draw 1 (once a round).",
        A("ally_summoned", draw(1), cond=[is_other(), any_(has_kw(GESTATE), cmp(stat("power", "event_unit"), ">=", 5))],
          once_round=True))},
    "astra_rev:champ_morvath": {3: E(
        "Round End: Grant your allies with Endure Everywhere +0|+2. Then Entropy bites deeper: deal 1 to every enemy "
        "without Endure.",
        RE(buff("all_allies", 0, 2, with_keyword=ENDURE, everywhere=True),
           dmg("all_enemies", 1, without_keyword=ENDURE)))},
    # ---------------------------------------------------------------- Reign of Torment
    "astra_torment:champ_brask": {1: E(
        "Round Start: Deal 1 to the weakest and the strongest enemy; a kill counts as an execution.",
        RS(dmg("weakest_enemy", 1, count_as="executions"), dmg("strongest_enemy", 1, count_as="executions"),
           cond=ENEMY_UP))},
    "astra_torment:champ_dreadmaw": {
        1: E("When an ally with Terror attacks, grant it +1|+0 and give the strongest enemy -1|-0 for good.",
             A("ally_attacks", buff("event_unit", 1, 0), buff("strongest_enemy", -1, 0), cond=has_kw(TERROR))),
        3: E("When an ally with Terror strikes the enemy Nexus, it counts twice toward my level-up. Draw 1 the first "
             "time each round.",
             A("ally_strikes_nexus", ctr("nexus_strikes", 1), cond=has_kw(TERROR)),
             A("ally_strikes_nexus", draw(1), cond=has_kw(TERROR), once_round=True))},
    "astra_torment:champ_vexis": {
        1: E("Round Start: Shackle the weakest and the strongest enemy, then deal 1 to each Shackled enemy.",
             RS(kw("weakest_enemy", "cant_block"), kw("weakest_enemy", SHACKLE),
                kw("strongest_enemy", "cant_block"), kw("strongest_enemy", SHACKLE), ctr("shackled", 2),
                dmg("all_enemies", 1, with_keyword=SHACKLE), cond=ENEMY_UP)),
        3: E("When a Shackled enemy dies, the chains move on: Shackle the weakest enemy. Draw 1 the first time each round.",
             A("enemy_dies", kw("weakest_enemy", "cant_block"), kw("weakest_enemy", SHACKLE), ctr("shackled", 1),
               cond=[has_kw(SHACKLE), ENEMY_UP]),
             A("enemy_dies", draw(1), cond=has_kw(SHACKLE), once_round=True))},
    # ---------------------------------------------------------------- base
    "base:champ_corra": {3: E(
        "When you draw a card, grant your champions +0|+1, or +1|+1 while you hold 5 or more cards.",
        A("card_drawn", buff("ally_champions", 0, 1)),
        A("card_drawn", buff("ally_champions", 1, 0), cond=hand_has(5)))},
    "base:champ_grask": {1: E(
        "When an ally survives damage, grant it +1|+1 and Fury.",
        A("ally_survives_damage", buff("event_unit", 1, 1), kw("event_unit", "fury")))},
    "base:champ_hessa": {3: E(
        "When you Forge an ally, it strikes: deal 1 to the strongest enemy, +1 for every 4 Power it has.",
        A("ally_forged", dmg("strongest_enemy", {"add": [1, {"div": [stat("power", "event_unit"), 4]}]}), cond=ENEMY_UP))},
    "base:champ_maren": {3: E(
        "Round Start: Heal your weakest ally fully, grant it +0|+2 and add 1 Mended.",
        RS(heal("weakest_ally", 99), buff("weakest_ally", 0, 2), ctr("mended", 1), cond=ALLY_UP))},
    "base:champ_mirela": {3: E(
        "When you Foresee a spell on top of your deck, gain 1 spell mana; any other card, the costliest card in your "
        "hand costs 1 less.",
        A("foreseen", op("gain_spell_mana", amount=1), cond={"type": "top_card_type", "card_type": "spell"}),
        A("foreseen", op("reduce_cost", cards="costliest_hand_card", amount=1),
          cond=not_({"type": "top_card_type", "card_type": "spell"})))},
    "base:champ_nerra": {3: E(
        "Round End: For each Nexus strike this round, grant your Elusive allies Everywhere +1|+1. If there was one, draw 1.",
        RE(buff("all_allies", C("nexus_strikes_round"), C("nexus_strikes_round"), with_keyword="elusive", everywhere=True),
           draw(1), cond=at_least("nexus_strikes_round", 1)))},
    "base:champ_rosalind": {
        1: E("Round Start: Grant your weakest ally +1|+1, gain 1 spell mana and add 1 Harmony.",
             RS(buff("weakest_ally", 1, 1), op("gain_spell_mana", amount=1), ctr("harmony", 1))),
        3: E("When you play a unit, grant your other allies +1|+0. With 5 or more Harmony, +1|+1 instead.",
             A("card_played", buff("other_allies", 1, 0), cond=card_type("unit")),
             A("card_played", buff("other_allies", 0, 1), cond=[card_type("unit"), at_least("harmony", 5)]))},
    "base:champ_sorvane": {3: E(
        "When an ally dies, deal 2 to the strongest enemy and grant your Soldier allies +1|+0.",
        A("ally_dies", dmg("strongest_enemy", 2), buff("all_allies", 1, 0, with_subtype="soldier"), cond=ENEMY_UP),
        A("ally_dies", buff("all_allies", 1, 0, with_subtype="soldier"), cond=not_(ENEMY_UP)))},
    "base:champ_tamsin": {3: E(
        "When you cast your third spell each round, deal 3 to all enemies and gain 2 spell mana.",
        A("spell_cast", dmg("all_enemies", 3), op("gain_spell_mana", amount=2), cond=cmp(C("spells_cast_round"), "==", 3)))},
    "base:champ_tibbet": {1: E(
        "When you summon a Thistling, grant it +1|+0 and your other Thistlings +0|+1.",
        A("ally_summoned", buff("event_unit", 1, 0), buff("other_allies", 0, 1, with_subtype="thistling"),
          cond=card_is("base:thistling")))},
    "base:champ_tova": {1: E(
        "When an ally attacks, grant it +1|+1 this round. A Support ally that attacks also adds 1 Command.",
        A("ally_attacks", temp("event_unit", 1, 1)),
        A("ally_attacks", ctr("command", 1), cond=has_kw("support")))},
    "base:champ_varek": {1: E(
        "When an ally with Challenger attacks, grant it +2|+1 and Tough this round, and add 1 Pride.",
        A("ally_attacks", temp("event_unit", 2, 1), tkw("event_unit", "tough"), ctr("pride", 1), cond=has_kw("challenger")))},
    # ---------------------------------------------------------------- Worlds Beyond
    "beyond:champ_aunee": {1: E(
        "Round Start: Your strongest ally reaches for the sky: +2|+1. If it has 6 or more Power, your weakest ally gets "
        "+1|+1 too.",
        RS(buff("strongest_ally", 2, 1), cond=ALLY_UP),
        RS(buff("weakest_ally", 1, 1), cond=cmp(stat("power", "strongest_ally"), ">=", 6)))},
    "beyond:champ_brakka": {3: E(
        "When an ally with Overclock attacks, it vents steam: it gets +1|+0 for good and you deal 1 to the strongest enemy.",
        A("ally_attacks", buff("event_unit", 1, 0), cond=has_kw(OVERCLOCK)),
        A("ally_attacks", dmg("strongest_enemy", 1), cond=[has_kw(OVERCLOCK), ENEMY_UP]))},
    "beyond:champ_brunhar": {1: E(
        "Round Start: Grant your strongest ally Trample. Your allies with Trample get +1|+0.",
        RS(kw("strongest_ally", TRAMPLE), cond=ALLY_UP), RS(buff("all_allies", 1, 0, with_keyword=TRAMPLE)))},
    "beyond:champ_chiyo": {3: E(
        "When an ally with Blossom dies, its petal lands on your weakest ally: grant it Blossom. Draw 1 the first time "
        "each round.",
        A("ally_dies", kw("weakest_ally", BLOSSOM), cond=[has_kw(BLOSSOM), ALLY_UP]),
        A("ally_dies", draw(1), cond=has_kw(BLOSSOM), once_round=True))},
    "beyond:champ_durga": {3: E(
        "When an ally with Scaled blocks, it hardens: +2|+2 this round, and your equipped allies get +0|+1.",
        A("ally_blocks", temp("event_unit", 2, 2), buff("all_equipped_allies", 0, 1), cond=has_kw(SCALED)))},
    "beyond:champ_gaurok": {1: E(
        "Round Start: The mountain rumbles: grant your allies +1|+0 this round and your strongest ally +0|+2 for good.",
        RS(temp("all_allies", 1, 0), buff("strongest_ally", 0, 2)))},
    "beyond:champ_grady": {
        1: E("Round Start: Grant your weakest other ally Fuse 1 and +2|+0. When an ally with Fuse explodes, draw 1 "
             "(draw once a round).",
             RS(stacks("weakest_other_ally", FUSE, 1), buff("weakest_other_ally", 2, 0)),
             A("ally_dies", draw(1), cond=has_kw(FUSE), once_round=True)),
        3: E("When an ally with Fuse dies, deal 2 to all enemies and light the next one: your weakest other ally gets Fuse 1.",
             A("ally_dies", dmg("all_enemies", 2), stacks("weakest_ally", FUSE, 1), cond=has_kw(FUSE)))},
    "beyond:champ_grimwald": {
        1: E("When an ally blocks, grant it +2|+0 this round. A blocker with Vigil also gets +0|+2 for good.",
             A("ally_blocks", temp("event_unit", 2, 0)),
             A("ally_blocks", buff("event_unit", 0, 2), cond=has_kw(VIGIL))),
        3: E("Round Start: If you don't have the attack token, grant your allies +0|+2 this round and your allies with "
             "Vigil +1|+0 for good.",
             RS(temp("all_allies", 0, 2), buff("all_allies", 1, 0, with_keyword=VIGIL),
                cond=cmp(N("attack_token"), "==", 0)))},
    "beyond:champ_gutterlamp": {
        1: E("Round Start: Give your strongest ally 2 Swallow. When you cast a spell, give it 1 more.",
             RS(stacks("strongest_ally", SWALLOW, 2), cond=ALLY_UP),
             A("spell_cast", stacks("strongest_ally", SWALLOW, 1), cond=ALLY_UP)),
        3: E("When an ally with Swallow attacks, it spits fire: deal 1 to all enemies and give it 1 more Swallow.",
             A("ally_attacks", dmg("all_enemies", 1), stacks("event_unit", SWALLOW, 1), cond=has_kw(SWALLOW)))},
    "beyond:champ_halden": {3: E(
        "Round End: Your allies with Patch heal fully and get +1|+1 for the next model.",
        RE(heal("all_allies", 99, with_keyword=PATCH), buff("all_allies", 1, 1, with_keyword=PATCH)))},
    "beyond:champ_hanae": {3: E(
        "Round End: Your allies with Serenity get +1|+1, or +2|+2 if you didn't attack this round.",
        RE(buff("all_allies", 1, 1, with_keyword=SERENITY)),
        RE(buff("all_allies", 1, 1, with_keyword=SERENITY), cond=cmp(C("attacks_round"), "==", 0)))},
    "beyond:champ_haru": {3: E(
        "When you summon an ally with Bonded, grant it Barrier this round. Draw 1 the first time each round.",
        A("ally_summoned", tkw("event_unit", "barrier"), cond=[has_kw(BONDED), is_other()]),
        A("ally_summoned", draw(1), cond=[has_kw(BONDED), is_other()], once_round=True))},
    "beyond:champ_hekau": {1: E(
        "When you Foresee, grant your strongest ally +1|+1. With 8 or more Foresees, grant all allies +1|+1 instead.",
        A("foreseen", buff("strongest_ally", 1, 1), cond=not_(at_least("foresees", 8))),
        A("foreseen", buff("all_allies", 1, 1), cond=at_least("foresees", 8)))},
    "beyond:champ_hrafa": {1: E(
        "Round Start: Thunder strikes the weakest and the strongest enemy for 1 each and gives your strongest ally Footfall.",
        RS(dmg("weakest_enemy", 1), cond=ENEMY_UP), RS(dmg("strongest_enemy", 1), cond=ENEMY_UP), RS(kw("strongest_ally", FOOTFALL), cond=ALLY_UP))},
    "beyond:champ_juno": {3: E(
        "When you summon an ally, Hack the weakest enemy.",
        A("ally_summoned", kw("weakest_enemy", "cant_block", "round"), kw("weakest_enemy", "beyond:hacked", "round"),
          ctr("hacks", 1), cond=ENEMY_UP))},
    "beyond:champ_kenzo": {3: E(
        "When an ally with Regeneration attacks, Prune it: deal 1 to it, then grant it +2|+2.",
        A("ally_attacks", dmg("event_unit", 1), buff("event_unit", 2, 2), cond=has_kw("regeneration")))},
    "beyond:champ_kessa": {3: E(
        "When an Ephemeral ally attacks, grant it +2|+0 this round. If it strikes the enemy Nexus, create a copy of it in hand.",
        A("ally_attacks", temp("event_unit", 2, 0), cond=has_kw("ephemeral")),
        A("ally_strikes_nexus", op("create_copy", target="event_unit"), cond=has_kw("ephemeral")))},
    "beyond:champ_kestrel": {1: E(
        "When you mount an ally, it charges: grant it +1|+1, and +2|+0 and Quick Attack this round.",
        A("ally_grafted", buff("event_unit", 1, 1), temp("event_unit", 2, 0), tkw("event_unit", "quick_attack")))},
    "beyond:champ_kuroha": {3: E(
        "When an ally with Lurk attacks, it springs the ambush: deal 1 to all enemies, then 1 more to the weakest for "
        "every 2 Power it has.",
        A("ally_attacks", dmg("all_enemies", 1), cond=has_kw("lurk")),
        A("ally_attacks", dmg("weakest_enemy", {"div": [stat("power", "event_unit"), 2]}),
          cond=[has_kw("lurk"), ENEMY_UP, cmp(stat("power", "event_unit"), ">=", 2)]))},
    "beyond:champ_mae": {3: E(
        "When an ally with Quickdraw attacks, it fires again: it gets +1|+0 and you deal 1 to the strongest enemy.",
        A("ally_attacks", dmg("strongest_enemy", 1), buff("event_unit", 1, 0), cond=[has_kw(QUICKDRAW), ENEMY_UP]))},
    "beyond:champ_mirthmaker": {
        1: E("Round Start: Give the weakest enemy -2|-0 this round. If that drops it to 0 Power, it becomes a Wind-up Toy.",
             RS(temp("weakest_enemy", -2, 0), cond=ENEMY_UP),
             RS(op("transform", target="weakest_enemy", card="beyond:windup_toy", max_power=0), ctr("toys", 1),
                cond=[ENEMY_UP, cmp(stat("power", "weakest_enemy"), "<=", 0)])),
        3: E("Round End: Grant your Toy allies Everywhere +1|+1, and +1|+1 more for each Wind-up Toy on the enemy's side.",
             RE(buff("all_allies", {"add": [1, SUB("toy", "enemies")]}, {"add": [1, SUB("toy", "enemies")]},
                     with_subtype="toy", everywhere=True)))},
    "beyond:champ_morwen": {3: E(
        "When an ally with Lifesteal strikes the enemy Nexus, the blood calls: grant it and your Ephemeral allies +1|+1.",
        A("ally_strikes_nexus", buff("event_unit", 1, 1), buff("all_allies", 1, 1, with_keyword="ephemeral"),
          cond=has_kw("lifesteal")))},
    "beyond:champ_nyx": {1: E(
        "Round Start: Grant your strongest ally +1|+1 and your allies with Sync +1|+0.",
        RS(buff("strongest_ally", 1, 1), buff("all_allies", 1, 0, with_keyword=SYNC), cond=ALLY_UP))},
    "beyond:champ_odessa": {1: E(
        "Round Start: Give the strongest enemy 2 Venom and a random enemy 1 more.",
        RS(stacks("strongest_enemy", VENOM, 2), stacks("random_enemy", VENOM, 1), ctr("envenomed", 3), cond=ENEMY_UP))},
    "beyond:champ_otto": {
        1: E("Round Start: Grant your weakest ally +0|+2 and Strongman.",
             RS(buff("weakest_ally", 0, 2), kw("weakest_ally", STRONGMAN), cond=ALLY_UP)),
        3: E("When an ally with Strongman blocks, it braces: +0|+2 for good, before its Power rises to match.",
             A("ally_blocks", buff("event_unit", 0, 2), cond=has_kw(STRONGMAN)))},
    "beyond:champ_ourin": {3: E(
        "Round Start: Your allies with Sandglass get +1|+1 and 1 more Sandglass.",
        RS(buff("all_allies", 1, 1, with_keyword=SANDGLASS), op("add_stacks", target="all_allies", keyword=SANDGLASS,
                                                                  amount=1, with_keyword=SANDGLASS)))},
    "beyond:champ_oxx": {3: E(
        "Round End: With 2 or more unspent mana, draw 1, or 2 with 5 or more.",
        RE(draw(1), cond=cmp(N("mana"), ">=", 2)), RE(draw(1), cond=cmp(N("mana"), ">=", 5)))},
    "beyond:champ_pike": {3: E(
        "When an enemy dies, add 1 more Spare Part and grant your Construct allies +1|+0.",
        A("enemy_dies", ctr("spare_parts", 1), buff("all_allies", 1, 0, with_subtype="construct")))},
    "beyond:champ_pip_and_cinder": {
        1: E("Round End: Grant your drakes +1|+0 and your weakest ally +1|+1.",
             RE(buff("all_allies", 1, 0, with_subtype="drake"), buff("weakest_ally", 1, 1))),
        3: E("When you summon an ally with Imprint, grant it and your strongest other drake +1|+1.",
             A("ally_summoned", buff("event_unit", 1, 1), buff("strongest_other_ally", 1, 1), cond=has_kw(IMPRINT)))},
    "beyond:champ_ragna": {1: E(
        "Round Start: Throw a stone at the weakest enemy for 2, +1 for each Giant ally you have.",
        RS(dmg("weakest_enemy", {"add": [2, SUB("giant")]}), cond=ENEMY_UP))},
    "beyond:champ_rangva": {1: E(
        "When you summon a drake, grant it +1|+1 for each other drake you have (at least +1|+1, up to +3|+3).",
        A("ally_summoned", buff("event_unit", {"max": [1, {"min": [{"sub": [SUB("drake"), 1]}, 3]}]},
                                {"max": [1, {"min": [{"sub": [SUB("drake"), 1]}, 3]}]}), cond=card_sub("drake")))},
    "beyond:champ_takumi": {1: E(
        "When you equip an ally, grant it +2|+2. When you create a Training Frame, it costs 1 less.",
        A("ally_equipped", buff("event_unit", 2, 2)),
        A("card_created", op("reduce_cost", cards="newest_hand_card", amount=1), cond=card_is("beyond:training_frame")))},
    "beyond:champ_tavi": {1: E(
        "Each Nexus strike lifts the clan: the striker gets +1|+1 and your units in hand +1|+0.",
        A("ally_strikes_nexus", buff("event_unit", 1, 1), op("buff_hand", cards="hand_units", power=1, health=0)))},
    "beyond:champ_vyrrith": {1: E(
        "Drakes you summon shed their skin: +2|+2 and Molt.",
        A("ally_summoned", buff("event_unit", 2, 2), kw("event_unit", "beyond:molt"), cond=card_sub("drake")))},
    "beyond:champ_saphiri": {1: E(
        "Each spell you cast warms your weakest ally: +1|+1 and Solar.",
        A("spell_cast", buff("weakest_ally", 1, 1), kw("weakest_ally", "beyond:solar"), cond=ALLY_UP))},
    "beyond:champ_sumi": {1: E(
        "Each spell you cast feeds the brush: your Inked allies get +1|+1.",
        A("spell_cast", buff("all_allies", 1, 1, with_keyword="beyond:inked")))},
    "beyond:champ_thale": {3: E(
        "When an ally with Clue attacks, the strongest enemy becomes Vulnerable this round and your attacker gets +1|+1.",
        A("ally_attacks", tkw("strongest_enemy", "vulnerable"), temp("event_unit", 1, 1), cond=[has_kw(CLUE), ENEMY_UP]))},
    "beyond:champ_uvvu": {1: E(
        "Round Start: Sap the strongest enemy: -2|-0 this round. Your allies with Engulf get +1|+1.",
        RS(temp("strongest_enemy", -2, 0), cond=ENEMY_UP), RS(buff("all_allies", 1, 1, with_keyword=ENGULF)))},
    "beyond:champ_wren": {1: E(
        "When an ally with Overwhelm attacks, it leads the herd: your attacking allies get +1|+0 this round and it gets +1|+1.",
        A("ally_attacks", temp("attacking_allies", 1, 0), temp("event_unit", 1, 1), cond=has_kw("overwhelm")))},
    "beyond:champ_ysra": {1: E(
        "When an ally with Breath attacks, grant it +2|+1 this round and scorch the strongest enemy for 1.",
        A("ally_attacks", temp("event_unit", 2, 1), dmg("strongest_enemy", 1), cond=[has_kw(BREATH)]))},
    # ---------------------------------------------------------------- Expansion 1
    "expansion1:champ_caldera": {3: E(
        "Round End: Grant your allies with Fireproof +1|+1, then deal 1 to every enemy without Fireproof.",
        RE(buff("all_allies", 1, 1, with_keyword=FIREPROOF), dmg("all_enemies", 1, without_keyword=FIREPROOF)))},
    "expansion1:champ_ebba": {1: E(
        "Every ally you summon joins the levy with +1|+1; one that costs 2 or less also gets Warcry.",
        A("ally_summoned", buff("event_unit", 1, 1)),
        A("ally_summoned", kw("event_unit", "warcry"), cond=cmp(stat("cost", "event_unit"), "<=", 2)))},
    "expansion1:champ_grenna": {3: E(
        "Round End: Grant your Treant allies Everywhere +2|+2. With 10 mana gems, grant all allies +1|+1 too.",
        RE(buff("all_allies", 2, 2, with_subtype="treant", everywhere=True)),
        RE(buff("all_allies", 1, 1), cond=cmp(N("gems"), ">=", 10)))},
    "expansion1:champ_hadda": {3: E(
        "Round End: Fire the kiln: grant your Construct allies Everywhere +1|+1, or +2|+2 with 3 or more Constructs.",
        RE(buff("all_allies", 1, 1, with_subtype="construct", everywhere=True)),
        RE(buff("all_allies", 1, 1, with_subtype="construct", everywhere=True), cond=cmp(SUB("construct"), ">=", 3)))},
    "expansion1:champ_ignatia": {1: E(
        "When you cast a Cinder Script, draw 1 (once a round).",
        A("spell_cast", draw(1), cond=card_is("expansion1:cinder_script"), once_round=True), keep=True)},
    "expansion1:champ_ilvane": {1: E(
        "When you cast a Storm Spark, it arcs: deal 1 to the weakest enemy too.",
        A("spell_cast", dmg("weakest_enemy", 1), cond=[card_is("expansion1:storm_spark"), ENEMY_UP]), keep=True)},
    "expansion1:champ_hrodna": {1: E(
        "When an ally kills an enemy, grant it +1|+1, or +2|+2 if it's a Gladiator.",
        A("ally_kills", buff("event_unit", 1, 1)),
        A("ally_kills", buff("event_unit", 1, 1, with_subtype="gladiator")))},
    "expansion1:champ_ulfra": {1: E(
        "Round Start: Grant your strongest ally +1|+1 and Mighty.",
        RS(buff("strongest_ally", 1, 1), kw("strongest_ally", MIGHTY), cond=ALLY_UP))},
    "expansion1:champ_ulla": {1: E(
        "Round Start: Grant your weakest ally +1|+1 and Slumber.",
        RS(buff("weakest_ally", 1, 1), kw("weakest_ally", SLUMBER), cond=ALLY_UP))},
    # ---------------------------------------------------------------- The Hellbreak
    "hellbreak:champ_bridget": {3: E(
        "When an ally with Sharpshot attacks, deal 2 to the strongest enemy and 1 to the weakest.",
        A("ally_attacks", dmg("strongest_enemy", 2), dmg("weakest_enemy", 1), cond=[has_kw(SHARPSHOT), ENEMY_UP]))},
    "hellbreak:champ_cressida": {1: E(
        "When you summon an ally, give it 1 Infused, or 2 if it's a Fiend.",
        A("ally_summoned", stacks("event_unit", INFUSED, 1), ctr("infusions", 1)),
        A("ally_summoned", stacks("event_unit", INFUSED, 1), cond=card_sub("fiend")))},
    "hellbreak:champ_rhea": {1: E(
        "When an ally throws its equipment, grant it +1|+1 and deal 1 to the weakest enemy.",
        A("ally_throws", buff("event_unit", 1, 1), dmg("weakest_enemy", 1)))},
}


# ------------------------------------------------------------------------------------------- step 3: other stars, items
# Stars past the openers and signature card item rules that read like another champion's (tools/uniqueness_check.py):
# each keeps what it did and gains a twist of its own.
FIXES = {
    "expansion1:champ_quenna": {4: E(
        "Vulnerable enemies take 1 more damage from everything. Each one that dies pays you 1 adventure gold.",
        A("game_start", op("keyword_rule", keyword="vulnerable", rule="damage", amount=1, on="enemies")),
        A("enemy_dies", op("gain_gold", amount=1), cond=has_kw("vulnerable")))},
    "expansion1:champ_mordecai": {4: E(
        "When you cast a spell, add 1 more Ink. A spell that costs 3 or more also grants your strongest ally +1|+0.",
        A("spell_cast", ctr("ink", 1), ctr("ink_written", 1)),
        A("spell_cast", buff("strongest_ally", 1, 0), cond=[cmp({"event_cost": True}, ">=", 3), ALLY_UP]))},
}

ATTACK = "on_attack"
# champion id -> (rule text, abilities): replaces the signature item's rule (the stats and keywords stay).
SIG_RULES = {
    "expansion1:champ_tharald": (
        "When I attack: Grant your Rimeborn allies +1|+1 this round and Frostbite the strongest enemy.",
        [A(ATTACK, temp("all_allies", 1, 1, with_subtype="rimeborn")),
         A(ATTACK, op("frostbite", target="strongest_enemy"), cond=ENEMY_UP)]),
    "expansion1:champ_hulda": (
        "When I kill a unit: Grant your Smith allies +1|+1 and Forge me 1.",
        [A("on_kill", buff("all_allies", 1, 1, with_subtype="smith"), op("forge", target="self", amount=1))]),
    "beyond:champ_daigo": (
        "When I attack: Grant all attacking allies +1|+1 this round and 1 Drumbeat each.",
        [A(ATTACK, temp("attacking_allies", 1, 1), stacks("attacking_allies", "beyond:drumbeat", 1))]),
    "beyond:champ_ozzie": (
        "When I attack: Grant your Drone allies +1|+0 and Quick Attack this round.",
        [A(ATTACK, temp("all_allies", 1, 0, with_subtype="drone"), tkw("all_allies", "quick_attack", with_subtype="drone"))]),
    "expansion1:champ_vessa": (
        "When I attack: Summon two Broodlings.",
        [A(ATTACK, op("summon", card="base:broodling", count=2))]),
    "expansion1:champ_morel": (
        "When I attack: Summon a Spore and heal me 2.",
        [A(ATTACK, op("summon", card="expansion1:spore"), heal("self", 2))]),
    "expansion1:champ_brannoc": (
        "When I attack: Grant me 2 Sunder and 1 Ember.",
        [A(ATTACK, stacks("self", "sunder", 2), stacks("self", "ember", 1))]),
}


def apply(designs):
    """designs: {champion id: Champ} from tools/star_rewrite.designs(); changes their 1-stars and 3-stars in place."""
    for cid, c in designs.items():
        for n, eng in ENGINES.get(cid, {}).items():
            old = c.stars[n]
            if eng.keep:
                c.stars[n] = S(old.name, old.text.rstrip() + " " + eng.text, *(list(old.abilities) + eng.abilities))
            elif n == 1:
                sentence, head = head_of(old)
                c.stars[1] = S(old.name, (sentence + " " + eng.text).strip(), *(head + eng.abilities))
            else:
                c.stars[n] = S(old.name, eng.text, *eng.abilities)
        for n, eng in FIXES.get(cid, {}).items():
            c.stars[n] = S(c.stars[n].name, eng.text, *eng.abilities)
        if cid in SIG_RULES:
            c.item_rule, abilities = SIG_RULES[cid]
            c.item_abilities = list(abilities)
        if 1 in c.stars:
            name_head(c.stars[1])
    unknown = sorted((set(ENGINES) | set(FIXES) | set(SIG_RULES)) - set(designs))
    assert not unknown, "star_openers: no star design for " + ", ".join(unknown)
