extends "res://tests/suite.gd"
# Music that never cuts off (2026-12-06, Thomas: music "cut off when playing"; "test all areas where music does not
# work"): loop points skip silent ends, the player loops tracks itself with a crossfade, a stinger that ends on a
# screen that stays hands back to the map or menu music, and every screen and run stop has a track that loads.
const MusicLibrary = preload("res://src/content/music_library.gd")
const MusicPlayer = preload("res://src/ui/music_player.gd")
const Validator = preload("res://src/content/validator.gd")

func test_loop_points_skip_silence():
	var lib = MusicLibrary.new(db)
	check(lib.loop_end("base:music_battle_normal_b", 78.9) < 72.0, "the 7 s of silence at the end of Medieval: Battle never plays")
	check(lib.start_of("base:music_adventure_map") > 1.0, "the map theme skips its silent first second")
	check(lib.loop_to("base:music_battle_boss") > 39.0, "the boss track loops back after its intro")
	check(lib.loop_to("base:music_adventure_map") == lib.start_of("base:music_adventure_map"), "other tracks loop back to their start")
	check(lib.loop_end("base:music_shop", 50.0) == 50.0, "a track without silence loops at its end")
	for id in db.music:
		var t = db.music[id]
		if t.has("loop_end"):
			check(float(t["loop_end"]) > lib.start_of(id) + 5.0, "%s: loop_end after start" % id)
	var v = Validator.new(db)
	var bad = {"id": "t:m", "name": "x", "author": "y", "license": "CC0", "file": "music/x.ogg", "loop_end": -3}
	check(not v.validate("music", bad, {}).is_empty(), "a negative loop_end is refused")
	completed = true

func test_player_loops_and_stingers_hand_back():
	var mp = MusicPlayer.new()
	mp.library = MusicLibrary.new(db)
	var ended = []
	mp.stinger_ended.connect(func(k): ended.append(k))
	mp.request("battle:1", "base:music_battle_normal_a")
	mp.loop_now()
	check(mp.loops_made == 1 and mp.current_track == "base:music_battle_normal_a" and mp.current_key == "battle:1", "a loop keeps the same track and moment")
	mp.request("victory:1", "base:music_stinger_victory")
	mp.stinger_done()
	check(ended == ["victory:1"] and mp.done_key == "victory:1", "a stinger with nothing waiting says it ended")
	mp.request("after:victory:1", "base:music_menu_main")
	check(mp.done_key == "" and mp.current_track == "base:music_menu_main" and not mp.one_shot_busy, "the next music starts and clears it")
	mp.request("victory:2", "base:music_stinger_victory")
	mp.request("map:x", "base:music_adventure_map", true)
	mp.stinger_done()
	check(ended.size() == 1 and mp.current_key == "map:x", "a waiting request starts instead of the hand-back")
	mp.free()
	completed = true

func test_result_screen_gets_music_after_the_stinger():
	var ui = make_ui(9)
	ui.update_music()
	ui.game.declare_winner(0, "test")
	ui.update_music()
	var key = ui.music.current_key
	check(key.begins_with("victory:") and ui.music.one_shot_busy, "a win plays the stinger")
	ui.music.stinger_done()
	ui.update_music()
	check(ui.music.current_key == "after:" + key and ui.music_lib.pool("menu").has(ui.music.current_track), "the result screen then plays the menu music, not silence: " + ui.music.current_track)
	ui.show_menu()
	ui.update_music()
	check(ui.music.current_key == "menu" and ui.music.played.count(ui.music.current_track) >= 1, "going back to the menu keeps music playing")
	ui.free()
	completed = true

# Every screen and every run stop asks for a track that exists and loads.
func test_every_screen_and_stop_has_music():
	var ui = make_ui(11)
	var lib = ui.music_lib
	var heard = {}
	var hear = func(what):
		var req = ui.music_request()
		var t = lib.track_for(req["ctx"])
		check(t != "" and lib.stream(t) != null, "%s plays music (%s: %s)" % [what, req["key"], t])
		heard[what] = t
	hear.call("battle")
	ui.show_menu()
	hear.call("menu")
	for name in ["show_champions", "show_adventures", "show_modes", "show_quests", "show_battles", "show_settings", "show_credits", "show_codex"]:
		if ui.menus.has_method(name):
			ui.menus.call(name)
			hear.call(name)
	ui.saves.delete_run(ui.PROFILE)   # the test profile is shared: an earlier suite may have left a run in it
	ui.start_adventure("base:adv_frostmere", "base:starter_orla", 31)
	check(ui.run != null, "the adventure starts: %s" % ui.message)
	if ui.run == null:
		ui.free()
		completed = true
		return
	for st in ["map", "reward", "shop", "healer", "event", "trader", "removal", "defeated", "draft", "chapter", "won", "lost"]:
		ui.run.state["status"] = st
		hear.call("run " + st)
	check(heard["run map"] == "base:music_ai_frostmere_map", "Frostmere's map plays its own music")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
