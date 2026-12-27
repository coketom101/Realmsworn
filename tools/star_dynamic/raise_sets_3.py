"""Every champion above 7, the spare star sets, part 3: the rest of Expansion 1, The Forgotten One, The Hellbreak and The
Void War. How: raise_sets_1.py and raise_core.py.
"""
from star_dynamic.raise_core import *  # noqa: F401,F403

# ---------- Expansion 1, second half ----------
spare("expansion1:vosk", 2,
      s3=at("A tinkerer runs in, not out", body("gauge_tinker")),
      s4=dusk("Another valve, another volunteer", body("gauge_tinker"), mend(5)),
      s2=at("Third time round", hit(3)),
      s6=on("ally_attacks", "steam escapes", pick_off(1)))
spare("expansion1:vosk", 3,
      s4=at("Someone to hold the oil can", body("gauge_tinker")),
      s3=dusk("It purrs all night", body("gauge_tinker"), mend(5)),
      s2=at("Running smoothly", team(2, 1)),
      s6=on("ally_attacks", "all the way to the coast", pick_off(1)))
spare("expansion1:ilvane", 2,
      s3=at("A herald of better weather", body("cloud_herald")),
      s4=dusk("Clear in the middle", mend(4), team(1, 1)))
spare("expansion1:ilvane", 3,
      s4=at("A dancer in the open field", body("storm_acolyte")),
      s3=dusk("The rain moves on", mend(4), team(1, 1)))
spare("expansion1:selka", 3,
      s4=at("A guide who knows the way home", body("astral_guide")),
      s3=dusk("She leaves a light on", mend(4), team(1, 1)),
      s2=at("One falls the wrong way", pick_off(3)))
spare("expansion1:teodric", 3,
      s4=at("A pupil on each side", body("mirror_initiate")),
      s2=dusk("They agree about supper", mend(4), team(1, 1)),
      s3=at("The other one swings first", hit(3)))
spare("expansion1:grenna", 2,
      s4=at("Something green in the leaves", body("seedling_druid")),
      s3=dusk("Rent is paid", mend(4), team(1, 1)))
spare("expansion1:fen", 2,
      s4=at("A dog who respects him", body("village_dog")),
      s3=dusk("Honey, bread, more honey", mend(3), best(2, 2)))
spare("expansion1:morel", 3,
      s4=at("A piece of it stands guard", body("toadstool_guard")),
      s3=dusk("Four hundred and one acres", mend(4), team(1, 1)))
spare("expansion1:sabeth", 2,
      s4=at("A second voice for the chant", body("chanting_witch")),
      s2=dusk("Snuffed with two fingers", mend(4), team(1, 1)))
spare("expansion1:sabeth", 3,
      s4=at("Something stays inside the line", body("bog_hag")),
      s2=dusk("The circle is swept", mend(4), team(1, 1)))
spare("expansion1:mordecai", 2,
      s3=at("A clerk to witness it", body("archive_clerk")),
      s2=dusk("Signed, sealed, shelved", mend(4), team(1, 1)),
      s1=at("Page forty, small print", pick_off(3)))
spare("expansion1:mordecai", 3,
      s4=at("It learned to walk", body("archive_clerk")),
      s3=dusk("Blotted", mend(3), team(1, 1)))
spare("expansion1:marisol", 2,
      s4=at("Something is left on the sand", body("shell_priestess")),
      s2=dusk("The tide goes out", mend(4), team(1, 1)))
spare("expansion1:marisol", 3,
      s4=at("A diver breaks the surface", body("salt_warden")),
      s3=dusk("Breathe in, breathe out", mend(4), team(1, 1)))
spare("expansion1:wrack", 3,
      s4=at("A partner in the business", body("barnacle_brute")),
      s3=dusk("Dry it out and price it", mend(4), team(1, 1)))
spare("expansion1:thyra", 3,
      s4=at("Someone was awake already", body("deep_ice_chorister")),
      s3=dusk("Five more minutes", mend(4), team(1, 1)))
spare("expansion1:brea", 2,
      s3=at("Present, says the mud", body("snare_setter")),
      s2=dusk("She closes the register", mend(4), team(1, 1)),
      s4=on("ally_dies", "marked absent", pick_off(2)))
spare("expansion1:cosimo", 2,
      s3=at("A watchman looks the other way", body("bought_watchman")),
      s4=dusk("Goodnight, neighbour", mend(3), team(1, 1)))
spare("expansion1:cosimo", 3,
      s3=at("Cousin, meet cousin", body("hired_blades")),
      s4=dusk("Sunday lunch", mend(3), team(1, 1)))
spare("expansion1:cyrene", 3,
      s4=at("A witness to the change", body("oathbound_witness")),
      s2=dusk("Ink dries, law stands", mend(4), team(1, 1)),
      s1=at("Paragraph two is a sword", pick_off(3)))
spare("expansion1:eirlys", 3,
      s4=at("A guard behind the chair", body("granite_courtier")),
      s3=dusk("Nobody asks her to move", mend(4), team(1, 1)))
spare("expansion1:halja", 3,
      s1=at("A hound finds the path", body("keepers_hound")),
      s3=dusk("Camp, on the wrong side", mend(4), team(1, 1)))
spare("expansion1:hettle", 2,
      s3=at("Something eats its way up", body("bog_beetle")),
      s4=dusk("Turned over with a fork", mend(3), team(1, 1)))
spare("expansion1:hettle", 3,
      s4=at("The bramble wakes up too", body("bramble_pup")),
      s3=dusk("Dew", mend(4), team(1, 1)))
spare("expansion1:hilde", 2,
      s4=at("Somebody reloads", body("gantry_rigger")),
      s3=dusk("Will is fine", mend(4), team(1, 1)))
spare("expansion1:hilde", 3,
      s4=at("The foreman lives upstairs", body("yard_foreman")),
      s3=dusk("The leak is somebody's job", mend(4), team(1, 1)))
spare("expansion1:ilyo", 2,
      s4=at("Another pupil, another bucket", body("still_water_disciple")),
      s3=dusk("Tea for both sides", mend(4), team(1, 2)),
      s1=on("ally_blocks", "thank you", back(3)))
spare("expansion1:ivo", 2,
      s4=at("A tenor from the coal store", body("stoker_sergeant")),
      s3=dusk("The low note holds", mend(3), team(1, 1)))
spare("expansion1:ivo", 3,
      s4=at("Someone feeds the second one", body("pressure_trooper")),
      s3=dusk("Both of them ticking", mend(4), team(1, 1)),
      s2=at("Twice the steam", hit(3)))
spare("expansion1:kragmaw", 2,
      s4=at("Something hopes for scraps", body("causeway_stalker")),
      s3=dusk("He picks his teeth", mend(4), best(2, 2)))
spare("expansion1:mabyn", 3,
      s1=at("Once upon a time", body("lantern_scholar")),
      s3=dusk("And then to bed", mend(4), team(1, 1)),
      s2=at("The wolf was not so big", pick_off(3)))
spare("expansion1:maelis", 2,
      s4=at("A friend with a lantern", body("greywater_spy")),
      s3=dusk("The harbour goes dark", mend(4), team(1, 1)),
      s1=at("Mind the rocks", pick_off(3)))
spare("expansion1:maelis", 3,
      s3=at("That was not the cook", body("hooded_smuggler")),
      s2=dusk("Masks off, purses out", mend(4), team(1, 1)),
      s4=on("ally_attacks", "whose hand was that", it(2, 0)))
spare("expansion1:merrit", 2,
      s4=at("Someone small is behind her", body("kin_caller")),
      s2=dusk("One ear up", mend(4), team(1, 1)),
      s1=on("ally_blocks", "that was the rule", back(3)))
spare("expansion1:merrit", 3,
      s4=at("Who gave him sugar", body("kin_caller")),
      s3=dusk("They crash all at once", mend(4), team(1, 1)))
spare("expansion1:odran", 3,
      s3=at("A runner keeps his distance", body("grey_runner")),
      s2=dusk("He says no again", mend(4), team(1, 1)))
spare("expansion1:ondine", 2,
      s3=at("An intern with a mop", body("vat_intern")),
      s2=dusk("Still rising", mend(4), team(1, 1)),
      s1=on("ally_attacks", "it splashes", pick_off(1)))
spare("expansion1:ondine", 3,
      s1=at("Somebody volunteers to stir", body("acid_spitter")),
      s4=dusk("Found the bucket", mend(4), team(1, 1)))
spare("expansion1:orsolya", 2,
      s4=at("Imre brings help", body("hammer_twin")),
      s3=dusk("The grudge is kept warm", mend(5), team(1, 1)),
      s2=at("Mind the drip", hit(3)))
spare("expansion1:orsolya", 3,
      s3=at("A cousin who can cook", body("forge_cousin")),
      s2=dusk("Bread, eventually", mend(4), team(1, 1)))
spare("expansion1:ottoline", 2,
      s4=at("A warden with thick gloves", body("blast_warden")),
      s2=dusk("Still not ticking", mend(4), team(1, 1)),
      s3=on("ally_blocks", "now it ticks", back(3)))
spare("expansion1:pascal", 3,
      s4=at("A fiddler jumps after him", body("harbour_fiddler")),
      s3=dusk("One more encore", mend(4), team(1, 1)))
spare("expansion1:raskol", 2,
      s4=at("Someone tries to map it", body("ice_cartographer")),
      s1=dusk("A foot further", mend(4), team(1, 1)))
spare("expansion1:sorrel", 2,
      s3=at("Something in the herb bed bites", body("fen_viper")),
      s4=dusk("A spoonful before bed", mend(4), team(1, 1)))
spare("expansion1:sorrel", 3,
      s4=at("The hedge has teeth", body("fen_viper")),
      s3=dusk("Thorns out, boots off", mend(4), team(1, 1)))
spare("expansion1:wendell", 2,
      s3=at("The other one brings tea", body("the_other_gardener")),
      s1=dusk("He listens to the end", mend(3), team(1, 1)))
spare("expansion1:wendell", 3,
      s1=at("A gardener rolls up his sleeves", body("the_other_gardener")),
      s3=dusk("The dog is fine", mend(5), team(1, 1)),
      s4=at("He would like an answer", hit(3)))
spare("expansion1:wilmot", 3,
      s4=at("Someone waters the big one", body("patient_hermit")),
      s3=dusk("Good night, garden", mend(4), team(1, 1)))
spare("expansion1:wynn", 2,
      s3=at("A banker who does not blink", body("house_banker")),
      s2=dusk("Up the other sleeve", mend(5), team(1, 1)),
      s4=on("ally_attacks", "queen takes all", pick_off(2)))
spare("expansion1:wynn", 3,
      s4=at("Somebody believes in her", body("bonecaster_apprentice")),
      s2=dusk("She found another coin", mend(4), team(1, 1)),
      s3=on("ally_attacks", "all of it, on this one", it(2, 1)))
spare("expansion1:twins", 3,
      s3=at("A squire brings him breakfast", body("twinholt_squire")),
      s4=dusk("Still there", mend(5), team(1, 2)),
      s2=at("Go round", body("hunt_sworn_ranger")),
      s1=on("ally_blocks", "no", back(3)))
spare("expansion1:orrin", 3,
      s4=at("It brought a chaperone", body("greyhollow_sentinel")),
      s3=dusk("It wipes its feet", mend(3), team(1, 1)))
spare("expansion1:severine", 2,
      s4=at("Someone pays in service", body("debt_collector")),
      s1=dusk("Your shadow is late home", mend(4), team(1, 1)))
spare("expansion1:severine", 3,
      s3=at("A witness to the promise", body("market_witch")),
      s4=dusk("She sits down", mend(4), team(1, 1)))
spare("expansion1:nim", 3,
      s1=at("A tutor made of the same clay", body("kiln_tutor")),
      s4=dusk("He grew a little", mend(5), team(1, 1)),
      s3=at("Lesson two", best(2, 2)))
spare("expansion1:sola", 3,
      s3=at("A hound with a bark problem", body("grafted_hound")),
      s4=dusk("Wax on the cuts", mend(4), team(1, 1)))
spare("expansion1:quenna", 2,
      s4=at("A marshal with a warm cell", body("greyhollow_sentinel")),
      s1=dusk("Everybody is still breathing", mend(4), team(1, 1)))
spare("expansion1:quenna", 3,
      s4=at("Hunter number ten", body("tracker_hound")),
      s3=dusk("They split the bread instead", mend(3), team(1, 1)))
spare("expansion1:juniper", 2,
      s4=at("Something else starts ticking", body("cogwork_dancer")),
      s3=dusk("Oil and a lullaby", mend(3), team(1, 1)))
spare("expansion1:juniper", 3,
      s3=at("One more pair of brass hands", body("gearwork_tinkerer")),
      s4=dusk("It is still not ten", mend(4), team(1, 1)))
spare("expansion1:gilda", 2,
      s4=at("A fitter with a mouthful of pins", body("apprentice_fitter")),
      s3=dusk("A veteran shows how it is worn", body("kitted_veteran"), mend(5)),
      s2=at("Year ten", best(3, 3)),
      s5=at("Polished and pointed", hit(2)))
spare("expansion1:gilda", 3,
      s3=at("Somebody holds the whetstone", body("fitting_apprentice")),
      s4=dusk("The sergeant wants a sharp hat", body("armoury_sergeant"), mend(5)),
      s2=at("Sharpened again", team(2, 1)),
      s6=on("ally_attacks", "ladle first", pick_off(2)))
spare("expansion1:peregrine", 2,
      s1=at("A seller with an honest face", body("charm_seller")),
      s4=dusk("The stitches hold", mend(4), team(1, 1)),
      s3=at("A mirror breaks somewhere", hit(3)))
spare("expansion1:agathe", 2,
      s3=at("A shepherd of small lights", body("wisp_shepherd")),
      s2=dusk("The bell under the water", mend(4), team(1, 1)),
      s4=at("Come down and see", pick_off(3)))
spare("expansion1:agathe", 3,
      s4=at("A light that knows the way", body("wisp_herder")),
      s3=dusk("The tree again", mend(4), team(1, 1)))
spare("expansion1:wenna", 2,
      s3=at("Nothing to see up there", body("snowfield_decoy")),
      s1=dusk("A sentry, very quiet", body("hush_sentry"), mend(5)),
      s4=on("ally_attacks", "not a sound", it(2, 1)))
spare("expansion1:wenna", 3,
      s1=at("Somebody brought a trombone", body("hush_sentry")),
      s2=dusk("The echo takes a bow", mend(5), team(1, 1)),
      s4=at("Ding", hit(3)),
      s3=at("Dong", body("snowfield_decoy")))
spare("expansion1:corisande", 2,
      s4=at("The gate has a guard after all", body("pike_sergeant")),
      s2=dusk("She turns the page", mend(4), team(1, 1)),
      s1=at("As planned", pick_off(3)))
spare("expansion1:corisande", 3,
      s1=at("The baker makes sergeant", body("pike_sergeant")),
      s3=dusk("The tailor makes captain", body("decoy_captain"), mend(5)),
      s4=at("A medal each", team(2, 1)),
      s2=on("ally_attacks", "orders are orders", pick_off(2)))
spare("expansion1:tessaly", 2,
      s3=at("Someone holds the other end", body("netmender")),
      s4=dusk("Another loop", body("netmender"), mend(5)),
      s2=at("Pull", hit(3)),
      s1=at("Tight, and tidy", team(1, 1)))
spare("expansion1:tessaly", 3,
      s4=at("Over the rail", body("netmender")),
      s3=dusk("Whose ship is it now", body("knot_master"), mend(5)),
      s1=at("Rope burns build character", team(2, 1)),
      s2=on("ally_attacks", "feet first", pick_off(2)))
spare("expansion1:sabine", 2,
      s4=at("The real one, she says", body("masked_dancer")),
      s1=dusk("They all take the bow", mend(4), team(1, 1)))
spare("expansion1:sabine", 3,
      s4=at("A hostess with quick hands", body("ball_hostess")),
      s2=dusk("The fan is closed", mend(3), team(1, 1)))
spare("expansion1:kesh", 2,
      s3=at("One beat, one more body", body("pit_drummer")),
      s4=dusk("Stand", mend(5), team(1, 2)),
      s2=at("One step", body("pit_drummer")),
      s1=on("ally_blocks", "one beat", back(3)))
spare("expansion1:kesh", 3,
      s1=at("Someone jumps down from the stands", body("pit_drummer")),
      s4=dusk("They hum it on the way home", mend(4), team(1, 1)))
spare("expansion1:almer", 2,
      s4=at("Someone in a very big coat", body("hoarfrost_shepherd")),
      s2=dusk("Snow on the wheel", mend(3), team(1, 1)))
spare("expansion1:seren", 2,
      s4=at("A warden at the shore", body("edge_warden")),
      s3=dusk("Not a ripple", mend(4), team(1, 1)))
spare("expansion1:brannoc", 2,
      s4=at("Somebody grabs a bucket", body("slagbreaker")),
      s3=dusk("The curtains were ugly", mend(4), team(1, 1)))
spare("expansion1:brannoc", 3,
      s3=at("A neighbour comes to borrow a coal", body("slagbreaker")),
      s4=dusk("Her chair is still warm", mend(3), team(1, 1)))
spare("expansion1:oriel", 2,
      s4=at("Something guards the tomatoes", body("thornbloom_guard")),
      s3=dusk("Watered twice", mend(4), team(1, 1)))
spare("expansion1:oriel", 3,
      s4=at("A guard gone brown at the edges", body("thornbloom_guard")),
      s3=dusk("Raked into piles", mend(4), pick_off(3)))
spare("expansion1:dain", 3,
      s3=at("He brought his own rod", body("sworn_rival")),
      s4=dusk("They caught nothing, happily", mend(4), team(1, 1)))
spare("expansion1:vessa", 2,
      s4=at("Someone lays the table", body("brood_warden")),
      s3=dusk("Seconds", mend(4), team(1, 1)))
spare("expansion1:vessa", 3,
      s3=at("One egg was hiding", body("brood_warden")),
      s2=dusk("It burps", mend(4), team(1, 1)))
spare("expansion1:hallam", 3,
      s4=at("A veteran reads along", body("order_veteran")),
      s3=dusk("He says them aloud", mend(3), team(1, 1)))
spare("expansion1:ebba", 2,
      s4=at("Two apples, one archer", body("wall_guard")),
      s3=dusk("Stalls packed, coins hidden", mend(4), team(1, 1)))
spare("expansion1:ebba", 3,
      s4=at("The butcher takes the south tower", body("militia_captain")),
      s3=dusk("Fresh bread on the ramparts", mend(4), team(1, 1)),
      s2=on("ally_blocks", "rolling pin", back(3)))

# ---------- The Forgotten One ----------
spare("forgotten:tamlin", 2,
      s3=at("A friend counts with him", body("convention_cosplayer")),
      s4=dusk("Seven, this time", mend(5), team(1, 1)),
      s2=at("Someone brings a cushion", body("convention_cosplayer")),
      s6=on("ally_blocks", "six", back(3)))
spare("forgotten:tad", 2,
      s4=at("A second engineer, aged nine", body("science_fair_kid")),
      s3=dusk("Teeth, pyjamas, bed", mend(3), team(1, 1)))
spare("forgotten:tad", 3,
      s3=at("Someone to hold the torch", body("science_fair_kid")),
      s4=dusk("Mum says ten more minutes", mend(3), team(1, 1)))
spare("forgotten:jalena", 2,
      s3=at("Table four has a new guest", body("concierge")),
      s4=dusk("Coats, cabs, goodnight", mend(4), team(1, 1)))
spare("forgotten:jalena", 3,
      s3=at("The neighbour wants one too", body("stubborn_neighbour")),
      s4=dusk("Wrapped in tissue paper", mend(4), team(1, 1)))
spare("forgotten:professor", 2,
      s4=at("An assistant stands further back", body("grad_student")),
      s1=dusk("A new hat", mend(4), team(1, 1)))
spare("forgotten:professor", 3,
      s3=at("A student finds a mug", body("grad_student")),
      s4=dusk("Lights off in the west wing", mend(3), team(1, 1)))
spare("forgotten:drystan", 3,
      s4=at("A warden with a big sign", body("school_crossing_warden")),
      s2=dusk("Bedtime story, with swords", mend(4), best(2, 2)))

# ---------- The Hellbreak ----------
spare("hellbreak:sol", 2,
      s4=at("A hunter for the front row", body("hunter_for_hire")),
      s1=dusk("The roadies are armed", body("hunter_for_hire"), mend(5)),
      s3=at("Turn it up", hit(3)),
      s2=on("ally_attacks", "louder", pick_off(1)))
spare("hellbreak:sol", 3,
      s4=at("Someone hands him a seventh", body("hunter_for_hire")),
      s3=dusk("The night shift clocks on", body("night_shift_hunter"), mend(5)),
      s1=at("All six at once", team(2, 1), hit(2)),
      s2=on("ally_attacks", "pick a hand", pick_off(2)))
spare("hellbreak:teo", 3,
      s4=at("A friend with a crowbar", body("scrap_brawler")),
      s3=dusk("Wind the chain back in", mend(4), team(1, 1)))
spare("hellbreak:bridget", 2,
      s4=at("Someone brings a second chair", body("shell_caster")),
      s3=dusk("Traffic is light", mend(4), team(1, 1)))
spare("hellbreak:bridget", 3,
      s3=at("Hands her another thing", body("shell_caster")),
      s4=dusk("Count the shells", mend(4), team(1, 1)))
spare("hellbreak:rhea", 2,
      s4=at("Someone minds the bellows", body("dock_bruiser")),
      s3=dusk("Candles out, coals in", mend(4), team(1, 1)),
      s2=at("One of the good ones", hit(3)))
spare("hellbreak:rhea", 3,
      s4=at("Somebody followed her in", body("puddle_vaulter")),
      s3=dusk("The rain stops", mend(4), team(1, 1)),
      s2=on("ally_attacks", "thunder, right behind", it(2, 1)))
spare("hellbreak:vaultmaw", 2,
      s4=at("A clerk who was not eaten", body("coin_eyed_clerk")),
      s3=dusk("Loosen the belt", mend(3), best(2, 2)))
spare("hellbreak:vaultmaw", 3,
      s4=at("A clerk points to the line", body("coin_eyed_clerk")),
      s2=dusk("Clause ten is about sleep", mend(4), team(1, 1)))
spare("hellbreak:cressida", 3,
      s3=at("A nurse who never sits", body("night_nurse")),
      s4=dusk("Another dose, another inch", mend(4), team(1, 1)))
spare("hellbreak:harrow", 2,
      s4=at("Something else is in the tree", body("park_ranger")),
      s3=dusk("Wednesday, then", mend(4), team(1, 1)))
spare("hellbreak:harrow", 3,
      s3=at("A ranger joins the wrong side", body("park_ranger")),
      s4=dusk("The horses are fed something", mend(3), team(1, 1)))
spare("hellbreak:velvetine", 2,
      s3=at("A guard who hums along", body("velvet_rope_guard")),
      s2=dusk("Sweep up the wings", mend(4), team(1, 1)))
spare("hellbreak:gorrow", 3,
      s4=at("Tickets, please", body("ticket_inspector")),
      s2=dusk("All change", mend(4), team(1, 1)),
      s3=at("Mind the gap", pick_off(3)))

# ---------- The Void War ----------
spare("voidwar:aethurion", 2,
      s4=at("A shard bows first", body("orbiting_shard")),
      s2=dusk("The light stays on", mend(5), team(1, 1)),
      s3=at("Up it comes", hit(3)))
spare("voidwar:aethurion", 3,
      s4=at("A seventh wants to join", body("orbiting_shard")),
      s3=dusk("Six sheaths, six clicks", mend(4), team(1, 1)),
      s2=on("ally_attacks", "offence taken", pick_off(2)))
spare("voidwar:vaelkor", 3,
      s4=at("He was also over there", body("fold_mage")),
      s3=dusk("A tenth miss for the diary", mend(4), team(1, 1)))
spare("voidwar:seralyth", 3,
      s4=at("Someone marks the landing", body("turquoise_seer")),
      s2=dusk("Pick up the pieces", mend(4), team(1, 1)))
spare("voidwar:malzareth", 2,
      s3=at("An initiate guards the third", body("zealous_initiate")),
      s2=dusk("The wax is warm again", mend(4), team(1, 1)))
spare("voidwar:malzareth", 3,
      s4=at("Next in line for the chair", body("zealous_initiate")),
      s2=dusk("The cushion is plumped", mend(5), team(1, 1)),
      s3=on("ally_dies", "as they asked", pick_off(2)))
spare("voidwar:chronvel", 3,
      s4=at("Someone writes down the time", body("bronze_chronicler")),
      s2=dusk("And now", mend(4), team(1, 1)))
spare("voidwar:vorath", 3,
      s3=at("Something it grew by accident", body("gut_hound")),
      s4=dusk("Ten legs", mend(4), team(1, 1)))
spare("voidwar:xyra", 3,
      s3=at("It settles in the corners", body("creeping_mold")),
      s4=dusk("Windows shut", mend(3), team(1, 1)))
spare("voidwar:gorvax", 2,
      s3=at("Somebody lives on the left side", body("acid_thrower")),
      s4=dusk("Another family moves in", body("shell_mother"), mend(5)),
      s2=on("ally_attacks", "the lighthouse blinks", pick_off(1)))
spare("voidwar:gorvax", 3,
      s3=at("A crew that spits", body("acid_thrower")),
      s2=dusk("He leans on nothing for once", mend(4), team(1, 1)))
spare("voidwar:nethryx", 2,
      s3=at("A thrall with good handwriting", body("thrall_herder")),
      s4=dusk("It forgets what bored it", mend(4), team(1, 1)))
spare("voidwar:sythrix", 2,
      s3=at("Something slow stands in the way", body("shellback_grazer")),
      s4=dusk("Healed, and a bit wrong", mend(4), team(1, 1)),
      s2=at("Bigger than yesterday", best(2, 2)))
spare("voidwar:sythrix", 3,
      s3=at("That one is wearing a shell", body("shellback_grazer")),
      s2=dusk("Off with the face", mend(4), team(1, 1)),
      s4=on("ally_attacks", "with your own sword", it(2, 1)))
spare("voidwar:ostrag", 2,
      s4=at("A medic with burnt gloves", body("field_medic")),
      s3=dusk("Vent, cool, repeat", mend(4), team(1, 1)))
spare("voidwar:ostrag", 3,
      s4=at("Another plate for the wall", body("bulkhead_trooper")),
      s3=dusk("The line moves up", body("bulkhead_trooper"), mend(5)),
      s2=at("Forward, slowly", team(1, 2), hit(2)),
      s6=on("ally_blocks", "held", back(3)))
spare("voidwar:draxon", 2,
      s4=at("A hound off the wrong belt", body("servo_hound")),
      s3=dusk("The lever is painted over", mend(4), team(1, 1)))
spare("voidwar:draxon", 3,
      s4=at("Someone stands too near", body("assembly_crane")),
      s2=dusk("Sweep up, start again", mend(4), team(1, 1)),
      s3=on("ally_dies", "that was the idea", pick_off(2)))
spare("voidwar:kaela", 2,
      s4=at("A cadet on her left", body("jet_wing_cadet")),
      s3=dusk("A cadet on her right", body("jet_wing_cadet"), mend(5)),
      s2=at("Keep up", team(2, 1)),
      s5=on("ally_attacks", "from out of the sun", pick_off(2)))
spare("voidwar:kaela", 3,
      s4=at("Someone calls out the targets", body("jet_wing_cadet")),
      s3=dusk("Refuelled on the wing", mend(4), team(1, 1)))
spare("voidwar:orion", 2,
      s4=at("A small moon with a gun", body("tether_drone")),
      s2=dusk("Once more round the giant", mend(4), team(1, 1)))
