"""Every champion above 7, part 2: the champions whose own star set rated from 5.4 (Brask) to just under 7 (Dace), weakest
first. How and why: raise_a.py and raise_core.py.
"""
from star_dynamic.raise_core import *  # noqa: F401,F403

champion("astra_torment:brask",
         s2=at("The next in line picks up a hood", body("block_apprentice")),
         s5=on("ally_attacks", "no blade is dull today", it(2, 1), who="tormentor"),
         s3=at("Leather and iron", team(1, 1)))
champion("beyond:ottilie",
         s2=at("A client stays for good", body("spirit_medium")),
         s5=on("ally_attacks", "cold hands reach past it", it(2, 1), who="phantom"),
         s3=at("The candles burn higher", team(1, 1), mend(1)))
champion("forgotten:drystan",
         s2=at("Playground duty", body("school_crossing_warden")),
         s5=on("ally_attacks", "nobody messes with this class", it(2, 1), who="kin"),
         s3=at("Gold stars all round", team(1, 1)))
champion("forgotten:jalena",
         s2=at("A friend was just passing", body("stubborn_neighbour")),
         s5=on("ally_attacks", "she would like a word", pick_off(2), who="kin"),
         s3=at("Chin up, shoulders back", team(1, 2)))
champion("voidwar:aethurion",
         s2=at("A shard falls into line", body("orbiting_shard")),
         s5=on("ally_attacks", "sunlight with an edge", it(1, 1), pick_off(1), who="ascendant"),
         s3=at("Gilded and tempered", team(1, 1, "ascendant")))
champion("voidwar:gorvax",
         s2=at("The clutch moves up", body("acid_thrower")),
         s5=on("ally_attacks", "acid runs down the plates", pick_off(2), who="brood"),
         s4=at("Feeding makes them bold", team(1, 1, "brood")))
champion("beyond:brunhar",
         s2=at("The plains keep giving", body("plains_bison")),
         s5=on("ally_attacks", "hooves like hammers", it(1, 2), who="beast"),
         s4=at("Dust hides the herd", team(1, 1)))
champion("beyond:haru",
         s2=at("Someone new sits by the window", body("new_friend")),
         s5=on("ally_attacks", "they yell its name", it(1, 1), pick_off(2), who="student"),
         s4=at("Walk home together", team(1, 1)))
champion("beyond:sev",
         s2=at("Another node comes online", body("script_worm")),
         s5=on("ally_attacks", "the payload runs", pick_off(2), it(1, 0)),
         s4=at("Patched overnight", team(1, 2)))
champion("beyond:vellka",
         s2=at("The crane swings one in", body("rope_crew")),
         s5=on("ally_attacks", "loose stone falls ahead of it", pick_off(2)),
         s4=at("Mortar sets", team(1, 1)))
champion("beyond:vyrrith",
         s2=at("Something small is wearing its old skin", body("carrion_whelp")),
         s5=on("ally_attacks", "new claws, never used", it(2, 1), who="drake"),
         s4=at("Thicker every time", team(0, 2, "drake"), mend(1)))
champion("beyond:ysra",
         s2=at("A novice mounts up", body("flamecaller_novice")),
         s5=on("ally_attacks", "sparks catch in the scales", it(1, 1), who="drake"),
         s4=at("Warm wings", team(1, 1)))
champion("expansion1:ondine",
         s2=at("The vat spits one back out", body("vat_intern")),
         s5=on("ally_attacks", "acid first, questions later", pick_off(2), it(1, 0)),
         s4=at("Fresh stitches", team(1, 1), mend(1)))
champion("astra_elight:elight_aurelian",
         s2=at("Dawn sends a cleric", body("dawn_cleric")),
         s5=on("ally_attacks", "the sentence is light", pick_off(2), who="templar"),
         s4=at("The court stands as one", team(1, 1)))
champion("astra_torment:dreadmaw",
         s2=at("A pup answers the howl", body("whimpering_cur")),
         s5=on("ally_attacks", "the dark bites with it", it(1, 1), pick_off(1), who="beast"),
         s4=at("Fur stands on end", team(1, 1)))
champion("base:ilse",
         s2=at("Someone else is up this early", body("dawn_novice")),
         s5=on("ally_attacks", "the sun is in their eyes", it(2, 1), who="monk"),
         s3=at("Morning prayers", team(1, 2)))
champion("beyond:hosea",
         s2=at("A surveyor waves from the ridge", body("survey_crew")),
         s5=on("ally_attacks", "full steam", it(2, 1), who="outlaw"),
         s4=at("Coal for everybody", team(1, 1)))
champion("beyond:morwen",
         s2=at("A courtier rises at dusk", body("nightborn_courtier")),
         s5=on("ally_attacks", "teeth before manners", it(1, 1), pick_off(1), who="phantom"),
         s3=at("Old blood, young again", team(1, 1)))
champion("expansion1:merrit",
         s2=at("A caller whistles from the path", body("kin_caller")),
         s5=on("ally_attacks", "every bird screams at once", pick_off(2)),
         s4=at("Acorns for all", team(1, 2)))
champion("voidwar:nethryx",
         s2=at("A drone hums into place", body("synapse_drone")),
         s5=on("ally_attacks", "one mind behind every claw", it(1, 1), pick_off(1), who="brood"),
         s4=at("The link deepens", team(1, 1)))
champion("astra_elight:celestine",
         s2=at("A bearer kneels with the flask", body("chrism_bearer")),
         s5=on("ally_attacks", "oil and candlelight", it(2, 1), who="templar"),
         s4=at("Every forehead gets a cross", team(1, 1), mend(1)))
champion("base:gorm",
         s2=at("A herder brings the next course", body("morsel_herder")),
         s5=at("Crumbs for the rest", team(1, 1)),
         s4=on("ally_attacks", "something else is chewing", pick_off(2)))
champion("beyond:moxie",
         s2=at("Roll up, roll up", body("candy_floss_vendor")),
         s5=on("ally_attacks", "confetti in the eyes", pick_off(2), who="performer"),
         s4=at("Sugar rush", team(1, 1)))
champion("beyond:takumi",
         s2=at("The hangar crew runs out", body("deck_mechanic")),
         s5=on("ally_attacks", "missiles away", hit(2), who="mecha"),
         s3=at("Bolts tightened, visors down", team(1, 1, "mecha")))
champion("beyond:tiko",
         s2=at("Somebody wants to play", body("playground_friend")),
         s5=on("ally_attacks", "whoops, big foot", pick_off(2)),
         s4=at("Finish your greens", team(1, 1)))
champion("expansion1:livia",
         s2=at("The levy pays for boots", body("tax_collector")),
         s5=on("ally_attacks", "every arrow is accounted for", pick_off(2), who="soldier"),
         s4=at("A small dividend", team(1, 1), mend(1)))
champion("expansion1:teodric",
         s2=at("An acolyte polishes the glass", body("silver_acolyte")),
         s5=on("ally_attacks", "its own reflection strikes first", hit(2), who="monk"),
         s4=at("Silver and patience", team(1, 1)))
champion("astra_rev:morvath",
         s2=at("A monk forgets to breathe", body("void_monk")),
         s5=on("ally_attacks", "the cold goes ahead", it(1, 1), who="voidborn"),
         s4=at("Only the still remain", team(1, 1, "voidborn"), mend(1)))
champion("beyond:ada",
         s2=at("Word gets round town", body("tracker_hound")),
         s5=on("ally_attacks", "hands where I can see them", it(1, 1), who="lawman"),
         s4=at("Coffee and cartridges", team(1, 1)))
champion("beyond:gaurok",
         s2=at("The slope coughs up a stone", body("echoing_crag")),
         s5=on("ally_attacks", "its shout has teeth", pick_off(2), who="elemental"),
         s4=at("Lava in the veins", team(1, 1)))
champion("beyond:hrafa",
         s2=at("A herald runs before the storm", body("thunder_herald")),
         s5=at("The air smells of rain", team(1, 1)),
         s3=on("enemy_attacks", "lightning finds metal", back(2)))
champion("beyond:linnet",
         s2=at("Lights on in the workshop", body("doll_collector")),
         s5=on("ally_attacks", "pins and needles", pick_off(2), who="phantom"),
         s4=at("Mended by candlelight", team(1, 2)))
champion("hellbreak:vaultmaw",
         s2=at("Someone works off the interest", body("coin_eyed_clerk")),
         s5=on("ally_attacks", "collection day", it(1, 1), pick_off(1), who="fiend"),
         s4=at("Bonuses are paid", team(1, 2)))
champion("voidwar:orion",
         s2=at("A tether goes taut", body("tether_drone")),
         s5=on("ally_attacks", "it falls sideways into them", it(2, 1), who="covenant"),
         s4=at("Plates lock", team(1, 1, "covenant")))
champion("base:kaito",
         s2=at("A traveller shares the road", body("sky_monk")),
         s5=on("ally_attacks", "palm, elbow, knee", it(1, 1), pick_off(2), who="monk"),
         s3=at("Morning forms", team(1, 1)))
champion("beyond:quorra",
         s2=at("A keeper wheels in the next tank", body("specimen_keeper")),
         s5=on("ally_attacks", "hold still, please", pick_off(2)),
         s4=at("Shields at full", team(1, 2)))
champion("expansion1:annis",
         s2=at("A hag rises to listen", body("whispering_hag")),
         s5=on("ally_attacks", "black water climbs with it", it(1, 1), pick_off(1)),
         s4=at("The mere is patient", team(1, 1), mend(1)))
champion("expansion1:corisande",
         s2=at("A decoy lights a second fire", body("decoy_captain")),
         s5=on("ally_attacks", "exactly as drawn on the map", it(2, 1)),
         s4=at("The plan has a page for this", team(1, 1), pick_off(2)))
champion("expansion1:orsolya",
         s2=at("A cousin came for the work", body("forge_cousin")),
         s5=on("ally_attacks", "two hammers, one beat", pick_off(2), who="smith"),
         s4=at("Supper for the crew", team(1, 1)))
champion("forgotten:jarek",
         s2=at("An apprentice carries the roll", body("apprentice_fitter")),
         s5=on("ally_attacks", "measured twice", it(2, 1), who="kin"),
         s3=at("A roof, a floor, a hot meal", team(1, 1)))
champion("hellbreak:velvetine",
         s2=at("The rope is lifted", body("velvet_rope_guard")),
         s5=on("ally_attacks", "the spotlight follows", it(2, 1), who="fiend"),
         s4=at("Another round for the house", team(1, 1)))
champion("voidwar:kaela",
         s2=at("A cadet falls in on your wing", body("jet_wing_cadet")),
         s5=on("ally_attacks", "guns, guns, guns", pick_off(2), who="covenant"),
         s4=at("Refuel and rearm", team(1, 1)))
champion("astra_elight:halvard",
         s2=at("The militia won't go home", body("oathsworn_militia")),
         s5=on("ally_attacks", "the banner is still up", it(1, 1), pick_off(1), who="templar"),
         s3=at("Bind it and stand", team(1, 1), mend(1)))
champion("base:varek",
         s2=at("A second takes their place", body("ashen_second")),
         s5=on("ally_attacks", "ash in the wind", pick_off(2), who="knight"),
         s4=at("A straight back", team(1, 1)))
champion("beyond:daigo",
         s2=at("A dancer finds the rhythm", body("drum_student")),
         s5=on("ally_attacks", "don", it(1, 1), who="samurai"),
         s4=at("The village claps along", team(1, 1)))
champion("expansion1:dain",
         s2=at("Another name for the list", body("sworn_rival")),
         s5=on("ally_attacks", "it has waited years for this", it(1, 1), who="knight"),
         s4=at("Spite keeps you warm", team(1, 1)))
champion("expansion1:mabyn",
         s2=at("A scholar opens the shutters", body("lantern_scholar")),
         s5=on("ally_attacks", "it is written so", it(2, 1), who="mage"),
         s4=on("ally_countdown_completes", "the ink jumps off the page", team(1, 1), pick_off(3)))
champion("expansion1:osbert",
         s2=at("A bill goes up on the wall", body("bill_poster")),
         s5=on("ally_attacks", "fresh paint, slippery floor", pick_off(2)),
         s4=at("A second coat", team(1, 1)))
champion("hellbreak:gorrow",
         s2=at("Tickets, please", body("ticket_inspector")),
         s5=on("ally_attacks", "the whistle screams", it(2, 1), who="fiend"),
         s4=at("Next stop", team(1, 1)))
champion("base:skarn",
         s2=at("A diver surfaces with something shiny", body("junkyard_tinkerer")),
         s5=on("ally_attacks", "bolts fly off", pick_off(2)),
         s4=at("Good as new, nearly", team(1, 1)))
champion("base:tibbet",
         s2=at("A piper comes down the lane", body("thistle_piper")),
         s5=on("ally_attacks", "prickles everywhere", pick_off(1), who="thistling"),
         s3=at("Dew on the thistles", team(1, 1)))
champion("beyond:grenna",
         s2=at("A chip off the mountain walks", body("shard_mother")),
         s5=on("ally_attacks", "splinters spray", pick_off(2), who="elemental"),
         s4=at("Stone sits closer", team(1, 1)))
champion("beyond:rangva",
         s2=at("The war drum calls one down", body("war_drum_drake")),
         s5=on("ally_attacks", "the clan dives behind it", it(1, 1), pick_off(1), who="drake"),
         s4=at("Meat for the brood", team(1, 1, "drake")))
champion("beyond:teremun",
         s2=at("A scribe steps out of the wall", body("tax_scribe")),
         s5=on("ally_attacks", "by royal seal", it(2, 1), who="mummy"),
         s3=at("The tribute is shared", team(1, 1)))
champion("expansion1:grenna",
         s2=at("Something green pushes through", body("seedling_druid")),
         s5=on("ally_attacks", "roots go on ahead", pick_off(2), who="treant"),
         s6=at("Rain on the canopy", team(1, 1), mend(1)))
champion("expansion1:maelis",
         s2=at("A shape in the fog raises a hand", body("greywater_spy")),
         s5=on("ally_attacks", "you hear it too late", it(2, 1), who="pirate"),
         s4=at("The fog rolls in", team(1, 1)))
champion("forgotten:emberlyn",
         s2=at("Another stray finds the door", body("sleepy_dachshund")),
         s5=on("ally_attacks", "good dog", it(2, 1), who="dog"),
         s4=at("Belly rubs", team(1, 1), mend(1)))
champion("astra_rev:unburdened",
         s2=at("A sage lets go of the rail", body("drifting_sage")),
         s5=on("ally_attacks", "its shadow lands first", pick_off(2), who="herald"),
         s4=at("Lighter still", team(1, 1)))
champion("beyond:hettie",
         s2=at("A satisfied customer comes back", body("tonic_taster")),
         s5=on("ally_attacks", "that's the good stuff", it(2, 1)),
         s4=at("One spoonful each", team(1, 1)))
champion("beyond:hinako",
         s2=at("Practice starts at six", body("cheer_squad")),
         s5=on("ally_attacks", "for her", it(1, 1), pick_off(1), who="student"),
         s3=at("She waves", team(1, 1)))
champion("beyond:kaiden",
         s2=at("A cadet salutes, badly", body("signal_cadet")),
         s5=on("ally_attacks", "the beam cuts wide", pick_off(2), who="student"),
         s4=at("City lights stay on", team(1, 1)))
champion("beyond:tsubaki",
         s2=at("A paper lantern grows feet", body("fox_lantern")),
         s5=on("ally_attacks", "sparks in its fur", it(1, 1), who="yokai"),
         s4=at("Rice and plum wine", team(1, 1), mend(1)))
champion("expansion1:fen",
         s2=at("Somebody follows the honey", body("berry_picker")),
         s5=on("ally_attacks", "Bramble taught it that", it(1, 1), pick_off(1)),
         s4=at("Supper on a stump", team(1, 1)))
champion("expansion1:hilde",
         s2=at("A rigger slides down the rope", body("gantry_rigger")),
         s5=on("ally_attacks", "covering shot", hit(2)),
         s4=at("Grease and good chain", team(1, 1)))
champion("base:corvin",
         s2=at("A keeper comes with a spade", body("corpse_lantern_bearer")),
         s5=on("ally_attacks", "mist grips their ankles", it(1, 1), pick_off(1), who="wraith"),
         s4=at("The fen remembers names", team(1, 1)))
champion("base:ysolde",
         s2=at("A thrall cracks free", body("rime_thrall")),
         s5=on("ally_attacks", "frost runs up the blade", it(2, 1), who="rimeborn"),
         s4=at("Black ice underfoot", team(1, 1)))
champion("beyond:abaket",
         s2=at("Something purrs behind the altar", body("tomb_kitten")),
         s5=on("ally_attacks", "all claws out", it(1, 1), who="beast"),
         s4=at("Cream in golden bowls", team(1, 1), mend(1)))
champion("beyond:silas",
         s2=at("A stranger buys a round", body("gun_hand")),
         s5=on("ally_attacks", "smoke and brass", pick_off(1), it(1, 0), who="outlaw"),
         s4=at("Clean guns, dry powder", team(1, 1)))
champion("expansion1:ebba",
         s2=at("The bell brings a wall guard", body("wall_guard")),
         s5=on("ally_attacks", "pitchforks and prayers", pick_off(2), who="soldier"),
         s4=at("Drill at dawn", team(1, 1)))
champion("expansion1:pascal",
         s2=at("A fiddler joins in", body("harbour_fiddler")),
         s5=on("ally_attacks", "in time with the chorus", it(1, 1), pick_off(1), who="pirate"),
         s3=at("Everybody knows this one", team(1, 1)))
champion("expansion1:vessa",
         s2=at("A warden guards the eggs", body("brood_warden")),
         s5=on("ally_attacks", "too many legs", pick_off(1), it(1, 0), who="broodling"),
         s4=at("Royal jelly", team(1, 1)))
champion("astra_elight:benedikt",
         s2=at("A squire carries the tongs", body("abbey_squire")),
         s5=on("ally_attacks", "holy sparks", it(1, 1), pick_off(1)),
         s3=at("Hammer, then hymn", team(1, 1)))
champion("astra_rev:thessilune",
         s2=at("Someone walks in on the ceiling", body("upside_sentinel")),
         s5=on("ally_attacks", "it strikes from below", it(1, 1), pick_off(1), who="voidborn"),
         s4=at("Up is where you say", team(1, 1)))
champion("beyond:koharu",
         s2=at("The next runner is warmed up", body("first_year_runner")),
         s5=on("ally_attacks", "a sprint finish", it(1, 1), pick_off(1), who="student"),
         s4=at("Water and oranges", team(1, 1)))
champion("beyond:warden",
         s2=at("A checkpoint unfolds itself", body("checkpoint_bot")),
         s5=on("ally_attacks", "target acquired", it(2, 0), pick_off(1), who="construct"),
         s4=at("Firmware update", team(1, 1, "construct")))
champion("expansion1:hrodna",
         s2=at("Somebody brought their own skulls", body("skull_collector")),
         s5=on("ally_attacks", "bones snap", it(1, 1), who="gladiator"),
         s4=at("Ale and bruises", team(1, 1)))
champion("voidwar:chronvel",
         s2=at("Yesterday lends you a guard", body("bronze_chronicler")),
         s5=on("ally_attacks", "it lands a second early", pick_off(2), who="ascendant"),
         s4=at("One more minute", team(1, 1)))
champion("voidwar:seralyth",
         s2=at("A seer steps out of the glass", body("turquoise_seer")),
         s5=on("ally_attacks", "light bends round it", it(1, 1), pick_off(1), who="ascendant"),
         s4=at("Facets catch the sun", team(1, 1)))
champion("beyond:gutterlamp",
         s2=at("Someone in the crowd steps up", body("smoke_ring_man")),
         s5=on("ally_attacks", "hot breath", it(1, 1), who="performer"),
         s4=at("Encore, encore", team(1, 1)))
champion("beyond:wren",
         s2=at("Dust on the horizon", body("wild_foal")),
         s5=on("ally_attacks", "the fence was never going to hold", pick_off(2), who="beast"),
         s4=at("Good grass, clean water", team(1, 1)))
champion("expansion1:aldric",
         s2=at("A pikeman steps up to the flag", body("iron_pikeman")),
         s5=on("ally_attacks", "for the Dominion", pick_off(2), who="soldier"),
         s4=at("Colours high", team(1, 1)))
champion("expansion1:brynja",
         s2=at("A harp from the longhouse", body("drum_skald")),
         s5=on("ally_attacks", "the verse has its name in it", it(1, 1), pick_off(1), who="rimeborn"),
         s4=at("Mead goes round", team(1, 1)))
champion("expansion1:ottavia",
         s2=at("The drum brings up the rear", body("legion_drummer")),
         s5=on("ally_attacks", "spears over the shields", pick_off(2), who="soldier"),
         s4=at("Dress the line", team(1, 1)))
champion("expansion1:wilmot",
         s2=at("Somebody brings the tea", body("tea_boy")),
         s5=on("ally_attacks", "worth the wait", it(2, 1)),
         s4=at("Good things come", team(1, 1), mend(1)))
champion("voidwar:xyra",
         s2=at("Threads knit into a body", body("creeping_mold")),
         s5=on("ally_attacks", "it sheds as it runs", it(1, 1), pick_off(1), who="brood"),
         s4=at("Warm and wet", team(1, 1)))
champion("beyond:ashenti",
         s2=at("A shape steps out of the storm", body("dune_wraith")),
         s5=on("ally_attacks", "sand in every joint", pick_off(2), who="mummy"),
         s4=at("Fresh linen", team(1, 1)))
champion("beyond:glimmerscale",
         s2=at("A whelp smells the gold", body("gold_hungry_whelp")),
         s5=on("ally_attacks", "coins rain down", pick_off(1), it(1, 1), who="drake"),
         s4=at("Polished daily", team(1, 1)))
champion("beyond:nnel",
         s2=at("Something new is finished cooking", body("splice_larva")),
         s5=on("ally_attacks", "a new limb, just in time", it(1, 1), pick_off(1), who="alien"),
         s4=at("Cells divide", team(1, 1)))
champion("expansion1:cyrene",
         s2=at("A witness takes the stand", body("oathbound_witness")),
         s5=on("ally_attacks", "objection overruled", it(1, 1), pick_off(1)),
         s4=at("Order in the court", team(1, 1)))
champion("expansion1:vosk",
         s2=at("A tinker reads the gauge", body("gauge_tinker")),
         s5=on("ally_attacks", "sparks off the rail", pick_off(2)),
         s4=at("Coolant for all", team(0, 2), mend(1)))
champion("forgotten:juleth",
         s2=at("A neighbour with strong opinions", body("house_proud_neighbour")),
         s5=on("ally_attacks", "mop first", it(1, 1), pick_off(1), who="kin"),
         s4=at("Lemon and vinegar", team(1, 1)))
champion("hellbreak:harrow",
         s2=at("A ranger unlocks the gate", body("park_ranger")),
         s5=on("ally_attacks", "the horn sounds", pick_off(2), who="fiend"),
         s4=at("Meat on the hook", team(1, 1)))
champion("base:nerra",
         s2=at("A cutthroat swims aboard", body("reef_cutthroat")),
         s5=on("ally_attacks", "spray in their eyes", it(1, 1), pick_off(1), who="pirate"),
         s4=at("Salt cures everything", team(1, 1)))
champion("beyond:brakka",
         s2=at("Someone climbs over the ropes", body("cage_scrapper")),
         s5=on("ally_attacks", "chrome knuckles", it(1, 1), who="cyborg"),
         s4=at("New plating", team(1, 1)))
champion("beyond:reiko",
         s2=at("A clerk brings the minutes", body("council_clerk")),
         s5=on("ally_attacks", "the motion carries", pick_off(2), who="student"),
         s4=at("All in favour", team(1, 1)))
champion("beyond:seskra",
         s2=at("Spores settle and stand", body("spore_drifter")),
         s5=on("ally_attacks", "it leaves something behind", pick_off(2)),
         s4=at("The nest is warm", team(1, 1)))
champion("beyond:vesper",
         s2=at("A brave volunteer", body("target_girl")),
         s5=on("ally_attacks", "never look at the other hand", it(1, 1), who="performer"),
         s4=at("Sharpened at midnight", team(1, 1)))
champion("expansion1:brea",
         s2=at("A setter comes back muddy", body("snare_setter")),
         s5=on("ally_attacks", "briars drag behind it", pick_off(2)),
         s4=at("Broth and bandages", team(1, 1)))
champion("expansion1:kesh",
         s2=at("A chanter picks up the beat", body("pit_drummer")),
         s5=on("ally_attacks", "on the one", it(1, 1), pick_off(1), who="gladiator"),
         s4=at("Stamp, stamp, clap", team(1, 1)))
champion("astra_torment:torment_king",
         s2=at("A tithe is paid in flesh", body("dread_tithe_taker")),
         s5=on("ally_attacks", "the crown watches", it(1, 1), pick_off(1), who="tormentor"),
         s3=at("His word holds them up", team(1, 1)))
champion("base:hesper",
         s2=at("A keeper climbs the mast", body("lightning_rod_keeper")),
         s5=on("ally_attacks", "blue fire on the blades", it(2, 1), who="deepkin"),
         s4=at("Hair stands on end", team(1, 1)))
champion("beyond:kenzo",
         s2=at("A keeper sets down the shears", body("bonsai_keeper")),
         s5=on("ally_attacks", "a clean cut", pick_off(2)),
         s4=at("Morning watering", team(1, 1)))
champion("beyond:kuroha",
         s2=at("A tile shifts on the roof", body("smoke_runner")),
         s5=on("ally_attacks", "from the one place nobody watched", it(1, 1), who="samurai"),
         s4=at("Black silk, soft steps", team(1, 1)))
champion("beyond:odessa",
         s2=at("The basket lid moves", body("sidewinder")),
         s5=on("ally_attacks", "two small holes", it(1, 1), pick_off(1), who="beast"),
         s4=at("Warm rocks", team(1, 1)))
champion("beyond:oxx",
         s2=at("A grazer drifts in", body("star_grazer")),
         s5=on("ally_attacks", "it opens far too wide", it(1, 1), pick_off(1), who="alien"),
         s4=at("Leftovers", team(1, 1)))
champion("beyond:tilda",
         s2=at("Somebody bounces in", body("springboard_tumbler")),
         s5=on("ally_attacks", "feet first", pick_off(2), who="performer"),
         s4=at("Stretch and chalk", team(1, 1)))
champion("base:liesl",
         s2=at("The loom weaves itself a helper", body("loom_sprite")),
         s5=on("ally_attacks", "threads trip them", it(1, 1), pick_off(1)),
         s4=at("Double stitched", team(1, 1)))
champion("base:vesna",
         s2=at("Ash gathers into a scribe", body("cinder_scribe")),
         s5=on("ally_attacks", "soot and sparks", it(2, 1)),
         s3=at("The embers stay lit", team(1, 1)))
champion("beyond:nebkhet",
         s2=at("A mason signs on", body("stone_mason")),
         s5=on("ally_attacks", "the ground gives way under them", pick_off(2), who="sentinel"),
         s4=at("Another course of stone", team(1, 1)))
champion("beyond:nyx",
         s2=at("A courier logs in", body("android_courier")),
         s5=on("ally_attacks", "perfect timing, every unit", it(1, 1), who="synth"),
         s4=at("Backup complete", team(1, 1)))
champion("expansion1:aurick",
         s2=at("A soloist clears his pipes", body("deck_hummer")),
         s5=on("ally_attacks", "a low note, felt in the ribs", pick_off(2), who="pirate"),
         s4=at("From the top", team(1, 1)))
champion("expansion1:dace",
         s2=at("Someone pulls up a chair", body("fan_dancer")),
         s5=on("ally_attacks", "an ace up the sleeve", it(1, 1), pick_off(1), who="gladiator"),
         s4=at("Shuffle, breathe", team(1, 1)))
