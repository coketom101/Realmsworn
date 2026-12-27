"""Every champion above 7, part 1 (Thomas, 2026-12-27: "improve the power of champions that are low and get their rating
above 7"): the champions whose own star set rated lowest, weakest first (Sol Gallagher 1.3 to Orvanne 5.4).

Each gains two to four clauses on top of everything else it has; nothing is taken away. In lost battles the board was
empty or outnumbered, so nearly everybody gets company of their own kind each round, then something that turns those
bodies into pressure or keeps them alive, tied to what the champion is about. Words and rules: raise_core.py. Numbers:
docs/balance/above_seven_2026-12-27.md.
"""
from star_dynamic.raise_core import *  # noqa: F401,F403

champion("hellbreak:sol",
         s2=at("Another hunter wants in on the job", body("hunter_for_hire")),
         s5=on("ally_attacks", "the crowd gets its money's worth", it(2, 1), pick_off(2), who="hunter"),
         s3=at("Style is armour", team(1, 2)))
champion("beyond:mae",
         s2=at("Somebody faster than you walks in", body("trick_shooter")),
         s5=at("High noon", team(2, 2, "outlaw")),
         s4=on("enemy_attacks", "six guns answer", back(3)))
champion("voidwar:ostrag",
         s2=at("The line re-forms", body("bulkhead_trooper")),
         s4=at("Plates bolt on", team(1, 2, "covenant")),
         s1=on("ally_blocks", "steam vents through the seams", pick_off(3)))
champion("astra_elight:mirabel",
         s5=[at("A stranger walks beside you", body("beggar_pilgrim")), on("ally_attacks", "the road sings", team(1, 1), who="pilgrim")],
         s3=at("Bread is shared", mend(2), team(1, 1, "pilgrim")))
champion("voidwar:sythrix",
         s2=at("A shed skin gets up", body("shellback_grazer")),
         s5=at("What did not kill it", team(2, 2, "brood")),
         s4=on("enemy_attacks", "a hide of needles", back(3)))
champion("expansion1:garn",
         s2=at("The next shift reports", body("steam_smith")),
         s5=at("Hot iron, cold water", team(2, 1, "smith")),
         s6=on("ally_equipped", "the hiss scalds", sweep(1), mend(1)))
champion("beyond:aunee",
         s2=at("One more looks up", body("dawn_acolyte")),
         s4=at("The light holds you all", team(1, 2, "alien")),
         s5=on("ally_attacks", "it falls like a star", hit(2), who="alien"))
champion("forgotten:professor",
         s2=at("Office hours", body("grad_student")),
         s4=on("ally_attacks", "peer review is merciless", pick_off(2), mend(1), who="kin"),
         s5=at("Group work", team(1, 2, "kin")))
champion("beyond:hayato",
         s4=at("A student kneels at the gate", body("rain_sentry")),
         s5=at("Rain on steel", team(2, 1, "samurai")),
         s6=on("enemy_attacks", "the draw is faster", back(3)))
champion("expansion1:ilyo",
         s2=at("A pupil climbs the thousand steps", body("still_water_disciple")),
         s5=at("Breathe in", team(1, 2, "monk")),
         s6=on("signature_move", "the mountain hears it", sweep(1), mend(2)))
champion("beyond:barnaby",
         s2=at("A bear has learned the latch", body("dancing_bear")),
         s3=on("ally_attacks", "the front row runs", it(2, 1), who="beast"),
         s5=at("Feeding time", team(1, 2)))
champion("base:anselm",
         s2=at("The ferry brings one more", body("tide_pilot")),
         s5=on("ally_attacks", "the current is with them", it(2, 1), who="pirate"),
         s3=at("Low water shows the rocks", pick_off(3)))
champion("expansion1:sola",
         s4=at("Something is always sprouting", body("orchard_keeper")),
         s5=at("Sap rises", team(1, 1, "treant")),
         s3=on("ally_grafted", "thorns lash out", hit(2)))
champion("expansion1:dominy",
         s2=at("A tile stands itself up", body("cairn_nudger")),
         s5=at("Everything leans on everything", team(2, 1)),
         s4=on("card_tumbles", "it lands on somebody", pick_off(2)))
champion("expansion1:wenna",
         s2=at("Soft shoes on the snow", body("hush_sentry")),
         s5=on("ally_attacks", "nobody hears it coming", it(2, 1), hit(1), who="hushed"),
         s4=at("Not a sound", team(1, 2, "hushed")))
champion("expansion1:aurenne",
         s2=at("Another sword swears to you", body("crownguard")),
         s5=on("ally_attacks", "the banner goes first", it(2, 1), who="knight"),
         s3=at("A court feeds its own", team(1, 1), mend(2)))
champion("beyond:pip_and_cinder",
         s2=at("An egg rocks and cracks", body("nursery_drake")),
         s4=on("ally_attacks", "the little ones roar along", team(1, 1, "drake"), who="drake"),
         s3=at("Ash on the wind", pick_off(3)))
champion("expansion1:hulda",
         s5=[at("The foreman sends a hauler", body("ingot_hauler")), at("Muscle and slag", team(1, 2, "smith"))],
         s6=on("ally_attacks", "molten drops fly", pick_off(2), who="smith"))
champion("expansion1:wynn",
         s2=at("A new face at the table", body("house_banker")),
         s5=at("The odds shift your way", team(1, 2)),
         s3=tally(3, "card you play", "card_played", "wynn_chips", "chips fly", hit(3), mend(2)))
champion("astra_torment:hollowmaw",
         s2=at("The door of the shrine is never shut", body("reliquary_bearer")),
         s5=on("ally_dies", "the altar gives back", team(1, 1), who="acolyte"),
         s4=on("enemy_attacks", "teeth close on it", back(3)))
champion("beyond:thale",
         s2=at("An old colleague drops by", body("night_watchman")),
         s5=on("ally_attacks", "the net closes", team(1, 1), who="hunter"),
         s4=at("Rounds are walked", team(1, 1, "clue"), mend(2)))
champion("base:garrow",
         s1=at("The pass itself fights", sweep(2)),
         s2=at("Three hundred cairns stand behind you", team(2, 3, "champion")),
         s5=on("enemy_attacks", "the watch does not blink", team(1, 1, "champion"), mend(1)),
         s4=at("One against many", best_gives("overwhelm")))
champion("base:tamsin",
         s2=at("The workshop door opens", body("clockwork_sharpshooter")),
         s5=at("Fresh oil", team(1, 2, "construct")),
         s4=on("ally_attacks", "gears bite", pick_off(2), who="construct"))
champion("beyond:vrell",
         s2=at("The hive sends its thickest shell", body("plated_drone")),
         s5=on("ally_attacks", "one thought, many claws", it(2, 1), who="drone"),
         s3=at("The mind mends itself", team(1, 1, "drone"), mend(2)))
champion("base:grask",
         s2=at("Fresh blood joins the warband", body("scarred_veteran")),
         s5=on("ally_attacks", "red mist", it(2, 0), pick_off(1), who="bloodsworn"),
         s4=at("Scars harden", team(0, 3), mend(2)))
champion("base:sefa",
         s2=at("A keeper brings fresh oil", body("pyre_keeper")),
         s5=on("ally_dies", "its light is handed on", team(1, 1), hit(1)),
         s6=at("The lantern swings", team(1, 1, "elemental")))
champion("expansion1:raskol",
         s2=at("A herder comes over the ridge", body("valley_herder")),
         s5=on("ally_attacks", "the ground carries it", it(2, 1), sweep(1)),
         s3=at("Deep roots, deep snow", mend(3)))
champion("astra_elight:lumen",
         s5=[at("Someone keeps the flame", body("night_patrol")), on("ally_attacks", "light runs down the blade", it(2, 1), who="knight")],
         s4=at("Lamps along the wall", team(1, 1, "knight"), mend(2)))
champion("astra_rev:null",
         s2=at("Something that never was steps in", body("voidspawn")),
         s5=on("ally_attacks", "a piece of the world goes missing", hit(2), who="voidborn"),
         s3=at("The quiet spreads", team(1, 2, "voidborn")))
champion("beyond:nell",
         s2=at("One for sorrow, two for war", body("churchyard_raven")),
         s5=on("ally_attacks", "beaks find the gaps", it(1, 1), pick_off(2), who="beast"),
         s4=at("Feathers fall like soot", team(1, 1, "beast")))
champion("base:rhoswen",
         s5=[at("A lamp goes up on the wall", body("undying_watchman")), at("Nobody sleeps tonight", team(2, 1))],
         s4=on("enemy_attacks", "the wall hits back", back(3)))
champion("expansion1:peregrine",
         s2=at("Luck finds you a friend", body("charm_seller")),
         s5=at("A good omen", team(1, 2)),
         s4=on("ally_attacks", "the charm winks", it(2, 0), pick_off(2)))
champion("expansion1:ulla",
         s2=at("The deep den stirs", body("den_mother")),
         s5=on("ally_attacks", "warm fur, cold teeth", it(2, 1), who="beast"),
         s4=on("enemy_attacks", "never wake a mother", back(2)))
champion("beyond:otto",
         s2=at("Another strong back joins the act", body("iron_jaw")),
         s5=on("ally_attacks", "the drum rolls", team(0, 2), hit(2), who="performer"),
         s4=at("Chalk and rope", team(1, 2)))
champion("expansion1:odran",
         s2=at("Tracks lead to your fire", body("grey_runner")),
         s5=on("ally_attacks", "the pack howls", team(1, 1), who="beast"),
         s4=at("Old bones, older drum", pick_off(3), mend(2)),
         s6=at("A carver tends the totems", body("totem_carver")))
champion("expansion1:ruska",
         s2=at("Another longship lands", body("reaver_outrider")),
         s5=on("ally_attacks", "axes first", pick_off(2), it(1, 1), who="bloodsworn"),
         s3=at("Salt and iron", team(1, 1, "bloodsworn"), mend(2)))
champion("expansion1:tessaly",
         s2=at("A sailor climbs the rigging", body("knot_master")),
         s5=on("ally_attacks", "the line pulls taut", it(2, 1), who="pirate"),
         s4=at("All hands", team(1, 2)))
champion("beyond:aisling",
         s2=at("One more grey veil at the door", body("grieving_widow")),
         s5=on("ally_dies", "the song swells", team(1, 1), who="phantom"),
         s4=at("Hold hands", team(0, 2), mend(2)))
champion("beyond:kyo",
         s2=at("The club meets again", body("mind_reader")),
         s5=at("Heads together", team(2, 1, "student")),
         s3=on("enemy_attacks", "you were in its head already", falter(3)))
champion("beyond:tokiko",
         s2=at("Yesterday's friend is back", body("loop_student")),
         s5=at("Tick, tock", team(1, 2, "student")),
         s4=on("ally_attacks", "it has done this before", it(2, 0), pick_off(2)))
champion("expansion1:ulfra",
         s5=[at("Bruisers queue at the gate", body("gorehelm_bruiser")), on("ally_attacks", "the hill shakes", it(2, 1), who="soldier")],
         s4=at("Eat, lift, sleep", team(1, 1), mend(2)))
champion("beyond:durga",
         s5=[at("A drake wants a coat", body("scalecoat_drake")), at("Rivet by rivet", team(1, 2))],
         s4=on("ally_attacks", "scales flash", pick_off(2), it(1, 0)))
champion("beyond:kessa",
         s5=[at("Batch nine is stable", body("stable_clone")), at("Same face, same fists", team(1, 1, "alien"))],
         s4=on("ally_attacks", "you can't tell which one hit you", hit(1), who="alien"))
champion("beyond:ragna",
         s2=at("Somebody has to carry the rocks", body("rock_hauler")),
         s5=at("Wide shoulders", team(1, 2, "giant")),
         s4=on("ally_attacks", "gravel rains", sweep(1), who="giant"))
champion("beyond:velorrun",
         s2=at("Something slips into orbit", body("graviton_sentry")),
         s5=at("Mass gathers mass", team(1, 2, "alien")),
         s3=on("ally_attacks", "space folds in its way", it(2, 0), who="alien"))
champion("beyond:ines",
         s2=at("Next patient, please", body("ripper_nurse")),
         s5=on("ally_attacks", "the new arm works", it(2, 1), who="cyborg"),
         s3=at("Sterile and sharp", pick_off(2), team(1, 1, "cyborg")))
champion("beyond:tomoe",
         s2=at("A challenger bows at the bridge", body("crane_student")),
         s5=at("White feathers, red silk", team(1, 1, "samurai")),
         s4=on("ally_wins_duel", "the rest lose heart", sweep(1), mend(1)))
champion("expansion1:kragmaw",
         s2=at("Something hungry follows your tracks", body("causeway_stalker")),
         s5=on("ally_attacks", "walls come down", it(2, 1)),
         s4=at("The rubble moves", team(1, 2)))
champion("expansion1:sabine",
         s2=at("Another guest slips off a glove", body("ball_hostess")),
         s5=at("The waltz quickens", team(1, 2)),
         s3=on("ally_attacks", "a fan, a blade", pick_off(2)))
champion("base:oswin",
         s2=at("Wet hands grip the rail", body("drowned_bellringer")),
         s5=at("Pressure makes them hard", team(1, 1, "deepkin")),
         s4=on("ally_attacks", "the bell tolls under water", mend(2), pick_off(2), who="deepkin"))
champion("beyond:mirthmaker",
         s2=at("A box on the shelf opens", body("toy_soldier_captain")),
         s5=on("ally_attacks", "springs snap", pick_off(2), who="toy"),
         s4=at("New paint", team(1, 1, "toy"), mend(1)))
champion("beyond:ommu",
         s4=at("A hill rolls over", body("sleeping_hill")),
         s5=on("ally_attacks", "the valley shakes", sweep(1), it(1, 0)),
         s3=at("Moss grows thick", team(1, 2)))
champion("beyond:pike",
         s5=[at("The slab is never empty", body("bone_collector")), at("One more bolt", team(1, 1, "construct"))],
         s4=on("ally_attacks", "sparks jump", hit(2), who="construct"))
champion("expansion1:wendell",
         s2=at("A neighbour leans over the hedge", body("the_other_gardener")),
         s5=on("ally_attacks", "mind the flower beds", it(2, 1), who="giant"),
         s3=at("He is trying to stay calm", pick_off(3)),
         s4=at("Fresh air", team(1, 1, "giant")))
champion("astra_rev:rev_eternus",
         s2=at("A voice joins the prayer", body("rev_keeper")),
         s5=at("They will hold until it is done", team(1, 2, "herald")),
         s4=on("enemy_attacks", "faith is a wall", falter(2), mend(1)))
champion("beyond:kaz",
         s2=at("A driver pulls up", body("street_racer")),
         s5=on("ally_attacks", "tyres scream", it(2, 0), pick_off(1), who="getaway"),
         s3=at("Tuned and fuelled", team(1, 1)))
champion("beyond:mereku",
         s2=at("A lid slides open", body("tomb_guard")),
         s5=on("ally_dies", "nothing is wasted", team(1, 1, "mummy"), who="mummy"),
         s4=at("Natron and gold", team(1, 1, "mummy"), mend(2)))
champion("expansion1:brannoc",
         s2=at("A pair of tongs, a pair of arms", body("slagbreaker")),
         s5=on("ally_attacks", "embers fly", sweep(1), who="smith"),
         s3=at("Bank the fire", team(1, 2)))
champion("expansion1:twins",
         s5=[at("The hall sends its best", body("hunt_sworn_ranger")), at("Shield and spear", team(1, 1))],
         s4=on("ally_attacks", "two against one", pick_off(3), who="champion"),
         s2=at("Bread for the wall", mend(2)))
champion("base:veyra",
         s5=[at("A penitent takes the vow", body("red_vow_penitent")), on("ally_attacks", "the vow is kept", it(2, 1), who="bloodsworn")],
         s2=at("Old wounds close", team(0, 2)))
champion("beyond:rin",
         s2=at("White moves a pawn", body("silver_general")),
         s5=on("ally_attacks", "the file is open", it(2, 1), who="student"),
         s4=at("Think three moves ahead", pick_off(3)))
champion("beyond:thorvaxis",
         s2=at("A shadow crosses the sun", body("cliff_drake")),
         s5=on("ally_attacks", "wings beat as one", team(1, 1, "drake"), who="drake"),
         s4=at("The old blood warms", team(1, 1, "drake")))
champion("expansion1:oriel",
         s2=at("The moss sits up", body("thornbloom_guard")),
         s5=at("Green light", mend(2), team(1, 0)),
         s3=on("ally_attacks", "roots drag it down", hit(2), who="treant"))
champion("expansion1:sigrun",
         s2=at("A watcher comes in from the ice", body("mirror_lake_guard")),
         s5=at("It was written", team(1, 1, "rimeborn")),
         s4=on("ally_attacks", "you saw where it would stand", pick_off(2), who="rimeborn"))
champion("expansion1:tharald",
         s2=at("The stones call a singer", body("rune_seer")),
         s5=at("Old lines glow", team(1, 2, "rimeborn")),
         s6=on("ally_attacks", "the mark burns", it(2, 0), pick_off(2)))
champion("base:orla",
         s2=at("The bellows need more hands", body("smith")),
         s5=on("ally_attacks", "steel rings on steel", it(1, 1), pick_off(1), who="smith"))
champion("beyond:hoshi",
         s2=at("Detention is over", body("library_aide")),
         s5=on("ally_attacks", "ink on its knuckles", it(2, 1), who="student"),
         s6=at("Homework is done", team(1, 1, "student")))
champion("expansion1:morel",
         s2=at("A cap pushes up through the leaves", body("toadstool_guard")),
         s4=on("ally_attacks", "spores drift", pick_off(2)),
         s5=at("Damp and dark", team(1, 1), mend(2)))
champion("expansion1:sorrel",
         s2=at("Something slithers out of the hedge", body("fen_viper")),
         s5=at("Bitter leaves, strong bones", team(1, 2)),
         s4=on("enemy_attacks", "thorns, all of them wet", back(2), mend(1)))
champion("hellbreak:teo",
         s2=at("The garage is open late", body("scrap_brawler")),
         s5=on("ally_attacks", "exhaust fumes", it(2, 1), who="hunter"),
         s4=at("Every tool in its place", team(1, 1), pick_off(2)))
champion("astra_rev:kethra",
         s2=at("A weight is set down", body("counterweight")),
         s5=on("ally_attacks", "the verdict falls", hit(2), who="herald"),
         s3=at("Level", team(1, 1)))
champion("astra_torment:ysgarde",
         s5=[at("Somebody else has a grudge", body("grudge_squire")), on("ally_attacks", "it remembers", it(2, 1), who="tormentor")],
         s2=at("Bandages", mend(3)),
         s4=on("enemy_attacks", "do it again", back(2)))
champion("expansion1:agathe",
         s2=at("A light goes out on the marsh", body("wisp_shepherd")),
         s5=on("ally_attacks", "the fog helps", it(2, 1), who="wraith"),
         s4=at("Lanterns on the water", team(1, 1), mend(2)))
champion("expansion1:seren",
         s2=at("Bare feet on still water", body("edge_warden")),
         s5=on("ally_attacks", "a cut too thin to see", it(1, 1), pick_off(1), who="blade"),
         s3=at("The kata", team(1, 1, "blade")))
champion("expansion1:vexa",
         s2=at("The gate goes up", body("crowd_favourite")),
         s5=on("ally_attacks", "the stands roar its name", it(2, 1), who="gladiator"),
         s3=at("Wine and bandages", team(1, 1, "gladiator"), mend(1)))
champion("voidwar:vaelkor",
         s2=at("A blade steps out of nowhere", body("fold_mage")),
         s5=on("ally_attacks", "it was already behind you", hit(1), it(1, 1), who="ascendant"),
         s4=at("The far side bleeds through", team(1, 1), pick_off(2)))
champion("base:kael",
         s2=at("Another name on the board", body("hunt_master")),
         s5=at("Sand in the wounds", team(1, 2, "gladiator")),
         s4=on("enemy_attacks", "it came to the wrong pit", back(2)))
champion("beyond:grimwald",
         s4=at("Stone wings unfold", body("cathedral_sentinel")),
         s5=on("enemy_attacks", "claws of slate", back(2)),
         s6=at("Rain runs off them", team(1, 1, "sentinel")))
champion("beyond:hanae",
         s2=at("A guest takes off their shoes", body("garden_sweeper")),
         s5=at("Raked gravel, straight blades", team(1, 1), pick_off(2)),
         s4=on("ally_attacks", "still water breaks", it(2, 1)))
champion("forgotten:tamlin",
         s2=at("Somebody brings snacks", body("convention_cosplayer")),
         s5=at("Roll for initiative", team(1, 1, "kin"), pick_off(2)),
         s4=on("ally_attacks", "natural twenty", it(2, 1), who="kin"))
champion("voidwar:malzareth",
         s2=at("The choir kneels", body("zealous_initiate")),
         s5=on("ally_attacks", "red glass falls", pick_off(2), it(1, 0), who="ascendant"),
         s3=at("Seal upon seal", team(1, 2)))
champion("voidwar:vorath",
         s2=at("The clutch splits", body("gut_hound")),
         s5=on("ally_attacks", "it eats on the run", it(2, 1), who="brood"),
         s4=at("Everything is food", team(1, 1, "brood"), mend(1)))
champion("base:aldous",
         s2=at("Another debtor pays in service", body("toll_gatherer")),
         s5=on("ally_attacks", "interest is due", mend(1), pick_off(2)),
         s4=at("Black gloves, white candles", team(1, 1)))
champion("base:oren",
         s2=at("Eyes between the trees", body("thornwild_elk")),
         s5=on("ally_attacks", "the wood runs with it", team(1, 0), pick_off(1), who="beast"),
         s3=at("Wood, bone and bark", team(0, 2)))
champion("beyond:kestrel",
         s2=at("A saddle, no rider yet", body("saddled_drake")),
         s5=on("ally_attacks", "lances down", pick_off(2), who="rider"),
         s4=at("High and cold", team(1, 1)))
champion("beyond:takharu",
         s2=at("Something digs its way up", body("dung_roller")),
         s5=on("ally_attacks", "a tide of shells", team(1, 0, "vermin"), pick_off(1), who="vermin"),
         s4=at("The sun is rolled back up", team(1, 1), mend(1)))
champion("expansion1:ivo",
         s2=at("Boots on the grating", body("stoker_sergeant")),
         s5=on("ally_attacks", "the pistons fire", it(2, 1)),
         s4=at("Pressure holds", team(1, 1), mend(1)))
champion("expansion1:nim",
         s5=[at("Nim shows them how", team(1, 1, "construct")), on("ally_attacks", "lesson learned", pick_off(2), who="construct")],
         s4=on("enemy_attacks", "clay doesn't bleed", falter(2)))
champion("astra_elight:odile",
         s5=[at("A tower guard climbs down", body("belltower_guard")), on("ally_attacks", "bronze thunder", pick_off(2), who="templar")],
         s3=at("Evening prayer", team(1, 1, "hallowed")))
champion("astra_elight:ysmeine",
         s2=at("A tenor clears their throat", body("precentor")),
         s5=on("ally_attacks", "the high note shatters glass", pick_off(2), who="hymn"),
         s4=at("In one breath", team(1, 1), mend(1)))
champion("astra_torment:vexis",
         s2=at("The night shift takes the keys", body("gaol_warder")),
         s5=at("Iron discipline", team(1, 1, "tormentor")),
         s4=on("enemy_attacks", "the chain runs out", falter(3)))
champion("beyond:halden",
         s2=at("Quarterly targets", body("quality_inspector")),
         s5=on("ally_attacks", "as advertised", it(1, 1), pick_off(1), who="construct"),
         s4=at("Warranty repairs", team(1, 1, "construct"), mend(1)))
champion("beyond:nefrekka",
         s5=[at("The honour guard rises", body("shabti_guard")), at("Gold does not rust", team(1, 1, "mummy"))],
         s4=on("ally_attacks", "the dead queen points", pick_off(2), who="mummy"))
champion("expansion1:mordecai",
         s2=at("The archive lends you a clerk", body("archive_clerk")),
         s5=at("Fine print", team(1, 2)),
         s3=on("ally_attacks", "a line is crossed out", hit(2)))
champion("hellbreak:rhea",
         s2=at("Thunder brings friends", body("dock_bruiser")),
         s5=at("Static in the air", team(1, 1, "hunter")),
         s6=on("ally_attacks", "lightning follows", pick_off(2), it(1, 0), who="hunter"))
champion("astra_elight:aldwin",
         s2=at("A shield joins the wall", body("bulwark_knight")),
         s5=on("ally_attacks", "the rim cuts too", it(2, 1), who="knight"),
         s4=at("Shoulder to shoulder", team(1, 1)))
champion("base:velzhar",
         s2=at("The tear widens", body("void_tendril")),
         s5=on("ally_attacks", "rot follows its steps", hit(1), it(1, 1)),
         s4=at("The other side is hungry", team(1, 1), mend(1)))
champion("beyond:grady",
         s5=[at("The crew wants its share", body("blast_foreman")), at("Ears plugged, sleeves up", team(1, 1, "outlaw"))],
         s4=on("ally_attacks", "sticks and sparks", pick_off(2), who="outlaw"))
champion("beyond:ulshen",
         s2=at("A colleague beams down", body("field_xenologist")),
         s5=on("ally_attacks", "the notes were right", pick_off(2), who="alien"),
         s4=at("Data is shared", team(1, 1, "alien")))
champion("expansion1:caldera",
         s2=at("The crater spits out a hound", body("lava_hound")),
         s5=at("Hot stone, hard skin", team(1, 2, "fireproof")),
         s3=on("ally_attacks", "it leaves burning footprints", pick_off(2), who="fireproof"))
champion("expansion1:severine",
         s2=at("Someone works off a debt", body("market_witch")),
         s5=on("ally_attacks", "signed in blood", it(2, 1), who="witch"),
         s4=at("Terms and conditions", team(1, 1), pick_off(1)))
champion("hellbreak:bridget",
         s5=[at("Another marksman takes the roof", body("shell_caster")), at("Hold your breath", team(1, 1, "hunter"))],
         s4=on("ally_attacks", "covering fire", pick_off(2), who="hunter"))
champion("astra_rev:orvanne",
         s2=at("The vanguard is heard again", body("echo_warden")),
         s5=on("ally_attacks", "every footstep twice", it(1, 1), pick_off(1), who="herald"),
         s6=at("Names on the wind", team(1, 1, "herald")))
