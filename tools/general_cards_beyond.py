"""General cards for Worlds Beyond (gameplay overhaul Phase 2): 105 new reward cards, 17-18 for each of the six
themed sets, built on each set's own keywords and subtypes. Original designs.

    python tools/general_cards_beyond.py     writes content/packs/beyond/cards/general_overhaul1.json

Each card prints its set as "region" (card rewards favour the champion's set) and "reward_pool": true (it joins
every adventure's card pool while Worlds Beyond is on). Picture subjects go into the set's
tools/art/themed_looks/<set>.json. The JSON is the source of truth after tuning; delete the fragment and re-run to
rebuild.
"""
import sys

from overhaul_cards import (Batch, ab, cmp, cond, create, dmg, draw, grant, heal, op, perm, stacks, summon, temp,
                            when, wording_problems)

B = Batch("beyond", "general_overhaul1")
OTHER = cond("event_is_other")


TONIC = op("choose_random", options=[[create("beyond:%s_tonic" % t)] for t in ("bitter", "sweet", "fizzy", "smoky")])


def sub(s):
    return cond("event_card_subtype", subtype=s)


# ================================================================================================ The Starfall
B.at("The Starfall", motif="eye")
B.unit("drift_probe", "Drift Probe", 1, 2, 2, [],
       "When summoned: Give the strongest enemy -1|-0 this round.",
       [ab("on_summon", [temp("strongest_enemy", -1, 0)])], "common", ["drone"],
       "a small floating probe drone with one glowing lens scanning the ground with a thin green beam")
B.unit("grey_envoy", "Grey Envoy", 2, 2, 3, ["beyond:study"], "", [], "rare", ["alien"],
       "a tall thin grey alien in a silver robe holding up a glowing crystal to study a nervous soldier")
B.unit("xenoform_hatchling", "Xenoform Hatchling", 2, 3, 2, ["beyond:mutagen"], "", [], "common", ["alien"],
       "a slick alien hatchling bursting out of a glowing egg, its body already shifting shape")
B.unit("tractor_skiff", "Tractor Skiff", 4, 3, 4, ["beyond:abduct"], "", [], "rare", ["drone"],
       "a small saucer skiff lifting a struggling warrior up into the air in a cone of pale light")
B.unit("swarm_relay", "Swarm Relay", 2, 2, 2, [],
       "When summoned: Grant your Drones +1|+1.",
       [ab("on_summon", [perm("all_allies", 1, 1, with_subtype="drone")])], "common", ["drone"],
       "a spindly relay drone with an antenna crown pulsing signals to a cloud of smaller drones")
B.unit("hull_breacher", "Hull Breacher", 4, 4, 4, ["overwhelm"],
       "When summoned: Deal 2 to the strongest enemy.",
       [ab("on_summon", [dmg("strongest_enemy", 2)])], "rare", ["alien"],
       "a hulking armoured alien smashing through the metal hull of a crashed ship with a plasma ram")
B.unit("void_gardener", "Void Gardener", 3, 3, 3, [],
       "Round End: Grant your weakest ally +1|+1.",
       [ab("round_end", [perm("weakest_ally", 1, 1)])], "common", ["alien"],
       "a gentle many-armed alien tending glowing star-flowers in a crater garden")
B.unit("signal_mast_drone", "Signal Mast Drone", 3, 3, 4, [],
       "When you summon another Drone, deal 1 to the enemy Nexus.",
       [ab("ally_summoned", [dmg("enemy_nexus", 1)], [OTHER, sub("drone")])], "rare", ["drone"],
       "a tall drone unfolding into a signal mast, beaming a green pulse up into a starry sky")
B.unit("mothership_warden", "Mothership Warden", 6, 5, 6, ["tough"],
       "When summoned: Summon two Drift Probes.",
       [ab("on_summon", [summon("beyond:drift_probe", 2)])], "epic", ["alien"],
       "a towering armoured alien warden stepping down a ramp from a vast mothership, probe drones circling it")
B.unit("star_eater_maw", "Star-Eater Maw", 5, 5, 5, [],
       "When I kill a unit, grant me +2|+2.",
       [ab("on_kill", [perm("self", 2, 2)])], "rare", ["alien"],
       "a huge alien beast with a gaping glowing maw full of starlight swallowing a fallen knight")
B.unit("gene_splicer", "Gene Splicer", 2, 2, 3, [],
       "When summoned: Grant your strongest other ally +2|+0 and Overwhelm.",
       [ab("on_summon", [perm("strongest_other_ally", 2, 0), grant("strongest_other_ally", "overwhelm")])],
       "common", ["alien"],
       "an alien scientist with a glowing syringe injecting green light into a larger creature's arm")
B.unit("orbital_spotter", "Orbital Spotter", 1, 1, 2, ["scout"],
       "When I attack: Grant attacking allies +1|+0 this round.",
       [ab("on_attack", [temp("attacking_allies", 1, 0)])], "common", ["drone"],
       "a tiny spotter drone painting targets on the ground with red laser dots from high orbit")
B.spell("abduction_beam", "Abduction Beam", 2, "fast", "Recall an enemy unit. Draw 1.",
        [op("recall", target="chosen"), draw(1)], "common",
        "a cone of pale light pulling a warrior up off a battlefield toward a hovering saucer", target="enemy_unit")
B.spell("ion_strike", "Ion Strike", 2, "fast", "Deal 2 to an enemy or the enemy Nexus. Draw 1.",
        [dmg("chosen", 2), draw(1)], "common",
        "a crackling blue ion bolt fired from a sky-ship striking the ground", target="enemy_unit", kw=["siege"])
B.spell("hive_mind_pulse", "Hive-Mind Pulse", 3, "burst", "Grant your Drones +1|+1. Draw 1.",
        [perm("all_allies", 1, 1, with_subtype="drone"), draw(1)], "rare",
        "a ring of green psychic light spreading out from a cluster of linked drones")
B.spell("carapace_graft", "Carapace Graft", 3, "fast", "Grant an ally +2|+2 and Tough.",
        [perm("chosen", 2, 2), grant("chosen", "tough")], "common",
        "chitin plates growing over a warrior's armour, glowing seams of alien light between them", target="ally_unit")
B.landmark("crash_site", "The Crash Site", 4, "Round Start: Summon a Drift Probe.",
           [ab("round_start", [summon("beyond:drift_probe")])], "rare",
           "a smoking crater around a crashed alien ship, small probe drones rising out of the wreck")
B.landmark("landing_spire", "The Landing Spire", 4, "Countdown 4: Summon a Mothership Warden.",
           [ab("on_countdown", [summon("beyond:mothership_warden")])], "epic",
           "a black alien spire on a hilltop beaming a column of light up to a descending mothership", countdown=4)

# ================================================================================================ The Moonward Isles
B.at("The Moonward Isles", motif="moon")
B.unit("tidegate_ronin", "Tidegate Ronin", 2, 3, 3, ["beyond:iai"], "", [], "common", ["samurai"],
       "a lone ronin in a straw hat standing at a sea gate at dusk, hand on his sword hilt")
B.unit("petal_dancer", "Petal Dancer", 1, 2, 1, ["beyond:blossom"],
       "When summoned: Summon a Petal Spirit.",
       [ab("on_summon", [summon("beyond:petal_spirit")])], "common", ["yokai"],
       "a dancer spinning with fans in a storm of cherry blossom petals that take a ghostly shape")
B.unit("bamboo_ambusher", "Bamboo Ambusher", 3, 3, 3, ["beyond:ambush"], "", [], "common", ["samurai"],
       "a masked warrior leaping out of a dense bamboo grove with a drawn blade")
B.unit("seal_keeper", "Seal Keeper", 4, 4, 4, ["beyond:seal"], "", [], "rare", ["samurai"],
       "a stern shrine guardian holding a paper talisman that pulls a defeated spirit into it")
B.unit("ink_brush_monk", "Ink Brush Monk", 2, 2, 3, ["beyond:inked"],
       "When summoned: Create an Ink Sketch in hand.",
       [ab("on_summon", [create("beyond:ink_sketch")])], "common", ["yokai"],
       "a monk painting a living ink creature that crawls off the scroll")
B.unit("war_drummer", "Isle War Drummer", 3, 3, 3, ["beyond:drumbeat"],
       "When summoned: Give your allies 1 Drumbeat.",
       [ab("on_summon", [stacks("all_allies", "beyond:drumbeat", 1)])], "rare", ["samurai"],
       "a drummer beating a huge taiko drum on a cliff as warriors march below", stacks_={"beyond:drumbeat": 2})
B.unit("wind_kami", "Wind Kami", 4, 4, 4, ["beyond:gust"], "", [], "rare", ["yokai"],
       "a laughing wind spirit with a bag of storms blowing enemies off a mountain path")
B.unit("foxfire_trickster", "Foxfire Trickster", 2, 2, 3, [],
       "When summoned: Give the strongest enemy 2 Foxfire.",
       [ab("on_summon", [stacks("strongest_enemy", "beyond:foxfire", 2)])], "common", ["yokai"],
       "a sly fox spirit with three tails flicking ghostly blue fire at a startled soldier")
B.unit("tea_garden_sage", "Tea Garden Sage", 3, 2, 5, ["beyond:serenity"],
       "Round End: Heal your Nexus 1.",
       [ab("round_end", [heal("own_nexus", 1)])], "common", ["samurai"],
       "an old sage pouring tea in a quiet moonlit garden, untouched by the war beyond the wall")
B.unit("bonsai_warden", "Bonsai Warden", 2, 2, 3, ["beyond:prune"], "", [], "common", ["samurai"],
       "a gardener-warrior trimming a tiny glowing bonsai with a pair of shears shaped like a blade")
B.unit("moon_blade_duelist", "Moon-Blade Duelist", 5, 5, 4, ["quick_attack"],
       "When I kill a unit, draw 1.",
       [ab("on_kill", [draw(1)], per_round=1)], "rare", ["samurai"],
       "a duelist in white drawing a crescent blade under a huge full moon, a single cut of light")
B.unit("lantern_onryo", "Lantern Onryo", 5, 4, 6, [],
       "When an enemy dies, give the strongest enemy 1 Foxfire.",
       [ab("enemy_dies", [stacks("strongest_enemy", "beyond:foxfire", 1)])], "epic", ["yokai"],
       "a vengeful spirit made of a hundred paper lanterns rising over a flooded rice field")
B.spell("crescent_cut", "Crescent Cut", 2, "fast", "Deal 2 to an enemy or the enemy Nexus. Give it 1 Foxfire.",
        [dmg("chosen", 2), stacks("chosen", "beyond:foxfire", 1)], "common",
        "a silver crescent of light slicing through the night air", target="enemy_unit", kw=["siege"])
B.spell("drawn_steel", "Drawn Steel", 1, "burst", "Grant an ally Quick Attack and +1|+0 this round.",
        [temp("chosen", 1, 0), grant("chosen", "quick_attack", "round")], "common",
        "a blade sliding out of its sheath in a flash faster than the eye", target="ally_unit")
B.spell("petal_storm", "Petal Storm", 4, "slow", "Deal 1 to all enemies. Summon two Petal Spirits.",
        [dmg("all_enemies", 1), summon("beyond:petal_spirit", 2)], "rare",
        "a whirlwind of razor-sharp cherry petals sweeping across a battlefield")
B.spell("spirit_brush", "Spirit Brush", 3, "slow", "Grant your Yokai +1|+1. Draw 1.",
        [perm("all_allies", 1, 1, with_subtype="yokai"), draw(1)], "common",
        "a giant calligraphy brush painting glowing ink spirits across the night sky")
B.landmark("moon_gate_shrine", "Moon-Gate Shrine", 3, "Round Start: Grant your Samurai +1|+0.",
           [ab("round_start", [perm("all_allies", 1, 0, with_subtype="samurai")])], "rare",
           "a round moon gate in a shrine wall, warriors kneeling before it in silver light")
B.equipment("ancestral_katana", "Ancestral Katana", 2, 2, 2, ["beyond:iai"], "", [], "rare",
            "an old katana resting on a lacquered stand, its blade faintly glowing with ancestral spirits")

# ================================================================================================ Hikari Academy
B.at("Hikari Academy", motif="spiral")
B.unit("exchange_student", "Exchange Student", 1, 2, 2, ["beyond:bonded"], "", [], "common", ["student"],
       "a nervous new student with a bag over her shoulder arriving at a grand academy gate")
B.unit("relay_runner", "Relay Runner", 2, 2, 3, ["beyond:momentum"], "", [], "common", ["student"],
       "a student athlete sprinting with a glowing relay baton down a school track")
B.unit("club_mechanic", "Club Mechanic", 2, 2, 3, [],
       "When summoned: Grant your Mechas +1|+1.",
       [ab("on_summon", [perm("all_allies", 1, 1, with_subtype="mecha")])], "common", ["student"],
       "a student in oil-stained overalls tightening bolts on a small club-built robot")
B.unit("practice_frame", "Practice Frame", 3, 3, 4, ["beyond:pilot"], "", [], "common", ["mecha"],
       "a stubby practice mecha with a padded cockpit in a school hangar")
B.unit("time_loop_scholar", "Time-Loop Scholar", 3, 4, 3, ["beyond:rewind"], "", [], "rare", ["student"],
       "a sleepy student surrounded by floating clock faces, reliving the same afternoon")
B.unit("corridor_prefect", "Corridor Prefect", 2, 2, 3, [],
       "When summoned: Give the strongest enemy Detention.",
       [ab("on_summon", [grant("strongest_enemy", "beyond:detention")])], "common", ["student"],
       "a strict hall monitor with an armband holding up a detention slip with a glowing seal")
B.unit("psychic_club_head", "Psychic Club Head", 3, 3, 3, ["beyond:psi"],
       "When summoned: Draw 1.",
       [ab("on_summon", [draw(1)])], "rare", ["student"],
       "a calm student with floating books and chairs orbiting her in a club room")
B.unit("council_archivist", "Council Archivist", 2, 2, 2, ["beyond:council"], "", [], "common", ["student"],
       "a student council treasurer with glasses and an armband counting coins in a ledger")
B.unit("council_enforcer", "Council Enforcer", 4, 4, 4, ["beyond:council"],
       "When summoned: Give the weakest enemy Detention.",
       [ab("on_summon", [grant("weakest_enemy", "beyond:detention")])], "rare", ["student"],
       "a tall student council enforcer cracking her knuckles in an empty corridor")
B.unit("rooftop_ace", "Rooftop Ace", 4, 4, 3, ["beyond:momentum", "quick_attack"], "", [], "rare", ["student"],
       "a confident student standing on the school roof at sunset, a glowing practice sword on her shoulder")
B.unit("festival_mecha", "Festival Mecha", 6, 6, 6, ["overwhelm"],
       "When summoned: Grant your Students +1|+1.",
       [ab("on_summon", [perm("all_allies", 1, 1, with_subtype="student")])], "epic", ["mecha"],
       "a huge colourful mecha decorated for the school festival, students cheering on its shoulders")
B.unit("exam_proctor", "Exam Proctor", 3, 2, 5, [],
       "Round Start: Give the weakest enemy -1|-0 this round.",
       [ab("round_start", [temp("weakest_enemy", -1, 0)])], "common", ["student"],
       "a stern teacher with a stopwatch standing over rows of desks, a glowing exam paper in hand")
B.spell("pop_quiz", "Pop Quiz", 1, "burst", "Draw 1. If you've played 2+ other cards this round, draw 1 more.",
        [draw(1), when(draw(1), cmp({"counter": "cards_played_round"}, ">=", 3))], "common",
        "a teacher slapping a surprise quiz onto a desk as a student gasps")
B.spell("club_rivalry", "Club Rivalry", 2, "fast", "Grant an ally +2|+2 this round. Grant it Bonded.",
        [temp("chosen", 2, 2), grant("chosen", "beyond:bonded")], "common",
        "two rival club captains glaring at each other across a gym, sparks of energy between them",
        target="ally_unit")
B.spell("psi_blast", "Psi Blast", 3, "slow", "Deal 3 to an enemy or the enemy Nexus. Draw 1.",
        [dmg("chosen", 3), draw(1)], "rare",
        "a student thrusting out a palm as a ripple of violet psychic force hits a target", target="enemy_unit",
        kw=["siege"])
B.landmark("rooftop_garden", "Rooftop Garden", 2, "Round Start: Grant your weakest ally +1|+1.",
           [ab("round_start", [perm("weakest_ally", 1, 1)])], "common",
           "a peaceful rooftop garden on a school building with benches and potted plants at dawn")
B.equipment("prototype_exoframe", "Prototype Exoframe", 3, 2, 2, ["tough"],
            "When equipped: Draw 1.", [ab("on_equip", [draw(1)])], "rare",
            "an unfinished exoskeleton frame with exposed wires hanging in a club workshop")

# ================================================================================================ The Ashfall Frontier
B.at("The Ashfall Frontier", motif="sun")
B.unit("saloon_gunhand", "Saloon Gunhand", 2, 2, 2, ["beyond:quickdraw"],
       "When I attack: Deal 1 to the weakest enemy.",
       [ab("on_attack", [dmg("weakest_enemy", 1)])], "common", ["outlaw"],
       "a gunslinger kicking open saloon doors with a smoking revolver")
B.unit("powder_miner", "Powder Miner", 2, 3, 2, ["beyond:fuse"], "", [], "common", ["outlaw"],
       "a grimy miner holding a lit stick of dynamite in a dark ash-coated mine",
       stacks_={"beyond:fuse": 2})
B.unit("claim_jumper", "Claim Jumper", 3, 3, 3, ["beyond:prospect"], "", [], "rare", ["outlaw"],
       "a sly prospector with a shovel and a stolen claim map grinning in front of a mine shaft")
B.unit("dust_rider", "Dust Rider", 3, 3, 3, ["beyond:stampede"], "", [], "common", ["outlaw"],
       "a rider galloping through a cloud of grey ash with a bandana over his face")
B.unit("rattler_herder", "Rattler Herder", 2, 2, 3, [],
       "When summoned: Give the strongest enemy 2 Venom.",
       [ab("on_summon", [stacks("strongest_enemy", "beyond:venom", 2)])], "common", ["outlaw"],
       "a woman with a crook herding a pack of rattlesnakes across cracked ash plains")
B.unit("rail_baron", "Rail Baron", 4, 4, 4, ["beyond:rails"],
       "When summoned: Create a Gold Nugget in hand.",
       [ab("on_summon", [create("beyond:gold_nugget")])], "rare", ["outlaw"],
       "a rich rail baron in a top hat standing on a locomotive, gold watch in hand")
B.unit("tin_star_marshal", "Tin-Star Marshal", 4, 4, 4, ["beyond:lockup"], "", [], "rare", ["lawman"],
       "a weathered marshal with a tin star dragging a cuffed outlaw toward a jail")
B.unit("posse_deputy", "Posse Deputy", 1, 2, 1, [],
       "When summoned: Grant your Lawmen +1|+0.",
       [ab("on_summon", [perm("all_allies", 1, 0, with_subtype="lawman")])], "common", ["lawman"],
       "a young deputy on a horse raising a rifle, calling the posse to ride")
B.unit("warrant_server", "Warrant Server", 3, 3, 4, [],
       "When summoned: Give the strongest enemy Bounty.",
       [ab("on_summon", [grant("strongest_enemy", "beyond:bounty")])], "common", ["lawman", "hunter"],
       "a cloaked bounty hunter pinning a wanted poster to a post with a knife")
B.unit("gatling_wagon", "Gatling Wagon", 5, 4, 5, ["beyond:rounds"], "", [], "epic", ["outlaw"],
       "an armoured wagon with a mounted crank gun rolling across ash dunes, spent casings flying",
       stacks_={"beyond:rounds": 3})
B.unit("scrapyard_tinker", "Scrapyard Tinker", 2, 2, 3, [],
       "When summoned: Create a random Tonic in hand.",
       [ab("on_summon", [TONIC])], "common", ["outlaw"],
       "a frontier tinker mixing bubbling bottles at a cart full of scrap and glassware")
B.spell("noon_showdown", "Noonday Showdown", 3, "fast", "Deal 4 to an enemy or the enemy Nexus.",
        [dmg("chosen", 4)], "common",
        "two gunslingers facing each other on an empty ash-covered street at high noon", target="enemy_unit",
        kw=["siege"])
B.spell("dynamite_toss", "Dynamite Toss", 2, "slow", "Deal 1 to all enemies. Deal 1 to the strongest enemy.",
        [dmg("all_enemies", 1), dmg("strongest_enemy", 1)], "common",
        "a bundle of lit dynamite tumbling through the air toward a group of bandits")
B.spell("marked_for_hanging", "Marked Man", 1, "burst", "Give an enemy Bounty and Vulnerable.",
        [grant("chosen", "beyond:bounty"), grant("chosen", "vulnerable")], "common",
        "a tattered wanted poster flapping on a fence post, a face circled in red", target="enemy_unit")
B.spell("snake_oil", "Snake Oil", 2, "fast", "Heal an ally 3 and grant it +1|+1. Create a random Tonic in hand.",
        [heal("chosen", 3), perm("chosen", 1, 1), TONIC], "rare",
        "a travelling salesman holding up a glowing bottle of dubious tonic from a painted wagon",
        target="ally_unit")
B.landmark("boomtown", "Boomtown", 2, "Round Start: Create a Gold Nugget in hand.",
           [ab("round_start", [create("beyond:gold_nugget")])], "rare",
           "a busy frontier boomtown of wooden storefronts built around a glittering gold mine")
B.equipment("six_shooter", "Engraved Six-Shooter", 2, 2, 1, ["beyond:quickdraw"], "", [], "common",
            "an ornate engraved revolver lying on a card table beside scattered chips")

# ================================================================================================ The Gaslit Veil
B.at("The Gaslit Veil", motif="lantern")
B.unit("dollmakers_apprentice", "Dollmaker's Apprentice", 2, 2, 3, ["beyond:gift"], "", [], "common", ["phantom"],
       "a pale apprentice sewing a cracked porcelain doll by candlelight")
B.unit("gaslight_inspector", "Gaslight Inspector", 2, 2, 2, ["beyond:clue"],
       "When summoned: Draw 1 if you have 2+ other allies.",
       [ab("on_summon", [when(draw(1), cmp({"count": "allies"}, ">=", 3))])], "common", ["lawman"],
       "a gaunt inspector with a magnifying glass studying footprints under a flickering gas lamp")
B.unit("fog_hound", "Fogbound Hound", 2, 3, 2, ["beyond:feral"], "", [], "common", ["beast"],
       "a huge black hound with glowing eyes running across a foggy moor")
B.unit("banshee_maid", "Banshee Maid", 3, 3, 2, ["beyond:wail"],
       "When summoned: Deal 1 to the weakest enemy.",
       [ab("on_summon", [dmg("weakest_enemy", 1)])], "common", ["phantom"],
       "a ghostly maid in a torn apron screaming down a dark manor stairwell")
B.unit("chapel_warden", "Chapel Warden", 3, 3, 4, ["beyond:sanctify"], "", [], "rare", ["lawman"],
       "a grim chapel warden holding a silver lantern and a rosary against the dark")
B.unit("carrion_crowkeeper", "Crowkeeper", 3, 2, 4, ["beyond:carrion"],
       "When an enemy dies, draw 1.",
       [ab("enemy_dies", [draw(1)], per_round=1)], "rare", ["phantom"],
       "a hunched figure in a feathered cloak surrounded by crows on a gallows hill")
B.unit("crypt_vigilant", "Crypt Vigilant", 2, 1, 4, ["beyond:vigil"],
       "When I block: Heal your Nexus 1.",
       [ab("on_block", [heal("own_nexus", 1)])], "common", ["lawman"],
       "a night watchman with a lantern and a pike standing guard at an iron crypt gate")
B.unit("mirror_ghost", "Mirror Ghost", 4, 4, 3, ["elusive", "beyond:wail"], "", [], "rare", ["phantom"],
       "a pale woman's face pressing out of an old silvered mirror in a dusty parlour")
B.unit("hollow_groom", "Hollow Groom", 5, 5, 5, ["beyond:feral"],
       "When summoned: Give all enemies -1|-0 this round.",
       [ab("on_summon", [temp("all_enemies", -1, 0)])], "rare", ["phantom"],
       "a skeletal groom in a rotting wedding suit walking down a candlelit aisle")
B.unit("asylum_colossus", "Asylum Colossus", 6, 6, 7, ["beyond:feral", "tough"],
       "When summoned: Deal 1 to all enemies.",
       [ab("on_summon", [dmg("all_enemies", 1)])], "epic", ["beast"],
       "a gigantic stitched brute breaking out of the iron gates of a burning asylum")
B.unit("seance_medium", "Seance Medium", 3, 2, 3, [],
       "When summoned: Revive the last ally that died as an Ephemeral ghost.",
       [ab("on_summon", [op("revive", ephemeral=True)])], "rare", ["phantom"],
       "a medium at a round table with candles, a transparent ghost rising from the crystal ball")
B.spell("silver_bullet", "Silver Bullet", 2, "fast", "Deal 3 to an enemy.",
        [dmg("chosen", 3)], "common",
        "a single silver bullet glowing as it leaves the barrel of a long pistol", target="enemy_unit")
B.spell("fog_of_the_veil", "Fog of the Veil", 3, "slow", "Give all enemies -2|-0 this round. Draw 1.",
        [temp("all_enemies", -2, 0), draw(1)], "common",
        "thick green fog rolling down a cobbled street, swallowing gas lamps one by one")
B.spell("haunting_toll", "Haunting Toll", 5, "slow", "Deal 3 to an enemy or the enemy Nexus. Summon a Fogbound Hound.",
        [dmg("chosen", 3), summon("beyond:fog_hound")], "rare",
        "a cracked church bell tolling in a ruined tower as ghostly ripples spread out", target="enemy_unit",
        kw=["siege"])
B.spell("last_rites", "Last Rites", 1, "burst", "Grant an ally Wail and +1|+1.",
        [grant("chosen", "beyond:wail"), perm("chosen", 1, 1)], "common",
        "a priest tracing a glowing sign over a kneeling soldier in a candlelit chapel", target="ally_unit")
B.unit("lamplighter", "Lamplighter", 1, 1, 2, [],
       "When summoned: Grant your Phantoms +1|+0.",
       [ab("on_summon", [perm("all_allies", 1, 0, with_subtype="phantom")])], "common", ["lawman"],
       "an old lamplighter on a ladder lighting a gas lamp as ghostly shapes gather in the fog below")
B.unit("grave_raven", "Grave Raven", 2, 2, 1, ["elusive"],
       "When I strike the enemy Nexus, draw 1.",
       [ab("on_nexus_strike", [draw(1)], per_round=1)], "common", ["beast"],
       "a raven with glowing white eyes flying low over rooftops with a key in its beak")
B.landmark("widows_manor", "Widow's Manor", 1, "Round Start: Deal 1 to the enemy Nexus. When an ally dies, deal 1 to the enemy Nexus.",
           [ab("round_start", [dmg("enemy_nexus", 1)]), ab("ally_dies", [dmg("enemy_nexus", 1)])], "rare",
           "a crooked gothic manor on a hill with one lit window and ghosts drifting from the chimneys")

# ================================================================================================ The Gilded Necropolis
B.at("The Gilded Necropolis", motif="sun")
B.unit("jar_bearer", "Jar Bearer", 1, 2, 2, ["beyond:canopic"], "", [], "common", ["mummy"],
       "a small wrapped servant carrying a painted canopic jar down a torchlit tomb corridor")
B.unit("veiled_priestess", "Veiled Priestess", 2, 2, 3, ["beyond:shroud"], "", [], "common", ["mummy"],
       "a priestess in a gold veil raising a censer that pours dark smoke across a temple floor")
B.unit("obelisk_guardian", "Obelisk Guardian", 4, 3, 5, ["beyond:monument"], "", [], "rare", ["sentinel"],
       "a stone guardian statue carved into a gilded obelisk, its eyes glowing amber")
B.unit("sun_disc_acolyte", "Sun-Disc Acolyte", 2, 2, 3, ["beyond:solar"], "", [], "common", ["mummy"],
       "an acolyte holding up a golden sun disc that catches the light on a temple roof")
B.unit("riddling_sphinx", "Riddling Sphinx", 3, 3, 4, ["beyond:riddle"], "", [], "rare", ["sentinel"],
       "a great sphinx crouched at a tomb door, eyes narrowed as it poses a riddle")
B.unit("sandglass_keeper", "Sandglass Keeper", 3, 3, 4, ["beyond:sandglass"], "", [], "common", ["mummy"],
       "a robed keeper turning a giant golden hourglass full of glowing sand")
B.unit("tomb_cat", "Tomb Cat", 1, 1, 2, ["beyond:pounce"], "", [], "common", ["beast"],
       "a sleek black cat with a golden collar leaping from a tomb ledge")
B.unit("gilded_embalmer", "Gilded Embalmer", 3, 2, 4, [],
       "When summoned: Grant your strongest other ally Deathless.",
       [ab("on_summon", [grant("strongest_other_ally", "deathless")])], "rare", ["mummy"],
       "an embalmer wrapping a warrior's body in gold-threaded linen on a stone slab")
B.unit("dune_colossus", "Dune Colossus", 7, 7, 7, ["overwhelm"],
       "When summoned: Grant your Sentinels +2|+2.",
       [ab("on_summon", [perm("all_allies", 2, 2, with_subtype="sentinel")])], "epic", ["sentinel"],
       "a colossal statue of a pharaoh rising out of the desert sand, sand pouring from its shoulders")
B.unit("scarab_herder", "Scarab Herder", 2, 2, 3, [],
       "When summoned: Create a Canopic Jar in hand.",
       [ab("on_summon", [create("beyond:canopic_jar")])], "common", ["mummy"],
       "a hunched tomb worker herding glittering golden scarabs into a clay jar")
B.unit("tomb_lord", "Risen Tomb Lord", 5, 5, 5, ["deathless"],
       "When summoned: Grant your Mummies +1|+1.",
       [ab("on_summon", [perm("all_allies", 1, 1, with_subtype="mummy")])], "rare", ["mummy"],
       "a crowned mummy lord rising from a golden sarcophagus, linen trailing in a ghostly wind")
B.spell("curse_of_the_tomb", "Curse of the Tomb", 2, "slow", "Give an enemy -2|-2 for good.",
        [perm("chosen", -2, -2)], "common",
        "dark hieroglyphs crawling up a tomb robber's arm as he drops a stolen idol", target="enemy_unit")
B.spell("solar_flare", "Solar Flare", 4, "slow", "Deal 4 to an enemy or the enemy Nexus. Gain 1 spell mana.",
        [dmg("chosen", 4), op("gain_spell_mana", amount=1)], "rare",
        "a beam of blinding sunlight focused through a great golden lens onto the battlefield",
        target="enemy_unit", kw=["siege"])
B.spell("sands_of_time", "Sands of Time", 1, "burst", "Foresee 2. Grant an ally +1|+1.",
        [op("foresee", amount=2), perm("chosen", 1, 1)], "common",
        "golden sand trickling through the fingers of a stone hand", target="ally_unit")
B.spell("rite_of_preservation", "Rite of Preservation", 4, "fast", "Grant an ally Deathless and +2|+2.",
        [grant("chosen", "deathless"), perm("chosen", 2, 2)], "rare",
        "priests chanting over a warrior as golden linen wraps around him in a halo of light",
        target="ally_unit")
B.unit("tomb_robber", "Tomb Robber", 2, 3, 2, [],
       "When summoned: Steal the top card of the enemy deck.",
       [ab("on_summon", [op("steal_card", **{"from": "deck", "amount": 1})])], "common", ["outlaw"],
       "a masked tomb robber slipping out of a sealed tomb with a stolen golden idol")
B.landmark("valley_of_kings", "Valley of Kings", 3, "Round Start: Grant your strongest ally +1|+1.",
           [ab("round_start", [perm("strongest_ally", 1, 1)])], "rare",
           "a sunset valley lined with carved royal tomb entrances and gilded statues")

if __name__ == "__main__":
    print(B.write())
    B.report()
    bad = wording_problems([c["id"] for c in B.cards])
    if bad:
        print("wording:", bad)
        sys.exit(1)
