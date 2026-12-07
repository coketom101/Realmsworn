# Everywhere buffs: what changed (2026-12-07)

Thomas asked for an Everywhere buff keyword and for the effects that fit it to use it. Each entry below still does
everything it did on the board and now also reaches the matching cards in hand, in the deck and summoned or created
later (buffs only). Made by `python tools/everywhere_pass.py`; the rules are in its docstring.

Totals: 301 entries. By kind: cards 169, treasures 7, star powers 37, Champion Marks 24, relics 28, items 28, adventure powers 8. By pack: astra_elight 6, astra_rev 8, astra_torment 6, base 56, beyond 171, expansion1 53, hellbreak 1.

## Sims

The 64 champions whose own kit pieces (stars, Marks, signature relics, support cards) changed most played Nightmare:
The Ashen Road at level 30 with every star, Story, weaker enemies, 8 runs each (`tools/balance_sweep.py`), on main
before this change and after it: 288/512 (56.2%) before, 310/512 (60.5%) after. Biggest gains: Ommu and Halden
(+3 of 8), Grady, Mirthmaker, Nebkhet, Tavi, Vashka, Warden (+2). No champion lost more than 1 of 8 (noise). Enemies
were not changed.

## Cards (169)

| Id | Name | New text |
|---|---|---|
| astra_elight:crusade | Call to Crusade | Grant your Templars Everywhere +2\|+1. Draw 1. |
| astra_elight:lightbringer | Lightbringer | When summoned: Grant your Templars Everywhere +1\|+0. |
| astra_rev:call_the_echoes | Call the Echoes | Draw 2. Grant your allies with Recur Everywhere +1\|+1. |
| astra_rev:final_echo | Final Echo | When summoned: Grant your other allies with Recur Everywhere +1\|+1. |
| astra_rev:morvath_3 | Morvath, the Last Silence | Entropy: Round End: Every unit without Endure gets -1\|-1, then deal 1 to the enemy Nexus for each enemy and grant your Endure allies Everywhere +1\|+1. |
| astra_rev:star_wyrm_hatchling | Star-Wyrm Hatchling | When summoned: Grant your other Voidborn Everywhere +1\|+1. |
| astra_torment:dread_packleader | Dread Packleader | When summoned: Grant your other Beasts Everywhere +1\|+0. |
| astra_torment:hungering_altar | The Hungering Altar | Round Start: Grant your Last Breath allies Everywhere +1\|+1. |
| astra_torment:moonless_night | Moonless Night | Round Start: Grant your Terror allies Everywhere +1\|+0. |
| astra_torment:night_mare | Night Mare | When summoned: Grant your Terror allies Everywhere +1\|+0. |
| base:arena_champion | Arena Champion | When summoned: Grant your other allies with Rivalry Everywhere +1\|+1. |
| base:assimilate | Assimilate | Kill an ally. Grant your champions Everywhere +2\|+2. |
| base:banneret_of_the_ninth | Banneret of the Ninth | When summoned: Grant your other Knights and Soldiers Everywhere +1\|+1. |
| base:bitter_contender | Bitter Contender | When summoned: Grant your other allies with Rivalry Everywhere +1\|+0. |
| base:blade_initiate | Blade Initiate | When summoned: Grant your champions Everywhere +1\|+0. |
| base:briar_stag | Briar Stag | When summoned: Grant your other Beasts Everywhere +1\|+1. |
| base:call_in_favours | Call in Favours | Draw 2. If you have 6 or more cards in hand, grant your champions Everywhere +1\|+1 and add 1 Hoard. |
| base:call_the_burrows | Call the Burrows | Summon three Thistlings. Grant your Thistlings Everywhere +1\|+0. |
| base:crimson_cantor | Crimson Cantor | When summoned: Grant your other Bloodsworn Everywhere +1\|+1. |
| base:crucible_drake | Crucible Drake | When summoned: Deal 3 to the strongest enemy. Grant your other Drakes Everywhere +2\|+0. |
| base:drift_giant | Drift Giant | When summoned: Grant your other Giants Everywhere +2\|+2. |
| base:edge_warden | Edge Warden | When summoned: Grant your allies with Oathbound Everywhere +0\|+1. |
| base:fattening_feast | Fattening Feast | Summon two Morsels. Grant your champions Everywhere +1\|+1. |
| base:growth_tank | Growth Tank Array | Round Start: Grant your Constructs Everywhere +1\|+0. |
| base:hearth_drakeling | Hearth Drakeling | When summoned: Grant your other Drakes Everywhere +1\|+1. |
| base:heir_of_the_fallen | Heir of the Fallen | When summoned: Heal your champions 2 and grant them Everywhere +0\|+2. |
| base:last_standard | Last Standard-Bearer | When summoned: Grant your champions Everywhere Challenger and +1\|+1. |
| base:marsh_banquet | Marsh Banquet | Summon 2 Morsels. Grant your champions Everywhere +1\|+1. |
| base:morsel | Morsel | Round End: If you have a champion, grant your champions Everywhere +1\|+1, add 1 Morsel Eaten and kill me. |
| base:mountain_abbot | Mountain Abbot | When summoned: Grant your other Monks Everywhere +1\|+2. |
| base:oath_renewed | Oath Renewed | Grant your allies with Legacy Everywhere +1\|+1. |
| base:oathkeeper_knight | Oathkeeper Knight | When summoned: Grant your champions Everywhere +1\|+1. |
| base:saga_singer | Saga Singer | When summoned: Grant your champions Everywhere +1\|+1. |
| base:scarred_pitlord | Scarred Pitlord | When summoned: Grant your other Gladiators Everywhere Challenger. |
| base:scrap_haul | Scrap Haul | Discard your 2 cheapest cards. Create 2 Sparks in hand and grant your champions Everywhere +1\|+1. |
| base:standard_drummer | Standard Drummer | When summoned: Grant your other Soldiers Everywhere +1\|+0. |
| base:starwatch_orrery | Starwatch Orrery | Countdown 3: Draw 3. Grant your Celestials Everywhere +2\|+2. |
| base:steamforged_juggernaut | Steamforged Juggernaut | When summoned: Grant your other Constructs Everywhere +1\|+1 and Tough. |
| base:sworn_second | Sworn Second | Last Breath: Grant your champions Everywhere +1\|+1. |
| base:the_long_cairn | The Long Cairn | Round Start: Grant your Giants Everywhere +1\|+1. |
| base:tinkers_workshop | Tinker's Workshop | Round End: Grant your Constructs Everywhere +1\|+0. |
| base:warren_captain | Warren Captain | When summoned: Grant your Thistlings Everywhere +1\|+1. |
| beyond:aerie_hearth | Aerie Hearth | When an allied countdown ends, grant your drakes Everywhere +1\|+1. |
| beyond:alpha_wolf | Grey Alpha | When summoned: Grant your Beasts Everywhere Feral. |
| beyond:android_bartender | Android Bartender | When summoned: Grant your other Sync allies Everywhere +1\|+1. |
| beyond:avalanche_titan | Avalanche Titan | When summoned: Grant your Elementals Everywhere +1\|+1. |
| beyond:barnaby_3 | Barnaby, Master of the Menagerie | Round Start: Advance your cages by 1. Round End: Grant your beasts Everywhere +1\|+1. |
| beyond:bedtime_story | Bedtime Story | Grant your drakes Everywhere +0\|+2. Draw 1. |
| beyond:big_sister_drake | Big Sister Drake | When summoned: Grant your other drakes Everywhere +1\|+1. |
| beyond:blood_of_the_clans | Blood of the Clans | Summon a Clan Whelp. Grant your drakes Everywhere +1\|+1. |
| beyond:brooding_ground | Brooding Ground | Lay a Drake Egg. Grant your drakes Everywhere +1\|+1. |
| beyond:calling_of_the_herd | Calling of the Herd | Summon a Titan Foal. Grant your Titans Everywhere +1\|+1. |
| beyond:camera_drone | Camera Drone | When summoned: Grant your other Drones Everywhere +1\|+0. |
| beyond:clan_elder | Clan Elder | When summoned: Grant your other drakes Everywhere +1\|+1. |
| beyond:clan_reunion | Clan Reunion | Summon 2 Clan Runners. Grant your drakes Everywhere +1\|+1. |
| beyond:clanfire_feast | Clanfire Feast | Grant your drakes Everywhere +1\|+1. |
| beyond:class_3b_homeroom | Class 3-B Homeroom | Round Start: If you have 3 or more allies, grant your champions Everywhere +1\|+1. |
| beyond:club_mechanic | Club Mechanic | When summoned: Grant your Mechas Everywhere +1\|+1. |
| beyond:council_president | Council Chair | Round Start: Grant your Council allies Everywhere +1\|+0. |
| beyond:council_whip | Council Whip | When summoned: Grant your other Council allies Everywhere +1\|+1. |
| beyond:cradle_of_moss | Cradle of Moss | Round Start: Grant your Dormant allies Everywhere +1\|+1. |
| beyond:crater_playground | Crater Playground | Round Start: Grant your allies with Growth Spurt Everywhere +1\|+0. |
| beyond:deep_hunger | Deep Hunger | Grant your allies with Engulf Everywhere +2\|+2. Deal 2 to the strongest enemy. |
| beyond:deep_root_titan | Deep Root Titan | When summoned: Grant your other Titans Everywhere +0\|+2. |
| beyond:dream_keeper | Dream Keeper | When summoned: Grant your Dormant allies Everywhere +1\|+1. |
| beyond:dune_colossus | Dune Colossus | When summoned: Grant your Sentinels Everywhere +2\|+2. |
| beyond:elders_roar | Elder's Roar | Grant your drakes Everywhere +2\|+2. The costliest unit in your hand costs 2 less. |
| beyond:encore_dancer | Encore Dancer | When summoned: Give your other allies with Hype Everywhere 1 Hype. |
| beyond:endgame_study | Endgame Study | Grant your allies with Promote Everywhere +1\|+1. Draw 1. |
| beyond:factory_line | Factory Line | Grant your Synths Everywhere +1\|+1. |
| beyond:festival_mecha | Festival Mecha | When summoned: Grant your Students Everywhere +1\|+1. |
| beyond:fire_eaters_feast | Fire-Eater's Feast | Grant your Swallow allies Everywhere 2 Swallow. Draw 1. |
| beyond:firmware_update | Firmware Update | Grant your allies with Patch Everywhere +1\|+1. |
| beyond:flamecallers_rite | Flamecaller's Rite | Grant your drakes Everywhere Breath and +1\|+0. |
| beyond:flare_of_dawn | Flare of Dawn | Deal 2 to an enemy. Grant your champions Everywhere +1\|+0. |
| beyond:golden_shell | Golden Shells | Grant your Vermin Everywhere +2\|+2. |
| beyond:great_calling | The Great Calling | Summon a Spine Titan. Grant your Titans Everywhere +1\|+1. |
| beyond:great_maned_lion | Great Maned Lion | When summoned: Grant your other beasts Everywhere +1\|+1. |
| beyond:great_shedder | Great Shedder | When summoned: Grant your other drakes Everywhere +1\|+1. |
| beyond:hatching_song | Hatching Song | Advance your landmarks 2. Grant your drakes Everywhere +1\|+1. |
| beyond:herd_song | Herd Song | Grant your Titans Everywhere +1\|+1. |
| beyond:hive_call | Hive Call | Grant your Drones Everywhere +1\|+1. Draw 1. |
| beyond:hive_mind_pulse | Hive-Mind Pulse | Grant your Drones Everywhere +1\|+1. Draw 1. |
| beyond:hoard_vault | Hoard Vault | Round End: If you have 3 or more Hoard Coins in hand, grant your drakes Everywhere +1\|+1. |
| beyond:holo_streamer | Holo Streamer | When summoned: Give your other allies with Hype Everywhere 1 Hype. |
| beyond:hologram_fan | Hologram Fan | When summoned: Give your allies with Hype Everywhere 1 Hype. |
| beyond:human_pyramid | Human Pyramid | When summoned: Grant your Leap allies Everywhere +1\|+1. |
| beyond:kill_zone | Kill Zone | Deal 1 to all enemies. Grant your allies with Sentry Everywhere +1\|+1. |
| beyond:lamplighter | Lamplighter | When summoned: Grant your Phantoms Everywhere +1\|+0. |
| beyond:lion_tamer | Lion Tamer | When a beast breaks free, grant all beasts Everywhere +1\|+1. |
| beyond:maw_spawn | Maw Spawn | When summoned: Grant your allies with Engulf Everywhere +1\|+1. |
| beyond:menagerie_row | Menagerie Row | Round Start: Grant your beasts Everywhere +1\|+0. |
| beyond:mirror_doll | Mirror Doll | When summoned: Grant your other Sync allies Everywhere +0\|+1. |
| beyond:molting_season | Molting Season | Grant your drakes Everywhere +1\|+0. Summon a Brittle Hatchling. |
| beyond:moon_gate_shrine | Moon-Gate Shrine | Round Start: Grant your Samurai Everywhere +1\|+0. |
| beyond:nano_drone | Nano Drone | When summoned: Grant your other Drones Everywhere +0\|+1. |
| beyond:night_prowl | Night Prowl | Grant your Beasts Everywhere Pounce and +1\|+1. |
| beyond:old_bear_hugo | Old Bear Hugo | When summoned: Grant your other beasts Everywhere +2\|+2. |
| beyond:ommu | Ommu | Round Start: Grant your other Dormant allies Everywhere +0\|+1. Level up: 3 allies have woken. |
| beyond:ommu_2 | Ommu, the Rising Range | Round Start: Grant your Dormant allies Everywhere +1\|+1. Level up: 8 allies have woken. |
| beyond:pass_warden | Pass Warden | When summoned: Heal your Nexus 2 and grant your Titans Everywhere +0\|+1. |
| beyond:pebble_sprite | Pebble Sprite | When summoned: Grant your Dormant allies Everywhere +0\|+2. |
| beyond:performing_seal | Performing Seal | When summoned: Grant your beasts Everywhere +1\|+0. |
| beyond:pick_clean | Pick Clean | Deal 3 to an enemy. Grant your Carrion allies Everywhere +1\|+1. |
| beyond:pip_and_cinder_2 | Pip and Cinder, Fast Friends | Round End: Grant me and your Imprint allies Everywhere +1\|+1. Level up: Imprint has gone off 5 times. |
| beyond:pip_and_cinder_3 | Pip and Cinder, All Grown Up | Round End: Grant your drakes Everywhere +1\|+1. |
| beyond:pips_promise | Pip's Promise | Summon a Mimic Hatchling. Grant your drakes Everywhere +1\|+1. |
| beyond:pit_headliner | Pit Headliner | When summoned: Grant your other Cyborgs Everywhere +1\|+0. |
| beyond:plated_drone | Plated Drone | When summoned: Grant your Drones Everywhere +0\|+1. |
| beyond:playground_friend | Playground Friend | When summoned: Grant your allies with Growth Spurt Everywhere +1\|+1. |
| beyond:playmate_giant | Playmate Giant | When summoned: Grant your allies with Growth Spurt Everywhere +1\|+1. |
| beyond:posse_call | Posse Call | Grant your Lawmen Everywhere +1\|+1. Draw 1. |
| beyond:posse_deputy | Posse Deputy | When summoned: Grant your Lawmen Everywhere +1\|+0. |
| beyond:primeval_drake | Primeval Drake | When summoned: Grant your other drakes Everywhere +2\|+2. |
| beyond:proud_parent | Proud Parent | Round End: Grant your other drakes Everywhere +1\|+0. |
| beyond:rangva_2 | Rangva, Breaker of Chiefs | When you summon another drake, grant it +1\|+1. Round Start: Grant your drakes Everywhere +1\|+0. Level up: You've summoned 8 other drakes. |
| beyond:renewed_wyrm | Renewed Wyrm | When summoned: Grant your other drakes Everywhere +2\|+2. |
| beyond:rockslide_titan | Rockslide Titan | When summoned: Grant your Stone Shards Everywhere +1\|+1. |
| beyond:rooftop_promise | Rooftop Promise | Grant an ally and your champions Everywhere +1\|+1. |
| beyond:rooftop_rave | Rooftop Rave | Round Start: Give your allies with Hype Everywhere 1 Hype. |
| beyond:round_up | Round Up | Grant your Beasts Everywhere +1\|+1. Draw 1. |
| beyond:shattering_blow | Shattering Blow | Kill an ally. Summon three Stone Shards. Grant your Stone Shards Everywhere +1\|+0. |
| beyond:signal_cadet | Signal Cadet | When summoned: Grant your champions Everywhere +1\|+1. |
| beyond:skinshifter | Skinshifter | When summoned: Grant your other drakes Everywhere +1\|+0. |
| beyond:snack_time | Snack Time | Grant your allies with Growth Spurt Everywhere +2\|+2. |
| beyond:spirit_brush | Spirit Brush | Grant your Yokai Everywhere +1\|+1. Draw 1. |
| beyond:spotlight_moment | Spotlight Moment | Give your allies with Hype Everywhere 2 Hype. |
| beyond:squall_drake | Squall Drake | When summoned: Grant your other Elusive allies Everywhere +1\|+1. |
| beyond:stage_manager | Stage Manager | When summoned: Give your allies with Hype Everywhere 1 Hype. |
| beyond:standing_stones | Standing Stones | Round Start: Grant your Dormant allies Everywhere +0\|+2. |
| beyond:sunless_lake | Sunless Lake | Round Start: Grant your allies with Engulf Everywhere +1\|+1. |
| beyond:swarm_protocol | Swarm Protocol | Grant your Drones Everywhere +1\|+1. |
| beyond:swarm_relay | Swarm Relay | When summoned: Grant your Drones Everywhere +1\|+1. |
| beyond:the_great_moot | The Great Moot | When summoned: Grant your other drakes Everywhere +2\|+2. |
| beyond:the_long_molt | The Long Molt | Summon a drake costing 3 or less from your deck. Grant your drakes Everywhere +2\|+1. |
| beyond:the_mountain_wakes | The Mountain Wakes | Grant your Dormant allies Everywhere +3\|+3. They lose Dormant. |
| beyond:thorvaxis | Thorvaxis | When summoned: Grant your other drakes Everywhere +1\|+1. Level up: Wyrmcall has gone off 6 times. |
| beyond:tiko_2 | Tiko, Growing Up | Round Start: Grant your other allies with Growth Spurt Everywhere +1\|+1. Level up: 12 Growth Spurts. |
| beyond:tiko_3 | Tiko, Taller Than Mountains | Round Start: Grant your other allies with Growth Spurt Everywhere +2\|+2. |
| beyond:tomb_lord | Risen Tomb Lord | When summoned: Grant your Mummies Everywhere +1\|+1. |
| beyond:toy_soldier_captain | Toy Soldier Captain | When summoned: Grant your other Toys Everywhere +1\|+1. |
| beyond:turret_nest | Turret Nest | When summoned: Grant your other allies with Sentry Everywhere +1\|+1. |
| beyond:vellka_2 | Vellka, Master Builder | Round Start: Grant your Titans Everywhere +1\|+1. Level up: you've counted 10 Parts. |
| beyond:watchtower_cam | Watchtower Camera | Round Start: Grant your allies with Sentry Everywhere +0\|+1. |
| beyond:worldspine_behemoth | Worldspine Behemoth | When summoned: Grant your other Titans Everywhere +2\|+2. |
| beyond:young_sprout_giant | Sapling Giant | When summoned: Grant your other allies with Growth Spurt Everywhere +1\|+0. |
| beyond:ysra_3 | Ysra, the Firestorm | Round Start: Grant your drakes Everywhere Breath. When an ally with Breath attacks, deal 1 to the enemy Nexus. |
| expansion1:blowout | Blowout | Deal 2 to all enemies. Grant your allies with Redline Everywhere +2\|+0. |
| expansion1:caldera_2 | Caldera, the Mountain's Voice | Round End: Erupt: deal 1 to every unit without Fireproof, more each round, up to 3. Grant your Fireproof allies Everywhere +1\|+0. Level up: Erupt 6 times. |
| expansion1:caldera_3 | Caldera, Heart of the Mountain | Round End: Erupt: deal 1 to every unit without Fireproof, more each round, up to 4. Grant your Fireproof allies Everywhere +1\|+1. |
| expansion1:drill_till_dawn | Drill Till Dawn | Grant your Drill allies Everywhere +1\|+1. |
| expansion1:drill_to_perfection | Drill to Perfection | Grant your Soldiers Everywhere +1\|+1. Draw 1. |
| expansion1:firing_day | Firing Day | Grant all Constructs Everywhere +2\|+1. |
| expansion1:flotsam_and_jetsam | Flotsam and Jetsam | The enemy discards the top card of their deck (units wash up). Grant your Ephemeral allies Everywhere +1\|+1. |
| expansion1:hard_lesson | Hard Lesson | Deal 3 to an enemy. Grant your champions Everywhere +1\|+1. |
| expansion1:judgement_returned | Judgement Returned | Deal 4 to an enemy. Grant your allies with Rebuke Everywhere Spellshield. |
| expansion1:lava_wall | Lava Wall | Grant all allies with Fireproof Everywhere +0\|+2. |
| expansion1:legacy_banneret | Legacy Banneret | When summoned: Grant your other Knights Everywhere +1\|+1. |
| expansion1:longship_captain | Longship Captain | When summoned: Grant your other Scouts Everywhere +1\|+1. |
| expansion1:mass_firing | Mass Firing | Summon a Clay Golem. Grant all Constructs Everywhere +1\|+1. |
| expansion1:mirror_burst | Mirror Burst | Deal 3 to an enemy. Grant your allies with Rebuke Everywhere +1\|+1. |
| expansion1:mirrorblade_initiate | Mirrorblade Initiate | When summoned: Grant your other Blades Everywhere +1\|+0. |
| expansion1:mycelial_web | Mycelial Web | Summon 3 Spores. Grant them Everywhere +1\|+0. |
| expansion1:sculptors_patience | Sculptor's Patience | Grant your champions Everywhere +1\|+1, plus +1\|+1 for each keyword Nim has learned this adventure (at most +5\|+5). |
| expansion1:sign_in_the_ice | Sign in the Ice | Foresee 3. If the top card is a unit, grant your champions Everywhere +1\|+1. |
| expansion1:spore_mother | Spore Mother | When summoned: Grant your Spores Everywhere +1\|+1. |
| expansion1:spring_coil_mouse | Spring-Coil Mouse | When summoned: Grant your other Constructs Everywhere +1\|+0. |
| expansion1:wrack_3 | Wrack, the Drowned Bell | Round Start: The enemy discards 3 more cards from the top of their deck (units wash up) and your Ephemeral allies get +1\|+1 Everywhere. |
| expansion1:zodiac_lion | Zodiac Lion | When summoned: Grant your other Celestial allies Everywhere +1\|+1. |

## Treasures (7)

| Id | Name | New text |
|---|---|---|
| base:loot_ashborn_phoenix | The Ashborn Phoenix | When summoned: Give my other allies Everywhere Ember 1. |
| base:loot_ember_muster | The Ember Muster | Summon 3 Legion Soldiers. Give your allies Everywhere Ember 1. |
| base:loot_great_forge_heart | Heart of the Great Forge | Forge your allies 2, then give them Everywhere Ember 1. |
| base:loot_grove_of_returning | The Grove of Returning | Countdown 3: Summon 3 Thistlings and grant your allies Everywhere +1\|+1. |
| base:loot_iron_colossus | The Iron Colossus | When summoned: Grant my other allies Everywhere +2\|+2. |
| beyond:loot_big_top_strongman | The Big Top Strongman | When summoned: Grant my other allies Everywhere +1\|+1 and Tough. |
| beyond:loot_rockslide | The Rockslide | Summon 3 Stone Shards and grant your allies Everywhere +1\|+1. |

## Star powers (37)

| Id | Name | New text |
|---|---|---|
| astra_rev:star_vaeth_4 | Time Is Short | Doom ticks every round: Round Start: On odd rounds, your allies with Doom get +1\|+0 Everywhere. |
| base:star_corvin_3 | Pale Ferry | Round Start: Kill your weakest follower and grant your champions Everywhere +2\|+2. |
| base:star_nerra_3 | Riptide Haul | Round End: If an ally struck the enemy Nexus this round, draw 1 and grant your Elusive allies Everywhere +1\|+1. |
| beyond:star_aunee_5 | Choir of Stars | Aunee carries Star-Woven Halo (+1\|+1, SpellShield). Round Start: Your Ascended allies get +1\|+1 Everywhere. |
| beyond:star_barnaby_3 | Hungry Beasts | Game Start: Add 2 freed beasts toward my level-up. Round Start: Advance your cages by 1 and grant your beasts Everywhere +1\|+0. |
| beyond:star_edmund_1 | Full Moon | Game Start: Count 1 toward my level-up. Round Start: Grant your allies with Feral Everywhere +0\|+1, then deal 1 to them. |
| beyond:star_edmund_3 | Full Moon III | Game Start: Count 2 toward my level-up. Round Start: Grant your allies with Feral Everywhere +1\|+2, then deal 1 to them. |
| beyond:star_glimmerscale_6 | Dragon's Ransom | Round Start: Grant your drakes Everywhere +1\|+1 for each 2 Hoard Coins in your hand. |
| beyond:star_grady_4 | Extra Powder | Round Start: Your allies with Fuse get +2\|+0 Everywhere, so they blow up bigger. |
| beyond:star_grenna_3 | Fault Lines III | Game Start: Count 2 toward my level-up. Round Start: Summon a Stone Shard and grant your Stone Shards Everywhere +1\|+0. |
| beyond:star_kethra_1 | First Call | Game Start: Count 1 toward my level-up. Round Start: Grant your Titans Everywhere +0\|+1. |
| beyond:star_kethra_3 | First Call III | Game Start: Count 2 toward my level-up. Round Start: Grant your Titans Everywhere +1\|+1. |
| beyond:star_kethra_6 | The Great Migration | Round Start: If you have 3 or more Titans, summon a Spine Titan, then grant your Titans Everywhere +2\|+2 and Overwhelm. |
| beyond:star_lumen_1 | Warm-Up Act | Game Start: Count 1 toward my level-up. Round Start: Give your allies with Hype Everywhere 1 Hype. |
| beyond:star_lumen_3 | Warm-Up Act III | Game Start: Count 2 toward my level-up. Round Start: Give your allies with Hype Everywhere 2 Hype. |
| beyond:star_mirthmaker_5 | Toy Parade | Mirthmaker carries The Golden Key (+1\|+1, SpellShield). Round Start: Grant all allies +1\|+0 this round for each enemy Toy (up to 3). Grant your Toys Everywhere +1\|+1. |
| beyond:star_nebkhet_4 | Great Works | Round Start: Your allies with Monument get +1\|+1 Everywhere. |
| beyond:star_ommu_1 | Deep Slumber | Game Start: Count 1 toward my level-up. Round Start: Grant your Dormant allies Everywhere +0\|+1. |
| beyond:star_ommu_3 | Deep Slumber III | Game Start: Count 2 toward my level-up. Round Start: Grant your Dormant allies Everywhere +1\|+1. |
| beyond:star_oxx_4 | Bottomless | Round End: Grant your champions Everywhere +1\|+1 for each unspent mana above 3. |
| beyond:star_oxx_5 | Swarm Feeding | Oxx carries Void Maw (+1\|+2, Lifesteal). Round End: If you have unspent mana, grant your Alien allies Everywhere +1\|+0. |
| beyond:star_rangva_6 | Moot of All Clans | Round Start: If you have 4 or more drakes, grant them Everywhere +2\|+2 and Overwhelm. |
| beyond:star_reiko_6 | Unanimous Vote | Round Start: Grant your Council allies Everywhere +1\|+1. When your Council allies have grown 25 times, you win. |
| beyond:star_seskra_6 | Hive World | Round Start: Deal 1 to every infested enemy and grant your Broodling allies Everywhere +1\|+1. |
| beyond:star_tavi_6 | Endless Sky | Round Start: Your units in hand cost 1 less and your Elusive allies get +1\|+1 Everywhere. |
| beyond:star_tiko_1 | Little Steps | Game Start: Count 1 toward my level-up. Round Start: Grant your allies with Growth Spurt Everywhere +0\|+1. |
| beyond:star_tiko_3 | Little Steps III | Game Start: Count 2 toward my level-up. Round Start: Grant your allies with Growth Spurt Everywhere +1\|+1. |
| beyond:star_vashka_6 | Twin Yolks | When an allied countdown ends, summon an Ember Whelp and grant your drakes Everywhere +1\|+1. |
| beyond:star_vellka_6 | The Colossus Walks | Round End: If you've counted 12 or more Parts, summon a Stone Colossus, then grant every Titan Everywhere +3\|+3 and Tough. |
| expansion1:star_almer_5 | Harvest Folk | Almer carries Pressed Leaf Charm (+1\|+1, Regeneration). When the Wheel turns, grant your Treant allies Everywhere +1\|+1. |
| expansion1:star_brannoc_5 | Forge Brothers | Brannoc carries Coal Gauntlet (+1\|+1, Tough). Round Start: Grant your Smith allies Everywhere 1 Sunder. |
| expansion1:star_hadda_6 | A Kiln for Every Golem | Round Start: Grant all your Constructs Everywhere +1\|+1 for each Construct you have, up to +3\|+3. |
| expansion1:star_pell_6 | Version Infinity | Round Start: Iterate twice. Grant your Prototype allies Everywhere Overwhelm. |
| expansion1:star_twins_6 | One Crown | Round Start: If both twins are on the board, grant your champions Everywhere +2\|+2 and Double Attack this round. |
| expansion1:star_ulla_4 | Wake Hungry | Round Start: Grant your allies with Slumber Everywhere +1\|+1. |
| expansion1:star_vosk_4 | Burn It Hot | Round End: Grant your allies with Redline Everywhere +1\|+1. |
| expansion1:star_wrack_5 | Crew of the Drowned | Wrack carries Drowned Bell Clapper (+2\|+1, Tough). Round End: Grant your Ephemeral allies Everywhere +1\|+0. |

## Champion Marks (24)

| Id | Name | New text |
|---|---|---|
| astra_elight:power_mark_aldwin_6 | Mark of the Shield Wall | Your allies with Barrier have +2\|+0. Round Start: Grant your champions Everywhere Barrier. |
| base:power_mark_garrow | Mark of the Lone Cairn | Round Start: If you have 1 or fewer allies, heal your Nexus 2 and grant your champions Everywhere Overwhelm. |
| base:power_mark_grask_6 | Mark of the Blood Frenzy | Your Fury gives +2\|+2 instead of +1\|+1. Round Start: Grant your champions Everywhere Fury. |
| beyond:power_mark_halden | Mark of the Boardroom | Round End: Heal your Constructs 2 and grant them Everywhere +0\|+1. |
| beyond:power_mark_halden_6 | Mark of the Megacorp | Round Start: Summon a Courier Bot Mk I and grant your Constructs Everywhere +1\|+1. |
| beyond:power_mark_lucan_6 | Mark of the Holy Writ | Round Start: Silence the strongest enemy follower and grant your allies with Sanctify Everywhere +1\|+1. |
| beyond:power_mark_nebkhet_6 | Mark of the Eternal Monument | Round Start: Grant your allies with Monument Everywhere +2\|+2. |
| beyond:power_mark_tavi_6 | Mark of the Storm Queen | Round Start: Grant your Elusive allies Everywhere +1\|+1. |
| beyond:power_mark_uvvu_6 | Mark of the Mouth Below | Round End: Grant your allies with Engulf Everywhere +2\|+2. |
| beyond:power_mark_warden_6 | Mark of the Lockdown | Round Start: Deal 1 to all enemies and grant your allies with Sentry Everywhere +0\|+2. |
| expansion1:power_mark_ambrel | Mark of the Curator | Round End: If you played 3 or more different cards this game, grant your champions Everywhere +1\|+1. |
| expansion1:power_mark_fen | Mark of the Hedge | Round End: If you fed Bramble this battle, grant your champions Everywhere +1\|+1. |
| expansion1:power_mark_grenna | Mark of the World-Root | Round End: If you have 8 or more mana gems, grant your champions Everywhere +1\|+1. |
| expansion1:power_mark_hallam_6 | Mark of the Oak Hall | Round Start: Grant your Oathbound allies Everywhere +1\|+1. |
| expansion1:power_mark_hask_6 | Mark of the Endless March | Round Start: Summon a Yard Recruit. Grant your Drill allies Everywhere +1\|+1. |
| expansion1:power_mark_ignatia_6 | Mark of the Final Chapter | Round Start: Reduce the cost of your hand's spells by 1 and grant your champions Everywhere +1\|+0. |
| expansion1:power_mark_marisol | Mark of the Tidewarden | Round End: If your Nexus has Swelled 5 or more in total, grant your champions Everywhere +1\|+1. |
| expansion1:power_mark_mordecai | Mark of the Clerk | Round End: If you have 4 or more Ink, grant your champions Everywhere +1\|+1. |
| expansion1:power_mark_pell | Mark of the Tinker | Round Start: If you have Iterated 4 or more times, grant your champions Everywhere +1\|+1. |
| expansion1:power_mark_sabeth | Mark of Nine Candles | Round End: If you advanced the Rite 4 or more times, grant your champions Everywhere +1\|+1. |
| expansion1:power_mark_selka_6 | Mark of the Star Loom | Round End: Grant your Celestial allies Everywhere +2\|+2. |
| expansion1:power_mark_teodric | Mark of the Mirror Gate | Round Start: If you Rebuked 2 or more times, grant your champions Everywhere Spellshield. |
| expansion1:power_mark_wrack | Mark of the Drowned Captain | Round End: If 3 or more units washed up, grant your champions Everywhere +1\|+1. |
| hellbreak:power_mark_velvetine_6 | Mark of the Red Smoke | Round End: Grant your Elusive allies Everywhere +1\|+0. |

## Relics (28)

| Id | Name | New text |
|---|---|---|
| astra_elight:relic_everburning_wick | Everburning Wick | Lumen only. When a Beacon is lit, grant your champions Everywhere +1\|+1. |
| astra_elight:relic_wooden_bowl | Wooden Bowl | Mirabel only. Round Start: If you have 2 or fewer cards in hand, grant your champions Everywhere +1\|+1 and refill 1 mana. |
| astra_rev:relic_cracked_hourglass | Cracked Hourglass | Vaeth only. Round Start: Grant your allies with Doom Everywhere +1\|+1. |
| astra_rev:relic_shard_of_nothing | Shard of Nothing | Null only. Round Start: Grant your champions Everywhere +1\|+1 for each 6 Void. |
| astra_torment:relic_collar_of_bad_dreams | Collar of Bad Dreams | Dreadmaw only. Round Start: Grant your champions Everywhere +1\|+0 and your strongest ally Terror this round. |
| base:relic_dragon_scale | Dragon Scale | When you summon a Drake, grant it Overwhelm. Round Start: Your Drakes get +1\|+1 Everywhere. |
| base:relic_gardeners_shears | Gardener's Shears | Round Start: Grant your weakest ally Bloom 1 and your champions Everywhere +0\|+1. |
| base:relic_omen_candle | Omen Candle | Round Start: Foresee 1 and grant your champions Everywhere +1\|+0. |
| beyond:relic_ace_of_the_academy | Ace of the Academy | When you play a card, grant your champions +1\|+0. Round Start: Grant your champions Everywhere +0\|+2. |
| beyond:relic_chalk_height_marks | Chalk Height Marks | Round End: Grant your allies with Growth Spurt Everywhere +0\|+1. |
| beyond:relic_ember_egg_charm | Ember Egg Charm | Vashka only. When an allied countdown ends, grant your drakes Everywhere +1\|+0. |
| beyond:relic_fan_lightstick | Fan Lightstick | Round Start: Give your allies with Hype Everywhere 1 Hype. |
| beyond:relic_growth_chart | Growth Chart Stone | Tiko only. Round Start: Grant your allies with Growth Spurt Everywhere +1\|+0. |
| beyond:relic_hourglass_of_sand | Tomb Hourglass | Round End: Give every ally with Sandglass Everywhere 1 more Sandglass. |
| beyond:relic_iron_dumbbell | Iron Dumbbell | Otto only. Round Start: Grant your champions Everywhere +0\|+2. |
| beyond:relic_pips_wooden_drake | Pip's Wooden Drake | Cinder only. Round End: Grant your Imprint allies Everywhere +1\|+0. |
| beyond:relic_scalebreaker_torc | Scalebreaker Torc | Rangva only. Round End: Grant your drakes Everywhere +0\|+1. |
| beyond:relic_seed_of_the_range | Seed of the Range | Ommu only. Round Start: Grant your Dormant allies Everywhere +1\|+0 and heal them 1. |
| beyond:relic_stone_pillow | Stone Pillow | Round Start: Grant your Dormant allies Everywhere +1\|+0. |
| beyond:relic_sync_cable | Sync Cable | Round Start: Grant your Sync allies Everywhere +0\|+1. Then they copy your strongest Sync ally. |
| expansion1:relic_coalheart_locket | Coal-Heart Locket | Brannoc only. Round Start: Give your champions Everywhere 2 Ember and 1 Sunder. |
| expansion1:relic_giants_bracer | Giant's Bracer | Ulfra only. Round Start: Grant your champions Everywhere +1\|+0 for each ally with 5+ Power. |
| expansion1:relic_heart_of_obsidian | Heart of Obsidian | Caldera only. Round Start: Grant your champions Everywhere Fireproof and +0\|+1. |
| expansion1:relic_hearth_of_legends | Hearth of Legends | When you summon an ally, grant it Legacy. Round End: Grant your allies with Legacy Everywhere +1\|+1. |
| expansion1:relic_heirloom_sword | Heirloom Sword | Round Start: Grant your allies with Legacy Everywhere +1\|+1. |
| expansion1:relic_treasury_key | Treasury Key | Livia only. Round End: If you banked mana, grant your champions Everywhere +0\|+1. |
| expansion1:relic_wax_sealed_contract | Wax-Sealed Contract | Severine only. Round Start: Grant your champions Everywhere +1\|+1 for each Debt you owe. |
| expansion1:relic_wyrmscale_charm | Wyrmscale Charm | Wenna only. Round Start: Grant your Hushed allies Everywhere +1\|+1. |

## Items (28)

| Id | Name | New text |
|---|---|---|
| astra_elight:item_templar_oath | Templar Oath | When summoned: Grant your other Templars Everywhere +0\|+1. |
| astra_rev:item_heralds_trumpet | Herald's Trumpet | When summoned: Grant your other Heralds Everywhere +1\|+0. |
| astra_torment:item_sacrificial_knife | Sacrificial Knife | Last Breath: Grant your champions Everywhere +2\|+2. |
| base:item_blood_pact_knife | Blood Pact Knife | When summoned: Deal 1 to me and grant your Bloodsworn Everywhere +1\|+0. |
| base:item_drill_banner | Drill Banner | When summoned: Grant your other Soldiers Everywhere +1\|+0. |
| base:item_ferrymans_coin | Ferryman's Coin | Last Breath: Grant your champions Everywhere +1\|+0 and heal your Nexus 2. |
| base:item_heartwood_ring | Heartwood Ring | Round Start: Grant your Treants Everywhere +0\|+1. |
| base:item_prayer_censer | Prayer Censer | When summoned: Heal your Acolytes 2 and grant them Everywhere +0\|+1. |
| base:item_spare_coil | Spare Coil | Last Breath: Add 1 Assimilated and grant your champions Everywhere +1\|+1. |
| base:item_still_mind_beads | Still-Mind Beads | Round End: If I didn't attack this round, grant your Monks Everywhere +1\|+1. |
| base:item_titans_belt | Titan's Belt | +2\|+2. When summoned: Grant your other Giants Everywhere +1\|+1. |
| base:sig_sorvane | Iron Diadem | +1\|+1 and Overwhelm. Round Start: Grant your Soldiers Everywhere +1\|+1. |
| beyond:item_club_badge | Club Badge | When summoned: Grant your other Students Everywhere +0\|+1. |
| beyond:item_colossus_core | Colossus Core | Round Start: Grant your Sentinels Everywhere +0\|+2. |
| beyond:item_dojo_seal | Dojo Seal | When summoned: Grant your Samurai Everywhere Challenger. |
| beyond:item_dragon_harness | Dragon Harness | When summoned: Grant your Riders Everywhere +1\|+1. |
| beyond:item_golden_wraps | Golden Wraps | When I die: Grant your Mummies Everywhere +1\|+1. |
| beyond:item_greasepaint_kit | Greasepaint Kit | When summoned: Grant your other Performers Everywhere +1\|+1. |
| beyond:item_guardian_glyph | Guardian Glyph | When summoned: Grant your other Sentinels Everywhere Tough. |
| beyond:item_hatchlings_ribbon | Hatchling's Ribbon | Round End: Grant me +1\|+1 and your Imprint allies Everywhere +1\|+0. |
| beyond:item_landing_party | Landing Party | Round Start: If you have 3 or more Aliens, grant them Everywhere +1\|+0. |
| beyond:item_mothership_link | Mothership Link | When summoned: Grant your other Aliens Everywhere +1\|+1. |
| beyond:item_pilot_suit | Pilot Suit | When summoned: Grant your Mechas Everywhere +2\|+0 and Overwhelm. |
| beyond:item_shrine_offering | Shrine Offering | When I die: Grant your Yokai Everywhere +1\|+1. |
| beyond:item_spare_key | Spare Key | When summoned: Grant your Toys Everywhere +1\|+1. |
| beyond:item_template_chip | Template Chip | When summoned: Grant your Ephemeral allies Everywhere +1\|+1. |
| expansion1:item_old_growth_sap | Old-Growth Sap | Round End: Grant your Treants Everywhere +1\|+1. |
| expansion1:item_twin_scabbard | Twin Scabbard | When summoned: Grant your other Blades Everywhere Quick Attack. |

## Adventure powers (8)

| Id | Name | New text |
|---|---|---|
| base:duo_mountain_discipline | Duo: Mountain Discipline | Duo. Round End: Grant your champions Everywhere +1\|+0. |
| base:power_champions_ascent | Champion's Ascent | Round Start: Grant your champions Everywhere +2\|+2 and Barrier this round. |
| base:power_sunken_hymn | Sunken Hymn | Round Start: If your deck has 15 or fewer cards, grant your Deepkin Everywhere +1\|+1. |
| beyond:power_herd_instinct | Herd Instinct | Round Start: If you have 2 or more Titans, grant them Everywhere +1\|+1. |
| beyond:power_mother_lode | Vein of Plenty | Round Start: Refill 1 mana, gain 1 spell mana and grant your champions Everywhere +1\|+1. |
| beyond:power_mountain_feast | Mountain Feast | Round End: Grant your Drakes Everywhere +1\|+1. |
| beyond:power_overnight_shipping | Overnight Shipping | Round End: Grant your allies with Patch Everywhere +1\|+1. |
| beyond:power_synth_union | Synth Union | Round Start: Grant your Synths Everywhere +1\|+1. |

## Left as they were (9)

- base:feast (text did not match): Grant your champions an ally's Power and Health, then kill that ally. Add 1 Morsel Eaten.
- base:loot_drowned_lantern (the buff is for the revived allies ('grant them'), not a group): Countdown 3: Revive your 2 most recently dead allies and grant them +1|+1.
- base:star_gorm_6 (devours an enemy: the gain is that unit's stats, a board moment): Round End: While Gorm is on board, he devours the weakest enemy: your champions gain its Power and Health, then it dies.
- beyond:final_form_serum (text did not match): Mutate your champions three times.
- beyond:power_of_friendship (text did not match): Grant your allies +1|+1, and your champions another +1|+1.
- beyond:brazier_row (text would be too long): When played: Grant your Swallow allies 2 Swallow. When you cast a spell, grant your Swallow allies +1|+0 this round.
- beyond:rangva_3 (text did not match): When you summon another drake, grant it +2|+1 and grant your other drakes +1|+0. Round Start: Grant your drakes +1|+0.
- beyond:pinky_promise (text did not match): Grant an ally +1|+1 and your champions +1|+1.
- beyond:item_brood_bond (text did not match): When summoned: Each other allied Drake gets +1|+1.
