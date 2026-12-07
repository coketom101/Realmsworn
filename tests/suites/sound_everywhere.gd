extends "res://tests/suite.gd"
# Sound effects everywhere (2026-12-07): every keyword, region/set and champion has a sound of its own (made in
# code from assets/sfx/sound_map.json by sound_synth.gd), adventure stops and screens sound on arrival, and the
# shop, rewards, events and menus use the new CC0 files.
const Sound = preload("res://src/ui/sound.gd")
const SoundMap = preload("res://src/ui/sound_map.gd")
const Synth = preload("res://src/ui/sound_synth.gd")
const Moments = preload("res://src/ui/keyword_moments.gd")
const BattleSounds = preload("res://src/ui/battle_sounds.gd")
const AdventureScreens = preload("res://src/ui/adventure_screens.gd")

static func _peak(data) -> float:
	var p = 0.0
	for v in data:
		p = max(p, abs(v))
	return p

func test_every_voice_makes_a_sound():
	for v in Synth.VOICES:
		var r = {"v": v, "root": 60, "notes": [0, 7], "gap": 0.08, "len": 0.3}
		var data = Synth.render(r)
		check(data.size() > 1000 and _peak(data) > 0.3 and _peak(data) <= 0.46, "%s renders a levelled sound (peak %.2f)" % [v, _peak(data)])
		check(Synth.render(r) == data, "%s sounds the same every time" % v)
	var layered = {"layers": [{"v": "bell", "root": 60, "notes": [0], "len": 0.3}, {"v": "glass", "root": 72, "notes": [0], "len": 0.3, "at": 0.5}]}
	check(is_equal_approx(Synth.duration(layered), 0.8), "layers start at their own time")
	check(Synth.make(layered) is AudioStreamWAV, "a recipe becomes a clip")
	for name in Sound.EXTRA_NAMES:
		var data = Sound.samples(name)
		check(data.size() > 100 and _peak(data) > 0.03 and _peak(data) <= 1.2, "%s is a real sound (peak %.2f)" % [name, _peak(data)])
	completed = true

func test_every_keyword_has_its_own_sound():
	var d = runner.bundled_db()
	var seen = {}
	var missing = []
	var shared = []
	for id in d.keywords:
		var data = SoundMap.data().get("keywords", {})
		if not data.has(id):
			missing.append(id)
			continue
		var key = JSON.stringify(data[id])
		if seen.has(key):
			shared.append("%s=%s" % [id, seen[key]])
		seen[key] = id
		var r = SoundMap.keyword(id)
		if r.has("clip"):
			check(Sound.KW_NAMES.has(r["clip"]), "%s uses a keyword clip" % id)
	check(missing.is_empty(), "every bundled keyword is in sound_map.json (run tools/sfx/sound_map.py): %s" % [missing])
	check(shared.is_empty(), "no two keywords sound the same: %s" % [shared])
	check(SoundMap.keyword("barrier") == {"clip": "kw_glass"}, "Barrier keeps its glass burst")
	check(SoundMap.keyword("base:barrier") == {"clip": "kw_glass"}, "a pack-style id finds the base keyword")
	var fresh = SoundMap.keyword("mypack:never_seen")
	check(Synth.VOICES.has(fresh.get("v", "")) and fresh == SoundMap.keyword("mypack:never_seen"), "a new keyword still gets its own sound")
	check(SoundMap.keyword("mypack:other_one") != fresh, "and different new keywords differ")
	# every champion's region or set has a theme, and every champion its own sting
	var stings = {}
	for cid in d.champions:
		var c = d.champions[cid]
		var card = str(c.get("card", ""))
		if card == "":
			continue
		check(SoundMap.has_theme(c.get("region", "")), "%s's region %s has a sound theme" % [cid, c.get("region", "")])
		var m = JSON.stringify(SoundMap.motif(card))
		check(not stings.has(m), "%s has a sting of its own (same as %s)" % [cid, stings.get(m, "")])
		stings[m] = cid
	completed = true

func test_champion_stings_and_forms():
	var sting = SoundMap.champion_sting("base:veyra")
	check(sting.has("layers") and sting["layers"][0]["notes"] == SoundMap.motif("base:veyra")["notes"], "a sting plays the champion's motif")
	check(SoundMap.motif("base:veyra_2") == SoundMap.motif("base:veyra"), "a levelled form plays its champion's sting")
	var up = SoundMap.level_sting("base:veyra")
	check(Synth.duration(up) > Synth.duration(sting) - 0.2 and up["layers"][0]["notes"].size() == sting["layers"][0]["notes"].size() + 2, "the level-up sting climbs higher")
	var studio = SoundMap.motif("custom:my_hero", "Frostmere")
	check(studio["notes"].size() == 4 and studio["theme"] == "frostmere", "a studio champion gets a sting from its region")
	check(SoundMap.accent("Frostmere").get("v", "") == "ice" and SoundMap.accent("") == {}, "Frostmere cards ring with ice, region-less cards add nothing")
	for set_name in ["The Drake Clans", "The Hollow Carnival", "Neon Verge", "The Titanfall Steppe"]:
		check(SoundMap.has_theme(set_name), "%s already has its sound theme" % set_name)
	check(not SoundMap.accent("Somewhere New").is_empty(), "an unknown region borrows a theme")
	completed = true

func test_made_sounds_resolve():
	var snd = Sound.new()
	snd.classic = true   # these are the made-in-code sounds; the ElevenLabs files come first otherwise (ai_audio.gd)
	check(snd.stream_for("kw:barrier") == snd.stream_for("kw_glass"), "Barrier's keyword sound is its glass clip")
	var a = snd.stream_for("kw:beyond:infest")
	check(a is AudioStreamWAV and snd.stream_for("kw:beyond:infest") == a, "a pack keyword's sound is made once and kept")
	check(snd.stream_for("champ:base:veyra") is AudioStreamWAV and snd.stream_for("champ_up:base:veyra") is AudioStreamWAV, "champion stings play")
	check(snd.stream_for("theme:Saltspire") is AudioStreamWAV, "region accents play")
	check(snd.stream_for("theme:") == null, "no region, no accent")
	for name in ["coins", "chest", "shop_bell", "door", "page", "book", "gong", "equip", "dice", "gem", "chains", "tear", "cloth"]:
		check(snd.stream_for(name) is AudioStreamOggVorbis, "%s has a CC0 file" % name)
	snd.warm(["champ:base:veyra", "champ:base:corvin", "click"])
	check(not snd._warm.has("champ:base:veyra") and snd._warm.has("champ:base:corvin") and snd._warm.has("champ_up:base:corvin") and not snd._warm.has("click"),
		"a battle's champion stings are made ahead (once): %s" % [snd._warm])
	snd.free()
	completed = true

func test_keyword_moments_use_keyword_sounds():
	var times = Moments.sound_times([{"anim": "kw", "what": "fire", "at": 0.1, "kw": "ember"},
		{"anim": "kw", "what": "barrier", "at": 0.3, "kw": "barrier"}, {"anim": "kw", "what": "frost", "at": 0.5},
		{"anim": "kw", "what": "fire", "at": 0.7}])
	var names = times.map(func(t): return t[1])
	check(names == ["kw:ember", "kw:barrier", "kw_frost", "kw_pop"], "keyword moments sound like their keyword: %s" % [names])
	var before = {"units": {1: {"side": 0, "kw": ["tough"]}}}
	var after = {"units": {1: {"side": 0, "kw": ["tough", "elusive"]}}}
	check(BattleSounds.gained_keyword(before, after) == "elusive" and BattleSounds.gained_keyword(after, after) == "", "the keyword gained is found")
	completed = true

func test_battle_plays_stings_and_accents():
	var ui = make_ui(11)
	var g = ui.game
	g.players[0]["hand"] = ["base:veyra", "base:spark"]
	g.players[0]["mana"] = 10
	check(ui._play_layer_sound({"type": "play", "player": 0, "index": 0}) == "champ:base:veyra", "a champion plays its sting")
	var region = str(g.card("base:spark").get("region", ""))
	check(ui._play_layer_sound({"type": "play", "player": 0, "index": 1}) == ("theme:" + region if region != "" else ""), "other cards add their region's accent")
	var regional = ""
	for id in db.cards:
		if str(db.cards[id].get("region", "")) == "Frostmere" and db.cards[id].get("type", "") == "unit" and not db.cards[id].get("champion", false):
			regional = id
			break
	g.players[0]["hand"] = [regional]
	check(ui._play_layer_sound({"type": "play", "player": 0, "index": 0}) == "theme:Frostmere", "a Frostmere card rings with Frostmere's accent")
	check(ui._play_layer_sound({"type": "attack", "player": 0}) == "", "only plays add a layer")
	var stings = ui._battle_stings()
	check(stings.all(func(n): return n.begins_with("champ:")), "the battle lists its champions' stings: %s" % [stings])
	ui.free()
	completed = true

func test_adventure_stops_and_outcomes_sound():
	check(SoundMap.arrival("shop") == "shop_bell" and SoundMap.arrival("event") == "book" and SoundMap.arrival("healer") == "heal_arrive", "stops sound on arrival")
	check(SoundMap.arrival("reward", "treasure") == "chest" and SoundMap.arrival("reward", "encounter") == "", "treasure opens a chest; battle rewards keep the victory music")
	check(SoundMap.arrival("combat", "boss") == "gong" and SoundMap.arrival("map", "shop") == "", "a boss is announced; the map stays quiet")
	check(SoundMap.screen_sound("constellation") == "star" and SoundMap.screen_sound("settings") == "screen", "screens have their own opening sound")
	var a = {"gold": 10, "nexus": 20, "deck": 20, "powers": 1, "relics": 0, "curses": 0}
	check(AdventureScreens.change_sounds(a, a).is_empty(), "nothing changed, no sound")
	var b = a.merged({"gold": 40, "nexus": 15}, true)
	check(AdventureScreens.change_sounds(a, b) == ["coins", "hit"], "gold won and Nexus lost")
	var c = a.merged({"powers": 2, "deck": 21, "relics": 1, "nexus": 25}, true)
	check(AdventureScreens.change_sounds(a, c).size() == 3, "at most three at once")
	var ui = make_ui(12)
	ui.sound.played.clear()
	ui.screenshot_setup("shop")
	check(ui.run.state["status"] == "shop" and ui.sound.played.has("shop_bell"), "arriving at a shop rings its bell: %s" % [ui.sound.played])
	ui.sound.played.clear()
	ui.show_run()
	check(not ui.sound.played.has("shop_bell"), "a redraw of the same stop is quiet")
	ui.adventure_ui._on_buy(999)
	check(ui.sound.played.has("deny"), "a ware you cannot buy says no")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
