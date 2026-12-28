"""Every champion above 7, the spare star sets (sets 2 and 3), part 1: Astralab, base game, half of Worlds Beyond.

    spare("base:kael", 3, s3=at("The crowd sends one down", body("hunt_master")))
    -> star 3 of Kael's third set gains "Round Start: The crowd sends one down: summon a Hunt Master."

The words are raise_core.py's; tools/star_sets.py puts the clauses behind the design's own text.
"""
from star_dynamic.raise_core import *  # noqa: F401,F403

# ---------- Astralab ----------
spare("astra_elight:elight_aurelian", 2,
      s3=at("The pews fill up", body("dawn_cleric")),
      s4=dusk("Evening prayers", mend(4), team(1, 1)))
spare("astra_elight:odile", 2,
      s4=at("Another ringer climbs the stair", body("belltower_guard")),
      s3=dusk("The bronze hums on", mend(4), team(1, 1)),
      s2=on("ally_blocks", "the bell answers", pick_off(2)))
spare("astra_elight:odile", 3,
      s4=at("The column closes up", body("belltower_guard")),
      s3=dusk("A stranger joins the mourners", body("belltower_guard"), mend(4)),
      s2=on("ally_attacks", "the drum keeps time", it(2, 1)))
spare("astra_elight:benedikt", 2,
      s3=at("A squire takes up the load", body("abbey_squire")),
      s4=dusk("The next pair of hands", body("armourer_of_the_order"), mend(5)),
      s2=at("Old iron, new polish", team(2, 1)),
      s5=on("ally_attacks", "a saint's weight behind it", pick_off(2)))
spare("astra_elight:benedikt", 3,
      s4=at("Someone has to hold the tongs", body("abbey_squire")),
      s3=dusk("The coals are banked", mend(4), team(1, 1)),
      s6=at("Strike while it glows", hit(3)))
spare("astra_elight:ysmeine", 3,
      s3=at("One more takes the vow", body("precentor")),
      s4=dusk("Breathe out", mend(5), team(1, 2)),
      s5=on("ally_blocks", "nobody raises their voice", it(2, 2)))
spare("astra_elight:lumen", 3,
      s3=at("The keeper's watch changes", body("night_patrol")),
      s4=dusk("The lamp turns inland", mend(4), team(1, 1)))
spare("astra_elight:celestine", 3,
      s4=at("Room for one more", body("chrism_bearer")),
      s2=dusk("Goodnight, all of you", mend(3), team(1, 1)))
spare("astra_elight:aldwin", 2,
      s3=at("A second for the duel", body("bulwark_knight")),
      s4=dusk("Salute, and rest", mend(4), best(2, 2)))
spare("astra_elight:aldwin", 3,
      s3=dusk("The line dresses its ranks", mend(3), team(1, 1)),
      s4=at("Another rim locks in", body("bulwark_knight")))
spare("astra_elight:mirabel", 2,
      s4=at("Bare feet on the road", body("beggar_pilgrim")),
      s2=dusk("More catch up by nightfall", body("almoner"), mend(5)),
      s3=on("ally_attacks", "nothing to lose", it(2, 1)),
      s5=at("Running makes you strong", team(1, 1)))
spare("astra_elight:mirabel", 3,
      s3=at("The queue grows by one", body("almoner")),
      s4=dusk("Supper is shared out", mend(4), team(1, 1)))
spare("astra_elight:seraphine", 2,
      s3=at("A hand reaches up", body("font_keeper")),
      s4=dusk("Wings folded over all of them", mend(3), team(1, 1)))
spare("astra_elight:halvard", 2,
      s4=at("Muster at the pass", body("oathsworn_militia")),
      s5=dusk("The hundred and first", body("oathsworn_militia"), mend(5)),
      s3=at("Shoulder to shoulder", team(1, 2)),
      s2=on("ally_blocks", "the pass holds", back(3)))
spare("astra_rev:rev_eternus", 3,
      s4=at("A keeper for every door", body("rev_keeper")),
      s3=dusk("The knocking stops", mend(5), team(1, 1)),
      s2=on("spell_cast", "the seal hums", pick_off(2)))
spare("astra_rev:unburdened", 2,
      s4=at("Another sets his name down", body("drifting_sage")),
      s2=dusk("The wind brings company", body("drifting_sage"), mend(5)),
      s3=on("ally_attacks", "nothing weighs it down", it(2, 1)),
      s5=at("Lighter still", team(1, 1)))
spare("astra_rev:null", 3,
      s4=at("Something climbs back out", body("voidspawn")),
      s3=dusk("The hole breathes in", mend(3), team(1, 1)))
spare("astra_rev:orvanne", 2,
      s4=at("Next on the list", body("echo_warden")),
      s3=dusk("Interest accrues", body("echo_of_the_vanguard"), mend(5)),
      s2=at("Payment is due", hit(3)),
      s5=at("The dead stand straighter", team(1, 1)))
spare("astra_rev:orvanne", 3,
      s4=at("A second voice", body("echo_of_the_vanguard")),
      s2=dusk("A third, a little lower", body("echo_warden"), mend(5)),
      s3=at("The chord swells", team(2, 1)),
      s5=on("ally_attacks", "the note cracks stone", pick_off(2)))
spare("astra_rev:kethra", 2,
      s4=at("Weight on her side", body("counterweight")),
      s3=dusk("The pan settles", mend(4), team(1, 1)),
      s2=at("The other pan rises", sap(2)))
spare("astra_rev:ilyth", 3,
      s3=at("Another egg splits", body("star_larva")),
      s4=dusk("It licks its wounds shut", mend(4), team(1, 1)))
spare("astra_rev:azrakel", 3,
      s4=at("The guard walks in front", body("rev_guardian")),
      s3=dusk("Dust settles on crowns", mend(4), team(1, 1)),
      s2=on("ally_attacks", "marble cracks", it(2, 0)))
spare("astra_rev:thessilune", 2,
      s4=at("Someone steps out of the glass", body("upside_sentinel")),
      s3=dusk("Moonlight on the water", mend(4), team(1, 1)),
      s2=on("ally_blocks", "the mirror strikes back", back(2)))
spare("astra_rev:thessilune", 3,
      s3=at("The ceiling sends a guard", body("upside_sentinel")),
      s4=dusk("Up is down again", mend(4), hit(2)))
spare("astra_rev:morvath", 2,
      s4=at("One of the late ones arrives", body("stillness_warden")),
      s3=dusk("No one breathes", mend(3), team(1, 1)))
spare("astra_rev:morvath", 3,
      s3=at("An heir with rusty hands", body("void_monk")),
      s2=dusk("What flakes off is kept", mend(4), team(1, 1)))
spare("astra_torment:torment_king", 3,
      s4=at("Another tithe, another taker", body("dread_tithe_taker")),
      s3=dusk("The hall bows", mend(4), team(1, 1)))
spare("astra_torment:vexis", 2,
      s4=at("One more cell stands open", body("gaol_warder")),
      s3=dusk("Lights out", mend(4), team(1, 1)),
      s2=on("ally_attacks", "the chain swings first", it(2, 0)))
spare("astra_torment:vexis", 3,
      s3=at("A turnkey who asks nothing", body("gaol_warder")),
      s4=dusk("The hatch is shut", mend(4), pick_off(3)))
spare("astra_torment:hollowmaw", 2,
      s4=at("The pens need hands", body("votive_bearer")),
      s2=dusk("Everyone eats tonight", mend(4), team(1, 1)))
spare("astra_torment:hollowmaw", 3,
      s3=at("A bearer for the pit", body("reliquary_bearer")),
      s4=dusk("It rolls over in its sleep", mend(4), best(2, 2)))
spare("astra_torment:seratha", 2,
      s4=at("The herald brings a friend", body("fever_nurse")),
      s6=dusk("They sleep in a heap", mend(3), team(1, 1)))
spare("astra_torment:ysgarde", 3,
      s3=at("A squire with a grievance", body("grudge_squire")),
      s4=dusk("Another line is crossed out", mend(4), team(1, 1)),
      s2=on("ally_attacks", "remember this one", pick_off(2)))
spare("astra_torment:grizelda", 2,
      s3=at("Something climbs out of the pot", body("hags_familiar")),
      s2=dusk("A last stir before bed", mend(4), team(1, 1)))
spare("astra_torment:brask", 2,
      s3=at("A new hand on the rope", body("block_apprentice")),
      s4=dusk("The village goes home", mend(4), team(1, 1)))
spare("astra_torment:brask", 3,
      s3=at("Someone to carry the block", body("cell_torturer")),
      s4=dusk("An apprentice sweeps up", body("block_apprentice"), mend(5)),
      s2=at("The edge is wet and ready", best(2, 1), hit(2)))

# ---------- base game ----------
spare("base:veyra", 3,
      s3=at("A penitent steps in front", body("red_vow_penitent")),
      s4=dusk("The thorns are pulled out", mend(4), team(1, 1)))
spare("base:orla", 3,
      s4=at("A striker for the second verse", body("smith")),
      s3=dusk("The embers hum", mend(4), team(1, 0)))
spare("base:kael", 3,
      s3=at("The gates let one in", body("hunt_master")),
      s2=dusk("Bow to the cheap seats", mend(5), team(1, 1)),
      s1=on("ally_attacks", "the crowd roars", it(2, 1)))
spare("base:ysolde", 2,
      s3=at("A gardener with cold hands", body("snowbound_seer")),
      s2=dusk("Frost on the hedges", mend(4), team(1, 1)),
      s4=at("Watch the icicles", hit(2)))
spare("base:tamsin", 2,
      s3=at("Wound tight and off it goes", body("clockwork_sharpshooter")),
      s6=dusk("Back in the toy box", mend(4), team(1, 1)),
      s2=on("ally_attacks", "tick, tick, bang", pick_off(1), who="construct"))
spare("base:corvin", 3,
      s3=at("A lantern joins the flock", body("lantern_keeper")),
      s2=dusk("All are counted", mend(4), team(1, 1)))
spare("base:kaito", 2,
      s3=at("A student stays behind to sweep", body("sky_monk")),
      s4=dusk("Tea, and then silence", mend(4), team(1, 1)))
spare("base:kaito", 3,
      s4=at("A sparring partner bows in", body("sky_monk")),
      s3=dusk("Wrap the knuckles", mend(4), team(1, 1)),
      s1=on("ally_attacks", "ninety-eight to go", it(2, 0)))
spare("base:varek", 2,
      s3=at("A second holds his coat", body("ashen_second")),
      s4=dusk("Ash brushed from the collar", mend(4), team(1, 1)),
      s2=dusk("Another blade swears in", body("ashen_second")),
      s1=on("ally_blocks", "on guard", back(3)))
spare("base:varek", 3,
      s1=at("The order rides in", body("ashen_second")),
      s2=dusk("Campfires in a row", mend(3), team(1, 1)))
spare("base:gorm", 2,
      s3=at("Someone brings the next course", body("morsel_herder")),
      s4=dusk("Leftovers walk in by themselves", body("rot_hound"), mend(5)),
      s2=at("Second breakfast", best(3, 3)),
      s5=at("A belch like thunder", sweep(1)))
spare("base:specimen_v", 2,
      s1=at("A new sample is poured", body("vat_automaton")),
      s2=dusk("The tissue closes", mend(4), team(1, 1)))
spare("base:grask", 2,
      s1=at("A drummer keeps the red time", body("rage_drummer")),
      s2=dusk("The scarred ones wake", body("scarred_veteran"), mend(5)),
      s4=at("Seeing red", team(2, 1)),
      s5=on("ally_attacks", "do not stop", pick_off(2)))
spare("base:grask", 3,
      s3=at("A cupbearer with old wounds", body("scarred_veteran")),
      s4=dusk("Drink deep", mend(4), team(1, 1)))
spare("base:sefa", 2,
      s1=at("A keeper tends the wick", body("pyre_keeper")),
      s3=dusk("Out of the ash again", body("ember_returner"), mend(5)),
      s2=at("The flame stands taller", team(1, 1), best(1, 1)),
      s6=at("Too bright to look at", hit(3)))
spare("base:sefa", 3,
      s4=at("Something small follows the light", body("ember_returner")),
      s3=dusk("Wings folded by the lamp", mend(3), team(1, 0)))
spare("base:vesna", 2,
      s4=at("A scribe feeds the kiln", body("cinder_scribe")),
      s2=dusk("The clay sets", mend(4), team(1, 1)),
      s6=at("Open the kiln door", hit(2)))
spare("base:vesna", 3,
      s3=at("Another page gets up", body("cinder_scribe")),
      s6=dusk("Ash drifts home", mend(3), team(1, 1)))
spare("base:tibbet", 2,
      s1=at("A piper for the king", body("thistle_piper")),
      s4=dusk("Watered at sundown", mend(4), team(1, 1)))
spare("base:rosalind", 2,
      s1=at("A second singer, very pale", body("duet_singer")),
      s4=dusk("The last note hangs", mend(4), pick_off(3)))
spare("base:rosalind", 3,
      s4=at("Another voice falls into step", body("duet_singer")),
      s3=dusk("Flags furled", mend(4), team(1, 1)))
spare("base:hesper", 2,
      s1=at("Someone brave holds the rod", body("lightning_rod_keeper")),
      s4=dusk("Static in the sails", mend(3), team(1, 1)))
spare("base:hesper", 3,
      s1=at("The night shift at the lens", body("lightning_rod_keeper")),
      s4=dusk("Cold light, calm water", mend(3), team(1, 1)))
spare("base:garrow", 2,
      s4=at("A cousin from the far side", body("cairn_keeper")),
      s1=dusk("Stew for everyone", mend(4), team(1, 1)))
spare("base:garrow", 3,
      s4=at("Stones start to roll", body("cairn_keeper")),
      s1=dusk("The slope settles", mend(4), team(1, 1)))
spare("base:kettu", 3,
      s3=at("A boulder with legs", body("shellback_hermit")),
      s4=dusk("The valley goes quiet", mend(4), team(1, 1)),
      s2=at("Pebbles first", pick_off(3)))
spare("base:mordaunt", 2,
      s4=at("One more set of paws", body("fog_lamb")),
      s3=dusk("Fog in the kennels", mend(4), team(1, 1)))
spare("base:corra", 2,
      s1=at("A new fence for the goods", body("magpie_fence")),
      s4=dusk("Count it twice", mend(4), team(1, 1)))
spare("base:corra", 3,
      s3=at("Crew works for a song", body("keepsake_peddler")),
      s1=dusk("Broke, and cheerful", mend(4), team(1, 1)))
spare("base:liesl", 2,
      s4=at("Stitched before breakfast", body("loom_sprite")),
      s3=dusk("Tucked in, one by one", mend(4), team(1, 1)))
spare("base:anselm", 2,
      s3=at("A pilot comes aboard", body("tide_pilot")),
      s4=dusk("New planks, fresh tar", mend(4), team(1, 1)),
      s1=on("ally_attacks", "full broadside", pick_off(2)))
spare("base:oswin", 2,
      s1=at("The bell is answered", body("drowned_bellringer")),
      s4=dusk("Hum of the trench", mend(3), team(1, 1)))
spare("base:oswin", 3,
      s1=at("A ringer swims down to help", body("drowned_bellringer")),
      s3=dusk("Something came up with the net", body("drowned_bellringer"), mend(5)),
      s4=at("Barnacles make fine armour", team(1, 2)),
      s2=on("ally_attacks", "the anchor swings", pick_off(2)),
      s6=refill("he dives again", "drowned_bellringer"))
spare("base:velzhar", 2,
      s2=at("A feeler tests the air", body("void_tendril")),
      s3=dusk("The rift digests", mend(4), team(1, 1)))
spare("base:velzhar", 3,
      s1=at("The sentence grows an arm", body("void_tendril")),
      s3=dusk("Whispered shut", mend(3), team(1, 1)))
spare("base:hessa", 2,
      s3=at("Pick a hammer, any hammer", body("apprentice_smith")),
      s4=dusk("Packed up for the road", mend(4), team(1, 1)))
spare("base:hessa", 3,
      s3=at("A guard for the kiln", body("kiln_guard")),
      s2=dusk("Fold it once more", mend(4), team(1, 1)),
      s5=at("One edge, one cut", hit(3)))
spare("base:mirela", 3,
      s2=at("An acolyte reads their names", body("omen_reader")),
      s3=dusk("The figures lie down", mend(4), team(1, 1)))
spare("base:lio", 2,
      s3=at("Someone learns the refrain", body("echo_novice")),
      s4=dusk("They hum it home", mend(3), team(1, 1)))
spare("base:lio", 3,
      s3=at("A listener takes a seat", body("echo_novice")),
      s2=dusk("He draws breath", mend(3), best(2, 2)))
spare("base:rhoswen", 2,
      s4=at("The watch is doubled", body("undying_watchman")),
      s3=dusk("Snow covers the tracks", mend(4), team(1, 1)))
spare("base:rhoswen", 3,
      s3=at("They still report for duty", body("undying_squire")),
      s2=dusk("The first watch turns in", body("undying_watchman"), mend(5)),
      s5=at("Old steel, old habits", team(2, 1)),
      s6=on("ally_dies", "the cold takes one back", pick_off(2)))
spare("base:tova", 2,
      s3=at("A drummer in the reeds", body("dominion_drummer")),
      s1=dusk("Gone before the horn", mend(4), team(1, 1)))
spare("base:oren", 3,
      s3=at("Something large follows him home", body("thornwild_elk")),
      s2=dusk("Winter fat", mend(5), team(1, 1)),
      s1=on("ally_blocks", "claws out", back(3)))
spare("base:brisa", 3,
      s1=at("A neighbour at the gate", body("briar_guardian")),
      s2=dusk("Pruned and mended", mend(3), team(1, 1)))

# ---------- Worlds Beyond, first half ----------
spare("beyond:ixa", 2,
      s4=at("One small one hears it", body("listening_drone")),
      s3=dusk("The harmony gets deeper", body("starwake_choir"), mend(5)),
      s2=at("They hum in tune", team(2, 1)),
      s5=on("ally_attacks", "a chord like a blade", pick_off(2)))
spare("beyond:ixa", 3,
      s4=at("Ground crew for the landing", body("beacon_tech")),
      s3=dusk("Someone keeps listening", body("listening_drone"), mend(5)),
      s2=at("Signal received", hit(3)),
      s5=at("They sent plating too", team(1, 2)))
spare("beyond:nnel", 3,
      s3=at("A failed draft that lived", body("splice_larva")),
      s4=dusk("The seams knit", mend(5), team(1, 1)),
      s2=at("Version nine hundred", best(2, 2)))
spare("beyond:hayato", 3,
      s4=at("A pupil waits in the rain", body("rain_sentry")),
      s3=dusk("Moss grows over the cuts", mend(4), team(1, 1)),
      s2=on("ally_attacks", "one cut", pick_off(3)))
spare("beyond:chiyo", 2,
      s3=at("The garden sends a keeper", body("garden_keeper")),
      s4=dusk("Sap rises", mend(3), team(1, 1)))
spare("beyond:chiyo", 3,
      s4=at("A dancer with a straight razor", body("blossom_dancer")),
      s3=dusk("Petals hide the blood", mend(4), pick_off(3)))
spare("beyond:kuroha", 2,
      s3=at("One was already in the room", body("smoke_runner")),
      s2=dusk("Back to the rafters", mend(3), team(1, 1)))
spare("beyond:hoshi", 2,
      s3=at("Ink still wet, it bows", body("library_aide")),
      s4=dusk("A bigger sheet this time", body("seal_prefect"), mend(5)),
      s2=at("Folded twice for strength", team(1, 1)),
      s5=on("ally_attacks", "paper cuts", pick_off(2)))
spare("beyond:hoshi", 3,
      s3=at("A prefect at the edge of the ring", body("library_aide")),
      s4=dusk("The circle glows", mend(4), team(1, 1)),
      s2=at("Seventh stroke", pick_off(3)))
spare("beyond:haru", 2,
      s4=at("Somebody turns up for practice", body("club_captain")),
      s3=dusk("Stretch, water, sleep", mend(4), team(1, 1)))
spare("beyond:haru", 3,
      s3=at("A name is added to the list", body("new_friend")),
      s4=dusk("Lanterns down, broom out", mend(4), team(1, 1)),
      s2=at("Stalls open early", body("club_captain")))
spare("beyond:kaiden", 2,
      s3=at("A capsule clicks open", body("signal_cadet")),
      s4=dusk("Refuel and patch", mend(4), team(1, 1)),
      s1=on("ally_attacks", "for the city", it(1, 1)))
spare("beyond:kaiden", 3,
      s3=at("Patrol keeps the street clear", body("patrol_mech")),
      s1=dusk("The timer resets", mend(4), team(1, 1)),
      s4=at("Blinking faster", hit(2)))
spare("beyond:koharu", 3,
      s4=at("A runner on the mark", body("first_year_runner")),
      s2=dusk("Cool down lap", mend(4), team(1, 1)))
spare("beyond:takumi", 2,
      s4=at("Mechanic number seven", body("deck_mechanic")),
      s3=dusk("The robot says goodnight", mend(4), team(1, 1)))
spare("beyond:takumi", 3,
      s3=at("The chief waves him off", body("hangar_chief")),
      s4=dusk("Let the engine tick", mend(4), team(1, 1)))
spare("beyond:tokiko", 2,
      s3=at("The same student walks in", body("loop_student")),
      s4=dusk("Still eleven fifty-nine", mend(4), team(1, 1)))
spare("beyond:tokiko", 3,
      s4=at("One of her stayed behind", body("clock_tower_keeper")),
      s2=dusk("She writes it all down", mend(4), team(1, 1)))
spare("beyond:ayame", 3,
      s3=at("A monitor walks beside her", body("hall_monitor")),
      s4=dusk("Detention is over", mend(4), team(1, 1)))
spare("beyond:kyo", 2,
      s4=at("Someone hears him shouting", body("mind_reader")),
      s3=dusk("The ringing fades", mend(4), team(1, 1)))
spare("beyond:reiko", 2,
      s3=at("Minutes will be taken", body("council_clerk")),
      s4=dusk("Meeting adjourned", mend(4), team(1, 1)),
      s2=at("Motion carried", pick_off(3)))
spare("beyond:reiko", 3,
      s4=at("A clerk dusts the arm rests", body("council_clerk")),
      s2=dusk("Long may she sit", mend(4), team(1, 1)),
      s3=at("Rise for the president", best(2, 2)))
spare("beyond:grady", 2,
      s4=at("A foreman paces out the cord", body("blast_foreman")),
      s3=dusk("Another crate, another man", body("blast_foreman"), mend(5)),
      s2=at("Biggest charge yet", team(1, 2), hit(2)),
      s5=on("ally_attacks", "sparks fly", pick_off(2)))
spare("beyond:grady", 3,
      s3=at("Fingers in your ears", body("blast_foreman")),
      s4=dusk("Smoke clears", mend(4), team(1, 1)))
spare("beyond:jed", 3,
      s4=at("Somebody digs anyway", body("sluice_digger")),
      s3=dusk("Boards over the shaft", mend(3), team(1, 1)))
spare("beyond:mae", 2,
      s4=at("A friend loads her spare", body("trick_shooter")),
      s3=dusk("Cold water, steady hands", mend(4), team(1, 1)))
spare("beyond:mae", 3,
      s3=at("A courier who shoots back", body("trick_shooter")),
      s4=dusk("Sealed and stamped", mend(4), team(1, 1)))
spare("beyond:wren", 2,
      s4=at("It followed her out", body("wild_foal")),
      s3=dusk("Hooves on soft ground", mend(4), team(1, 1)))
spare("beyond:wren", 3,
      s2=at("Another one through the gate", body("wild_foal")),
      s3=dusk("Rails up, water out", mend(4), team(1, 1)))
spare("beyond:hosea", 2,
      s3=at("Track goes down ahead of it", body("track_layer")),
      s4=dusk("Coal, water, go", mend(4), team(1, 1)))
spare("beyond:linnet", 2,
      s4=at("A collector knocks politely", body("doll_collector")),
      s3=thick_walls("The nursery door is padded", 2),
      s2=dusk("Everyone back on the shelf", mend(3), team(1, 1)))
spare("beyond:linnet", 3,
      s4=at("Someone holds the thread", body("doll_collector")),
      s3=thick_walls("A pin through every curse", 2),
      s6=dusk("The needle is put away", mend(3), team(1, 1)))
spare("beyond:thale", 2,
      s4=at("Hired, no questions", body("night_watchman")),
      s3=dusk("Reports on his desk by ten", mend(4), team(1, 1)))
spare("beyond:thale", 3,
      s4=at("A constable at the door", body("night_watchman")),
      s3=dusk("Nobody sleeps, but nobody dies", mend(4), team(1, 1)),
      s2=at("Everyone looks at one chair", pick_off(3)))
spare("beyond:edmund", 2,
      s3=at("A brother on the moor", body("black_moor_hound")),
      s4=dusk("They sleep in shifts", mend(3), team(1, 1)))
spare("beyond:edmund", 3,
      s4=at("The hound sits at his feet", body("black_moor_hound")),
      s2=dusk("One more link in the chain", mend(4), team(1, 1)))
spare("beyond:aisling", 2,
      s4=at("Someone comes to listen", body("graveyard_mourner")),
      s3=dusk("Hush now", mend(4), team(1, 1)))
spare("beyond:aisling", 3,
      s4=at("A widow walks behind her", body("grieving_widow")),
      s3=dusk("The graves hum along", mend(5), team(1, 1)),
      s2=dusk("Late to the funeral", body("graveyard_mourner")),
      s5=at("One long note", hit(2)))
spare("beyond:nell", 2,
      s4=at("Its shadow has feathers", body("churchyard_raven")),
      s3=dusk("Roost on the steeple", mend(4), team(1, 1)))
spare("beyond:grimwald", 2,
      s4=at("Another plinth stands empty", body("cathedral_sentinel")),
      s3=dusk("Stone by daybreak", mend(4), team(1, 1)),
      s2=on("ally_attacks", "slate rains down", pick_off(1)))
spare("beyond:grimwald", 3,
      s4=at("A sentinel props the arch", body("cathedral_sentinel")),
      s3=dusk("Mortar and patience", mend(4), team(1, 1)),
      s2=at("Mind your head", hit(3)))
spare("beyond:mereku", 2,
      s4=at("A guard for the procession", body("tomb_guard")),
      s3=dusk("Incense at the tomb door", mend(4), team(1, 1)))
spare("beyond:mereku", 3,
      s3=at("A bearer brings the next jar", body("canopic_jar_bearer")),
      s4=dusk("Fresh linen", mend(4), team(1, 1)),
      s2=at("Another piece fits", best(2, 2)))
spare("beyond:ashenti", 3,
      s3=at("The wind has hands", body("dune_wraith")),
      s4=dusk("Sand in every wound", mend(4), team(1, 1)),
      s2=at("It blows harder", sweep(1)))
spare("beyond:nebkhet", 3,
      s4=at("A mason brings today's stone", body("stone_mason")),
      s3=dusk("Tools down at sunset", mend(3), team(1, 1)))
spare("beyond:hekau", 2,
      s4=at("A reader who never left", body("stone_sphinx")),
      s3=dusk("Scrolls rolled up", mend(3), team(1, 1)))
spare("beyond:ourin", 3,
      s4=at("Somebody still turns the glass", body("water_clock_keeper")),
      s3=dusk("He is in no hurry", mend(5), team(1, 1)),
      s2=on("ally_blocks", "wait", it(1, 2)))
