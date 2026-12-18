extends "res://tests/suite.gd"
# M. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.usic
const Vocab = preload("res://src/content/vocabulary.gd")
const MusicLibrary = preload("res://src/content/music_library.gd")
const MusicPlayer = preload("res://src/ui/music_player.gd")

func test_music_library_picks_tracks():
	var lib = MusicLibrary.new(db)
	check(lib.has_music() and db.music.size() >= 28, "the base game has its music tracks (%d)" % db.music.size())
	for slot in Vocab.MUSIC_SLOTS:
		check(not lib.pool(slot).is_empty(), "slot %s has a track" % slot)
	var battle = lib.pool("battle")
	check(battle[0] == "base:music_battle_normal_a" and battle.has("base:music_battle_swordfight"), "core track first, alternates after: " + str(battle))
	var seen = []
	for i in range(battle.size() + 1):
		seen.append(lib.track_for({"slot": "battle"}))
	check(seen.slice(0, battle.size()) == battle and seen[-1] == battle[0], "battles rotate through the pool, then start over")
	var frost = db.adventures["base:adv_frostmere"]
	check(lib.track_for({"slot": "map", "adventure": frost}) == "base:music_ai_frostmere_map", "Frostmere's map plays its own track")
	db.music["t:named"] = {"id": "t:named", "file": "core/menu_main.ogg", "adventures": ["base:adv_ashen_road"]}
	check(lib.track_for({"slot": "map", "adventure": db.adventures["base:adv_ashen_road"]}) == "t:named", "an adventure can be named by a regional track")
	db.music.erase("t:named")
	check(lib.track_for({"slot": "map", "adventure": db.adventures["base:adv_rift_below"]}) == "base:music_ai_hollowfen_map", "The Rift's map borrows Hollowfen's music")
	check(lib.pool("map").has(lib.track_for({"slot": "map", "adventure": {"id": "t:nowhere", "region": "Nowhere"}})), "an adventure without a regional track uses the map pool")
	var own = {"id": "t:adv", "region": "Frostmere", "music": {"map": "base:music_map_treasure_hunter", "boss": ["base:music_boss_fall_of_nightmares"]}}
	check(lib.track_for({"slot": "map", "adventure": own}) == "base:music_map_treasure_hunter", "an adventure's own map music wins over its region")
	check(lib.track_for({"slot": "boss", "adventure": own}) == "base:music_boss_fall_of_nightmares", "an adventure picks its boss music")
	var tagged = {"id": "t:adv2", "music": {"region": "iron dominion"}}
	var h1 = lib.track_for({"slot": "battle", "adventure": tagged})
	var h2 = lib.track_for({"slot": "battle", "adventure": tagged})
	check(h1 == "base:music_ai_iron_dominion_battle_a" and h2 == "base:music_ai_iron_dominion_battle_b", "a region tag picks that region's tracks, in turn")
	check(lib.track_for({"slot": "battle", "node": {"music": "base:music_shop"}}) == "base:music_shop", "a node can name its track")
	check(lib.pool("boss").has(lib.track_for({"slot": "battle", "encounter": {"music": "boss"}})), "an encounter can ask for the boss pool")
	check(lib.track_for({"slot": "battle", "encounter": {"music": "base:music_missing"}}) != "", "unknown music falls back to the pool")
	var nodes = db.adventures["base:adv_frostmere"]["nodes"]
	var last_boss = nodes.filter(func(n): return n["type"] == "boss" and n["next"].is_empty())[0]
	check(MusicLibrary.battle_slot(frost, last_boss) == "final_boss", "the last boss gets the final boss music")
	check(MusicLibrary.battle_slot(frost, {"type": "boss", "next": ["x"]}) == "boss", "a boss mid-map gets the boss music")
	check(MusicLibrary.battle_slot({"nightmare": true}, {"type": "boss", "next": ["x"]}) == "final_boss", "every Nightmare boss gets the final boss music")
	check(MusicLibrary.battle_slot(frost, {"type": "elite", "next": []}) == "battle", "elites use battle music")
	check(not lib.loops("base:music_stinger_victory") and lib.loops("base:music_menu_main"), "stingers play once, the rest loop")
	var credits = lib.credits()
	check(credits.size() == db.music.size() - lib.retired.size() and credits.all(func(c): return c["name"] != "" and c["author"] != "" and c["license"] != "" and c["source_url"].begins_with("https://")),
		"every track is credited with its author, licence and source")
	completed = true

func test_music_streams_load():
	var lib = MusicLibrary.new(db)
	var menu = lib.stream("base:music_menu_main")
	check(menu is AudioStreamOggVorbis and menu.loop and menu.get_length() > 60.0, "the menu theme loads and loops")
	var boss = lib.stream("base:music_battle_boss")
	check(boss != null and boss.loop and abs(boss.loop_offset - 39.724) < 0.01, "the boss track plays its intro once, then loops after it")
	var sting = lib.stream("base:music_stinger_defeat")
	check(sting != null and not sting.loop, "the defeat stinger plays once")
	var bad = 0
	for id in db.music:
		if lib.stream(id) == null:
			bad += 1
	check(bad == 0, "every base track loads (%d failed)" % bad)
	check(lib.stream("base:music_nope") == null, "an unknown track has no stream")
	completed = true

func test_music_player_crossfade_rules():
	var mp = MusicPlayer.new()
	mp.library = MusicLibrary.new(db)
	check(mp.request("menu", "base:music_menu_main", true) and mp.current_track == "base:music_menu_main", "the menu theme starts")
	check(not mp.request("menu", "base:music_menu_main", true), "asking again for the same moment does nothing")
	mp.request("menu2", "base:music_menu_main", true)
	check(mp.played.count("base:music_menu_main") == 1 and mp.current_key == "menu2", "the same track keeps playing across screens")
	mp.request("battle:1", "base:music_battle_normal_a")
	mp.request("victory:1", "base:music_stinger_victory")
	check(mp.one_shot_busy and mp.current_track == "base:music_stinger_victory", "the victory stinger plays")
	mp.request("map:x", "base:music_adventure_map", true)
	check(mp.current_track == "base:music_stinger_victory" and mp.pending["key"] == "map:x", "the map music waits for the stinger")
	mp.stinger_done()
	check(mp.current_track == "base:music_adventure_map" and not mp.one_shot_busy and mp.pending.is_empty(), "then the map music starts")
	mp.request("defeat:2", "base:music_stinger_defeat")
	mp.request("battle:3", "base:music_battle_normal_b")
	check(mp.current_track == "base:music_battle_normal_b" and not mp.one_shot_busy, "a new battle cuts a stinger short")
	mp.set_volume(140)
	check(mp.volume == 100, "volume is clamped to 0-100")
	mp.set_volume(0)
	check(mp.volume == 0 and mp.current_track == "base:music_battle_normal_b", "volume 0 keeps the place, so music comes back when raised")
	mp.free()
	completed = true

func test_music_follows_the_screens():
	var ui = make_ui(5)
	ui.update_music()
	var first = ui.music.current_track
	check(ui.music.current_key.begins_with("battle:") and (ui.music_lib.pool("battle").has(first) or ui.music_lib.region_uses(first).has("battle")), "a battle plays battle music: " + first)
	ui.update_music()
	check(ui.music.played.size() == 1, "redraws keep the same track")
	ui.game.declare_winner(0, "test")
	ui.update_music()
	check(ui.music.current_track in ui.music_lib.pool("victory") and ui.music.one_shot_busy, "winning plays a victory stinger")
	ui.show_menu()
	ui.update_music()
	check(ui.music.pending.get("key", "") == "menu", "the menu music waits for the stinger to end")
	ui.music.stinger_done()
	check(ui.music.current_key == "menu" and ui.music_lib.pool("menu").has(ui.music.current_track), "then the menu music plays")
	ui.start_game("base:enc_hours", 6)
	ui.game.declare_winner(1, "test")
	ui.update_music()
	check(ui.music_lib.pool("defeat").has(ui.music.current_track), "losing plays the defeat stinger")
	ui.music.stinger_done()
	ui.start_adventure("base:adv_frostmere", "base:starter_orla", 77)
	ui.update_music()
	check(ui.music.current_track == "base:music_ai_frostmere_map" and ui.music.current_key == "map:base:adv_frostmere", "Frostmere's map plays its own track")
	ui.run.state["status"] = "shop"
	ui.update_music()
	check(ui.music_lib.pool("shop").has(ui.music.current_track), "the shop has its own music")
	ui.run.state["status"] = "map"
	var boss = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == "boss" and n["next"].is_empty())[0]
	ui.run.state["status"] = "combat"
	ui.run.state["node"] = boss["id"]
	ui.run.state["combat"] = {"seed": 3, "history": []}
	ui.start_run_battle()
	ui.update_music()
	var region_bosses = ui.music_lib.regional(ui.run.adventure(), "", "boss")   # since 2026-12-07 bosses play their region's boss music
	check(ui.music.current_track == "base:music_battle_final_boss" or region_bosses.has(ui.music.current_track), "the last boss gets the final boss music: " + str(ui.music.current_track))
	ui.profile["settings"]["muted"] = true
	ui.apply_settings()
	check(ui.music.volume == 0, "Sound off mutes the music")
	ui.profile["settings"]["muted"] = false
	ui.profile["settings"]["music_volume"] = 25
	ui.apply_settings()
	check(ui.music.volume == 25 and not ui.sound.pad_enabled, "the music volume slider sets the music volume; the generated pad stays off")
	ui.menus.show_credits()
	check(ui.screen == "credits" and ui.menus.credit_lines().size() == ui.music_lib.credits().size() and ui.menus.credit_lines()[0][0].contains("Joth"), "the Credits screen lists every piece and its composer")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_pack_music():
	var dir = "user://test_music_pack"
	DirAccess.make_dir_recursive_absolute(dir + "/music")
	var src = FileAccess.get_file_as_bytes("res://assets/music/core/shop.ogg")
	var f = FileAccess.open(dir + "/music/tavern.ogg", FileAccess.WRITE)
	f.store_buffer(src)
	f.close()
	var tracks = [
		{"id": "mp:tavern", "name": "Tavern", "author": "Me", "license": "CC0", "file": "music/tavern.ogg", "slots": ["shop"], "regions": ["Swamp"]},
		{"id": "mp:gone", "name": "Gone", "author": "Me", "license": "CC0", "file": "music/gone.ogg"},
		{"id": "mp:bad", "name": "Bad", "author": "Me", "license": "CC0", "file": "../../secret.ogg", "slots": ["lobby"]}]
	var w = FileAccess.open(dir + "/music.json", FileAccess.WRITE)
	w.store_string(JSON.stringify({"schema_version": 1, "music": tracks}))
	w.close()
	var d = CardDB.new()
	d.load_pack("res://content/base")
	var problems = d.load_user_pack(dir, "mp:")
	check(d.music.has("mp:tavern") and not d.music.has("mp:gone") and not d.music.has("mp:bad"), "only the pack's valid tracks load")
	check(problems.any(func(p): return "gone.ogg not found" in p) and problems.any(func(p): return "lobby" in p) and problems.any(func(p): return "relative path" in p), "missing files, bad slots and bad paths are reported: " + str(problems))
	var lib = MusicLibrary.new(d)
	check(lib.file_of("mp:tavern") == dir + "/music/tavern.ogg", "a pack track's file is in its pack")
	var s = lib.stream("mp:tavern")
	check(s is AudioStreamOggVorbis and s.loop and s.get_length() > 10.0, "a pack track loads from the pack folder")
	check(lib.pool("shop").has("mp:tavern") and lib.pool("shop")[0] == "base:music_shop", "pack tracks join the slot pools after the base ones")
	check(lib.track_for({"slot": "map", "adventure": {"id": "mp:a", "region": "swamp"}}) == "mp:tavern", "pack tracks can be a region's music")
	var checker = load("res://src/content/validator.gd").new(d)
	var adv = db.adventures["base:adv_frostmere"].duplicate(true)
	adv["music"] = {"boss": "mp:tavern", "map": "base:music_nope"}
	var errs = checker.validate("adventures", adv)
	check(errs.size() == 1 and "base:music_nope" in errs[0], "an adventure's music must name known tracks: " + str(errs))
	var enc = db.encounters["base:enc_hours"].duplicate(true)
	enc["music"] = "final_boss"
	check(checker.validate("encounters", enc).is_empty(), "an encounter can ask for a slot")
	DirAccess.remove_absolute(dir + "/music/tavern.ogg")
	DirAccess.remove_absolute(dir + "/music")
	DirAccess.remove_absolute(dir + "/music.json")
	DirAccess.remove_absolute(dir)
	completed = true
