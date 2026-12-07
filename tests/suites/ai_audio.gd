extends "res://tests/suite.gd"
# ElevenLabs music and sound effects (2026-12-07, Thomas: at least three tracks per region, combat music in the
# region's own style that is never the same twice in a row, and new sound effects everywhere).
# Music: content/base/music/ai_music.json (tools/audio/import_elevenlabs.py); sounds: assets/sfx/ai/ai_sfx.json.
const MusicLibrary = preload("res://src/content/music_library.gd")
const Sound = preload("res://src/ui/sound.gd")

const PLACES = ["Crimson Reach", "Iron Dominion", "Frostmere", "Gearhaven", "Cinderholt", "Hollowfen", "Saltspire",
	"Starweald", "Thornwild", "The Starfall", "The Moonward Isles", "Hikari Academy", "The Ashfall Frontier",
	"The Gaslit Veil", "The Gilded Necropolis", "The Drake Clans", "The Hollow Carnival", "Neon Verge", "The Worldspine",
	"Reign of Torment", "Order of the Eternal Light", "The Final Revelation"]

func _ai(lib, ids) -> Array:
	return ids.filter(func(id): return str(id).begins_with("base:music_ai_"))

func test_every_place_has_four_tracks_of_its_own():
	var lib = MusicLibrary.new(db)
	for place in PLACES:
		var maps = _ai(lib, lib.regional({"region": place}, "", "map"))
		var battles = _ai(lib, lib.regional({"region": place}, "", "battle"))
		var bosses = _ai(lib, lib.regional({"region": place}, "", "boss"))
		check(maps.size() >= 1 and battles.size() >= 2 and bosses.size() >= 1,
			"%s: map %d, battle %d, boss %d" % [place, maps.size(), battles.size(), bosses.size()])
		for id in maps + battles + bosses:
			check(lib.stream(id) != null, id + " loads")
	completed = true

func test_battles_take_turns_and_bosses_stay_in_the_region():
	var lib = MusicLibrary.new(db)
	for place in PLACES:
		var adv = {"id": "t:" + place, "region": place}
		var a = lib.track_for({"slot": "battle", "adventure": adv})
		var b = lib.track_for({"slot": "battle", "adventure": adv})
		var c = lib.track_for({"slot": "battle", "adventure": adv})
		check(a != b and b != c, "%s: battles in a row differ (%s, %s, %s)" % [place, a, b, c])
		var boss = lib.track_for({"slot": "boss", "adventure": adv, "node": {"type": "boss", "next": ["x"]}})
		check(lib.regional({"region": place}, "", "boss").has(boss), "%s: a boss plays the region's boss music (%s)" % [place, boss])
		var fin = lib.track_for({"slot": "final_boss", "adventure": adv})
		check(lib.regional({"region": place}, "", "boss").has(fin), "%s: the final boss too (%s)" % [place, fin])
	# a Play local battle against a Neon Verge champion
	check(lib.regional({"region": "Neon Verge"}, "", "battle").has(lib.track_for({"slot": "battle", "region": "Neon Verge"})), "Neon Verge battles outside adventures")
	# smaller lands borrow their parent's music
	check(not lib.regional({"region": "Cinderforge"}, "", "battle").is_empty(), "Cinderforge borrows Cinderholt's battles")
	completed = true

func test_replaced_tracks_never_play():
	var lib = MusicLibrary.new(db)
	check(not lib.retired.is_empty(), "the new music replaces the old region tracks")
	for id in lib.retired:
		check(not lib.live(id), id + " is retired")
		for slot in Vocab_slots():
			check(not lib.pool(slot).has(id), "%s is in no %s pool" % [id, slot])
	for place in PLACES:
		for use in ["map", "battle", "boss"]:
			for id in lib.regional({"region": place}, "", use):
				check(not lib.retired.has(id), "%s %s never plays the replaced %s" % [place, use, id])
	var ids = lib.credits().map(func(c): return c["id"])
	for id in lib.retired:
		check(not ids.has(id), id + " is not in the credits")
	completed = true

func Vocab_slots() -> Array:
	return ["menu", "map", "battle", "boss", "final_boss", "victory", "defeat", "shop", "healer"]

func test_new_sound_effects_come_first():
	var s = Sound.new()
	check(not s.ai_files_for("draw").is_empty(), "draw has new takes")
	check(s.files_for("draw")[0].begins_with("ai/"), "the new sounds play first")
	for name in ["land_0", "land_3", "victory", "gong", "shop_bell"]:
		check(not s.ai_files_for(name).is_empty(), name + " has a new sound")
	var kw = 0
	var champ = 0
	var theme = 0
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sfx/ai/ai_sfx.json"))
	for name in data["sounds"]:
		kw += 1 if name.begins_with("kw:") else 0
		champ += 1 if name.begins_with("champ:") else 0
		theme += 1 if name.begins_with("theme:") else 0
		for f in data["sounds"][name]:
			check(ResourceLoader.exists("res://assets/sfx/" + f), f + " is imported")
	check(kw > 200 and champ > 200 and theme > 25, "keywords %d, champions %d, regions %d have new sounds" % [kw, champ, theme])
	check(s.stream_for("draw") != null, "a new sound loads")
	s.classic = true
	check(not s.files_for("draw").is_empty() and not s.files_for("draw")[0].begins_with("ai/"), "classic keeps the earlier files")
	check(s.stream_for("kw:afterimage") != null, "classic still makes a keyword sound in code")
	s.free()
	completed = true

func test_sound_style_setting():
	var SettingsModel = load("res://src/ui/settings_model.gd")
	check(SettingsModel.value({}, "sound_style") == "new", "new sounds by default")
	check(SettingsModel.value({"sound_style": "classic"}, "sound_style") == "classic", "classic can be chosen")
	check(SettingsModel.value({"sound_style": "loud"}, "sound_style") == "new", "an unknown value falls back")
	check(SettingsModel.TAB_KEYS["sound"].has("sound_style"), "Restore defaults on the Sound tab resets it")
	completed = true
