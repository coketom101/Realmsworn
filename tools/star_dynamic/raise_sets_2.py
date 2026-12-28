"""Every champion above 7, the spare star sets, part 2: the rest of Worlds Beyond, the first half of Expansion 1.
How: raise_sets_1.py and raise_core.py.
"""
from star_dynamic.raise_core import *  # noqa: F401,F403

# ---------- Worlds Beyond, second half ----------
spare("beyond:abaket", 2,
      s4=at("Two eyes in the dark, then four", body("tomb_kitten")),
      s3=dusk("Curled up on a warm altar", mend(4), team(1, 1)),
      s2=on("ally_attacks", "you never saw the claws", pick_off(2)))
spare("beyond:abaket", 3,
      s4=at("A kitten sits between her paws", body("tomb_kitten")),
      s2=dusk("She does not blink", mend(4), team(1, 1)))
spare("beyond:seskra", 2,
      s4=at("Something hatches in the orchard", body("spore_drifter")),
      s3=dusk("Tenants pay in nectar", mend(3), team(1, 1)))
spare("beyond:tomoe", 2,
      s4=at("A pupil takes the step below hers", body("crane_student")),
      s3=dusk("Another stays to learn", body("crane_student"), mend(5)),
      s2=on("ally_blocks", "challenger forty-one", back(4)),
      s5=at("The top step is swept", team(1, 2)))
spare("beyond:tomoe", 3,
      s4=at("Someone must hold the scabbard", body("crane_student")),
      s3=dusk("Oil, cloth, silence", mend(3), team(1, 0)))
spare("beyond:rin", 2,
      s4=at("A general guards the corner", body("silver_general")),
      s3=dusk("The board is set again", mend(4), team(1, 1)))
spare("beyond:silas", 2,
      s4=at("Someone to carry the barrel", body("gun_hand")),
      s2=dusk("Clean it, load it, sleep", mend(4), team(1, 1)),
      s3=at("One large opinion", hit(3)))
spare("beyond:silas", 3,
      s3=at("A rider with no pulse", body("gun_hand")),
      s4=dusk("Another grave stands open", body("gun_hand"), mend(5)),
      s2=at("Dead men shoot straight", team(2, 1)),
      s6=on("ally_attacks", "from the hip", pick_off(2)))
spare("beyond:ada", 2,
      s4=at("Sworn in before breakfast", body("tin_star_deputy")),
      s3=dusk("The hound is paid as well", body("tracker_hound"), mend(5)),
      s2=at("Reward goes up", team(1, 1), hit(2)),
      s6=on("ally_attacks", "wanted, either way", pick_off(2)))
spare("beyond:ada", 3,
      s4=at("A deputy steps off the porch", body("tin_star_deputy")),
      s2=dusk("The clock is wound", mend(4), team(1, 1)),
      s3=at("Twelve strokes", hit(3)))
spare("beyond:hettie", 2,
      s4=at("A volunteer with a strong stomach", body("tonic_taster")),
      s2=dusk("Drink plenty of water", mend(4), team(1, 1)))
spare("beyond:morwen", 2,
      s3=at("A courtier brings the glasses", body("nightborn_courtier")),
      s4=dusk("A full-bodied year", mend(4), team(1, 1)))
spare("beyond:morwen", 3,
      s4=at("He was not on the guest list", body("nightborn_courtier")),
      s3=dusk("The curtains move", mend(4), team(1, 1)))
spare("beyond:pike", 2,
      s3=at("A collector with a full sack", body("bone_collector")),
      s4=dusk("Spare parts, assembled", body("stitched_brute"), mend(5)),
      s2=at("One more limb", best(3, 2)),
      s1=at("Wake up, big fellow", sweep(1)))
spare("beyond:pike", 3,
      s3=at("Today's delivery walks itself in", body("bone_collector")),
      s4=dusk("Postage paid", mend(4), team(1, 1)),
      s1=on("ally_dies", "return to sender", pick_off(2)))
spare("beyond:teremun", 3,
      s4=at("A scribe with a longer list", body("tax_scribe")),
      s3=dusk("The treasury is locked", mend(3), team(1, 1)))
spare("beyond:nefrekka", 2,
      s3=at("A guest who came early", body("shabti_guard")),
      s4=dusk("The court retires", mend(4), team(1, 1)))
spare("beyond:nefrekka", 3,
      s3=at("A tenth language, with a spear", body("shabti_guard")),
      s4=dusk("The door swings shut", mend(4), team(1, 1)),
      s2=at("They should have read it", hit(3)))
spare("beyond:takharu", 2,
      s4=at("Someone has to push", body("dung_roller")),
      s3=dusk("The sun goes under", mend(4), team(1, 1)))
spare("beyond:takharu", 3,
      s4=at("A priest with too many knees", body("beetle_priest")),
      s3=dusk("They tuck in their legs", mend(4), team(1, 1)))
spare("beyond:velorrun", 2,
      s4=at("Something falls into orbit", body("graviton_sentry")),
      s2=dusk("Everything leans closer", mend(4), team(1, 1)))
spare("beyond:velorrun", 3,
      s4=at("The next pebble", body("graviton_sentry")),
      s2=dusk("Round it comes again", body("graviton_sentry"), mend(5)),
      s3=at("Faster on the way out", team(2, 1)),
      s5=on("ally_attacks", "it curves", pick_off(2)))
spare("beyond:kessa", 2,
      s4=at("A stable one, for once", body("stable_clone")),
      s3=dusk("Fresh gel, clean needles", mend(4), team(1, 1)))
spare("beyond:kessa", 3,
      s4=at("Number seven climbs out", body("gene_sculptor")),
      s3=dusk("Back in the tank, all of you", mend(4), team(1, 1)))
spare("beyond:ulshen", 2,
      s3=at("A colleague takes notes", body("field_xenologist")),
      s4=dusk("Results are encouraging", mend(4), team(1, 1)),
      s2=at("A higher dose", best(2, 2)))
spare("beyond:ulshen", 3,
      s4=at("Someone to hold the lamp", body("field_xenologist")),
      s3=dusk("Sponge the table", mend(4), hit(2)))
spare("beyond:vrell", 2,
      s3=at("The queen's own guard", body("plated_drone")),
      s4=dusk("Fed by the spoon", mend(4), team(1, 1)),
      s2=at("Another ladle", best(2, 2)))
spare("beyond:aunee", 3,
      s3=at("Someone looks up", body("dawn_acolyte")),
      s4=dusk("The crater glows", mend(4), team(1, 1)))
spare("beyond:sumi", 2,
      s4=at("Someone mixes more ink", body("scroll_painter")),
      s3=dusk("Let it dry overnight", mend(3), team(1, 1)))
spare("beyond:daigo", 2,
      s4=at("A student finds the beat", body("drum_student")),
      s2=dusk("Slower, and lower", mend(5), team(1, 2)),
      s3=at("Your knees feel it", body("drum_student"), sap(1)),
      s5=on("ally_blocks", "boom", back(3)))
spare("beyond:daigo", 3,
      s4=at("A second pair of sticks", body("drum_student")),
      s3=dusk("Breathe between songs", mend(3), team(1, 1)))
spare("beyond:hisoka", 3,
      s4=at("A runner lets out the string", body("kite_runner")),
      s3=dusk("The air goes still", mend(4), pick_off(3)))
spare("beyond:hanae", 2,
      s3=at("Someone sweeps the evidence", body("garden_sweeper")),
      s4=dusk("Another cup", mend(4), team(1, 1)))
spare("beyond:kenzo", 2,
      s3=at("A keeper for tree number two", body("bonsai_keeper")),
      s4=dusk("Mist on the leaves", mend(4), team(1, 1)))
spare("beyond:moxie", 2,
      s4=at("A juggler bounces in", body("ribbon_juggler")),
      s3=dusk("Pump it up again", mend(4), team(1, 2)),
      s2=on("ally_blocks", "boing", back(2)))
spare("beyond:moxie", 3,
      s4=at("Would you hold this, please", body("candy_floss_vendor")),
      s3=dusk("Sorry about the carpet", mend(4), team(1, 1)),
      s2=at("Eleven left", pick_off(3)))
spare("beyond:zell", 3,
      s3=at("A seer steps out of the rubble", body("crystal_gazer")),
      s4=dusk("Shuffle, cut, sleep", mend(4), team(1, 1)))
spare("beyond:otto", 2,
      s4=at("Someone lights the fuse", body("iron_jaw")),
      s2=dusk("He walks back from the crater", mend(5), team(1, 1)),
      s3=on("ally_attacks", "bang", pick_off(3)))
spare("beyond:vesper", 2,
      s3=at("A girl who never flinches", body("target_girl")),
      s4=dusk("Pull the knives out, gently", mend(4), team(1, 1)))
spare("beyond:vesper", 3,
      s4=at("Two hands to hold the wagon", body("target_girl")),
      s3=dusk("Whetstone and lamplight", mend(4), best(2, 2)))
spare("beyond:mirthmaker", 3,
      s3=at("One more turn of the key", body("jack_in_the_box")),
      s4=dusk("The spring settles", mend(4), team(1, 0)))
spare("beyond:tilda", 3,
      s4=at("Another one lets go of the bar", body("springboard_tumbler")),
      s3=dusk("Sawdust and bandages", mend(4), team(1, 1)))
spare("beyond:barnaby", 2,
      s4=at("Something bigger wanders in", body("lion_tamer")),
      s3=dusk("Feeding time", mend(4), team(1, 1)))
spare("beyond:barnaby", 3,
      s3=at("A bear for the second half", body("dancing_bear")),
      s4=dusk("He counts his fingers", mend(4), team(1, 1)),
      s2=at("Teeth like tent pegs", hit(3)))
spare("beyond:calliope", 3,
      s4=at("A dancer turns with it", body("pillow_fighter")),
      s3=dusk("The lid is closed", mend(4), team(1, 1)))
spare("beyond:gutterlamp", 2,
      s3=at("A man made mostly of smoke", body("smoke_ring_man")),
      s4=dusk("Gargle with water", mend(4), team(1, 1)),
      s2=at("Spite and lamp oil", pick_off(3)))
spare("beyond:gutterlamp", 3,
      s4=at("Somebody warms his hands", body("smoke_ring_man")),
      s3=dusk("Banked till morning", mend(5), team(1, 1)),
      s2=on("ally_blocks", "it comes back up", back(3)))
spare("beyond:vashka", 2,
      s3=at("A warden flies beside her", body("nest_warden")),
      s2=dusk("She counts the rest", mend(4), team(1, 1)),
      s4=at("Give it back", hit(3)))
spare("beyond:kestrel", 2,
      s4=at("It comes back without him", body("saddled_drake")),
      s3=dusk("The saddle is mended", mend(4), team(1, 1)))
spare("beyond:thorvaxis", 2,
      s4=at("A cliff leaves the mountain", body("cliff_drake")),
      s3=dusk("Smoke from the chimneys", mend(4), team(1, 1)))
spare("beyond:thorvaxis", 3,
      s4=at("A smaller shadow first", body("cliff_drake")),
      s3=dusk("The sky comes back", mend(4), team(1, 1)))
spare("beyond:rangva", 2,
      s3=at("A drum for the fallen", body("war_drum_drake")),
      s4=dusk("One more verse", mend(4), team(1, 1)))
spare("beyond:rangva", 3,
      s4=at("The clan answers", body("war_drum_drake")),
      s2=dusk("Nobody argues now", mend(4), team(1, 1)))
spare("beyond:glimmerscale", 2,
      s4=at("Muscle for the business", body("gold_hungry_whelp")),
      s3=dusk("The books are balanced", mend(3), team(1, 1)))
spare("beyond:glimmerscale", 3,
      s4=at("A guard for the deep end", body("hoard_sentry")),
      s3=dusk("Coins in every scale", mend(4), team(1, 1)))
spare("beyond:ysra", 3,
      s4=at("A novice at the handle", body("flamecaller_novice")),
      s3=dusk("Close it again, quickly", mend(4), team(1, 1)))
spare("beyond:tavi", 2,
      s4=at("Someone to find the rocks", body("cloud_courier")),
      s3=dusk("Wings folded, eyes shut", mend(4), team(1, 1)))
spare("beyond:tavi", 3,
      s4=at("One more catches the wind", body("talon_diver")),
      s2=dusk("Gliding home", mend(4), team(1, 1)))
spare("beyond:durga", 3,
      s4=at("Scales on, visor down", body("scalecoat_drake")),
      s3=dusk("The other smith wants a turn", body("master_armourer"), mend(5)),
      s2=on("ally_attacks", "right where it is thin", it(2, 1)))
spare("beyond:pip_and_cinder", 2,
      s4=at("Found one behind the shed", body("nursery_drake")),
      s3=dusk("Home before dark", mend(4), team(1, 1)),
      s2=on("ally_attacks", "ready or not", it(2, 0)))
spare("beyond:pip_and_cinder", 3,
      s4=at("The big brother minds them", body("eldest_brother")),
      s2=dusk("Third supper", mend(4), team(1, 1)),
      s3=at("Bigger than the barn door", best(2, 2)))
spare("beyond:vyrrith", 2,
      s4=at("An old coat stands up", body("skinshifter")),
      s3=dusk("Peel, stretch, rest", mend(4), team(1, 1)))
spare("beyond:vyrrith", 3,
      s4=at("Something follows the smell", body("carrion_whelp")),
      s3=dusk("The new scales harden", mend(4), team(1, 1)),
      s2=on("ally_attacks", "raw and angry", it(2, 0)))
spare("beyond:hinako", 2,
      s2=at("Friends wait at the gate", body("cheer_squad")),
      s4=dusk("Rice, soup, homework", mend(4), team(1, 1)))
spare("beyond:hinako", 3,
      s4=at("Somebody runs beside her", body("cheer_squad")),
      s3=dusk("A shrine bell in the rain", body("old_shrine_keeper"), mend(5)),
      s2=at("Sparks at every step", team(2, 1)),
      s1=on("ally_attacks", "thunder follows", pick_off(2)))
spare("beyond:juno", 3,
      s4=at("A second pair of hands on the keys", body("ghost_proxy")),
      s3=dusk("Fans down, lights off", mend(4), team(1, 1)))
spare("beyond:brakka", 3,
      s3=at("Built from what fell off", body("cage_scrapper")),
      s4=dusk("Solder, tape, hope", mend(4), team(1, 1)))
spare("beyond:nyx", 2,
      s3=at("One more of her logs in", body("android_courier")),
      s2=dusk("Patched together", mend(4), team(1, 1)))
spare("beyond:nyx", 3,
      s3=at("This one looks almost right", body("mirror_frame")),
      s4=dusk("Memory wiped", mend(4), team(1, 1)))
spare("beyond:halden", 2,
      s4=at("Your inspector has arrived", body("quality_inspector")),
      s3=dusk("Terms have been updated", mend(4), team(1, 1)))
spare("beyond:halden", 3,
      s3=at("A contractor picks up the pieces", body("security_contractor")),
      s4=dusk("Recycled", mend(4), team(1, 1)),
      s2=on("ally_dies", "no refunds", face(1), pick_off(1)))
spare("beyond:ozzie", 2,
      s4=at("A mechanic rides on top", body("drone_mechanic")),
      s2=dusk("Plugged in for the night", mend(4), team(1, 1)))
spare("beyond:ozzie", 3,
      s3=at("Someone to hold the spanner", body("drone_mechanic")),
      s4=dusk("Noodles, then sleep", mend(4), team(1, 1)))
spare("beyond:kaz", 2,
      s4=at("A racer joins the pile-up", body("street_racer")),
      s3=dusk("Hammer out the dents", mend(4), team(1, 1)),
      s2=on("ally_attacks", "bumper first", it(2, 1)))
spare("beyond:kaz", 3,
      s4=at("A van with no plates", body("armoured_hauler")),
      s3=dusk("Sold, no receipt", mend(4), team(1, 1)))
spare("beyond:lumen", 3,
      s4=at("Someone minds the desk", body("stage_manager")),
      s3=dusk("Ears still ringing", mend(4), team(1, 1)))
spare("beyond:warden", 3,
      s4=at("Backup reports to the post", body("checkpoint_bot")),
      s2=dusk("Upgrade twelve", mend(4), best(2, 2)))
spare("beyond:sev", 3,
      s4=at("It copied itself again", body("script_worm")),
      s3=dusk("Defragmented", mend(4), team(1, 1)))
spare("beyond:ommu", 3,
      s2=at("A foothill rolls over", body("sleeping_hill")),
      s3=dusk("Deeper under the snow", mend(4), team(1, 1)))
spare("beyond:hrafa", 2,
      s3=at("A herald, soaked through", body("thunder_herald")),
      s4=dusk("Calm in the middle", mend(4), team(1, 1)),
      s2=at("Flash, then bang", pick_off(3)))
spare("beyond:grenna", 2,
      s3=at("A piece finds its way home", body("shard_mother")),
      s4=dusk("Gold in the cracks", mend(4), team(1, 1)),
      s2=at("A few pieces extra", best(2, 2)))
spare("beyond:kethra", 2,
      s4=at("A small one comes to translate", body("horn_singer")),
      s3=dusk("It said goodnight", mend(4), team(1, 1)),
      s2=at("It cleared its throat", pick_off(3)))
spare("beyond:kethra", 3,
      s4=at("A calf that likes her", body("titan_calf")),
      s2=dusk("Brushes washed and hung up", mend(4), team(1, 1)))
spare("beyond:uvvu", 2,
      s4=at("A tenant comes up for air", body("maw_spawn")),
      s3=dusk("Rent day", mend(4), team(1, 1)))
spare("beyond:ragna", 2,
      s4=at("Another block for the wall", body("rock_hauler")),
      s3=dusk("The top row is laid", mend(5), team(1, 2)),
      s2=at("Somebody watches from the parapet", body("mountain_sling")),
      s5=on("ally_blocks", "stone does not move", back(3)))
spare("beyond:ragna", 3,
      s4=at("Someone brings flat ones", body("mountain_sling")),
      s3=dusk("Ripples settle", mend(4), team(1, 1)),
      s1=on("ally_attacks", "one, two, three", pick_off(2)))
spare("beyond:brunhar", 3,
      s4=at("The herd leans in", body("plains_bison")),
      s2=dusk("Dust, grass, sleep", mend(4), team(1, 1)))
spare("beyond:gaurok", 2,
      s3=at("The valley answers in person", body("echoing_crag")),
      s4=dusk("Still going round", mend(4), team(1, 1)),
      s2=at("Louder the second time", hit(3)))
spare("beyond:gaurok", 3,
      s4=at("A young one at his elbow", body("echoing_crag")),
      s3=dusk("Tales by the fire", mend(5), team(1, 1)),
      s2=at("He clears his throat", body("echoing_crag"), sap(1)),
      s5=at("The old fists remember", best(2, 2)))
spare("beyond:tiko", 3,
      s4=at("A friend joins in", body("playground_friend")),
      s2=dusk("Finally asleep", mend(4), team(1, 1)))
spare("beyond:vellka", 2,
      s3=at("Fresh rope, fresh crew", body("rope_crew")),
      s4=dusk("The night shift sings", mend(4), team(1, 1)))
spare("beyond:vellka", 3,
      s3=at("Somebody was inside the heel", body("forge_golem")),
      s4=dusk("More of them after dark", body("rope_crew"), mend(5)),
      s1=on("ally_attacks", "bronze knuckles", it(2, 1)))

# ---------- Expansion 1, first half ----------
spare("expansion1:annis", 2,
      s3=at("Someone waves from the reeds", body("whispering_hag")),
      s4=dusk("The water closes", mend(4), team(1, 1)))
spare("expansion1:aurenne", 2,
      s1=at("Another shield, another oath", body("crownguard")),
      s4=dusk("They catch up with her", body("crownguard"), mend(5)),
      s3=at("Stand in front", team(1, 2)),
      s5=on("ally_attacks", "for the uncrowned", it(2, 1)))
spare("expansion1:aurenne", 3,
      s2=at("Paid for by the people", body("crownguard")),
      s4=dusk("The crown comes off", mend(4), team(1, 1)))
spare("expansion1:aurick", 2,
      s4=at("Someone hums the low part", body("deck_hummer")),
      s3=dusk("Wax out of your ears", mend(4), team(1, 1)))
spare("expansion1:aurick", 3,
      s3=at("A friend with a chair", body("deck_hummer")),
      s1=dusk("Last orders", mend(3), team(1, 1)))
spare("expansion1:averil", 3,
      s3=at("An apprentice behind the door", body("night_bellows")),
      s1=dusk("Pick the bits out", mend(4), team(1, 1)))
spare("expansion1:ruska", 2,
      s3=at("A rider the same colour", body("reaver_outrider")),
      s4=dusk("She wrings it out", mend(4), team(1, 1)))
spare("expansion1:ruska", 3,
      s4=at("A quarter past already", body("reaver_outrider")),
      s3=dusk("Smoke on the horizon", body("reaver_outrider"), mend(5)),
      s2=at("Torches up", team(2, 1)),
      s1=on("ally_attacks", "the barn goes too", pick_off(2)))
spare("expansion1:vexa", 2,
      s4=at("A favourite with short odds", body("crowd_favourite")),
      s3=dusk("The takings are counted", mend(4), team(1, 1)))
spare("expansion1:vexa", 3,
      s4=at("Challenger twenty changes sides", body("crowd_favourite")),
      s3=dusk("The sweeper sits down", mend(4), team(1, 1)),
      s1=at("Still standing", best(2, 2)))
spare("expansion1:hrodna", 2,
      s3=at("Someone sorts the bones", body("skull_collector")),
      s2=dusk("Sand on the red bits", mend(4), team(1, 1)))
spare("expansion1:hrodna", 3,
      s3=at("A friend found a good one", body("skull_collector")),
      s4=dusk("Another friend, another rock", body("skull_collector"), mend(5)),
      s2=at("This one will not end", team(2, 2)),
      s5=on("ally_attacks", "bonk", pick_off(3)))
spare("expansion1:ottavia", 2,
      s1=at("The left wing", body("legion_drummer")),
      s4=dusk("The right wing", body("legion_drummer"), mend(5)),
      s3=at("Close the jaws", team(2, 1)),
      s2=on("ally_attacks", "from both sides", pick_off(2)))
spare("expansion1:aldric", 2,
      s3=at("A fifth pair of hands", body("dominion_herald")),
      s4=dusk("The tear is stitched", mend(4), team(1, 1)))
spare("expansion1:aldric", 3,
      s3=at("A gap in the row is filled", body("iron_pikeman")),
      s2=dusk("Boots polished", mend(4), team(1, 1)))
spare("expansion1:livia", 3,
      s4=at("A collector knocks once", body("tax_collector")),
      s1=dusk("The vault is shut", mend(4), team(1, 1)),
      s2=at("Final notice", pick_off(3)))
spare("expansion1:ulfra", 2,
      s3=at("Next at the table", body("gorehelm_bruiser")),
      s4=dusk("Ice for the elbow", mend(4), team(1, 1)))
spare("expansion1:ulfra", 3,
      s4=at("A new member signs up", body("gorehelm_bruiser")),
      s3=dusk("He brought his cousin", body("gorehelm_bruiser"), mend(5)),
      s1=at("One more set", team(2, 1)),
      s5=on("ally_attacks", "lift with the legs", pick_off(2)))
spare("expansion1:isveig", 3,
      s4=at("One more at her heels", body("whiteout_wolf")),
      s1=dusk("They lie down in the drift", mend(3), team(1, 0)))
spare("expansion1:brynja", 2,
      s4=at("A skald for the next verse", body("drum_skald")),
      s3=dusk("The slain hum along", body("saga_singer"), mend(5)),
      s2=on("ally_attacks", "it rhymes with grave", it(2, 1)))
spare("expansion1:brynja", 3,
      s4=at("Someone swears it is true", body("saga_singer")),
      s3=dusk("Mead for the teller", mend(4), team(1, 1)))
spare("expansion1:tharald", 2,
      s4=at("He starts on somebody new", body("rune_seer")),
      s3=dusk("The acolytes hold still", body("stone_circle_acolyte"), mend(5)),
      s1=at("Cut it deeper", team(2, 2)),
      s2=at("Bone remembers", hit(3)))
spare("expansion1:tharald", 3,
      s4=at("Someone turns the stone round", body("stone_circle_acolyte")),
      s3=dusk("Now it says shelter", mend(4), team(1, 1)))
spare("expansion1:ulla", 2,
      s1=at("A mother comes to check", body("den_mother")),
      s3=dusk("All in one heap", mend(4), team(1, 1)),
      s4=on("ally_attacks", "play is rough", it(1, 1)))
spare("expansion1:ulla", 3,
      s4=at("Another one wakes", body("den_mother")),
      s3=dusk("And a bigger one", body("frost_bear"), mend(5)),
      s2=at("Who dropped it", team(2, 1)),
      s5=on("ally_attacks", "with everything", pick_off(2)))
spare("expansion1:sigrun", 2,
      s4=at("A novice who saw it too", body("ice_reader_novice")),
      s3=dusk("The wind drops", mend(4), team(1, 1)))
spare("expansion1:ignatia", 3,
      s4=at("Someone with steady hands", body("library_warden")),
      s2=dusk("Salve on the letters", mend(4), team(1, 1)))
spare("expansion1:hadda", 2,
      s4=at("Bricks with ideas of their own", body("brick_golem")),
      s3=dusk("The fire is fed", mend(4), team(1, 1)),
      s2=at("Bake it harder", best(2, 2)))
spare("expansion1:hadda", 3,
      s3=at("Swept up and set right", body("clay_golem")),
      s4=dusk("Glue dries overnight", mend(4), team(1, 1)))
spare("expansion1:caldera", 2,
      s4=at("A priest walks the new shore", body("cinder_priest")),
      s3=dusk("It cools into rock", mend(4), team(1, 1)))
spare("expansion1:caldera", 3,
      s4=at("Something gets out early", body("lava_hound")),
      s3=dusk("The ground sighs", mend(4), team(1, 0)))
spare("expansion1:garn", 2,
      s4=at("A smith who does not ask", body("steam_smith")),
      s3=dusk("The trough is drained", mend(4), team(1, 1)),
      s2=at("It hisses", hit(3)))
spare("expansion1:garn", 3,
      s4=at("A keeper for the good hammer", body("hissing_forge_keeper")),
      s1=dusk("He holds it to the light", mend(4), team(1, 1)),
      s2=at("That one", best(2, 2)))
spare("expansion1:hulda", 2,
      s3=at("Fitted, buckled, sent out", body("ingot_hauler")),
      s4=dusk("The goose approves", mend(4), team(1, 1)))
spare("expansion1:hulda", 3,
      s3=at("Someone carries the bucket", body("ingot_hauler")),
      s4=dusk("Another load of spoons", body("ingot_hauler"), mend(5)),
      s2=at("Melted, poured, sharpened", team(2, 2)),
      s1=on("ally_attacks", "that was yours", pick_off(2)))
spare("expansion1:ambrel", 2,
      s4=at("A guard who has seen things", body("gallery_guard")),
      s3=dusk("Closing time", mend(4), team(1, 1)))
spare("expansion1:ambrel", 3,
      s3=at("A docent for the mammoth", body("clockwork_docent")),
      s4=dusk("The lights go down", mend(4), team(1, 1)))
spare("expansion1:pell", 3,
      s3=at("The replacement has arrived", body("steam_walker")),
      s4=dusk("Filed under solved", mend(4), team(1, 1)))
