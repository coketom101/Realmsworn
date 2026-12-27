"""Every champion above 7, the spare star sets (sets 2 and 3), part 4: a second helping for the sets that still rated 7
or lower after raise_sets_1.py to raise_sets_3.py, and a first one for sets that slipped under 7 when they were played
again. `spare` adds to what a star already has."""
from star_dynamic.raise_core import *  # noqa: F401,F403

# ---------- Astralab ----------
spare("astra_elight:ysmeine", 2,
      s3=refill("The hymnal turns back to page one", "chorister_knight"),
      s2=at("The choir stands", body("chorister_knight")),
      s4=dusk("The last note is held", mend(4), team(1, 1)))
spare("astra_elight:odile", 2,
      s5=at("Every rope at once", team(1, 1), hit(3)),
      s6=dusk("The dead of the belfry sing too", body("bell_choir_martyr")))
spare("astra_rev:rev_eternus", 2,
      s3=at("One more joins the walk", body("rev_keeper")),
      s4=dusk("They camp by the roadside", mend(4), team(1, 1)))
spare("astra_rev:unburdened", 2,
      s6=refill("What was set down is picked up", "weightless_monk"),
      s4=at("A breath of ash", sweep(1)))
spare("astra_rev:kethra", 2,
      s4=dusk("Another weight is laid down", body("counterweight")),
      s5=at("The beam creaks", team(1, 1)))
spare("astra_rev:orvanne", 2,
      s6=on("ally_attacks", "to be paid in full", it(2, 1)),
      s4=dusk("One name struck off", hit(3)))
spare("astra_torment:ysgarde", 2,
      s4=at("Her guard steps forward", body("thorn_crowned_guard")),
      s3=dusk("Scars close over scars", mend(3), team(1, 1)))
spare("astra_torment:seratha", 3,
      s4=at("The next patient gets up", body("blight_brood")),
      s2=dusk("Take twice daily", mend(4), team(1, 1)),
      s3=at("A stronger dose", hit(3)))
spare("astra_torment:vexis", 3,
      s5=at("Nobody hears the hammering", team(1, 1)),
      s6=refill("Forgotten men climb out", "gaol_warder"))
spare("astra_rev:morvath", 3,
      s4=at("Rust gives strength back", team(1, 1), hit(2)))

# ---------- base game ----------
spare("base:oren", 2,
      s4=at("The herd follows the horns", body("thornwild_elk")),
      s3=dusk("They graze in the clearing", mend(3), team(1, 1)))
spare("base:orla", 2,
      s3=at("A pair of hands for the bellows", body("smith")),
      s2=dusk("The plate cools", mend(4), team(1, 1)),
      s4=at("Something behind the visor moves", hit(3)))
spare("base:oswin", 2,
      s3=refill("The deep gives them all back", "drowned_choir"),
      s5=at("The family is hungry", team(1, 1)))
spare("base:rhoswen", 2,
      s2=dusk("Ice grows a sword arm", body("undying_squire")),
      s5=at("Colder than yesterday", team(1, 1), hit(3)))
spare("base:corvin", 2,
      s2=at("A lantern on the jetty", body("lantern_keeper")),
      s3=dusk("Coins for the crossing", mend(3), team(1, 1)))
spare("base:gorm", 2,
      s6=at("The belly has a guard of its own", body("bog_glutton")),
      s3=at("Bread for the whole swamp", team(2, 2)),
      s4=dusk("One last bite", hit(4)))
spare("base:anselm", 2,
      s5=at("All hands on deck", team(1, 1)),
      s2=dusk("The ship's boat returns", body("tide_pilot")))
spare("base:brisa", 2,
      s3=at("A gate opens in the hedge", body("briar_guardian")),
      s2=dusk("She waters every one", mend(3), team(1, 1)))
spare("base:lio", 2,
      s5=at("The whole street joins in", team(1, 1), pick_off(3)),
      s2=refill("The song starts over", "echo_novice"))
spare("base:specimen_v", 2,
      s4=at("It has learned enough", team(1, 1), hit(3)),
      s5=dusk("The tank overflows", body("scrapheap_construct")))
spare("base:velzhar", 3,
      s4=refill("The sentence begins again", "rift_fiend"),
      s6=at("Three voices, one breath", team(1, 1)))
spare("base:vesna", 3,
      s4=refill("Smoke folds itself into paper", "cinder_hound"),
      s2=at("Every page is hot", team(1, 1)))
spare("base:ysolde", 3,
      s3=at("A seer walks out of the storm", body("snowbound_seer")),
      s5=dusk("Breath turns to frost", mend(4), team(1, 1)),
      s4=refill("The blizzard circles back", "snowbound_seer"))
spare("base:specimen_v", 3,
      s3=at("Copy number unknown", body("vat_automaton")),
      s4=dusk("The count continues overnight", mend(4), team(1, 1)))
spare("base:tamsin", 3,
      s3=at("She hired some help with the digging", body("smith")),
      s2=dusk("Check the fuses, count the fingers", mend(5), team(1, 1)),
      s5=at("One goes off early", hit(3)))
spare("base:tova", 3,
      s3=at("Fill the gap", body("drill_sergeant")),
      s2=dusk("The square sleeps standing", mend(5), team(1, 1)))

# ---------- Worlds Beyond ----------
spare("beyond:hayato", 2,
      s3=at("A sentinel in the rain", body("still_water_sentinel")),
      s4=dusk("The rain washes the blade", mend(4), team(1, 1)),
      s5=at("The second drop falls", hit(3)))
spare("beyond:durga", 2,
      s3=at("A customer who stays to fight", body("anvil_drake")),
      s4=dusk("She checks every strap", mend(5), team(1, 1)))
spare("beyond:edmund", 2,
      s5=at("The fog has teeth", team(1, 1)),
      s2=dusk("The brothers bring a cousin", body("gnarled_stalker")))
spare("beyond:gaurok", 2,
      s5=at("The hills lean in to listen", team(1, 1)),
      s6=dusk("The echo has company", body("magma_herald")))
spare("beyond:aisling", 2,
      s5=at("A verse for the restless", team(1, 1)),
      s4=dusk("A widow hums along", body("grieving_widow")))
spare("beyond:ashenti", 2,
      s4=at("Someone is standing in the heat haze", body("sandstorm_sorceress")),
      s2=dusk("The canteen is full again", mend(5), team(1, 1)),
      s3=refill("The same dune, the same footprints", "sandstorm_sorceress"))
spare("beyond:aunee", 2,
      s3=at("She came back with one more", body("radiant_pilgrim")),
      s4=dusk("Carried and set down gently", mend(3), team(1, 1)))
spare("beyond:ayame", 2,
      s3=at("A new prefect is sworn in", body("strict_prefect")),
      s4=dusk("Minutes of the meeting", mend(4), team(1, 1)))
spare("beyond:barnaby", 2,
      s4=at("They have all had their carrots", team(1, 1)),
      s5=dusk("The bear wants to be petted too", body("dancing_bear")))
spare("beyond:grenna", 2,
      s3=at("No seams showing", team(1, 1)),
      s5=dusk("The leftover pieces get up", body("shard_mother")))
spare("beyond:grimwald", 2,
      s6=at("Wings of slate", team(1, 1)),
      s1=dusk("Thirty-nine and counting", body("cathedral_sentinel")))
spare("beyond:kethra", 2,
      s5=at("The mountain said something rude", team(1, 1), hit(3)))
spare("beyond:kuroha", 2,
      s5=at("Count them again", team(1, 1), pick_off(3)),
      s4=dusk("The night shift arrives", body("night_watch_ambusher")))
spare("beyond:kessa", 2,
      s5=at("The good arm", team(2, 1)),
      s2=dusk("Number ten opens her eyes", body("stable_clone")))
spare("beyond:kaiden", 2,
      s2=refill("A crate of fresh capsules", "patrol_mech"),
      s3=at("Giants, plural", team(1, 1)))
spare("beyond:moxie", 2,
      s5=refill("Blow up the spare ones", "helium_hawker"),
      s4=at("Extra air", team(1, 1)))
spare("beyond:ommu", 2,
      s4=at("The nearest hill stretches", body("sleeping_hill")),
      s3=dusk("Five more centuries, please", mend(5), team(1, 1)))
spare("beyond:ourin", 2,
      s4=at("A priest who was early", body("night_priest")),
      s3=dusk("The glasses are turned", mend(4), team(1, 1)))
spare("beyond:pike", 2,
      s5=at("Hold still, everybody", team(1, 1)))
spare("beyond:silas", 2,
      s5=at("The barrel gets longer", team(1, 1)))
spare("beyond:takumi", 2,
      s2=refill("Spare parts on every shelf", "deck_mechanic"),
      s4=at("Someone found a second wrench", team(1, 1)))
spare("beyond:teremun", 2,
      s4=at("A rower steps ashore", body("granary_keeper")),
      s3=dusk("The oars are shipped", mend(5), team(1, 1)),
      s2=at("Your taxes hit back", hit(3)))
spare("beyond:vyrrith", 2,
      s2=at("New scales, harder scales", team(1, 1), hit(3)),
      s1=dusk("Another coat on the floor", body("husk_drake")))
spare("beyond:vellka", 2,
      s2=refill("The orders keep coming", "rope_crew"),
      s3=at("Forty chisels at once", team(1, 1)))
spare("beyond:warden", 2,
      s3=at("A barrier across the road", body("barricade_drone")),
      s4=dusk("Curfew", mend(4), team(1, 1)))
spare("beyond:zell", 2,
      s3=at("Your aunt is here, dear", body("crystal_gazer")),
      s4=dusk("A kind word before bed", mend(3), team(1, 1)),
      s2=refill("She shuffles the deck again", "crystal_gazer"))
spare("beyond:hettie", 3,
      s3=at("A satisfied customer", body("tonic_peddler")),
      s4=dusk("Shake well before use", mend(4), team(1, 1)))
spare("beyond:durga", 3,
      s5=at("A hammer for each of them", team(1, 1)))
spare("beyond:edmund", 3,
      s5=at("The chain is only for show", team(1, 1)))
spare("beyond:gaurok", 3,
      s4=dusk("He tells it louder this time", hit(3)),
      s6=at("Nobody interrupts the chief", team(1, 1)))
spare("beyond:hosea", 3,
      s4=at("A car comes off the rails and stands up", body("express_car")),
      s3=dusk("The town sleeps badly", mend(4), team(1, 1)))
spare("beyond:halden", 3,
      s5=at("Version two ships today", body("guard_unit_1"), team(1, 1)),
      s1=dusk("Designed to fail on you", hit(4)),
      s6=on("ally_attacks", "out of warranty", it(2, 1)))
spare("beyond:hanae", 3,
      s3=at("A lantern guard by the path", body("stone_lantern_guard")),
      s4=dusk("One more line in the gravel", mend(3), team(1, 1)))
spare("beyond:abaket", 3,
      s3=at("She lashes her tail", team(1, 1), hit(2)))
spare("beyond:grady", 3,
      s2=at("Buy one, get twelve", sweep(1), team(1, 1)),
      s5=dusk("Another crate rolls in", body("runaway_mine_cart")))
spare("beyond:kyo", 3,
      s4=at("Someone who already knew", body("mind_reader")),
      s2=dusk("He hums your lullaby", mend(4), team(1, 1)),
      s3=at("He played it better", hit(3)))
spare("beyond:mae", 3,
      s2=refill("The mailbag is full again", "trick_shooter"),
      s6=at("First class", team(1, 1)))
spare("beyond:ixa", 3,
      s6=at("The answer has a shadow", body("starwake_choir")),
      s4=at("Heavier than words", team(1, 1), sweep(1)))
spare("beyond:rin", 3,
      s4=at("A general is promoted early", body("silver_general")),
      s2=dusk("The clock is reset", mend(3), team(1, 1)))
spare("beyond:moxie", 3,
      s4=refill("There is another box of them", "candy_floss_vendor"),
      s1=at("The seats are all taken", team(1, 1)))
spare("beyond:pike", 3,
      s5=at("Express delivery", body("stitched_brute")),
      s2=at("Some assembly required", team(1, 1)),
      s3=dusk("The returns department", hit(3)))
spare("beyond:takharu", 3,
      s2=at("They found the warm spot", team(1, 1), pick_off(3)),
      s5=dusk("Something moves in the sleeve", body("beetle_queen")))
spare("beyond:tavi", 3,
      s3=at("Whales, now", team(1, 1), hit(3)))
spare("beyond:uvvu", 3,
      s4=at("Something climbs up the tunnel", body("cave_lurker")),
      s3=dusk("It chews slowly", mend(4), team(1, 1)))
spare("beyond:vellka", 3,
      s3=refill("The king orders another one", "rope_crew"),
      s5=at("A colossus with a full crew", team(2, 1)),
      s4=dusk("The heel comes down", hit(3)))
spare("beyond:tokiko", 3,
      s3=at("This time she remembers to duck", team(1, 1), hit(3)),
      s5=dusk("Yesterday's knight walks in", body("loop_knight")))
spare("beyond:wren", 3,
      s4=at("The fence holds", team(1, 1)))
spare("beyond:zell", 3,
      s3=refill("The tower falls again", "crystal_gazer"),
      s2=at("Look up", team(1, 1), hit(3)),
      s5=dusk("A veil among the stones", body("veiled_seer")))

# ---------- Expansion 1 ----------
spare("expansion1:annis", 2,
      s5=at("The reflections wade ashore", team(1, 1), pick_off(3)),
      s3=dusk("One of them kept your face", body("mere_changeling")))
spare("expansion1:agathe", 2,
      s3=dusk("Another light goes under", body("wisp_herder")),
      s1=at("The village is all awake", team(1, 1), hit(3)))
spare("expansion1:almer", 3,
      s4=at("Someone brings an armful of leaves", body("harvest_reveller")),
      s3=dusk("Warm hands, warm embers", mend(4), team(1, 1)),
      s2=refill("The trees drop some more", "harvest_reveller"))
spare("expansion1:fen", 2,
      s5=at("The badger has friends his own size", body("thicket_guard")),
      s2=at("He was never small", team(1, 1)))
spare("expansion1:cyrene", 2,
      s3=at("The bailiff clears the room", body("bailiff")),
      s2=dusk("The court will rise", mend(5), team(1, 1)),
      s4=at("Overruled", hit(3)))
spare("expansion1:dain", 2,
      s3=at("A cousin nobody has met", body("sworn_challenger")),
      s4=dusk("The feud pauses for supper", mend(4), team(1, 1)))
spare("expansion1:hadda", 2,
      s1=at("The whole batch is ready", team(1, 1)),
      s6=dusk("One brick stayed too long in the fire", body("kiln_golem")))
spare("expansion1:halja", 2,
      s3=at("A warden for every lock", body("rune_warden")),
      s4=dusk("She checks all five doors", mend(4), team(1, 1)),
      s1=at("The draught gets in", hit(3)))
spare("expansion1:isveig", 2,
      s3=at("The herald holds the door", body("winter_herald")),
      s4=dusk("The palace grows a wing", mend(4), team(1, 1)))
spare("expansion1:merrit", 2,
      s3=at("There are more rules now", team(1, 1), hit(3)))
spare("expansion1:morel", 2,
      s3=at("A guard for the pot", body("toadstool_guard")),
      s4=dusk("Leave it to simmer", mend(5), team(1, 1)))
spare("expansion1:hettle", 2,
      s2=at("Everything grows better in it", team(1, 1), pick_off(3)))
spare("expansion1:hilde", 2,
      s2=at("Fire again", team(1, 1), sweep(1)))
spare("expansion1:livia", 2,
      s3=at("A sword with a receipt", body("vault_guard")),
      s4=dusk("Wages, paid on time", mend(5), team(1, 1)))
spare("expansion1:mabyn", 2,
      s3=at("A henchman with lines of his own", body("gloaming_scribe")),
      s4=dusk("The villain takes a bow", mend(4), team(1, 1)))
spare("expansion1:maelis", 2,
      s5=at("More lights along the shore", team(1, 1)),
      s2=dusk("A spy rows home", body("greywater_spy")))
spare("expansion1:ondine", 2,
      s4=at("It has reached the stairs", team(1, 1), sweep(1)),
      s3=dusk("It has grown arms", body("spare_parts_golem")))
spare("expansion1:raskol", 2,
      s2=at("Now it is moving", team(1, 1), hit(3)))
spare("expansion1:ottoline", 2,
      s1=at("Exactly on time", team(1, 1), hit(3)))
spare("expansion1:selka", 2,
      s3=at("A comet with a wet nose", body("comet_hound")),
      s4=dusk("Wishes granted overnight", mend(5), team(1, 1)))
spare("expansion1:severine", 2,
      s3=at("Payment in advance", team(1, 1), hit(3)),
      s2=dusk("A witch settles her account", body("market_witch")))
spare("expansion1:tessaly", 2,
      s3=at("Every end is tied to something", team(1, 1)))
spare("expansion1:ulla", 2,
      s2=dusk("A cave bear smells the milk", body("cave_bear")),
      s5=at("They are bigger already", team(1, 1)))
spare("expansion1:vessa", 2,
      s2=at("The guests bring their children", team(1, 1), pick_off(2)))
spare("expansion1:wynn", 2,
      s1=at("The odds improve", team(1, 1)),
      s6=dusk("Someone else sits down to play", body("high_roller")))
spare("hellbreak:teo", 2,
      s3=at("Someone pulls him out of the wreck", body("scrap_brawler")),
      s4=dusk("Ice pack, plaster, bed", mend(5), team(1, 1)))
spare("voidwar:xyra", 2,
      s3=at("The meadow gets up", body("spore_hive")),
      s4=dusk("Softer and softer", mend(3), team(1, 1)))
spare("expansion1:ebba", 3,
      s1=at("The candlemaker has the gate", body("militia_captain")),
      s5=at("The wall has names on it", team(1, 1)))
spare("expansion1:garn", 3,
      s3=at("He remembers how it was done", team(1, 1), hit(3)),
      s5=dusk("The apprentice wants to see it", body("steam_smith")))
spare("expansion1:hadda", 3,
      s1=at("The cracks make them stronger", team(1, 1)),
      s2=dusk("One more off the shelf", body("brick_golem")))
spare("expansion1:juniper", 3,
      s1=at("Roof done, dragon next", team(1, 1), pick_off(3)))
spare("expansion1:kesh", 3,
      s2=at("Louder", team(1, 1), pick_off(3)))
spare("expansion1:hilde", 3,
      s1=at("The kitchen window opens and fires", team(1, 1), hit(3)))
spare("expansion1:mabyn", 3,
      s4=at("The knight in this one is real", body("patient_reader")),
      s5=dusk("Just one more page", team(1, 1), hit(3)),
      s6=on("ally_attacks", "and they were very brave", it(2, 1)))
spare("expansion1:maelis", 3,
      s5=at("Three admirals and one hat", team(1, 1)),
      s1=dusk("The cook was not the cook either", body("hooded_smuggler")))
spare("expansion1:ondine", 3,
      s3=at("The bucket had a leak", team(1, 1), hit(3)),
      s2=dusk("Something crawls out of the drain", body("spare_parts_golem")))
spare("expansion1:raskol", 3,
      s3=at("A herder comes down with the snow", body("valley_herder")),
      s2=dusk("The wind drops when he says so", mend(4), team(1, 1)),
      s4=at("Hail", sweep(1)))
spare("expansion1:sabeth", 3,
      s3=at("The line is drawn again", team(1, 1), hit(3)))
spare("expansion1:ottavia", 3,
      s3=at("Boots for one more", body("standard_bearer")),
      s4=dusk("Hot soup, row by row", mend(4), team(1, 1)),
      s1=at("Page nine, archers", hit(3)))
spare("expansion1:severine", 3,
      s2=at("A promise is a promise", team(1, 1), hit(3)))
spare("expansion1:wynn", 3,
      s1=at("Beginner's luck, again", team(1, 1), pick_off(3)))
spare("forgotten:jalena", 3,
      s2=at("Only the best for them as well", team(1, 1), hit(3)))
spare("beyond:pike", 3,
      s6=at("Satisfaction guaranteed", team(2, 2)))

# ---------- Hellbreak, The Forgotten One, The Void War ----------
spare("hellbreak:cressida", 2,
      s4=at("The trial needs a volunteer", body("failed_experiment")),
      s2=dusk("Glowing is normal", mend(4), team(1, 1)))
spare("hellbreak:harrow", 3,
      s2=at("The dog's horse has a horse", team(1, 1)),
      s1=dusk("A stalker catches up with the hunt", body("thorn_stalker")))
spare("voidwar:draxon", 2,
      s2=at("Nine seconds later", team(1, 1), hit(3)),
      s6=dusk("The belt runs all night", body("assembly_crane")))
spare("voidwar:draxon", 3,
      s5=at("Hard hats on", team(1, 1), hit(3)))
spare("voidwar:gorvax", 2,
      s6=at("The reef has teeth", team(2, 1), hit(3)),
      s5=dusk("He scratches, and things fall off", sweep(2)))
spare("voidwar:nethryx", 2,
      s2=at("It would like you to try harder", team(1, 1), hit(3)))
spare("voidwar:nethryx", 3,
      s4=at("Another string is tied", body("psi_brute")),
      s3=dusk("The puppets hang up their coats", mend(4), team(1, 1)),
      s2=at("The right hand lets go", hit(3)))
spare("forgotten:tamlin", 3,
      s3=at("A mate who is already standing up", body("loyal_best_mate")),
      s4=dusk("Now that is sorted", mend(4), team(1, 1)))
