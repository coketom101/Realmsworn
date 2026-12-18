extends "res://tests/suite.gd"
# S. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ound effects
const Sound = preload("res://src/ui/sound.gd")

func test_sound_effect_files():
	var data = Sound.manifest()
	var sounds = data.get("sounds", {})
	for name in Sound.all_names():
		if name in ["victory", "defeat"]:
			continue
		check(sounds.has(name) and not sounds[name].is_empty(), "%s has sound files" % name)
	var snd = Sound.new()
	var bad = []
	for name in sounds:
		for f in sounds[name]:
			var s = load("res://assets/sfx/" + f)
			if not (s is AudioStreamOggVorbis) or s.get_length() <= 0.0 or s.get_length() > 2.5 or s.loop:
				bad.append(f)
	check(bad.is_empty(), "every sound file loads, plays once and lasts at most 2.5 s: " + str(bad))
	var first = snd.stream_for("draw")
	var second = snd.stream_for("draw")
	check(first is AudioStreamOggVorbis and second != first and snd.stream_for("draw") != second, "a sound with several files plays them in turn")
	snd.classic = true   # the ElevenLabs sounds (2026-12-07) come first; classic keeps the CC0 files and generated clips
	check(snd.stream_for("victory") is AudioStreamWAV, "victory keeps its generated chime (used when there is no music)")
	check(snd.stream_for("no_such_sound") == null, "unknown sounds are silent")
	snd._files = {}
	check(snd.stream_for("block") is AudioStreamWAV and snd.stream_for("buy") is AudioStreamWAV, "without files, every sound borrows a generated clip")
	snd.free()
	var credits = data.get("credits", [])
	check(credits.size() >= 6 and credits.all(func(c): return c["license"] == "CC0" and c["source_url"].begins_with("https://opengameart.org/") and c["author"] != ""),
		"every sound pack is credited (CC0, with its OpenGameArt page)")
	check(Sound.spell_sound("burst") == "spell_burst" and Sound.spell_sound("focus") == "spell_burst" and Sound.spell_sound("fast") == "spell_fast"
		and Sound.spell_sound("slow") == "spell_slow", "spells sound by their speed")
	completed = true

func test_sound_effects_in_play():
	var ui = make_ui(11)
	ui.game.players[0]["hand"] = ["base:spark"]
	var speed = ui.game.card("base:spark").get("speed", "")
	check(ui._action_sound({"type": "play", "player": 0, "index": 0}) == Sound.spell_sound(speed), "a spell plays its speed's sound")
	check(ui._action_sound({"type": "block", "player": 0, "blocks": {"1": 2}}) == "block", "blocking clangs")
	check(ui._action_sound({"type": "block", "player": 0, "blocks": {}}) == "", "no blocks, no sound")
	ui.sound.played.clear()
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 314)
	var stop = ui.run.available_nodes()[0]
	ui.adventure_ui._on_node(stop)
	check(ui.sound.played.has("map_move"), "moving on the map makes footsteps")
	ui.menus.show_credits()
	var lines = ui.menus.sfx_credit_lines()
	check(lines.size() >= 6 and lines.any(func(l): return l[0].contains("Kenney")), "the Credits screen lists the sound packs")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
