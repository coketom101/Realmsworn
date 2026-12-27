"""Every champion above 7, part 3 (Thomas, 2026-12-27): the 105 champions whom raise_a.py and raise_b.py had not brought
above 7 yet, weakest first. More of what won battles in the first round: a second body for those who were still
outnumbered, less damage taken (Stuns, weaker enemies, a healed Nexus), and refills for those who draw so much that they
lost with a full Nexus because their deck was empty. Numbers: docs/balance/above_seven_2026-12-27.md.
"""
from star_dynamic.raise_core import *  # noqa: F401,F403

champion("expansion1:ulla",
         s5=dusk("Something big rolls over in its sleep", body("frost_bear")),
         s6=at("Deep winter", freeze, mend(4)),
         s4=at("Thick fur", team(2, 2, "beast")))
champion("base:sefa",
         s1=dusk("A wick catches", body("ember_returner"), mend(3)),
         s3=at("No flame goes out for good", mend(4), team(2, 2)),
         s4=at("The light blinds them", freeze))
champion("expansion1:osbert",
         s4=refill("somebody finds more paper", "town_crier"),
         s6=dusk("The crier repeats it", body("town_crier"), mend(3)))
champion("beyond:hoshi",
         s3=dusk("The prefect does the rounds", body("seal_prefect")),
         s5=at("A seal on every door", freeze, mend(4)),
         s4=at("Extra credit", team(1, 2, "student")),
         s1=refill("a new class starts", "library_aide"))
champion("expansion1:peregrine",
         s3=refill("the bag was never empty", "lucky_hound", 20, 20),
         s5=dusk("A dog follows its nose", body("lucky_hound"), mend(3)))
champion("beyond:kaz",
         s4=dusk("The van takes the corner on two wheels", body("armoured_hauler")),
         s5=at("Smoke bomb", freeze, mend(4)),
         s6=refill("the whole street wants to race", "street_racer", 18, 18),
         s3=at("Nitro", team(1, 2)))
champion("base:garrow",
         s3=dusk("The gate shuts", mend(5), body("cairn_keeper")),
         s6=at("Nobody passes twice", freeze))
champion("beyond:hayato",
         s5=dusk("The elder sits down beside you", body("dojo_elder")),
         s3=at("Still water, steady hands", mend(4), team(1, 2, "samurai")),
         s6=at("One look is enough", freeze))
champion("astra_torment:hollowmaw",
         s1=dusk("The choir hums", body("votive_bearer"), mend(4)),
         s3=at("It is hungry", team(1, 1), hit(3)),
         s5=refill("the faithful queue at the door", "votive_bearer", 18, 18))
champion("beyond:moxie",
         s1=dusk("The strongman takes a bow", body("ribbon_juggler"), mend(4)),
         s5=at("Hush falls over the ring", freeze),
         s6=on("ally_strikes_nexus", "the crowd roars", team(1, 1)),
         s3=refill("the circus hires in every town", "ribbon_juggler"))
champion("expansion1:dominy",
         s5=dusk("The ox drags the next stone in", body("quarry_ox")),
         s6=at("A steady hand", mend(4), team(0, 2)),
         s1=refill("the quarry sends more stone", "quarry_ox", 18, 18))
champion("beyond:vellka",
         s1=dusk("The night shift", body("forge_golem"), mend(4)),
         s3=at("Scaffolding up", team(1, 1), hit(3)))
champion("beyond:pip_and_cinder",
         s5=dusk("Big brother watches the nest", body("eldest_brother")),
         s1=at("Curled up together", mend(4), team(1, 2, "drake")),
         s6=on("enemy_attacks", "hands off the eggs", back(3)))
champion("expansion1:mabyn",
         s3=dusk("One more by lamplight", body("bookbinder"), mend(4)),
         s6=at("Turn the page", team(1, 1), hit(3)))
champion("expansion1:merrit",
         s4=dusk("The badger comes out at dusk", body("twinwood_ranger"), mend(4)),
         s3=at("The whole wood is watching", dull(1), team(1, 1)))
champion("beyond:daigo",
         s5=dusk("The drummers answer", body("oni_taiko"), mend(4)),
         s6=at("You feel it in your chest", team(1, 2), hit(3)))
champion("beyond:nefrekka",
         s6=dusk("The queen's guard never sleeps", body("royal_guard_mummy"), mend(4)),
         s3=at("Sealed with her name", team(1, 1), freeze))
champion("expansion1:hilde",
         s5=dusk("The foreman counts heads", body("yard_foreman"), mend(4)),
         s3=at("Range found", hit(4), team(1, 2)),
         s6=at("The bolts are longer than they are", freeze))
champion("expansion1:vessa",
         s4=dusk("The nest hums", body("brood_queen"), mend(4)),
         s3=at("Webs across the path", freeze, team(1, 1)))
champion("beyond:barnaby",
         s1=dusk("The tamer cracks the whip", body("lion_tamer"), mend(4)),
         s5=at("They roar as one", dull(1), hit(2)))
champion("beyond:kessa",
         s3=dusk("The next batch is drained", body("gene_sculptor"), mend(4)),
         s6=at("Improved once more", team(1, 1), hit(3)))
champion("beyond:linnet",
         s1=dusk("She winds the last one up", body("puppeteer"), mend(4)),
         s3=refill("the workshop finds more thread", "marionette", 8, 8),
         s5=thick_walls("Every seam is sewn twice", 2),
         s6=at("The strings hold", team(2, 2)))
champion("beyond:grimwald",
         s3=dusk("One more on the ledge", body("bell_tower_guardian"), mend(4)),
         s5=at("Stone does not tire", team(1, 1), hit(2)))
champion("base:rhoswen",
         s3=dusk("The squire takes the last watch", body("undying_squire"), mend(4)),
         s6=at("Nothing gets past", freeze, team(1, 1)))
champion("astra_rev:orvanne",
         s5=dusk("The choir picks up the line", body("echo_of_the_vanguard"), mend(4)),
         s3=at("Heard twice, felt twice", hit(3), team(1, 1)))
champion("expansion1:raskol",
         s6=dusk("Somebody has mapped the pass", body("ice_cartographer"), mend(4)),
         s3=at("The ground heaves", freeze, team(1, 1)))
champion("voidwar:seralyth",
         s1=dusk("The choir hums inside the crystal", body("crystal_warden"), mend(4)),
         s3=at("A clear cut", hit(4), team(1, 2)),
         s6=at("Caught in the glass", freeze))
champion("hellbreak:sol",
         s1=dusk("The bouncer stays late", body("night_shift_hunter"), mend(4)),
         s6=at("Too slow by half", freeze))
champion("beyond:halden",
         s6=dusk("Security signs in", body("security_contractor"), mend(4)),
         s3=at("Product recall", hit(3), team(1, 1)))
champion("beyond:durga",
         s6=dusk("The armourer banks the fire", body("master_armourer"), mend(4)),
         s1=at("Hammered flat", hit(3), team(1, 1)))
champion("beyond:glimmerscale",
         s5=dusk("A guard for the vault", body("hoard_sentry"), mend(4)),
         s3=at("All that glitters", team(1, 1), hit(2)))
champion("beyond:vyrrith",
         s3=dusk("What you left behind stands up", body("skinshifter"), mend(4)),
         s5=at("Fresh skin", team(1, 1), hit(2)),
         s1=refill("old skins keep turning up", "cast_off_husk"))
champion("expansion1:caldera",
         s6=dusk("Embers glow in the dark", body("cinder_priest"), mend(4)),
         s5=at("Lava finds a way", sweep(2)))
champion("astra_rev:morvath",
         s5=dusk("A warden stops where it stands", body("stillness_warden"), mend(4)),
         s1=at("Nothing moves", freeze, team(1, 1)))
champion("beyond:kyo",
         s1=dusk("The seniors stay behind", body("psychic_senior"), mend(4)),
         s6=at("A headache for everybody", dull(1), team(1, 1)))
champion("beyond:nyx",
         s5=dusk("Another you is already online", body("mirror_frame"), mend(4)),
         s6=at("Lag spike", freeze, team(1, 1)),
         s1=refill("the backup finishes loading", "echo_android"))
champion("beyond:pike",
         s1=dusk("The lightning rod hums", body("stitched_brute"), mend(5)),
         s3=at("It lives, and it is cross", team(1, 2), hit(3)))
champion("beyond:takumi",
         s4=dusk("The ace lands in the dark", body("hangar_chief"), mend(4)),
         s6=at("Full power to the shields", team(2, 2), hit(3)))
champion("expansion1:garn",
         s4=dusk("Somebody keeps the forge in", body("hissing_forge_keeper"), mend(4)),
         s5=at("White heat", team(1, 1), hit(2)))
champion("expansion1:wynn",
         s1=refill("somebody deals a new shoe", "high_roller"),
         s6=dusk("Double or nothing", body("bonecaster_apprentice"), mend(4)))
champion("voidwar:gorvax",
         s3=dusk("The shell closes", body("shell_mother"), mend(4)),
         s6=at("Shell on shell", team(2, 2), hit(3)))
champion("expansion1:morel",
         s1=dusk("It grew while you were talking", body("shelf_fungus_knight"), mend(4)),
         s3=at("Everything is a little rotten", dull(1), team(1, 1)),
         s4=at("Roots round their boots", freeze))
champion("expansion1:nim",
         s6=dusk("A pupil stays after class", body("kiln_tutor"), mend(5)),
         s3=at("Fired twice", team(1, 1), hit(2)))
champion("expansion1:ondine",
         s6=dusk("Something in jar nine opens its eyes", body("acid_spitter"), mend(4)),
         s3=at("A stronger mixture", team(1, 2), hit(4)))
champion("beyond:grenna",
         s3=dusk("The slope settles", body("cracked_colossus"), mend(4)),
         s5=at("Bedrock", team(1, 1), hit(2)))
champion("astra_elight:lumen",
         s3=dusk("Lights out, but one", body("lamplighter"), mend(4)),
         s6=at("No shadow long enough", freeze, team(1, 1)))
champion("expansion1:agathe",
         s5=dusk("They always come back to her", body("wisp_herder"), mend(4)),
         s6=at("Lost in the reeds", dull(1), team(1, 1)))
champion("expansion1:orsolya",
         s3=dusk("One more pair of hands", body("hammer_twin"), mend(4)),
         s6=at("In step", team(1, 2), hit(2)))
champion("expansion1:sigrun",
         s1=dusk("The ravens settle", body("ice_reader_novice"), mend(4)),
         s3=at("You knew it would trip", freeze, team(1, 1)))
champion("beyond:ines",
         s4=dusk("Lie still, this won't hurt", body("nurse_unit"), mend(5)),
         s5=at("Second generation parts", team(1, 1), hit(2)))
champion("beyond:mirthmaker",
         s6=dusk("Somebody turns the key again", body("jack_in_the_box"), mend(4)),
         s5=at("Playtime", team(1, 1), hit(2)))
champion("astra_elight:mirabel",
         s6=refill("the road brings more of them", "almoner"),
         s4=dusk("Room by the fire", body("almoner"), mend(3)))
champion("beyond:tokiko",
         s3=dusk("You have all the time in the world", mend(6), body("clock_tower_keeper")),
         s6=at("Hold that second", freeze))
champion("expansion1:ebba",
         s3=dusk("The levy sleeps in the hall", body("militia_captain"), mend(4)),
         s6=at("Stand together", team(1, 1), hit(2)))
champion("expansion1:severine",
         s5=refill("there is always another debtor", "debt_collector"),
         s6=dusk("Collected in person", body("debt_collector"), mend(2)))
champion("expansion1:twins",
         s1=dusk("The hall bars its doors", mend(4), body("twinholt_squire")),
         s3=refill("both villages send more", "twinholt_squire", 8, 8))
champion("voidwar:orion",
         s3=dusk("The heavy one walks in", body("graviton_shieldbearer"), mend(4)),
         s6=at("Everything weighs double", dull(1), team(1, 1)))
champion("beyond:aisling",
         s6=dusk("They sing you home", body("graveyard_mourner"), mend(4)),
         s5=at("A voice behind them", freeze, team(1, 0)))
champion("beyond:ashenti",
         s5=dusk("The dunes have moved", body("sandstorm_sorceress"), mend(4)),
         s3=at("Eyes full of sand", dull(1)))
champion("beyond:aunee",
         s6=dusk("A glow over the hill", body("radiant_pilgrim"), mend(4)),
         s3=at("Too bright to look at", freeze, team(1, 1)))
champion("base:tamsin",
         s5=dusk("One more on the bench", body("clockwork_sharpshooter"), mend(5)),
         s3=at("Revision two", team(1, 2), hit(3)),
         s6=at("A spanner in the works", freeze))
champion("astra_rev:kethra",
         s4=dusk("Both pans come to rest", mend(5), body("scalebearer")),
         s1=at("What you owe", hit(3), team(1, 1)))
champion("beyond:hinako",
         s3=dusk("A candle in the old shrine", body("old_shrine_keeper"), mend(4)),
         s1=refill("the club takes new members", "sparring_partner", 8, 8))
champion("base:anselm",
         s1=dusk("The tide comes in", body("tide_courier"), mend(5)),
         s4=at("Homeward wind", team(1, 1), hit(2)))
champion("beyond:ysra",
         s3=dusk("Embers in the nest", body("ember_drake"), mend(4)),
         s6=at("Breathe out", sweep(1), team(1, 1)))
champion("beyond:takharu",
         s6=dusk("The sand crawls", body("beetle_priest"), mend(5)),
         s3=at("Round and round it goes", team(1, 1), hit(2)))
champion("expansion1:maelis",
         s3=dusk("A lantern, then no lantern", body("hooded_smuggler"), mend(5)),
         s5=at("They swing at fog", dull(1)))
champion("expansion1:wenna",
         s6=dusk("Don't wake it", body("snowfield_decoy"), mend(5)),
         s3=at("Hold your breath", freeze, team(1, 1)))
champion("expansion1:teodric",
         s3=dusk("The gate is polished every evening", body("mirror_initiate"), mend(5)),
         s4=at("Look at yourself", hit(3), team(1, 1)))
champion("voidwar:ostrag",
         s5=dusk("Hot meals behind the wall", body("field_medic"), mend(5)),
         s3=at("Pressure up", team(1, 1), hit(2)))
champion("base:grask",
         s3=dusk("Someone still wants to fight", body("rage_drummer"), mend(4)),
         s1=refill("the warband never stops growing", "rage_drummer", 8, 8))
champion("beyond:haru",
         s1=dusk("They saved you a seat", body("club_captain"), mend(3)),
         s6=refill("a friend of a friend turns up", "club_captain", 8, 8))
champion("beyond:kaiden",
         s6=dusk("Patrol takes the late round", body("patrol_mech"), mend(4)),
         s3=refill("a spare squad reports in", "patrol_mech", 8, 8))
champion("beyond:kestrel",
         s3=dusk("Straps checked, bellies full", body("harness_maker"), mend(5)),
         s5=at("Out of the sun", team(1, 1), hit(2)))
champion("astra_torment:brask",
         s6=dusk("He wipes the blade", body("cell_torturer"), mend(5)),
         s4=at("Heads down", dull(1)))
champion("beyond:ragna",
         s3=dusk("A hill you had not noticed gets up", body("mountain_sling"), mend(5)),
         s6=at("Bigger rocks", team(1, 1), hit(2)))
champion("expansion1:ivo",
         s3=dusk("The boiler ticks as it cools", body("pressure_trooper"), mend(5)),
         s6=at("Steam in their eyes", dull(1)),
         s5=refill("the next train brings a crew", "pressure_trooper", 14, 14))
champion("expansion1:livia",
         s1=dusk("The books balance", body("vault_guard"), mend(4)),
         s6=at("A fine for loitering", hit(2), team(1, 0)))
champion("expansion1:brynja",
         s4=dusk("The last song is a soft one", body("saga_singer"), mend(5)),
         s3=at("They will sing about this", team(1, 1), hit(2)))
champion("expansion1:fen",
         s1=dusk("A nose at the door", body("village_dog"), mend(5)),
         s3=at("Good girl", team(1, 1), hit(2)))
champion("voidwar:nethryx",
         s3=dusk("A thought that is not yours", body("thrall_herder"), mend(5)),
         s1=at("Think slower", dull(1)))
champion("forgotten:juleth",
         s4=dusk("One last wipe", body("strict_aunt"), mend(5)),
         s1=at("Not on her clean floor", hit(3), team(1, 1)),
         s6=refill("half the street comes to help", "house_proud_neighbour"))
champion("voidwar:vaelkor",
         s4=dusk("A door closes behind you", body("riftblade_initiate"), mend(5)),
         s6=at("Between two heartbeats", team(1, 1), hit(2)))
champion("hellbreak:rhea",
         s5=dusk("Rain on the roof", body("puddle_vaulter"), mend(5)),
         s1=at("A crack of thunder", freeze))
champion("hellbreak:teo",
         s3=dusk("One more under the bonnet", body("garage_tinkerer"), mend(5)),
         s6=at("Top gear", team(1, 1), hit(2)))
champion("beyond:ada",
         s3=dusk("Boots up on the porch", body("tin_star_deputy"), mend(5)),
         s1=at("Drop it", freeze),
         s6=refill("riders join the posse", "tin_star_deputy", 18, 18))
champion("beyond:koharu",
         s3=dusk("Cool down, stretch, laugh", body("track_captain"), mend(3)),
         s6=refill("the whole year signs up", "track_captain", 8, 8))
champion("base:ysolde",
         s3=dusk("The fire is a small blue one", body("snowbound_seer"), mend(5)),
         s5=at("Frozen to the spot", freeze))
champion("astra_rev:null",
         s4=dusk("Less of everything but you", body("silence_acolyte"), mend(5)),
         s1=at("Forgotten mid-swing", dull(1)))
champion("beyond:mereku",
         s3=dusk("The jars are counted", body("canopic_jar_bearer"), mend(4)),
         s6=at("Weighed and wrapped", team(1, 1), hit(2)))
champion("astra_elight:benedikt",
         s5=dusk("The anvil is blessed again", body("armourer_of_the_order"), mend(4)),
         s1=refill("the abbey sends novices", "abbey_squire", 8, 8))
champion("expansion1:aldric",
         s6=dusk("The flag stays up at night", body("dominion_herald"), mend(5)),
         s3=at("Shields front", team(1, 1), hit(2)))
champion("beyond:ottilie",
         s4=dusk("Tea for the departed", body("ghost_butler"), mend(4)),
         s1=at("The table lifts", team(1, 1), hit(2)),
         s6=refill("the dead have friends as well", "spirit_medium", 18, 18))
champion("expansion1:corisande",
         s3=dusk("A second plan under the first", body("pike_sergeant"), mend(5)),
         s6=at("Exactly where you wanted them", freeze),
         s5=refill("a third plan turns up", "war_planner", 18, 18))
champion("expansion1:sabine",
         s4=dusk("One more round of the floor", body("masked_dancer"), mend(5)),
         s6=at("May I have this one?", freeze),
         s1=refill("another carriage arrives", "masked_dancer", 18, 18))
champion("expansion1:tharald",
         s3=dusk("The runes are read aloud", body("stone_circle_acolyte"), mend(5)),
         s4=at("An old line, cut deep", team(1, 1), hit(2)),
         s5=refill("more stones are found under the turf", "stone_circle_acolyte", 14, 14))
champion("expansion1:sola",
         s5=dusk("Watered by moonlight", body("grafted_hound"), mend(3)),
         s6=refill("the orchard drops more seed", "orchard_hound", 8, 8))
champion("expansion1:tessaly",
         s3=dusk("Nets out for the night", body("netmender"), mend(5)),
         s5=at("Pull", hit(2), team(1, 1)))
champion("forgotten:jalena",
         s4=dusk("Drinks at hers", body("concierge"), mend(5)),
         s6=at("A look across the room", freeze),
         s5=refill("she knows everybody", "stubborn_neighbour"))
champion("base:corvin",
         s1=dusk("He lights the last lantern himself", body("lantern_keeper"), mend(4)),
         s5=refill("the fen gives some back", "mourner", 8, 8))
champion("base:gorm",
         s1=dusk("Seconds", body("rot_hound"), mend(5)),
         s5=at("Room for more", team(1, 1), hit(2)))
champion("beyond:hosea",
         s5=dusk("The night train", body("track_layer"), mend(5)),
         s6=at("On time, for once", team(1, 1), hit(2)),
         s1=refill("the line reaches another town", "survey_crew"))
champion("astra_torment:ysgarde",
         s1=dusk("She has a list", body("bitter_courtier"), mend(3)),
         s3=refill("everybody she ever wronged signs up", "bitter_courtier", 8, 8))
champion("expansion1:wilmot",
         s6=dusk("A nap by the fire", body("patient_hermit"), mend(5)),
         s3=at("Any minute now", team(1, 1), hit(2)))
champion("forgotten:emberlyn",
         s1=dusk("Everybody home before dark", body("loyal_hound"), mend(5)),
         s5=at("Heel", freeze))
champion("base:oswin",
         s5=refill("the drowned bell calls more of them up", "drowned_bellringer"))

# The last six (round three): most of what beat them was the Long Night, whose Frostbite takes the Power out of an
# attack. What answers it is damage and healing that need no attack.
champion("expansion1:hilde", s1=at("Stones first, questions after", sweep(2), mend(4)))
champion("voidwar:seralyth", s5=at("Every facet burns", sweep(2), mend(4)))
champion("beyond:takumi", s5=at("Point defence online", sweep(2), mend(4)))
champion("beyond:pike", s2=at("He throws the switch", sweep(2), mend(4)))
champion("voidwar:gorvax", s5=at("Spit and seal", sweep(2), mend(4)))

# Six who stood at exactly 7.0 and had been left alone until everybody else was above it.
champion("astra_rev:azrakel",
         s6=at("The court files in", body("rev_guardian")),
         s5=dusk("Ash settles, wounds close", mend(4), team(1, 1, "herald")))
champion("astra_rev:ilyth",
         s4=at("Something hatches early", body("star_larva")),
         s5=dusk("The cradle rocks", mend(4), team(1, 1, "voidborn")))
champion("base:rosalind",
         s2=at("A voice joins in", body("duet_singer")),
         s5=dusk("The last note hangs", mend(4), team(1, 1)))
champion("beyond:calliope",
         s4=at("The night watch makes its rounds", body("pillow_fighter")),
         s2=dusk("Tucked in tight", mend(4), team(1, 1)))
champion("beyond:edmund",
         s3=at("The pack comes over the moor", body("black_moor_hound")),
         s6=dusk("They lick their wounds", mend(4), team(1, 1, "beast")))
champion("beyond:ozzie",
         s4=at("Fresh from the workbench", body("drone_mechanic")),
         s5=dusk("Back to the charging racks", mend(4), team(1, 1, "drone")))
