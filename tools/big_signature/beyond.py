"""Worlds Beyond big units: most become the own big unit of one champion of their set and feed that champion's plan."""
from big_signature.common import (S, Sig, ab, op, cmp, cond, perm, temp, grant, dmg, heal, drain, draw, summon,
                                  create, count_sub, ctr, has, count, counter, alone, subtype)

B = "beyond:"


def c(key, champ, text, abilities, **kw):
    return Sig(B + key, (B + "champ_" + champ) if champ else None, text, abilities, **kw)


def kw(name):
    return B + name


def has_kw(name):
    return cond("event_unit_has_keyword", keyword=kw(name))


def stacks(t, name, n, **extra):
    return op("add_stacks", target=t, keyword=kw(name), amount=n, **extra)


def tonic():
    return op("choose_random", options=[[create(B + t)] for t in
                                        ("bitter_tonic", "sweet_tonic", "fizzy_tonic", "smoky_tonic")])


def fortune():
    return op("choose_random", options=[[op("shuffle_into_deck", side="enemy", card=B + f, within=3)] for f in
                                        ("fortune_falling_tent", "fortune_empty_chair", "fortune_cracked_mirror")])


def mutate(t):
    return op("choose_random", options=[[grant(t, k)] for k in
                                        ("tough", "quick_attack", "overwhelm", "lifesteal", "regeneration", "spellshield")])


def install():
    return op("choose_random", options=[[op("give_item", cards="costliest_hand_unit", item=B + "item_" + i)] for i in
                                        ("chrome_arm", "dermal_plating", "reflex_wiring", "optic_suite")])


def hack(t):
    return [grant(t, "cant_block", "round"), grant(t, kw("hacked"), "round"), ctr("hacks", 1)]


ENEMIES = cmp(count("enemies"), ">=", 1)

DESIGNS = [
    # ------------------------------------------------------------------------------------------ Hikari Academy
    c("delinquent_boss", "ayame", "When summoned: Give the strongest and weakest enemy Detention. Attack: The strongest too.",
      [ab(S, [grant("strongest_enemy", kw("detention")), grant("weakest_enemy", kw("detention")), ctr("detentions", 2)]),
       ab("on_attack", [grant("strongest_enemy", kw("detention")), ctr("detentions", 1)])]),
    c("transfer_student_legend", "haru", "When you summon another ally, it and I get +1|+1 and a Bond forms.",
      [ab("ally_summoned", [perm("event_unit", 1, 1), perm("self", 1, 1), ctr("bonds", 1)], [cond("event_is_other")])],
      kw=[kw("bonded")]),
    c("library_witch", "hoshi", "When summoned: Grant your allies Seal. Round Start: Your newest card costs 2 less.",
      [ab(S, [grant("all_allies", kw("seal"))]),
       ab("round_start", [op("reduce_cost", cards="newest_hand_card", amount=2)])]),
    c("sports_festival_anchor", "koharu", "When you play a card, grant your allies +1|+0 this round.",
      [ab("card_played", [temp("all_allies", 1, 0)])], kw=["quick_attack", kw("momentum")]),
    c("headmistress_of_hikari", "kyo", "When you summon a Psi ally, deal 2 to the strongest enemy. It gets -2|-0 this round.",
      [ab("ally_summoned", [dmg("strongest_enemy", 2), temp("strongest_enemy", -2, 0)], [has_kw("psi")])],
      kw=[kw("psi")]),
    c("festival_lion_dancer", "reiko", "When summoned: Summon 2 Council Treasurers. Your Council allies get +1|+1.",
      [ab(S, [summon(B + "council_treasurer", 2), perm("all_allies", 1, 1, with_keyword=kw("council"))])],
      kw=[kw("council")]),
    c("prototype_super_mecha", "rin", "Round Start: Grant your allies Promote and +1|+0 this round.",
      [ab("round_start", [grant("all_allies", kw("promote")), temp("all_allies", 1, 0)])], kw=["overwhelm"]),
    c("science_club_titan", "takumi", "When summoned: Create an Assault Frame that costs 2 less. Equip an ally: Draw 1.",
      [ab(S, [create(B + "assault_frame"), op("reduce_cost", cards="newest_hand_card", amount=2)]),
       ab("ally_equipped", [draw(1)])], kw=[kw("pilot")]),
    c("graduation_colossus", "tokiko", "When summoned: Grant other allies Rewind. When one dies, deal 2 to the strongest enemy.",
      [ab(S, [grant("other_allies", kw("rewind"))]),
       ab("ally_dies", [dmg("strongest_enemy", 2)], [has_kw("rewind")])]),
    c("school_festival_colossus", "kaiden", "When summoned: Add 2 Light. Round Start: Add 1 Light. Your champions get +2|+2 this round.",
      [ab(S, [ctr("light", 2)]), ab("round_start", [ctr("light", 1), temp("ally_champions", 2, 2)])]),
    # ------------------------------------------------------------------------------------------ Neon Verge
    c("blacksite_juggernaut", "brakka", "When summoned: Grant your other allies Overclock. When I survive damage, I get +2|+1.",
      [ab(S, [grant("other_allies", kw("overclock"))]), ab("on_survive_damage", [perm("self", 2, 1)])],
      kw=["overwhelm", kw("overclock")]),
    c("orbital_strike_relay", "halden", "When summoned: Summon a Courier Bot Mk I and a Guard Unit Mk II. Patch allies get +1|+1.",
      [ab(S, [summon(B + "courier_bot_1"), summon(B + "guard_unit_2"),
              perm("all_allies", 1, 1, with_keyword=kw("patch"))])]),
    c("ghost_in_the_grid", "juno", "When summoned: Hack the strongest and weakest enemy. Round Start: Hack the strongest.",
      [ab(S, hack("strongest_enemy") + hack("weakest_enemy"), [ENEMIES]),
       ab("round_start", hack("strongest_enemy"), [ENEMIES])], kw=["elusive", kw("backdoor")]),
    c("street_samurai_boss", "kaz", "When summoned: Grant your other allies Getaway. An ally strikes the enemy Nexus: Draw 1.",
      [ab(S, [grant("other_allies", kw("getaway"))]), ab("ally_strikes_nexus", [draw(1)], per_round=1)],
      kw=["quick_attack", kw("getaway")]),
    c("synth_diva", "lumen", "When summoned: Summon 2 Backup Dancers, then your Hype allies gain 2 Hype.",
      [ab(S, [summon(B + "backup_dancer", 2), stacks("all_allies", "hype", 2, with_keyword=kw("hype"))])],
      kw=[kw("hype")]),
    c("synth_choir", "nyx", "When summoned: Grant your other allies Sync and your strongest ally +2|+2.",
      [ab(S, [grant("other_allies", kw("sync")), perm("strongest_ally", 2, 2)])], kw=[kw("sync")]),
    c("netrunner_overlord", "sev", "When summoned: Give every enemy Virus and add 2 Infections.",
      [ab(S, [grant("all_enemies", kw("virus")), ctr("infections", 2)], [ENEMIES])], kw=[kw("payload")]),
    c("megacorp_titan", "warden", "When your opponent plays a unit, deal 2 to it and 1 to their Nexus.",
      [ab("enemy_plays", [dmg("event_unit", 2), dmg("enemy_nexus", 1), ctr("shots", 1)],
          [cond("event_card_type", card_type="unit")])], kw=["spellshield"]),
    c("drone_carrier", "ozzie", "When summoned: Summon a Buzzer and a Repair Drone. Round Start: Summon a Scout Drone.",
      [ab(S, [summon(B + "buzzer_drone"), summon(B + "repair_drone")]),
       ab("round_start", [summon(B + "scout_drone")])], kw=[kw("uplink")]),
    c("chrome_enforcer", "ines", "When summoned: Install 2 more times. When I kill a unit, Install.",
      [ab(S, [install(), install(), ctr("installs", 2)]), ab("on_kill", [install(), ctr("installs", 1)])],
      kw=["quick_attack", kw("install")]),
    # ------------------------------------------------------------------------------------------ The Ashfall Frontier
    c("ghost_town_marshal", "ada", "When summoned: Bounty every enemy. When a Bounty enemy dies, I get +1|+1.",
      [ab(S, [grant("all_enemies", kw("bounty")), grant("all_enemies", "vulnerable")]),
       ab("enemy_dies", [perm("self", 1, 1)], [has_kw("bounty")])], kw=["challenger"]),
    c("circuit_judge", "ezra", "When summoned: I also capture the strongest enemy until I leave play.",
      [ab(S, [op("capture", target="strongest_enemy", holder="self")], [ENEMIES])], kw=[kw("lockup")]),
    c("crank_gun_wagon", "grady", "When summoned: Create 2 Light the Fuse. Your Fuse allies get +2|+0.",
      [ab(S, [create(B + "light_the_fuse", 2), perm("all_allies", 2, 0, with_keyword=kw("fuse"))])]),
    c("prospector_giant", "jed", "When summoned: Create 2 Gold Nuggets. When you play a Gold Nugget, allies get +1|+1.",
      [ab(S, [create(B + "gold_nugget", 2)]),
       ab("card_played", [perm("all_allies", 1, 1)], [cond("event_card_is", card=B + "gold_nugget")])],
      kw=[kw("prospect")]),
    c("sharpshooter_on_the_ridge", "mae", "When you summon a Quickdraw ally, deal 2 to the weakest enemy.",
      [ab("ally_summoned", [dmg("weakest_enemy", 2)], [has_kw("quickdraw")])], kw=[kw("quickdraw")]),
    c("saloon_brawler", "silas", "When summoned: Grant your allies 3 Rounds. Round Start: I gain 2 Rounds.",
      [ab(S, [stacks("all_allies", "rounds", 3)]), ab("round_start", [stacks("self", "rounds", 2)])]),
    c("cattle_baron", "odessa", "When summoned: Give every enemy 2 Venom. Round Start: Give the strongest enemy 1 Venom.",
      [ab(S, [stacks("all_enemies", "venom", 2)]), ab("round_start", [stacks("strongest_enemy", "venom", 1)])]),
    c("train_robber_gang", "wren", "When summoned: Summon 2 Wild Mustangs. Nexus Strike: Summon another.",
      [ab(S, [summon(B + "wild_mustang", 2)]), ab("on_nexus_strike", [summon(B + "wild_mustang")])],
      kw=[kw("stampede")]),
    c("territorial_governor", "hettie", "When summoned: Brew 3 times. When you play a Tonic, deal 1 to the strongest enemy.",
      [ab(S, [tonic(), tonic(), tonic()]),
       ab("card_played", [dmg("strongest_enemy", 1)], [subtype("tonic")])]),
    # ------------------------------------------------------------------------------------------ The Drake Clans
    c("emberhide_drake", "ysra", "When summoned: Grant other drakes Breath. Attack: Deal 2 to the weakest enemy.",
      [ab(S, [grant("other_allies", kw("breath"), with_subtype="drake")]),
       ab("on_attack", [dmg("weakest_enemy", 2)])], kw=[kw("breath")]),
    c("clan_hoardkeeper", "durga", "When summoned: Create 2 Drakescale Mails. When you equip an ally, draw 1.",
      [ab(S, [create(B + "drakescale_mail", 2)]), ab("ally_equipped", [draw(1)])], kw=[kw("scaled")]),
    c("skyclan_warlord", "thorvaxis", "When summoned: Your units in hand cost 1 less. Attack: Other drakes get +2|+1 this round.",
      [ab(S, [op("reduce_cost", cards="hand_units", amount=1)]),
       ab("on_attack", [temp("other_allies", 2, 1, with_subtype="drake")])], kw=[kw("wyrmcall")]),
    c("whelp_nursery_keeper", "vashka", "When summoned: Summon 2 Drake Eggs, then advance your landmarks 1.",
      [ab(S, [summon(B + "drake_egg"), summon(B + "drake_egg"),
              op("advance_countdown", target="all_ally_landmarks", amount=1)])], kw=[kw("eggbound")]),
    c("storm_drake_rider", "tavi", "When a Wingborne ally strikes the enemy Nexus, deal 2 to the strongest enemy.",
      [ab("ally_strikes_nexus", [dmg("strongest_enemy", 2)], [has_kw("wingborne")])],
      kw=["elusive", kw("wingborne")]),
    c("clanfather_of_flame", "kestrel", "When summoned: Summon 2 Fledgling Riders. When an ally takes a rider, it gets +1|+1.",
      [ab(S, [summon(B + "fledgling_rider", 2)]), ab("ally_grafted", [perm("event_unit", 1, 1)])]),
    # ------------------------------------------------------------------------------------------ The Gaslit Veil
    c("banshee_matriarch", "aisling", "When summoned: Grant your other allies Wail. A Wail ally dies: Allies get +1|+0.",
      [ab(S, [grant("other_allies", kw("wail"))]), ab("ally_dies", [perm("all_allies", 1, 0)], [has_kw("wail")])],
      kw=["elusive", kw("wail")]),
    c("werewolf_alpha", "edmund", "When summoned: Grant your allies Feral. Round Start: Deal 1 to your other allies.",
      [ab(S, [grant("all_allies", kw("feral"))]), ab("round_start", [dmg("other_allies", 1)])],
      kw=["regeneration", kw("feral")]),
    c("mourning_statue", "grimwald", "When summoned: Grant allies Vigil. When an ally blocks, deal 2 to the strongest enemy.",
      [ab(S, [grant("all_allies", kw("vigil"))]), ab("ally_blocks", [dmg("strongest_enemy", 2)])], kw=["tough"]),
    c("mad_inventor_creation", "pike", "When summoned: Add 4 Spare Parts and summon a Patchwork Horror.",
      [ab(S, [ctr("spare_parts", 4), summon(B + "patchwork_horror")])], kw=[kw("salvage")]),
    c("crypt_colossus", "linnet", "When summoned: Give the enemy 2 Cursed Dolls. Round Start: Give them another.",
      [ab(S, [summon(B + "cursed_doll", 2, side="enemy")]),
       ab("round_start", [summon(B + "cursed_doll", side="enemy")])], kw=[kw("gift")]),
    c("asylum_keeper", "lucan", "When summoned: Silence the strongest enemy. Your Sanctify allies get +2|+2.",
      [ab(S, [op("silence", target="strongest_enemy"), perm("all_allies", 2, 2, with_keyword=kw("sanctify"))])],
      kw=[kw("sanctify")]),
    c("vampire_count", "morwen", "When summoned: Kill the weakest enemy follower. Ephemeral allies get +2|+1.",
      [ab(S, [op("kill", target="weakest_enemy_follower"), perm("all_allies", 2, 1, with_keyword="ephemeral")])],
      kw=["lifesteal", kw("embrace")]),
    c("ghost_ship_captain", "nell", "When summoned: Summon 2 Carrion Crows. When an enemy dies, deal 1 to their Nexus.",
      [ab(S, [summon(B + "carrion_crow", 2)]), ab("enemy_dies", [dmg("enemy_nexus", 1)])],
      kw=["elusive", kw("carrion")]),
    c("gaslight_inquisitor", "ottilie", "When summoned: Hold a Seance for 2 allies. Round Start: Hold a Seance.",
      [ab(S, [op("revive", count=2, ephemeral=True, keep=True)]),
       ab("round_start", [op("revive", count=1, ephemeral=True, keep=True)])], kw=["challenger", kw("seance")]),
    c("monster_hunter_order", "thale", "When summoned: Deal 2 to the strongest enemy. Grant your allies Clue.",
      [ab(S, [dmg("strongest_enemy", 2), grant("all_allies", kw("clue"))])]),
    # ------------------------------------------------------------------------------------------ The Gilded Necropolis
    c("jackal_guard_captain", "abaket", "When summoned: Summon 2 Temple Kittens. Your Pounce allies get +1|+1.",
      [ab(S, [summon(B + "temple_kitten", 2), perm("all_allies", 1, 1, with_keyword=kw("pounce"))])],
      kw=["quick_attack", kw("pounce")]),
    c("sandstorm_djinn", "ashenti", "Round Start: Shroud the strongest enemy: it gets -2|-0 for good.",
      [ab("round_start", [perm("strongest_enemy", -2, 0), ctr("shrouded", 1)], [ENEMIES])],
      kw=["elusive", kw("shroud")]),
    c("obelisk_warden", "hekau", "Round Start: Foresee 2. When you Foresee, I get +1|+1.",
      [ab("round_start", [op("foresee", amount=2)]), ab("foreseen", [perm("self", 1, 1)])], kw=[kw("riddle")]),
    c("mummy_lord", "mereku", "When summoned: Create 2 Canopic Jars. When an ally dies, create a Canopic Jar.",
      [ab(S, [create(B + "canopic_jar", 2)]), ab("ally_dies", [create(B + "canopic_jar")])], kw=[kw("canopic")]),
    c("eternal_pharaoh", "nebkhet", "When summoned: Summon a Guardian Statue and 2 Little Obelisks.",
      [ab(S, [summon(B + "guardian_statue"), summon(B + "little_obelisk", 2)])], kw=[kw("monument")]),
    c("tomb_king_reborn", "nefrekka", "When summoned: Grant your other allies Deathless.",
      [ab(S, [grant("other_allies", "deathless")])], kw=["deathless", kw("embalm")]),
    c("high_priest_of_sun", "ourin", "When summoned: Grant allies 2 Sandglass. Round Start: Sandglass allies gain 1.",
      [ab(S, [stacks("all_allies", "sandglass", 2)]),
       ab("round_start", [stacks("all_allies", "sandglass", 1, with_keyword=kw("sandglass"))])]),
    c("sun_barge_guardian", "saphiri", "When you cast a spell, deal 1 to the strongest enemy and heal your Nexus 1.",
      [ab("spell_cast", [dmg("strongest_enemy", 1), heal("own_nexus", 1)])], kw=["barrier", kw("solar")]),
    c("scarab_swarm_colossus", "takharu", "When summoned: Summon 3 Sacred Scarabs. When a Scarab dies, I get +1|+1.",
      [ab(S, [summon(B + "sacred_scarab", 3)]),
       ab("ally_dies", [perm("self", 1, 1)], [cond("event_card_is", card=B + "sacred_scarab")])]),
    c("embalmers_guild", "teremun", "When summoned: Shatter an enemy mana gem. Cards in the enemy's hand cost 1 more.",
      [ab(S, [op("shatter_gem", amount=1), op("tax", cards="hand", amount=1)])], kw=[kw("tithe")]),
    # ------------------------------------------------------------------------------------------ The Hollow Carnival
    c("hall_of_puppets", "calliope", "When summoned: Put every enemy to Sleep.",
      [ab(S, [grant("all_enemies", kw("asleep")), op("stun", target="all_enemies"),
              ctr("lulled", count("enemies"))], [ENEMIES])], kw=[kw("lullaby")]),
    c("big_wheel_titan", "corvo", "Round Start: Release 2 Balloons. When a Balloon pops, allies get +1|+0 this round.",
      [ab("round_start", [op("balloon", count=2)]), ab("balloon_pops", [temp("all_allies", 1, 0)])],
      kw=[kw("spotlight")]),
    c("cannonball_daredevil", "gutterlamp", "When you cast a spell, I gain 2 Swallow.",
      [ab("spell_cast", [stacks("self", "swallow", 2)])], kw=["quick_attack", kw("swallow")]),
    c("jack_in_the_box_giant", "mirthmaker", "Round Start: Turn the weakest enemy with 4 or less Power into a Wind-up Toy.",
      [ab("round_start", [op("transform", target="weakest_enemy", card=B + "windup_toy", max_power=4),
                          ctr("toys", 1)], [ENEMIES, cmp({"stat": "power", "of": "weakest_enemy"}, "<=", 4)])],
      kw=[kw("clockwork")]),
    c("hall_of_mirrors_keeper", "moxie", "When summoned and Round Start: Make a Balloon of your strongest other ally.",
      [ab(S, [op("balloon", target="strongest_other_ally")]),
       ab("round_start", [op("balloon", target="strongest_other_ally")])], kw=[kw("pop")]),
    c("strongman_of_the_midway", "otto", "When summoned: Grant your allies Strongman and +0|+2.",
      [ab(S, [grant("all_allies", kw("strongman")), perm("all_allies", 0, 2)])]),
    c("tightrope_titan", "tilda", "When summoned: Grant your other allies Leap.",
      [ab(S, [grant("other_allies", kw("leap"))])], kw=["elusive", kw("leap")]),
    c("knife_thrower_duo", "vesper", "When summoned: Create 3 Thrown Knives.",
      [ab(S, [create(B + "thrown_knife", 3)])], kw=[kw("knives")]),
    c("ghost_trapeze_troupe", "zell", "When summoned and Nexus Strike: Plant a random Fortune in the enemy deck's top 3.",
      [ab(S, [fortune()]), ab("on_nexus_strike", [fortune()])], kw=["elusive"]),
    c("elephant_of_the_grand_parade", "barnaby", "When summoned: Advance your landmarks 2. Your Beasts get +2|+2.",
      [ab(S, [op("advance_countdown", target="all_ally_landmarks", amount=2),
              perm("all_allies", 2, 2, with_subtype="beast")])], kw=["overwhelm", kw("tamer")]),
    # ------------------------------------------------------------------------------------------ The Moonward Isles
    c("moon_rabbit_sage", "chiyo", "When summoned: Summon 3 Petal Spirits. A Blossom ally dies: Deal 1 to the strongest enemy.",
      [ab(S, [summon(B + "petal_spirit", 3)]),
       ab("ally_dies", [dmg("strongest_enemy", 1)], [has_kw("blossom")])], kw=[kw("blossom")]),
    c("thunder_drum_giant", "daigo", "When summoned: Your allies gain 2 Drumbeat. Round Start: They gain 1 more.",
      [ab(S, [stacks("all_allies", "drumbeat", 2)]), ab("round_start", [stacks("all_allies", "drumbeat", 1)])]),
    c("temple_bell_monk", "hanae", "Round End: If you didn't attack this round, draw 1 and grant your allies Serenity.",
      [ab("round_end", [draw(1), grant("all_allies", kw("serenity"))], [cond("not", condition=has("attacks_round", 1))])],
      kw=[kw("serenity")]),
    c("sword_saint", "hayato", "When summoned: Grant your allies Iai.",
      [ab(S, [grant("all_allies", kw("iai"))])], kw=["quick_attack", "challenger", kw("iai")]),
    c("umibozu", "hisoka", "When summoned: Gust 2 enemies. Round Start: Gust the weakest enemy.",
      [ab(S, [op("recall", target="weakest_enemy"), op("recall", target="weakest_enemy"), ctr("gusted", 2)],
          [ENEMIES]),
       ab("round_start", [op("recall", target="weakest_enemy"), ctr("gusted", 1)], [ENEMIES])], kw=[kw("gust")]),
    c("ronin_blademaster", "kenzo", "When summoned: Prune all your other allies.",
      [ab(S, [dmg("other_allies", 1), perm("other_allies", 1, 2), ctr("pruned", count("allies"))])],
      kw=["quick_attack"]),
    c("great_tengu", "kuroha", "When you summon an Ambush ally, deal 2 more to the weakest enemy.",
      [ab("ally_summoned", [dmg("weakest_enemy", 2)], [has_kw("ambush")])], kw=["elusive", kw("ambush")]),
    c("ink_dragon", "sumi", "When you cast a spell, summon an Ink Sketch.",
      [ab("spell_cast", [summon(B + "ink_sketch")])], kw=["elusive", kw("inked")]),
    c("shogunate_general", "tomoe", "When summoned: Grant your allies Duel. When an ally wins a duel, it gets +2|+1.",
      [ab(S, [grant("all_allies", kw("duel"))]), ab("ally_wins_duel", [perm("event_unit", 2, 1)])],
      kw=["challenger"]),
    c("dragon_of_the_bay", "tsubaki", "Round Start: Give every enemy 1 Foxfire.",
      [ab("round_start", [stacks("all_enemies", "foxfire", 1)], [ENEMIES])]),
    # ------------------------------------------------------------------------------------------ The Starfall
    c("symbiote_colossus", "aunee", "Round Start: Your strongest other ally gets +2|+0. Ascended allies get +1|+1.",
      [ab("round_start", [perm("strongest_other_ally", 2, 0), perm("all_allies", 1, 1, with_keyword=kw("ascended"))])],
      kw=["regeneration"]),
    c("psionic_overmind", "ixa", "When summoned: Summon a Signal Spire. Round Start: Advance your landmarks 1.",
      [ab(S, [summon(B + "signal_spire")]),
       ab("round_start", [op("advance_countdown", target="all_ally_landmarks", amount=1)])], kw=[kw("signal")]),
    c("mothership_keeper", "kessa", "When summoned: Summon 2 Vat Tender Clones. Summon an Ephemeral ally: It gets +2|+1.",
      [ab(S, [summon(B + "vat_tender_clone", 2)]),
       ab("ally_summoned", [perm("event_unit", 2, 1)], [cond("event_unit_has_keyword", keyword="ephemeral")])],
      kw=[kw("clone")]),
    c("starfall_harvester", "nnel", "When I kill a unit, your allies mutate: each gains a random keyword.",
      [ab("on_kill", [mutate("all_allies"), ctr("mutations", 1)])], kw=[kw("mutagen")]),
    c("abductor_saucer", "quorra", "Nexus Strike: I capture the weakest enemy.",
      [ab("on_nexus_strike", [op("capture", target="weakest_enemy", holder="self")], [ENEMIES])],
      kw=["elusive", kw("abduct")]),
    c("star_eater", "seskra", "When summoned: Infest every enemy. When an Infested enemy dies, I get +2|+2.",
      [ab(S, [grant("all_enemies", kw("infest"))]), ab("enemy_dies", [perm("self", 2, 2)], [has_kw("infest")])]),
    c("graviton_lancer", "ulshen", "When summoned: Copy the strongest and weakest enemy into hand. Each costs 2 less.",
      [ab(S, [op("create_copy", target="strongest_enemy"), op("reduce_cost", cards="newest_hand_card", amount=2),
              op("create_copy", target="weakest_enemy"), op("reduce_cost", cards="newest_hand_card", amount=2),
              ctr("studied", 2)], [ENEMIES])], kw=[kw("study")]),
    c("mothership_warden", "velorrun", "Round Start: Crush every enemy (-1|-0 for good). Any at 0 Power collapse.",
      [ab("round_start", [perm("all_enemies", -1, 0), ctr("crushed", count("enemies")),
                          op("kill", target="all_enemies", max_power=0)], [ENEMIES])], kw=["tough", kw("crush")]),
    c("drone_carrier_mothership", "vrell", "When summoned: Summon a Spine, a Carapace and a Leech Drone.",
      [ab(S, [summon(B + "spine_drone"), summon(B + "carapace_drone"), summon(B + "leech_drone")])],
      kw=[kw("hive")]),
    # ------------------------------------------------------------------------------------------ The Worldspine
    c("avalanche_ram", "uvvu", "Attack: I capture the weakest enemy follower.",
      [ab("on_attack", [op("capture", target="weakest_enemy_follower", holder="self")], [ENEMIES])],
      kw=["challenger", kw("engulf")]),
    c("titan_herdmother", "vellka", "When summoned: Summon a Stone Colossus.",
      [ab(S, [summon(B + "stone_colossus")])], kw=[kw("assemble")]),
]
